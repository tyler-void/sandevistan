// sdv_barrier, D3D12 side (sandevistan repo). Compiled as its own translation unit with the C form of the D3D12
// interfaces (CINTERFACE), so every method is reached by its header name through lpVtbl, never by a hand-counted slot.
//
// What it fixes (docs/findings.md "Render-flaw hunt 3"): the game records ~438 ResourceBarrier calls per frame and ~37 %
// of them follow another ResourceBarrier with nothing in between. Each call is a separate synchronisation point for the
// driver. Coalescing: a ResourceBarrier call only stores its barriers for that command list; they are issued as ONE call
// right before the next call of ANY other method on the same list (draw, dispatch, copy, state setter, Close, ...).
// Same barriers, same order, nothing reordered across any other command: the only change is fewer, larger calls.
//
// Modes (runtime, SdvBarrierSetMode): 0 passthrough, 1 observe (count only), 2 coalesce.
#define CINTERFACE
#define COBJMACROS
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <d3d12.h>
#include <dxgi1_6.h>
#include <atomic>
#include <cstdio>
#include <cstring>
#include <string>
#include <mutex>
#include <unordered_map>

struct SdvHookEntry
{
    const char* name;
    int ver;      // 0 = ID3D12GraphicsCommandList, N = ID3D12GraphicsCommandListN
    int slot;     // vtable slot (from the generated table, for the log only)
    void* detour;
    void** orig;
};

namespace
{
std::atomic<int> g_mode{0};

// counters (relaxed; read by the log thread)
std::atomic<unsigned long long> g_calls{0}, g_barriers{0}, g_mergeable{0}, g_absorbed{0}, g_flushes{0},
    g_flushedBarriers{0}, g_collisions{0}, g_overflows{0}, g_otherCalls{0};

// pending barriers per command list: a fixed table indexed by a hash of the list pointer. A list is recorded by one
// thread at a time, so only that thread touches the slot it owns; ownership is taken with a CAS. If the slot is owned by
// another list (hash collision), the call is simply passed through (correct, just not coalesced).
constexpr unsigned kSlots = 4096;
constexpr unsigned kCap = 64;
struct Slot
{
    std::atomic<void*> owner{nullptr};
    UINT n = 0;
    D3D12_RESOURCE_BARRIER b[kCap];
};
Slot g_slot[kSlots];

inline Slot& SlotOf(const void* list)
{
    auto p = reinterpret_cast<uintptr_t>(list);
    p ^= p >> 17;
    p *= 0x9E3779B97F4A7C15ull;
    return g_slot[(p >> 40) & (kSlots - 1)];
}

thread_local const void* t_lastBarrierList = nullptr;  // observe: was the previous call on this list a ResourceBarrier?
} // namespace

static void(STDMETHODCALLTYPE* o_ResourceBarrier)(ID3D12GraphicsCommandList10* This, UINT NumBarriers,
                                                    const D3D12_RESOURCE_BARRIER* pBarriers) = nullptr;

static inline void FlushSlot(ID3D12GraphicsCommandList10* This, Slot& s)
{
    if (s.n)
    {
        o_ResourceBarrier(This, s.n, s.b);
        g_flushes.fetch_add(1, std::memory_order_relaxed);
        g_flushedBarriers.fetch_add(s.n, std::memory_order_relaxed);
        s.n = 0;
    }
    s.owner.store(nullptr, std::memory_order_release);
}

// called first by every generated detour: issue this list's pending barriers before the command itself
static inline void SdvOnCall(ID3D12GraphicsCommandList10* This)
{
    if (t_lastBarrierList == This)
        t_lastBarrierList = nullptr;
    Slot& s = SlotOf(This);
    if (s.owner.load(std::memory_order_acquire) == This)  // checked in every mode: switching off never strands barriers
        FlushSlot(This, s);
    if (g_mode.load(std::memory_order_relaxed) == 1)
        g_otherCalls.fetch_add(1, std::memory_order_relaxed);
}

static void STDMETHODCALLTYPE h_ResourceBarrier(ID3D12GraphicsCommandList10* This, UINT NumBarriers,
                                                const D3D12_RESOURCE_BARRIER* pBarriers)
{
    const int mode = g_mode.load(std::memory_order_relaxed);
    if (mode != 0)
    {
        g_calls.fetch_add(1, std::memory_order_relaxed);
        g_barriers.fetch_add(NumBarriers, std::memory_order_relaxed);
        if (t_lastBarrierList == This)
            g_mergeable.fetch_add(1, std::memory_order_relaxed);
        t_lastBarrierList = This;
    }
    if (mode != 2 || NumBarriers == 0 || NumBarriers > kCap)
    {
        Slot& s = SlotOf(This);
        if (s.owner.load(std::memory_order_acquire) == This)  // keep order: pending ones first
            FlushSlot(This, s);
        o_ResourceBarrier(This, NumBarriers, pBarriers);
        return;
    }
    Slot& s = SlotOf(This);
    void* own = s.owner.load(std::memory_order_acquire);
    if (own != This)
    {
        void* expected = nullptr;
        if (own != nullptr || !s.owner.compare_exchange_strong(expected, This, std::memory_order_acq_rel))
        {
            g_collisions.fetch_add(1, std::memory_order_relaxed);
            o_ResourceBarrier(This, NumBarriers, pBarriers);
            return;
        }
        s.n = 0;
    }
    else
    {
        g_absorbed.fetch_add(1, std::memory_order_relaxed);  // this call joins an earlier one: one call saved
    }
    if (s.n + NumBarriers > kCap)
    {
        g_overflows.fetch_add(1, std::memory_order_relaxed);
        o_ResourceBarrier(This, s.n, s.b);  // issue what is stored, keep ownership, then store the new ones
        g_flushes.fetch_add(1, std::memory_order_relaxed);
        g_flushedBarriers.fetch_add(s.n, std::memory_order_relaxed);
        s.n = 0;
    }
    std::memcpy(&s.b[s.n], pBarriers, sizeof(D3D12_RESOURCE_BARRIER) * NumBarriers);
    s.n += NumBarriers;
}

// ---------- dispatch tally: which compute pipeline runs how often (to tie Nsight's fog shaders to dumped DXIL) ----------
extern "C" const char* SdvPsoDigestOf(const void* pso);
extern "C" void* SdvSwapLookup(const void* pso);  // PsoHooks.cpp: replacement PSO while the swap is on, else nullptr
namespace
{
std::atomic<bool> g_tallyOn{false};
struct PsoSlot
{
    std::atomic<const void*> list{nullptr};
    const void* pso = nullptr;
};
PsoSlot g_psoSlot[kSlots];
struct TallyRow
{
    unsigned long long dispatches = 0, groups = 0;
};
std::mutex g_tallyMx;
std::unordered_map<const void*, TallyRow> g_tally;
std::atomic<unsigned long long> g_unknownDispatch{0};
} // namespace

static void(STDMETHODCALLTYPE* o_SetPipelineState)(ID3D12GraphicsCommandList10* This, ID3D12PipelineState* pPipelineState) = nullptr;
static void STDMETHODCALLTYPE h_SetPipelineState(ID3D12GraphicsCommandList10* This, ID3D12PipelineState* pPipelineState)
{
    SdvOnCall(This);
    if (g_tallyOn.load(std::memory_order_relaxed))
    {
        PsoSlot& s = g_psoSlot[(reinterpret_cast<uintptr_t>(&SlotOf(This)) - reinterpret_cast<uintptr_t>(&g_slot[0])) / sizeof(Slot)];
        s.list.store(This, std::memory_order_relaxed);
        s.pso = pPipelineState;
    }
    if (void* alt = SdvSwapLookup(pPipelineState))  // shader swap (live A/B): bind the replacement PSO instead
        pPipelineState = static_cast<ID3D12PipelineState*>(alt);
    o_SetPipelineState(This, pPipelineState);
}

static void(STDMETHODCALLTYPE* o_Dispatch)(ID3D12GraphicsCommandList10* This, UINT X, UINT Y, UINT Z) = nullptr;
static void STDMETHODCALLTYPE h_Dispatch(ID3D12GraphicsCommandList10* This, UINT X, UINT Y, UINT Z)
{
    SdvOnCall(This);
    if (g_tallyOn.load(std::memory_order_relaxed))
    {
        PsoSlot& s = g_psoSlot[(reinterpret_cast<uintptr_t>(&SlotOf(This)) - reinterpret_cast<uintptr_t>(&g_slot[0])) / sizeof(Slot)];
        if (s.list.load(std::memory_order_relaxed) == This && s.pso)
        {
            std::lock_guard<std::mutex> lk(g_tallyMx);
            TallyRow& r = g_tally[s.pso];
            r.dispatches += 1;
            r.groups += static_cast<unsigned long long>(X) * Y * Z;
        }
        else
            g_unknownDispatch.fetch_add(1, std::memory_order_relaxed);
    }
    o_Dispatch(This, X, Y, Z);
}

extern "C" void SdvTallyEnable(bool on)
{
    g_tallyOn.store(on);
}
// writes "unix_ms|digest|dispatches|thread_groups" for every pipeline dispatched since the last call, then resets
extern "C" void SdvTallyDump(FILE* f, unsigned long long unixMs)
{
    std::unordered_map<const void*, TallyRow> snap;
    {
        std::lock_guard<std::mutex> lk(g_tallyMx);
        snap.swap(g_tally);
    }
    for (const auto& kv : snap)
    {
        const char* d = SdvPsoDigestOf(kv.first);
        std::fprintf(f, "%llu|%s|%llu|%llu\n", unixMs, d ? d : "unknown", kv.second.dispatches, kv.second.groups);
    }
    std::fprintf(f, "%llu|_unattributed|%llu|0\n", unixMs, g_unknownDispatch.exchange(0));
}

#include "CmdListHooks.generated.inc"

extern "C" void SdvBarrierSetMode(int mode)
{
    g_mode.store(mode < 0 ? 0 : (mode > 2 ? 2 : mode), std::memory_order_relaxed);
}
extern "C" int SdvBarrierGetMode()
{
    return g_mode.load(std::memory_order_relaxed);
}
extern "C" void SdvBarrierStats(unsigned long long out[9])
{
    out[0] = g_calls.load();
    out[1] = g_barriers.load();
    out[2] = g_mergeable.load();
    out[3] = g_absorbed.load();
    out[4] = g_flushes.load();
    out[5] = g_flushedBarriers.load();
    out[6] = g_collisions.load();
    out[7] = g_overflows.load();
    out[8] = g_otherCalls.load();
}

extern "C" bool SdvPsoDumpInstall(void* probeDevice, bool (*attach)(void*, void*, void**), const wchar_t* dir, FILE* log);
extern "C" bool SdvMemCensusInstall(void* probeDevice, bool (*attach)(void*, void*, void**), FILE* log);
static bool g_wantCensus = false;  // set by SdvBarrierWantCensus before install
extern "C" void SdvBarrierWantCensus()
{
    g_wantCensus = true;
}
static std::wstring* g_psoDumpDir = nullptr;  // set by SdvBarrierWantPsoDump before install: also hook pipeline creation
extern "C" void SdvBarrierWantPsoDump(const wchar_t* dir)
{
    g_psoDumpDir = new std::wstring(dir);
}

// Finds the command-list implementation through a throw-away device on the high-performance adapter (same D3D12 runtime
// the game uses: the process's Agility SDK D3D12Core), then attaches a detour to every command-list method of every
// interface version the runtime supports. Refuses (attaches nothing) if two methods share one address: a missed flush
// point would reorder barriers, so the plugin never runs with an incomplete set.
extern "C" bool SdvBarrierInstall(bool (*attach)(void* target, void* detour, void** orig), FILE* log)
{
    HMODULE d3d = LoadLibraryW(L"d3d12.dll");
    HMODULE dxgi = LoadLibraryW(L"dxgi.dll");
    if (!d3d || !dxgi)
        return false;
    auto pCreateDevice = reinterpret_cast<PFN_D3D12_CREATE_DEVICE>(GetProcAddress(d3d, "D3D12CreateDevice"));
    using PFN_CF2 = HRESULT(WINAPI*)(UINT, REFIID, void**);
    auto pCreateFactory2 = reinterpret_cast<PFN_CF2>(GetProcAddress(dxgi, "CreateDXGIFactory2"));
    if (!pCreateDevice || !pCreateFactory2)
        return false;
    IDXGIFactory6* factory = nullptr;
    IDXGIAdapter1* adapter = nullptr;
    if (SUCCEEDED(pCreateFactory2(0, IID_IDXGIFactory6, reinterpret_cast<void**>(&factory))))
        IDXGIFactory6_EnumAdapterByGpuPreference(factory, 0, DXGI_GPU_PREFERENCE_HIGH_PERFORMANCE, IID_IDXGIAdapter1,
                                                 reinterpret_cast<void**>(&adapter));
    ID3D12Device* dev = nullptr;
    HRESULT hr = pCreateDevice(reinterpret_cast<IUnknown*>(adapter), D3D_FEATURE_LEVEL_11_0, IID_ID3D12Device,
                               reinterpret_cast<void**>(&dev));
    if (adapter)
    {
        DXGI_ADAPTER_DESC1 d{};
        IDXGIAdapter1_GetDesc1(adapter, &d);
        if (log)
            std::fprintf(log, "probe adapter: %ls\n", d.Description);
        IDXGIAdapter1_Release(adapter);
    }
    if (factory)
        IDXGIFactory6_Release(factory);
    if (FAILED(hr) || !dev)
    {
        if (log)
            std::fprintf(log, "probe device failed hr=0x%08lx\n", static_cast<unsigned long>(hr));
        return false;
    }
    ID3D12CommandAllocator* alloc = nullptr;
    ID3D12GraphicsCommandList* list = nullptr;
    bool ok = SUCCEEDED(ID3D12Device_CreateCommandAllocator(dev, D3D12_COMMAND_LIST_TYPE_DIRECT, IID_ID3D12CommandAllocator,
                                                            reinterpret_cast<void**>(&alloc))) &&
              SUCCEEDED(ID3D12Device_CreateCommandList(dev, 0, D3D12_COMMAND_LIST_TYPE_DIRECT, alloc, nullptr,
                                                       IID_ID3D12GraphicsCommandList, reinterpret_cast<void**>(&list)));
    int maxVer = 0;
    void** vtbl = nullptr;
    if (ok)
    {
        static const IID* const iids[] = {&IID_ID3D12GraphicsCommandList1, &IID_ID3D12GraphicsCommandList2,
                                          &IID_ID3D12GraphicsCommandList3, &IID_ID3D12GraphicsCommandList4,
                                          &IID_ID3D12GraphicsCommandList5, &IID_ID3D12GraphicsCommandList6,
                                          &IID_ID3D12GraphicsCommandList7, &IID_ID3D12GraphicsCommandList8,
                                          &IID_ID3D12GraphicsCommandList9, &IID_ID3D12GraphicsCommandList10};
        for (int v = 0; v < 10; ++v)
        {
            IUnknown* q = nullptr;
            if (FAILED(ID3D12GraphicsCommandList_QueryInterface(list, *iids[v], reinterpret_cast<void**>(&q))) || !q)
                break;
            q->lpVtbl->Release(q);
            maxVer = v + 1;
        }
        vtbl = *reinterpret_cast<void***>(list);
    }
    // collect targets, refuse on any shared address
    std::unordered_map<void*, const char*> seen;
    int n = 0, dup = 0;
    if (ok)
        for (const auto& e : g_entries)
        {
            if (e.ver > maxVer)
                continue;
            void* target = vtbl[e.slot];
            auto it = seen.find(target);
            if (it != seen.end())
            {
                ++dup;
                if (log)
                    std::fprintf(log, "shared address: %s and %s -> %p\n", it->second, e.name, target);
            }
            else
                seen.emplace(target, e.name);
            ++n;
        }
    if (log)
        std::fprintf(log, "command list interface up to version %d, %d methods, %d shared addresses\n", maxVer, n, dup);
    if (ok && dup)
        ok = false;
    int attached = 0;
    if (ok)
        for (const auto& e : g_entries)
        {
            if (e.ver > maxVer)
                continue;
            const bool a = attach(vtbl[e.slot], e.detour, e.orig);
            attached += a ? 1 : 0;
            if (!a)
            {
                ok = false;
                if (log)
                    std::fprintf(log, "attach FAILED: %s (slot %d)\n", e.name, e.slot);
            }
        }
    if (log)
        std::fprintf(log, "attached %d of %d\n", attached, n);
    if (g_psoDumpDir)
        SdvPsoDumpInstall(dev, attach, g_psoDumpDir->c_str(), log);
    if (g_wantCensus)
        SdvMemCensusInstall(dev, attach, log);
    if (list)
        ID3D12GraphicsCommandList_Release(list);
    if (alloc)
        ID3D12CommandAllocator_Release(alloc);
    ID3D12Device_Release(dev);
    return ok && attached == n;
}
