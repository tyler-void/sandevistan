// sdv_prof: script hot-path profiler for Cyberpunk 2077 (RED4ext plugin, sandevistan repo; design: docs/design-script-profiler.md)
//
// How
//   - Swaps two entries of the script VM's opcode handler table (SDK hash OpcodeHandlers): InvokeStatic (0x24) and
//     InvokeVirtual (0x25) (redscript crates/io/src/instr.rs; ParamEnd 0x26 matches CET's ParamEndOp = 38).
//     Pointer swap in a data table -> no inline code patch; CET inline-hooks ExecuteScripted (same address as its
//     CScript_RunPureScript), which we therefore do NOT touch.
//   - The wrapper times the original handler (inclusive of the callee) and attributes it to the callee:
//       InvokeStatic : CBaseFunction* operand at code+4 (exit u16, line u16, then 8-byte function)
//       InvokeVirtual: CName operand at code+4
//     The operand offset comes from redscript's on-disk format (instruction size 14) and is VERIFIED at runtime:
//     the first 2000 static operands must resolve (SEH-guarded read of CBaseFunction::fullName @0x08 -> CNamePool) at
//     >= 99 %, otherwise attribution is switched off and only per-opcode totals are kept. Never guessed silently.
//   - Inert unless "<plugin dir>\prof.enable" exists. While enabled, every 5 s it writes prof_<unixMs>.txt with the
//     top 60 callees by inclusive script ms per second (and calls per second).
// Built with RED4ext.SDK a34f0ad (MIT), MSVC 14.44.

#include <RED4ext/RED4ext.hpp>
#include <RED4ext/Scripting/OpcodeHandlers.hpp>

#include <windows.h>
#include <intrin.h>

#include <algorithm>
#include <cstring>
#include <atomic>
#include <cstdio>
#include <filesystem>
#include <mutex>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>

namespace
{
using Handler_t = RED4ext::OpcodeHandlers::Handler_t;
constexpr uint8_t kInvokeStatic = 0x24;
constexpr uint8_t kInvokeVirtual = 0x25;
constexpr uint64_t kVirtualBit = 1ull << 63;

Handler_t g_origStatic = nullptr;
Handler_t g_origVirtual = nullptr;
Handler_t* g_table = nullptr;
std::atomic<bool> g_enabled{false};
std::atomic<bool> g_attrib{true};
std::atomic<bool> g_stop{false};
std::thread g_thread;
std::filesystem::path g_dir;
double g_ticksPerMs = 0;

struct Acc
{
    uint64_t calls = 0;
    uint64_t ticks = 0;
};
struct ThreadAcc
{
    std::mutex m;
    std::unordered_map<uint64_t, Acc> map;
};
std::mutex g_regLock;
std::vector<ThreadAcc*> g_threads;
thread_local ThreadAcc* tl_acc = nullptr;

// validation of the operand decoding
std::atomic<uint32_t> g_valSeen{0}, g_valOk{0};
std::atomic<bool> g_valDone{false};

ThreadAcc* Mine()
{
    if (!tl_acc)
    {
        tl_acc = new ThreadAcc();
        std::lock_guard<std::mutex> lk(g_regLock);
        g_threads.push_back(tl_acc);
    }
    return tl_acc;
}

bool SafeRead64(const void* p, uint64_t* out)
{
    __try
    {
        *out = *reinterpret_cast<const volatile uint64_t*>(p);
        return true;
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        return false;
    }
}

// name of a CName hash, SEH-guarded (nullptr if unknown)
const char* NameOf(uint64_t hash)
{
    if (hash == 0)
        return nullptr;
    const char* s = nullptr;
    __try
    {
        RED4ext::CName n(hash);
        s = n.ToString();
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        s = nullptr;
    }
    return (s && s[0] && std::strcmp(s, "None") != 0) ? s : nullptr;
}

// CBaseFunction* -> fullName hash (offset 0x08 asserted by the SDK)
bool FuncNameHash(uint64_t funcPtr, uint64_t* hash)
{
    if (funcPtr < 0x10000)
        return false;
    return SafeRead64(reinterpret_cast<const void*>(funcPtr + 0x08), hash);
}

void Account(uint64_t key, uint64_t dt)
{
    auto* a = Mine();
    std::lock_guard<std::mutex> lk(a->m); // uncontended except during a dump
    auto& e = a->map[key];
    e.calls++;
    e.ticks += dt;
}

void WrapStatic(RED4ext::IScriptable* aCtx, RED4ext::CStackFrame* aFrame, void* aRet, void* a4)
{
    if (!g_enabled.load(std::memory_order_relaxed))
        return g_origStatic(aCtx, aFrame, aRet, a4);
    uint64_t key = 0x24; // per-opcode fallback
    if (g_attrib.load(std::memory_order_relaxed))
    {
        uint64_t fp = 0;
        if (SafeRead64(aFrame->code + 4, &fp))
        {
            if (!g_valDone.load(std::memory_order_relaxed))
            {
                uint64_t h = 0;
                const uint32_t seen = ++g_valSeen;
                if (FuncNameHash(fp, &h) && NameOf(h))
                    ++g_valOk;
                if (seen >= 2000)
                {
                    g_valDone = true;
                    if (g_valOk.load() * 100 < seen * 99)
                        g_attrib = false; // decoding not trusted -> per-opcode totals only
                }
            }
            key = fp;
        }
    }
    const uint64_t t0 = __rdtsc();
    g_origStatic(aCtx, aFrame, aRet, a4);
    Account(key, __rdtsc() - t0);
}

void WrapVirtual(RED4ext::IScriptable* aCtx, RED4ext::CStackFrame* aFrame, void* aRet, void* a4)
{
    if (!g_enabled.load(std::memory_order_relaxed))
        return g_origVirtual(aCtx, aFrame, aRet, a4);
    uint64_t key = 0x25 | kVirtualBit;
    if (g_attrib.load(std::memory_order_relaxed))
    {
        uint64_t nameHash = 0;
        if (SafeRead64(aFrame->code + 4, &nameHash))
            key = nameHash | kVirtualBit;
    }
    const uint64_t t0 = __rdtsc();
    g_origVirtual(aCtx, aFrame, aRet, a4);
    Account(key, __rdtsc() - t0);
}

void Calibrate()
{
    LARGE_INTEGER f, a, b;
    QueryPerformanceFrequency(&f);
    QueryPerformanceCounter(&a);
    const uint64_t t0 = __rdtsc();
    Sleep(100);
    const uint64_t t1 = __rdtsc();
    QueryPerformanceCounter(&b);
    const double ms = (b.QuadPart - a.QuadPart) * 1000.0 / f.QuadPart;
    g_ticksPerMs = (t1 - t0) / ms;
}

int64_t UnixMs()
{
    FILETIME ft;
    GetSystemTimePreciseAsFileTime(&ft);
    ULARGE_INTEGER t;
    t.LowPart = ft.dwLowDateTime;
    t.HighPart = ft.dwHighDateTime;
    return static_cast<int64_t>((t.QuadPart - 116444736000000000ULL) / 10000ULL);
}

void Dump(double windowSec)
{
    std::unordered_map<uint64_t, Acc> total;
    {
        std::lock_guard<std::mutex> lk(g_regLock);
        for (auto* t : g_threads)
        {
            std::lock_guard<std::mutex> lk2(t->m);
            for (auto& [k, v] : t->map)
            {
                auto& e = total[k];
                e.calls += v.calls;
                e.ticks += v.ticks;
            }
            t->map.clear();
        }
    }
    std::vector<std::pair<uint64_t, Acc>> rows(total.begin(), total.end());
    std::sort(rows.begin(), rows.end(), [](auto& x, auto& y) { return x.second.ticks > y.second.ticks; });
    const auto path = g_dir / ("prof_" + std::to_string(UnixMs()) + ".txt");
    FILE* f = _wfopen(path.c_str(), L"w");
    if (!f)
        return;
    std::fprintf(f, "# window %.1f s, attribution %s (validated %u/%u), inclusive script ms per second | calls per second | kind | name\n",
                 windowSec, g_attrib.load() ? "ON" : "OFF", g_valOk.load(), g_valSeen.load());
    int n = 0;
    for (auto& [k, v] : rows)
    {
        if (n++ >= 60)
            break;
        const double msps = v.ticks / g_ticksPerMs / windowSec;
        const double cps = v.calls / windowSec;
        std::string name, kind;
        if (k & kVirtualBit)
        {
            kind = "virtual";
            const uint64_t h = k & ~kVirtualBit;
            const char* s = (h == 0x25) ? "(all InvokeVirtual)" : NameOf(h);
            name = s ? s : "?";
        }
        else
        {
            kind = "static";
            uint64_t h = 0;
            const char* s = (k == 0x24) ? "(all InvokeStatic)" : (FuncNameHash(k, &h) ? NameOf(h) : nullptr);
            name = s ? s : "?";
        }
        std::fprintf(f, "%.3f|%.0f|%s|%s\n", msps, cps, kind.c_str(), name.c_str());
    }
    std::fclose(f);
}

void Worker()
{
    Calibrate();
    auto last = GetTickCount64();
    while (!g_stop.load())
    {
        Sleep(250);
        std::error_code ec;
        const bool want = std::filesystem::exists(g_dir / "prof.enable", ec);
        if (want != g_enabled.load())
        {
            g_enabled = want;
            last = GetTickCount64();
        }
        if (want && GetTickCount64() - last >= 5000)
        {
            const double sec = (GetTickCount64() - last) / 1000.0;
            last = GetTickCount64();
            Dump(sec);
        }
    }
}

void PostRegisterTypes()
{
    // fully inert unless prof.enable exists at game start: no table swap at all otherwise
    std::error_code ec;
    if (!std::filesystem::exists(g_dir / "prof.enable", ec))
        return;
    // swap the two table entries (data pointers, not code)
    static RED4ext::UniversalRelocPtr<Handler_t> table(RED4ext::Detail::AddressHashes::OpcodeHandlers);
    g_table = table.GetAddr();
    if (!g_table)
        return;
    DWORD old = 0;
    if (VirtualProtect(&g_table[kInvokeStatic], 2 * sizeof(Handler_t), PAGE_READWRITE, &old))
    {
        g_origStatic = g_table[kInvokeStatic];
        g_origVirtual = g_table[kInvokeVirtual];
        g_table[kInvokeStatic] = &WrapStatic;
        g_table[kInvokeVirtual] = &WrapVirtual;
        DWORD tmp;
        VirtualProtect(&g_table[kInvokeStatic], 2 * sizeof(Handler_t), old, &tmp);
    }
}

void RegisterTypes()
{
}
} // namespace

RED4EXT_C_EXPORT bool RED4EXT_CALL Main(RED4ext::v1::PluginHandle aHandle, RED4ext::v1::EMainReason aReason,
                                        const RED4ext::v1::Sdk* aSdk)
{
    RED4EXT_UNUSED_PARAMETER(aHandle);
    RED4EXT_UNUSED_PARAMETER(aSdk);
    switch (aReason)
    {
    case RED4ext::v1::EMainReason::Load:
    {
        HMODULE self = nullptr;
        GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                           reinterpret_cast<LPCWSTR>(&WrapStatic), &self);
        wchar_t path[MAX_PATH]{};
        GetModuleFileNameW(self, path, MAX_PATH);
        g_dir = std::filesystem::path(path).parent_path();
        auto rtti = RED4ext::CRTTISystem::Get();
        rtti->AddRegisterCallback(RegisterTypes);
        rtti->AddPostRegisterCallback(PostRegisterTypes);
        g_stop = false;
        g_thread = std::thread(Worker);
        break;
    }
    case RED4ext::v1::EMainReason::Unload:
    {
        g_enabled = false;
        g_stop = true;
        if (g_thread.joinable())
            g_thread.join();
        if (g_table && g_origStatic && g_origVirtual)
        {
            DWORD old = 0, tmp;
            if (VirtualProtect(&g_table[kInvokeStatic], 2 * sizeof(Handler_t), PAGE_READWRITE, &old))
            {
                g_table[kInvokeStatic] = g_origStatic;
                g_table[kInvokeVirtual] = g_origVirtual;
                VirtualProtect(&g_table[kInvokeStatic], 2 * sizeof(Handler_t), old, &tmp);
            }
        }
        break;
    }
    }
    return true;
}

RED4EXT_C_EXPORT void RED4EXT_CALL Query(RED4ext::v1::PluginInfo* aInfo)
{
    aInfo->name = L"sdv_prof";
    aInfo->author = L"sandevistan";
    aInfo->version = RED4EXT_V1_SEMVER(0, 1, 0);
    aInfo->runtime = RED4EXT_V1_RUNTIME_VERSION_LATEST;
    aInfo->sdk = RED4EXT_V1_SDK_VERSION_CURRENT;
}

RED4EXT_C_EXPORT uint32_t RED4EXT_CALL Supports()
{
    return RED4EXT_API_VERSION_1;
}
