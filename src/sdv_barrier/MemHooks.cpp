// sdv_barrier, memory census (review 11: "where do the 5 GB of VRAM go?"). Read-only: every call goes on to the original.
// Hooks (found through the probe device; C interfaces, methods by header name):
//   ID3D12Device::CreateCommittedResource / CreatePlacedResource / CreateHeap,
//   ID3D12Device4::CreateCommittedResource1 / CreateHeap1, ID3D12Device8::CreateCommittedResource2 / CreatePlacedResource1,
//   ID3D12Device10::CreateCommittedResource3 / CreatePlacedResource2,
//   IUnknown::Release of resources and heaps (an object leaves the census when its last reference goes).
// Physical memory = committed resources + heaps. Placed resources live inside heaps: if the placed bytes inside a heap
// exceed its size, the game already aliases memory there.
// Snapshot (SdvMemCensusDump): rows "kind|heap|format|dimension|count|MB" plus totals, written by the log thread.
#define CINTERFACE
#define COBJMACROS
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <d3d12.h>
#include <atomic>
#include <cstdio>
#include <map>
#include <mutex>
#include <string>
#include <tuple>
#include <unordered_map>

namespace
{
struct Res
{
    UINT64 bytes = 0;
    int heapType = 0;          // D3D12_HEAP_TYPE (placed: the containing heap's)
    bool placed = false;
    const void* heap = nullptr;
    D3D12_RESOURCE_DIMENSION dim = D3D12_RESOURCE_DIMENSION_UNKNOWN;
    DXGI_FORMAT format = DXGI_FORMAT_UNKNOWN;
    D3D12_RESOURCE_FLAGS flags = D3D12_RESOURCE_FLAG_NONE;
    UINT64 width = 0;
    UINT height = 0;
};
struct Heap
{
    UINT64 bytes = 0;
    int heapType = 0;
};
std::mutex g_memMx;
std::unordered_map<const void*, Res> g_res;
std::unordered_map<const void*, Heap> g_heaps;
std::atomic<bool> g_memOn{false};
std::atomic<unsigned long long> g_createCalls[12];


UINT64 AllocSize(ID3D12Device* dev, const D3D12_RESOURCE_DESC* d)
{
    if (!dev || !d)
        return 0;
    D3D12_RESOURCE_ALLOCATION_INFO info{};
    ID3D12Device_GetResourceAllocationInfo(dev, &info, 0, 1, d);  // C-interface form returns through the first argument
    return info.SizeInBytes == UINT64_MAX ? 0 : info.SizeInBytes;
}

void AddRes(void** pp, ID3D12Device* dev, const D3D12_RESOURCE_DESC* d, int heapType, bool placed, const void* heap)
{
    if (!g_memOn.load(std::memory_order_relaxed) || !pp || !*pp || !d)
        return;
    Res r;
    r.bytes = AllocSize(dev, d);
    r.heapType = heapType;
    r.placed = placed;
    r.heap = heap;
    r.dim = d->Dimension;
    r.format = d->Format;
    r.flags = d->Flags;
    r.width = d->Width;
    r.height = d->Height;
    std::lock_guard<std::mutex> lk(g_memMx);
    if (placed && heap)
    {
        auto h = g_heaps.find(heap);
        if (h != g_heaps.end())
            r.heapType = h->second.heapType;
    }
    g_res[*pp] = r;
}
void AddHeap(void** pp, const D3D12_HEAP_DESC* d)
{
    if (!g_memOn.load(std::memory_order_relaxed) || !pp || !*pp || !d)
        return;
    std::lock_guard<std::mutex> lk(g_memMx);
    g_heaps[*pp] = Heap{d->SizeInBytes, static_cast<int>(d->Properties.Type)};
}
// D3D12_RESOURCE_DESC1 starts with the same fields as D3D12_RESOURCE_DESC (then SamplerFeedbackMipRegion)
inline const D3D12_RESOURCE_DESC* AsDesc(const D3D12_RESOURCE_DESC1* d)
{
    return reinterpret_cast<const D3D12_RESOURCE_DESC*>(d);
}
inline void Count(int i)
{
    g_createCalls[i].fetch_add(1, std::memory_order_relaxed);
}
} // namespace

// ---- creation detours (record after the original succeeded) ----
static HRESULT(STDMETHODCALLTYPE* o_CCR)(ID3D12Device*, const D3D12_HEAP_PROPERTIES*, D3D12_HEAP_FLAGS, const D3D12_RESOURCE_DESC*, D3D12_RESOURCE_STATES, const D3D12_CLEAR_VALUE*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CCR(ID3D12Device* This, const D3D12_HEAP_PROPERTIES* hp, D3D12_HEAP_FLAGS hf, const D3D12_RESOURCE_DESC* d, D3D12_RESOURCE_STATES s, const D3D12_CLEAR_VALUE* cv, REFIID riid, void** pp)
{
    Count(0);
    const HRESULT hr = o_CCR(This, hp, hf, d, s, cv, riid, pp);
    if (SUCCEEDED(hr))
        AddRes(pp, This, d, hp ? static_cast<int>(hp->Type) : 0, false, nullptr);
    return hr;
}
static HRESULT(STDMETHODCALLTYPE* o_CPR)(ID3D12Device*, ID3D12Heap*, UINT64, const D3D12_RESOURCE_DESC*, D3D12_RESOURCE_STATES, const D3D12_CLEAR_VALUE*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CPR(ID3D12Device* This, ID3D12Heap* heap, UINT64 off, const D3D12_RESOURCE_DESC* d, D3D12_RESOURCE_STATES s, const D3D12_CLEAR_VALUE* cv, REFIID riid, void** pp)
{
    Count(1);
    const HRESULT hr = o_CPR(This, heap, off, d, s, cv, riid, pp);
    if (SUCCEEDED(hr))
        AddRes(pp, This, d, 0, true, heap);
    return hr;
}
static HRESULT(STDMETHODCALLTYPE* o_CH)(ID3D12Device*, const D3D12_HEAP_DESC*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CH(ID3D12Device* This, const D3D12_HEAP_DESC* d, REFIID riid, void** pp)
{
    Count(2);
    const HRESULT hr = o_CH(This, d, riid, pp);
    if (SUCCEEDED(hr))
        AddHeap(pp, d);
    return hr;
}
static HRESULT(STDMETHODCALLTYPE* o_CCR1)(ID3D12Device4*, const D3D12_HEAP_PROPERTIES*, D3D12_HEAP_FLAGS, const D3D12_RESOURCE_DESC*, D3D12_RESOURCE_STATES, const D3D12_CLEAR_VALUE*, ID3D12ProtectedResourceSession*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CCR1(ID3D12Device4* This, const D3D12_HEAP_PROPERTIES* hp, D3D12_HEAP_FLAGS hf, const D3D12_RESOURCE_DESC* d, D3D12_RESOURCE_STATES s, const D3D12_CLEAR_VALUE* cv, ID3D12ProtectedResourceSession* ps, REFIID riid, void** pp)
{
    Count(3);
    const HRESULT hr = o_CCR1(This, hp, hf, d, s, cv, ps, riid, pp);
    if (SUCCEEDED(hr))
        AddRes(pp, reinterpret_cast<ID3D12Device*>(This), d, hp ? static_cast<int>(hp->Type) : 0, false, nullptr);
    return hr;
}
static HRESULT(STDMETHODCALLTYPE* o_CH1)(ID3D12Device4*, const D3D12_HEAP_DESC*, ID3D12ProtectedResourceSession*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CH1(ID3D12Device4* This, const D3D12_HEAP_DESC* d, ID3D12ProtectedResourceSession* ps, REFIID riid, void** pp)
{
    Count(4);
    const HRESULT hr = o_CH1(This, d, ps, riid, pp);
    if (SUCCEEDED(hr))
        AddHeap(pp, d);
    return hr;
}
static HRESULT(STDMETHODCALLTYPE* o_CCR2)(ID3D12Device8*, const D3D12_HEAP_PROPERTIES*, D3D12_HEAP_FLAGS, const D3D12_RESOURCE_DESC1*, D3D12_RESOURCE_STATES, const D3D12_CLEAR_VALUE*, ID3D12ProtectedResourceSession*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CCR2(ID3D12Device8* This, const D3D12_HEAP_PROPERTIES* hp, D3D12_HEAP_FLAGS hf, const D3D12_RESOURCE_DESC1* d, D3D12_RESOURCE_STATES s, const D3D12_CLEAR_VALUE* cv, ID3D12ProtectedResourceSession* ps, REFIID riid, void** pp)
{
    Count(5);
    const HRESULT hr = o_CCR2(This, hp, hf, d, s, cv, ps, riid, pp);
    if (SUCCEEDED(hr))
        AddRes(pp, reinterpret_cast<ID3D12Device*>(This), AsDesc(d), hp ? static_cast<int>(hp->Type) : 0, false, nullptr);
    return hr;
}
static HRESULT(STDMETHODCALLTYPE* o_CPR1)(ID3D12Device8*, ID3D12Heap*, UINT64, const D3D12_RESOURCE_DESC1*, D3D12_RESOURCE_STATES, const D3D12_CLEAR_VALUE*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CPR1(ID3D12Device8* This, ID3D12Heap* heap, UINT64 off, const D3D12_RESOURCE_DESC1* d, D3D12_RESOURCE_STATES s, const D3D12_CLEAR_VALUE* cv, REFIID riid, void** pp)
{
    Count(6);
    const HRESULT hr = o_CPR1(This, heap, off, d, s, cv, riid, pp);
    if (SUCCEEDED(hr))
        AddRes(pp, reinterpret_cast<ID3D12Device*>(This), AsDesc(d), 0, true, heap);
    return hr;
}
static HRESULT(STDMETHODCALLTYPE* o_CCR3)(ID3D12Device10*, const D3D12_HEAP_PROPERTIES*, D3D12_HEAP_FLAGS, const D3D12_RESOURCE_DESC1*, D3D12_BARRIER_LAYOUT, const D3D12_CLEAR_VALUE*, ID3D12ProtectedResourceSession*, UINT32, const DXGI_FORMAT*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CCR3(ID3D12Device10* This, const D3D12_HEAP_PROPERTIES* hp, D3D12_HEAP_FLAGS hf, const D3D12_RESOURCE_DESC1* d, D3D12_BARRIER_LAYOUT l, const D3D12_CLEAR_VALUE* cv, ID3D12ProtectedResourceSession* ps, UINT32 nf, const DXGI_FORMAT* cf, REFIID riid, void** pp)
{
    Count(7);
    const HRESULT hr = o_CCR3(This, hp, hf, d, l, cv, ps, nf, cf, riid, pp);
    if (SUCCEEDED(hr))
        AddRes(pp, reinterpret_cast<ID3D12Device*>(This), AsDesc(d), hp ? static_cast<int>(hp->Type) : 0, false, nullptr);
    return hr;
}
static HRESULT(STDMETHODCALLTYPE* o_CPR2)(ID3D12Device10*, ID3D12Heap*, UINT64, const D3D12_RESOURCE_DESC1*, D3D12_BARRIER_LAYOUT, const D3D12_CLEAR_VALUE*, UINT32, const DXGI_FORMAT*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CPR2(ID3D12Device10* This, ID3D12Heap* heap, UINT64 off, const D3D12_RESOURCE_DESC1* d, D3D12_BARRIER_LAYOUT l, const D3D12_CLEAR_VALUE* cv, UINT32 nf, const DXGI_FORMAT* cf, REFIID riid, void** pp)
{
    Count(8);
    const HRESULT hr = o_CPR2(This, heap, off, d, l, cv, nf, cf, riid, pp);
    if (SUCCEEDED(hr))
        AddRes(pp, reinterpret_cast<ID3D12Device*>(This), AsDesc(d), 0, true, heap);
    return hr;
}

// ---- release: an object leaves the census when Release returns 0 (both detours check both maps, so it does not
// matter whether resources and heaps share one Release implementation) ----
static void Forget(const void* p)
{
    if (!g_memOn.load(std::memory_order_relaxed))
        return;
    std::lock_guard<std::mutex> lk(g_memMx);
    if (g_res.erase(p) == 0)
        g_heaps.erase(p);
}
static ULONG(STDMETHODCALLTYPE* o_ResRelease)(ID3D12Resource*) = nullptr;
static ULONG STDMETHODCALLTYPE h_ResRelease(ID3D12Resource* This)
{
    const ULONG n = o_ResRelease(This);
    if (n == 0)
        Forget(This);
    return n;
}
static ULONG(STDMETHODCALLTYPE* o_HeapRelease)(ID3D12Heap*) = nullptr;
static ULONG STDMETHODCALLTYPE h_HeapRelease(ID3D12Heap* This)
{
    const ULONG n = o_HeapRelease(This);
    if (n == 0)
        Forget(This);
    return n;
}
static const char* Kind(const Res& r)
{
    if (r.dim == D3D12_RESOURCE_DIMENSION_BUFFER)
        return (r.flags & D3D12_RESOURCE_FLAG_ALLOW_UNORDERED_ACCESS) ? "buffer_uav" : "buffer";
    if (r.flags & D3D12_RESOURCE_FLAG_ALLOW_DEPTH_STENCIL)
        return "depth";
    if (r.flags & D3D12_RESOURCE_FLAG_ALLOW_RENDER_TARGET)
        return (r.flags & D3D12_RESOURCE_FLAG_ALLOW_UNORDERED_ACCESS) ? "rt_uav" : "rt";
    if (r.flags & D3D12_RESOURCE_FLAG_ALLOW_UNORDERED_ACCESS)
        return "tex_uav";
    return "texture";
}

extern "C" void SdvMemCensusDump(FILE* f, unsigned long long unixMs)
{
    if (!g_memOn.load())
        return;
    std::map<std::tuple<std::string, int, int, int>, std::pair<unsigned long long, unsigned long long>> rows;  // kind,heap,format,dim -> count, bytes
    UINT64 committed = 0, placed = 0, heaps = 0;
    size_t nres = 0, nheap = 0;
    std::map<const void*, UINT64> placedPerHeap;
    {
        std::lock_guard<std::mutex> lk(g_memMx);
        nres = g_res.size();
        nheap = g_heaps.size();
        for (const auto& kv : g_res)
        {
            const Res& r = kv.second;
            auto& x = rows[std::make_tuple(std::string(Kind(r)) + (r.placed ? "@placed" : "@committed"), r.heapType, static_cast<int>(r.format), static_cast<int>(r.dim))];
            x.first += 1;
            x.second += r.bytes;
            (r.placed ? placed : committed) += r.bytes;
            if (r.placed)
                placedPerHeap[r.heap] += r.bytes;
        }
        for (const auto& kv : g_heaps)
            heaps += kv.second.bytes;
    }
    unsigned aliasedHeaps = 0;
    {
        std::lock_guard<std::mutex> lk(g_memMx);
        for (const auto& kv : placedPerHeap)
        {
            auto h = g_heaps.find(kv.first);
            if (h != g_heaps.end() && kv.second > h->second.bytes)
                ++aliasedHeaps;
        }
    }
    std::fprintf(f, "# census %llu: resources %zu (committed %.1f MB, placed %.1f MB), heaps %zu (%.1f MB), heaps whose placed bytes exceed their size (aliasing): %u\n",
                 unixMs, nres, committed / 1048576.0, placed / 1048576.0, nheap, heaps / 1048576.0, aliasedHeaps);
    std::fprintf(f, "# create calls: CCR %llu CPR %llu CH %llu CCR1 %llu CH1 %llu CCR2 %llu CPR1 %llu CCR3 %llu CPR2 %llu\n", g_createCalls[0].load(), g_createCalls[1].load(),
                 g_createCalls[2].load(), g_createCalls[3].load(), g_createCalls[4].load(), g_createCalls[5].load(), g_createCalls[6].load(), g_createCalls[7].load(),
                 g_createCalls[8].load());
    for (const auto& kv : rows)
        std::fprintf(f, "%llu|%s|heap%d|fmt%d|dim%d|%llu|%.2f\n", unixMs, std::get<0>(kv.first).c_str(), std::get<1>(kv.first), std::get<2>(kv.first), std::get<3>(kv.first),
                     kv.second.first, kv.second.second / 1048576.0);
}

extern "C" bool SdvMemCensusInstall(void* probeDevice, bool (*attach)(void*, void*, void**), FILE* log)
{
    auto* dev = static_cast<ID3D12Device*>(probeDevice);
    int n = 0, want = 0;
    auto hook = [&](void* target, void* detour, void** orig) {
        ++want;
        n += (target && attach(target, detour, orig)) ? 1 : 0;
    };
    hook(reinterpret_cast<void*>(dev->lpVtbl->CreateCommittedResource), reinterpret_cast<void*>(&h_CCR), reinterpret_cast<void**>(&o_CCR));
    hook(reinterpret_cast<void*>(dev->lpVtbl->CreatePlacedResource), reinterpret_cast<void*>(&h_CPR), reinterpret_cast<void**>(&o_CPR));
    hook(reinterpret_cast<void*>(dev->lpVtbl->CreateHeap), reinterpret_cast<void*>(&h_CH), reinterpret_cast<void**>(&o_CH));
    ID3D12Device4* d4 = nullptr;
    if (SUCCEEDED(ID3D12Device_QueryInterface(dev, IID_ID3D12Device4, reinterpret_cast<void**>(&d4))) && d4)
    {
        hook(reinterpret_cast<void*>(d4->lpVtbl->CreateCommittedResource1), reinterpret_cast<void*>(&h_CCR1), reinterpret_cast<void**>(&o_CCR1));
        hook(reinterpret_cast<void*>(d4->lpVtbl->CreateHeap1), reinterpret_cast<void*>(&h_CH1), reinterpret_cast<void**>(&o_CH1));
        ID3D12Device4_Release(d4);
    }
    ID3D12Device8* d8 = nullptr;
    if (SUCCEEDED(ID3D12Device_QueryInterface(dev, IID_ID3D12Device8, reinterpret_cast<void**>(&d8))) && d8)
    {
        hook(reinterpret_cast<void*>(d8->lpVtbl->CreateCommittedResource2), reinterpret_cast<void*>(&h_CCR2), reinterpret_cast<void**>(&o_CCR2));
        hook(reinterpret_cast<void*>(d8->lpVtbl->CreatePlacedResource1), reinterpret_cast<void*>(&h_CPR1), reinterpret_cast<void**>(&o_CPR1));
        ID3D12Device8_Release(d8);
    }
    ID3D12Device10* d10 = nullptr;
    if (SUCCEEDED(ID3D12Device_QueryInterface(dev, IID_ID3D12Device10, reinterpret_cast<void**>(&d10))) && d10)
    {
        hook(reinterpret_cast<void*>(d10->lpVtbl->CreateCommittedResource3), reinterpret_cast<void*>(&h_CCR3), reinterpret_cast<void**>(&o_CCR3));
        hook(reinterpret_cast<void*>(d10->lpVtbl->CreatePlacedResource2), reinterpret_cast<void*>(&h_CPR2), reinterpret_cast<void**>(&o_CPR2));
        ID3D12Device10_Release(d10);
    }
    // Release of a resource and of a heap: probe objects give the implementations (a 64 KB buffer, a 64 KB heap)
    D3D12_HEAP_PROPERTIES hp{};
    hp.Type = D3D12_HEAP_TYPE_DEFAULT;
    D3D12_RESOURCE_DESC rd{};
    rd.Dimension = D3D12_RESOURCE_DIMENSION_BUFFER;
    rd.Width = 65536;
    rd.Height = 1;
    rd.DepthOrArraySize = 1;
    rd.MipLevels = 1;
    rd.SampleDesc.Count = 1;
    rd.Layout = D3D12_TEXTURE_LAYOUT_ROW_MAJOR;
    ID3D12Resource* probeRes = nullptr;
    ID3D12Heap* probeHeap = nullptr;
    D3D12_HEAP_DESC hd{};
    hd.SizeInBytes = 65536;
    hd.Properties.Type = D3D12_HEAP_TYPE_DEFAULT;
    hd.Flags = D3D12_HEAP_FLAG_ALLOW_ONLY_BUFFERS;
    void* resRel = nullptr;
    void* heapRel = nullptr;
    if (SUCCEEDED(ID3D12Device_CreateCommittedResource(dev, &hp, D3D12_HEAP_FLAG_NONE, &rd, D3D12_RESOURCE_STATE_COMMON, nullptr, IID_ID3D12Resource,
                                                       reinterpret_cast<void**>(&probeRes))) && probeRes)
        resRel = reinterpret_cast<void*>(probeRes->lpVtbl->Release);
    if (SUCCEEDED(ID3D12Device_CreateHeap(dev, &hd, IID_ID3D12Heap, reinterpret_cast<void**>(&probeHeap))) && probeHeap)
        heapRel = reinterpret_cast<void*>(probeHeap->lpVtbl->Release);
    // release the probes before hooking (their release must not touch the census)
    if (probeRes)
        ID3D12Resource_Release(probeRes);
    if (probeHeap)
        ID3D12Heap_Release(probeHeap);
    if (resRel)
        hook(resRel, reinterpret_cast<void*>(&h_ResRelease), reinterpret_cast<void**>(&o_ResRelease));
    if (heapRel && heapRel != resRel)
        hook(heapRel, reinterpret_cast<void*>(&h_HeapRelease), reinterpret_cast<void**>(&o_HeapRelease));
    if (log)
        std::fprintf(log, "mem census: resource Release %p, heap Release %p%s\n", resRel, heapRel, heapRel == resRel ? " (shared)" : "");    if (log)
        std::fprintf(log, "mem census: attached %d of %d hooks\n", n, want);
    g_memOn = (n == want);
    return n == want;
}
