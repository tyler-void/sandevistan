// sdv_loadfix: streaming-loader scratch buffer without the zero-fill (RED4ext plugin, sandevistan repo).
// Finding: docs/findings.md "Crowd stutter 2". In frames of 21-32 ms at crowd density High the job threads spend ~1/4
// of their busy samples in memset: the resource loader's job (rva 0x7b1ea8, 2.5) takes a "dedicated decompression
// memory" DataBuffer per run; when its small pool is empty it allocates a fresh one of
// ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes (1 MiB) and zero-fills all of it (rva 0x7b2368).
// The buffer is only a read target: each task reads N compressed bytes from the file into it, then decompresses from
// those N bytes (rva 0x20624c0). Buffers taken back from the pool are not zeroed either (rva 0x7b2318). So the fill
// is dead work that also touches 256 fresh pages per allocation.
//
// Engine functions by CDPR address-DB hash (RED4ext UniversalRelocBase), never by fixed address:
//   make zeroed DataBuffer  2711165267 (0x7b2368)  DataBuffer*(DataBuffer* out, u32 size, u32 align)   <- detoured
//   allocate                2454462298 (0x7b245c)  Block*(Block* out16, u64 size, u32 align)            {ptr, size}
//   allocator handle        1314918072 (0x7b23f0)  u64*()
//   DataBuffer descriptor   2817790321 (0x3059ff8) data
//
// Modes ("<plugin dir>\loadfix.enable", read at start; inert without it): observe (default: original runs, calls
// are counted and timed) or "fix=1" (same result object, no fill). Runtime: natives SdvLoadFix(on: Int32) -> Bool and
// SdvLoadFixMode() -> Int32. The fix is refused unless all four addresses resolved.
// Log: "<plugin dir>\loadfix-log.txt": cumulative calls, bytes and microseconds every 5 s.
// Built with RED4ext.SDK a34f0ad (MIT), MSVC 14.44.
#include <RED4ext/RED4ext.hpp>
#include <RED4ext/Relocation.hpp>
#include <windows.h>
#include <atomic>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <thread>

namespace
{
using Make_t = uint64_t* (*)(uint64_t* out, uint32_t size, uint32_t align);
using Alloc_t = uint64_t* (*)(uint64_t* out16, uint64_t size, uint32_t align);
using Handle_t = uint64_t* (*)();

Make_t g_origMake = nullptr;
Alloc_t g_alloc = nullptr;
Handle_t g_handle = nullptr;
uint64_t g_descriptor = 0;

std::atomic<bool> g_fix{false}, g_ready{false}, g_stop{false};
std::atomic<unsigned long long> g_calls{0}, g_bytes{0}, g_qpcOrig{0}, g_callsFix{0}, g_qpcFix{0};
double g_qpcPerUs = 1;
std::thread g_logThread;
std::filesystem::path g_dir;

inline int64_t Qpc()
{
    LARGE_INTEGER t;
    QueryPerformanceCounter(&t);
    return t.QuadPart;
}

uint64_t* DetourMake(uint64_t* out, uint32_t size, uint32_t align)
{
    const int64_t t0 = Qpc();
    if (!g_fix.load(std::memory_order_relaxed))
    {
        uint64_t* r = g_origMake(out, size, align);
        g_qpcOrig.fetch_add(static_cast<unsigned long long>(Qpc() - t0), std::memory_order_relaxed);
        g_calls.fetch_add(1, std::memory_order_relaxed);
        g_bytes.fetch_add(size, std::memory_order_relaxed);
        return r;
    }
    // the original, minus memset(ptr, 0, allocatedSize)
    uint64_t block[2] = {0, 0};
    const uint64_t* b = g_alloc(block, size, align);
    const uint64_t ptr = b[0];
    const uint64_t* h = g_handle();
    out[3] = 0;
    out[0] = ptr;
    *reinterpret_cast<uint32_t*>(out + 1) = size;
    *(reinterpret_cast<uint32_t*>(out) + 3) = align;
    out[2] = g_descriptor;
    out[3] = *h;
    g_qpcFix.fetch_add(static_cast<unsigned long long>(Qpc() - t0), std::memory_order_relaxed);
    g_callsFix.fetch_add(1, std::memory_order_relaxed);
    g_bytes.fetch_add(size, std::memory_order_relaxed);
    return out;
}

void SdvLoadFix(RED4ext::IScriptable* aContext, RED4ext::CStackFrame* aFrame, bool* aOut, int64_t a4)
{
    RED4EXT_UNUSED_PARAMETER(aContext);
    RED4EXT_UNUSED_PARAMETER(a4);
    int32_t on = 0;
    RED4ext::GetParameter(aFrame, &on);
    aFrame->code++;
    const bool ok = (on == 0) || g_ready.load();
    if (ok)
        g_fix = on != 0;
    if (aOut)
        *aOut = ok;
}
void SdvLoadFixMode(RED4ext::IScriptable* aContext, RED4ext::CStackFrame* aFrame, int32_t* aOut, int64_t a4)
{
    RED4EXT_UNUSED_PARAMETER(aContext);
    RED4EXT_UNUSED_PARAMETER(a4);
    aFrame->code++;
    if (aOut)
        *aOut = g_fix.load() ? 1 : 0;
}
void PostRegisterTypes()
{
    auto rtti = RED4ext::CRTTISystem::Get();
    auto f = RED4ext::CGlobalFunction::Create("SdvLoadFix", "SdvLoadFix", &SdvLoadFix);
    f->AddParam("Int32", "on");
    f->SetReturnType("Bool");
    rtti->RegisterFunction(f);
    auto g = RED4ext::CGlobalFunction::Create("SdvLoadFixMode", "SdvLoadFixMode", &SdvLoadFixMode);
    g->SetReturnType("Int32");
    rtti->RegisterFunction(g);
}
void RegisterTypes()
{
}

void LogLoop()
{
    SetThreadDescription(GetCurrentThread(), L"sdv_loadfix log");
    FILE* f = _wfopen((g_dir / "loadfix-log.txt").c_str(), L"a");
    if (!f)
        return;
    std::fputs("unix_ms|fix|calls_orig|us_orig|calls_fix|us_fix|bytes\n", f);
    while (!g_stop.load())
    {
        for (int i = 0; i < 50 && !g_stop.load(); ++i)
            Sleep(100);
        FILETIME ft;
        GetSystemTimeAsFileTime(&ft);
        const unsigned long long t = ((static_cast<unsigned long long>(ft.dwHighDateTime) << 32) | ft.dwLowDateTime) / 10000ull - 11644473600000ull;
        std::fprintf(f, "%llu|%d|%llu|%.0f|%llu|%.0f|%llu\n", t, g_fix.load() ? 1 : 0, g_calls.load(), g_qpcOrig.load() / g_qpcPerUs, g_callsFix.load(),
                     g_qpcFix.load() / g_qpcPerUs, g_bytes.load());
        std::fflush(f);
    }
    std::fclose(f);
}
} // namespace

RED4EXT_C_EXPORT bool RED4EXT_CALL Main(RED4ext::v1::PluginHandle aHandle, RED4ext::v1::EMainReason aReason, const RED4ext::v1::Sdk* aSdk)
{
    switch (aReason)
    {
    case RED4ext::v1::EMainReason::Load:
    {
        HMODULE self = nullptr;
        GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, reinterpret_cast<LPCWSTR>(&LogLoop), &self);
        wchar_t path[MAX_PATH]{};
        GetModuleFileNameW(self, path, MAX_PATH);
        g_dir = std::filesystem::path(path).parent_path();
        std::error_code ec;
        const auto en = g_dir / "loadfix.enable";
        if (!std::filesystem::exists(en, ec))
            break;  // inert
        bool wantFix = false;
        if (FILE* f = _wfopen(en.c_str(), L"r"))
        {
            char line[64];
            while (std::fgets(line, sizeof(line), f))
                if (std::strncmp(line, "fix=1", 5) == 0)
                    wantFix = true;
            std::fclose(f);
        }
        LARGE_INTEGER fr;
        QueryPerformanceFrequency(&fr);
        g_qpcPerUs = fr.QuadPart / 1e6;
        const uintptr_t make = RED4ext::UniversalRelocBase::Resolve(2711165267u);
        const uintptr_t alloc = RED4ext::UniversalRelocBase::Resolve(2454462298u);
        const uintptr_t handle = RED4ext::UniversalRelocBase::Resolve(1314918072u);
        const uintptr_t desc = RED4ext::UniversalRelocBase::Resolve(2817790321u);
        g_alloc = reinterpret_cast<Alloc_t>(alloc);
        g_handle = reinterpret_cast<Handle_t>(handle);
        g_descriptor = desc;
        const bool hooked = make && aSdk->hooking->Attach(aHandle, reinterpret_cast<void*>(make), reinterpret_cast<void*>(&DetourMake), reinterpret_cast<void**>(&g_origMake));
        g_ready = hooked && alloc && handle && desc;
        g_fix = wantFix && g_ready.load();
        if (FILE* log = _wfopen((g_dir / "loadfix-hooks.txt").c_str(), L"w"))
        {
            const uintptr_t base = reinterpret_cast<uintptr_t>(GetModuleHandleW(nullptr));
            std::fprintf(log, "make 0x%llx alloc 0x%llx handle 0x%llx descriptor 0x%llx (rva); hook %s; ready %d; fix at start %d\n",
                         static_cast<unsigned long long>(make ? make - base : 0), static_cast<unsigned long long>(alloc ? alloc - base : 0),
                         static_cast<unsigned long long>(handle ? handle - base : 0), static_cast<unsigned long long>(desc ? desc - base : 0),
                         hooked ? "attached" : "FAILED", g_ready.load() ? 1 : 0, g_fix.load() ? 1 : 0);
            std::fclose(log);
        }
        auto rtti = RED4ext::CRTTISystem::Get();
        rtti->AddRegisterCallback(RegisterTypes);
        rtti->AddPostRegisterCallback(PostRegisterTypes);
        g_stop = false;
        g_logThread = std::thread(LogLoop);
        break;
    }
    case RED4ext::v1::EMainReason::Unload:
    {
        g_fix = false;
        g_stop = true;
        if (g_logThread.joinable())
            g_logThread.join();
        break;
    }
    }
    return true;
}

RED4EXT_C_EXPORT void RED4EXT_CALL Query(RED4ext::v1::PluginInfo* aInfo)
{
    aInfo->name = L"sdv_loadfix";
    aInfo->author = L"sandevistan";
    aInfo->version = RED4EXT_V1_SEMVER(0, 1, 0);
    aInfo->runtime = RED4EXT_V1_RUNTIME_VERSION_LATEST;
    aInfo->sdk = RED4EXT_V1_SDK_VERSION_CURRENT;
}

RED4EXT_C_EXPORT uint32_t RED4EXT_CALL Supports()
{
    return RED4EXT_API_VERSION_1;
}
