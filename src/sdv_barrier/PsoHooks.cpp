// sdv_barrier, pipeline-state side: dumps every compute shader the game hands to D3D12, so a shader seen in an Nsight
// GPU Trace (by its shader hash) can be found as DXIL bytecode (render finding 5: cs e12176aac04188c2 = volumetric fog).
// Hooks (found through a throw-away device, like CmdListHooks.cpp; C interfaces, methods by header name):
//   ID3D12Device::CreateComputePipelineState, ID3D12Device2::CreatePipelineState (stream: CS subobject),
//   ID3D12PipelineLibrary::LoadComputePipeline, ID3D12PipelineLibrary1::LoadPipeline (stream).
// Each distinct CS bytecode is written once to <dir>\shaders\cs_<container digest hex>.dxil and listed in
// <dir>\shaders\index.txt (digest | bytes | api | first 16 bytes of the digest as Nsight-style 64-bit candidates).
// Read-only: the call always goes on to the original with the game's own arguments.
#define CINTERFACE
#define COBJMACROS
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <d3d12.h>
#include <atomic>
#include <cstdio>
#include <cstring>
#include <mutex>
#include <string>
#include <unordered_map>
#include <unordered_set>

namespace
{
std::atomic<bool> g_dumpOn{false};
std::mutex g_dumpMx;
std::unordered_set<std::string> g_seen;
std::wstring g_dumpDir;
std::atomic<unsigned> g_dumped{0}, g_csSeen{0};
std::mutex g_psoMx;
std::unordered_map<const void*, std::string> g_psoDigest;  // pipeline object -> CS container digest (node-based: c_str stays valid)

std::string DigestOf(const void* code, SIZE_T size);

void Remember(void** pp, const void* code, SIZE_T size)
{
    if (!pp || !*pp)
        return;
    const std::string d = DigestOf(code, size);
    if (d.empty())
        return;
    std::lock_guard<std::mutex> lk(g_psoMx);
    g_psoDigest[*pp] = d;
}

std::string Hex(const unsigned char* p, size_t n)
{
    static const char* d = "0123456789abcdef";
    std::string s;
    for (size_t i = 0; i < n; ++i)
    {
        s += d[p[i] >> 4];
        s += d[p[i] & 15];
    }
    return s;
}

std::string DigestOf(const void* code, SIZE_T size)
{
    if (!code || size < 20 || std::memcmp(code, "DXBC", 4) != 0)
        return std::string();
    return Hex(static_cast<const unsigned char*>(code) + 4, 16);
}

void DumpCs(const void* code, SIZE_T size, const char* api)
{
    if (!g_dumpOn.load(std::memory_order_relaxed) || !code || size < 20)
        return;
    g_csSeen.fetch_add(1, std::memory_order_relaxed);
    const auto* b = static_cast<const unsigned char*>(code);
    if (std::memcmp(b, "DXBC", 4) != 0)
        return;  // not a DXIL/DXBC container
    const std::string digest = Hex(b + 4, 16);
    std::lock_guard<std::mutex> lk(g_dumpMx);
    if (!g_seen.insert(digest).second)
        return;
    const std::wstring path = g_dumpDir + L"\\cs_" + std::wstring(digest.begin(), digest.end()) + L".dxil";
    if (FILE* f = _wfopen(path.c_str(), L"wb"))
    {
        std::fwrite(code, 1, size, f);
        std::fclose(f);
    }
    if (FILE* x = _wfopen((g_dumpDir + L"\\index.txt").c_str(), L"a"))
    {
        // Nsight-style 64-bit candidates: the digest's first and last 8 bytes, in both byte orders
        unsigned long long lo = 0, hi = 0;
        std::memcpy(&lo, b + 4, 8);
        std::memcpy(&hi, b + 12, 8);
        std::fprintf(x, "%s|%llu|%s|%016llx|%016llx|%016llx|%016llx\n", digest.c_str(), static_cast<unsigned long long>(size), api, lo,
                     _byteswap_uint64(lo), hi, _byteswap_uint64(hi));
        std::fclose(x);
    }
    g_dumped.fetch_add(1, std::memory_order_relaxed);
}

// walk a pipeline stream: each subobject starts pointer-aligned with its D3D12_PIPELINE_STATE_SUBOBJECT_TYPE, followed
// by its struct (the d3dx12 CD3DX12_PIPELINE_STATE_STREAM_SUBOBJECT layout); stop at the CS subobject
void DumpStream(const D3D12_PIPELINE_STATE_STREAM_DESC* d, const char* api)
{
    // d3dx12 CD3DX12_PIPELINE_STATE_STREAM_SUBOBJECT: alignas(void*) { TYPE; inner } -> inner at align(4, alignof(inner)),
    // whole subobject padded to pointer size. Sizes for the subobjects a compute stream can contain; unknown type -> stop.
    if (!d || !d->pPipelineStateSubobjectStream)
        return;
    const auto* p = static_cast<const unsigned char*>(d->pPipelineStateSubobjectStream);
    const auto* end = p + d->SizeInBytes;
    auto alignUp = [](size_t v, size_t a) { return (v + a - 1) & ~(a - 1); };
    while (p + sizeof(D3D12_PIPELINE_STATE_SUBOBJECT_TYPE) <= end)
    {
        const auto type = *reinterpret_cast<const D3D12_PIPELINE_STATE_SUBOBJECT_TYPE*>(p);
        size_t innerAlign = 0, innerSize = 0;
        switch (type)
        {
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_ROOT_SIGNATURE: innerAlign = alignof(void*); innerSize = sizeof(void*); break;
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_VS:
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_PS:
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_DS:
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_HS:
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_GS:
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_AS:
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_MS:
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_CS:
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_CACHED_PSO: innerAlign = alignof(D3D12_SHADER_BYTECODE); innerSize = sizeof(D3D12_SHADER_BYTECODE); break;
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_NODE_MASK:
        case D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_FLAGS: innerAlign = 4; innerSize = 4; break;
        default: return;  // a subobject this walker does not size: stop rather than mis-step (dumping is best effort)
        }
        const size_t off = alignUp(sizeof(type), innerAlign);
        if (p + off + innerSize > end)
            return;
        if (type == D3D12_PIPELINE_STATE_SUBOBJECT_TYPE_CS)
        {
            const auto* bc = reinterpret_cast<const D3D12_SHADER_BYTECODE*>(p + off);
            DumpCs(bc->pShaderBytecode, bc->BytecodeLength, api);
            return;
        }
        p += alignUp(off + innerSize, alignof(void*));
    }
}} // namespace

// ---------- shader swap: replacement PSOs created next to the originals, bound by SetPipelineState while switched on ----------
namespace
{
constexpr int kMaxSwap = 16;
std::atomic<const void*> g_swapOrig[kMaxSwap];
std::atomic<void*> g_swapAlt[kMaxSwap];
std::atomic<int> g_swapCount{0};
std::atomic<bool> g_swapOn{false};

// replacement bytecode for a digest: <dump dir>\replace\<digest>.dxil, read once and kept
bool LoadReplacement(const std::string& digest, std::string& out)
{
    const std::wstring path = g_dumpDir + L"\\replace\\" + std::wstring(digest.begin(), digest.end()) + L".dxil";
    FILE* f = _wfopen(path.c_str(), L"rb");
    if (!f)
        return false;
    std::fseek(f, 0, SEEK_END);
    const long n = std::ftell(f);
    std::fseek(f, 0, SEEK_SET);
    out.resize(n > 0 ? static_cast<size_t>(n) : 0);
    const bool ok = n > 0 && std::fread(out.data(), 1, out.size(), f) == out.size();
    std::fclose(f);
    return ok;
}
std::mutex g_replMx;
std::unordered_map<std::string, std::string> g_repl;  // digest -> replacement bytecode (kept alive: PSO creation copies it anyway)
} // namespace

extern "C" void* SdvSwapLookup(const void* pso)
{
    if (!g_swapOn.load(std::memory_order_relaxed))
        return nullptr;
    const int n = g_swapCount.load(std::memory_order_acquire);
    for (int i = 0; i < n; ++i)
        if (g_swapOrig[i].load(std::memory_order_relaxed) == pso)
            return g_swapAlt[i].load(std::memory_order_relaxed);
    return nullptr;
}
extern "C" void SdvSwapSet(bool on)
{
    g_swapOn.store(on);
}
extern "C" int SdvSwapCount()
{
    return g_swapCount.load();
}
static HRESULT(STDMETHODCALLTYPE* o_CreateComputePipelineState)(ID3D12Device*, const D3D12_COMPUTE_PIPELINE_STATE_DESC*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CreateComputePipelineState(ID3D12Device* This, const D3D12_COMPUTE_PIPELINE_STATE_DESC* pDesc, REFIID riid, void** pp)
{
    if (pDesc)
        DumpCs(pDesc->CS.pShaderBytecode, pDesc->CS.BytecodeLength, "CreateComputePipelineState");
    const HRESULT hr = o_CreateComputePipelineState(This, pDesc, riid, pp);
    if (SUCCEEDED(hr) && pDesc)
    {
        Remember(pp, pDesc->CS.pShaderBytecode, pDesc->CS.BytecodeLength);
        const std::string d = DigestOf(pDesc->CS.pShaderBytecode, pDesc->CS.BytecodeLength);
        if (!d.empty() && pp && *pp && g_swapCount.load() < kMaxSwap)
        {
            std::lock_guard<std::mutex> lk(g_replMx);
            auto it = g_repl.find(d);
            if (it == g_repl.end())
            {
                std::string bc;
                it = g_repl.emplace(d, LoadReplacement(d, bc) ? bc : std::string()).first;
            }
            if (!it->second.empty())
            {
                D3D12_COMPUTE_PIPELINE_STATE_DESC alt = *pDesc;  // same root signature, flags, node mask, cached blob dropped
                alt.CS.pShaderBytecode = it->second.data();
                alt.CS.BytecodeLength = it->second.size();
                alt.CachedPSO.pCachedBlob = nullptr;
                alt.CachedPSO.CachedBlobSizeInBytes = 0;
                void* altPso = nullptr;
                const HRESULT ha = o_CreateComputePipelineState(This, &alt, IID_ID3D12PipelineState, &altPso);
                if (FILE* x = _wfopen((g_dumpDir + L"\\swap-log.txt").c_str(), L"a"))
                {
                    std::fprintf(x, "replacement for %s: CreateComputePipelineState hr=0x%08lx pso=%p (orig %p)\n", d.c_str(),
                                 static_cast<unsigned long>(ha), altPso, *pp);
                    std::fclose(x);
                }
                if (SUCCEEDED(ha) && altPso)
                {
                    const int i = g_swapCount.load();
                    g_swapOrig[i].store(*pp);
                    g_swapAlt[i].store(altPso);
                    g_swapCount.store(i + 1, std::memory_order_release);
                }
            }
        }
    }
    return hr;
}
static HRESULT(STDMETHODCALLTYPE* o_CreatePipelineState)(ID3D12Device2*, const D3D12_PIPELINE_STATE_STREAM_DESC*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_CreatePipelineState(ID3D12Device2* This, const D3D12_PIPELINE_STATE_STREAM_DESC* pDesc, REFIID riid, void** pp)
{
    DumpStream(pDesc, "CreatePipelineState");
    return o_CreatePipelineState(This, pDesc, riid, pp);
}
static HRESULT(STDMETHODCALLTYPE* o_LoadComputePipeline)(ID3D12PipelineLibrary*, LPCWSTR, const D3D12_COMPUTE_PIPELINE_STATE_DESC*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_LoadComputePipeline(ID3D12PipelineLibrary* This, LPCWSTR name, const D3D12_COMPUTE_PIPELINE_STATE_DESC* pDesc, REFIID riid, void** pp)
{
    if (pDesc)
        DumpCs(pDesc->CS.pShaderBytecode, pDesc->CS.BytecodeLength, "LoadComputePipeline");
    const HRESULT hr = o_LoadComputePipeline(This, name, pDesc, riid, pp);
    if (SUCCEEDED(hr) && pDesc)
        Remember(pp, pDesc->CS.pShaderBytecode, pDesc->CS.BytecodeLength);
    return hr;
}
static HRESULT(STDMETHODCALLTYPE* o_LoadPipeline)(ID3D12PipelineLibrary1*, LPCWSTR, const D3D12_PIPELINE_STATE_STREAM_DESC*, REFIID, void**) = nullptr;
static HRESULT STDMETHODCALLTYPE h_LoadPipeline(ID3D12PipelineLibrary1* This, LPCWSTR name, const D3D12_PIPELINE_STATE_STREAM_DESC* pDesc, REFIID riid, void** pp)
{
    DumpStream(pDesc, "LoadPipeline");
    return o_LoadPipeline(This, name, pDesc, riid, pp);
}

extern "C" const char* SdvPsoDigestOf(const void* pso)
{
    std::lock_guard<std::mutex> lk(g_psoMx);
    auto it = g_psoDigest.find(pso);
    return it == g_psoDigest.end() ? nullptr : it->second.c_str();
}

extern "C" void SdvPsoDumpStats(unsigned out[2])
{
    out[0] = g_csSeen.load();
    out[1] = g_dumped.load();
}

// called from SdvBarrierInstall-style setup with the probe device; dir = folder for the dumps
extern "C" bool SdvPsoDumpInstall(void* probeDevice, bool (*attach)(void*, void*, void**), const wchar_t* dir, FILE* log)
{
    auto* dev = static_cast<ID3D12Device*>(probeDevice);
    g_dumpDir = dir;
    CreateDirectoryW(dir, nullptr);
    int n = 0, want = 0;
    ++want;
    n += attach(reinterpret_cast<void*>(dev->lpVtbl->CreateComputePipelineState), reinterpret_cast<void*>(&h_CreateComputePipelineState),
                reinterpret_cast<void**>(&o_CreateComputePipelineState)) ? 1 : 0;
    ID3D12Device2* dev2 = nullptr;
    if (SUCCEEDED(ID3D12Device_QueryInterface(dev, IID_ID3D12Device2, reinterpret_cast<void**>(&dev2))) && dev2)
    {
        ++want;
        n += attach(reinterpret_cast<void*>(dev2->lpVtbl->CreatePipelineState), reinterpret_cast<void*>(&h_CreatePipelineState),
                    reinterpret_cast<void**>(&o_CreatePipelineState)) ? 1 : 0;
        ID3D12PipelineLibrary* lib = nullptr;
        // an empty library (no blob) just to reach the implementation's methods
        if (SUCCEEDED(ID3D12Device2_CreatePipelineLibrary(dev2, nullptr, 0, IID_ID3D12PipelineLibrary, reinterpret_cast<void**>(&lib))) && lib)
        {
            ++want;
            n += attach(reinterpret_cast<void*>(lib->lpVtbl->LoadComputePipeline), reinterpret_cast<void*>(&h_LoadComputePipeline),
                        reinterpret_cast<void**>(&o_LoadComputePipeline)) ? 1 : 0;
            ID3D12PipelineLibrary1* lib1 = nullptr;
            if (SUCCEEDED(ID3D12PipelineLibrary_QueryInterface(lib, IID_ID3D12PipelineLibrary1, reinterpret_cast<void**>(&lib1))) && lib1)
            {
                ++want;
                n += attach(reinterpret_cast<void*>(lib1->lpVtbl->LoadPipeline), reinterpret_cast<void*>(&h_LoadPipeline),
                            reinterpret_cast<void**>(&o_LoadPipeline)) ? 1 : 0;
                ID3D12PipelineLibrary1_Release(lib1);
            }
            ID3D12PipelineLibrary_Release(lib);
        }
        else if (log)
            std::fprintf(log, "pso dump: CreatePipelineLibrary on the probe device failed (library loads not hooked)\n");
        ID3D12Device2_Release(dev2);
    }
    if (log)
        std::fprintf(log, "pso dump: attached %d of %d pipeline-creation hooks\n", n, want);
    g_dumpOn = (n == want);
    return n == want;
}
