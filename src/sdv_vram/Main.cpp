// sdv_vram: read-only VRAM telemetry for Cyberpunk 2077 (RED4ext plugin, sandevistan repo)
//
// What it does
//   - A background thread samples DXGI IDXGIAdapter3::QueryVideoMemoryInfo every 50 ms. DXGI reports the budget and
//     usage of the CALLING PROCESS, and this plugin lives inside the game process, so these are the game's own numbers
//     (LOCAL = dedicated VRAM, NON_LOCAL = shared system memory the driver spilled to). No engine offsets, no hooks.
//   - Registers one native global script function, SdvVram() -> String
//       "<sampleUnixMs>|<localUsageMB>|<localBudgetMB>|<nonLocalUsageMB>|<nonLocalBudgetMB>|<maxLocalUsageMB>|<samples>"
//     so CET (autobench sweep) can log the VRAM state next to every frame time, with no clock syncing.
//   - Optional CSV at 10 Hz: only while the file "<plugin dir>\log.enable" exists (inert by default).
//
// Adapter choice: the adapter with the most dedicated video memory (the dGPU on this laptop).
// Built with RED4ext.SDK a34f0ad (MIT), MSVC 14.44.

#include <RED4ext/RED4ext.hpp>

#include <dxgi1_4.h>
#include <wrl/client.h>
#include <windows.h>

#include <atomic>
#include <cstdio>
#include <filesystem>
#include <mutex>
#include <string>
#include <thread>

#pragma comment(lib, "dxgi.lib")

namespace
{
struct Sample
{
    int64_t unixMs = 0;
    uint64_t localUsage = 0, localBudget = 0, nonLocalUsage = 0, nonLocalBudget = 0;
};

std::mutex g_lock;
Sample g_last;
uint64_t g_maxLocal = 0;
uint64_t g_samples = 0;
std::atomic<bool> g_stop{false};
std::thread g_thread;
std::filesystem::path g_dir;

int64_t UnixMs()
{
    FILETIME ft;
    GetSystemTimePreciseAsFileTime(&ft);
    ULARGE_INTEGER t;
    t.LowPart = ft.dwLowDateTime;
    t.HighPart = ft.dwHighDateTime;
    return static_cast<int64_t>((t.QuadPart - 116444736000000000ULL) / 10000ULL);
}

Microsoft::WRL::ComPtr<IDXGIAdapter3> PickAdapter()
{
    Microsoft::WRL::ComPtr<IDXGIFactory1> factory;
    if (FAILED(CreateDXGIFactory1(IID_PPV_ARGS(&factory))))
        return nullptr;
    Microsoft::WRL::ComPtr<IDXGIAdapter3> best;
    SIZE_T bestMem = 0;
    Microsoft::WRL::ComPtr<IDXGIAdapter1> a;
    for (UINT i = 0; factory->EnumAdapters1(i, &a) != DXGI_ERROR_NOT_FOUND; ++i)
    {
        DXGI_ADAPTER_DESC1 d{};
        a->GetDesc1(&d);
        Microsoft::WRL::ComPtr<IDXGIAdapter3> a3;
        if (!(d.Flags & DXGI_ADAPTER_FLAG_SOFTWARE) && SUCCEEDED(a.As(&a3)) && d.DedicatedVideoMemory > bestMem)
        {
            bestMem = d.DedicatedVideoMemory;
            best = a3;
        }
        a.Reset();
    }
    return best;
}

void SamplerThread()
{
    auto adapter = PickAdapter();
    if (!adapter)
        return;
    FILE* csv = nullptr;
    int tick = 0;
    while (!g_stop.load())
    {
        DXGI_QUERY_VIDEO_MEMORY_INFO local{}, nonLocal{};
        if (SUCCEEDED(adapter->QueryVideoMemoryInfo(0, DXGI_MEMORY_SEGMENT_GROUP_LOCAL, &local)) &&
            SUCCEEDED(adapter->QueryVideoMemoryInfo(0, DXGI_MEMORY_SEGMENT_GROUP_NON_LOCAL, &nonLocal)))
        {
            Sample s;
            s.unixMs = UnixMs();
            s.localUsage = local.CurrentUsage;
            s.localBudget = local.Budget;
            s.nonLocalUsage = nonLocal.CurrentUsage;
            s.nonLocalBudget = nonLocal.Budget;
            {
                std::lock_guard<std::mutex> lk(g_lock);
                g_last = s;
                if (s.localUsage > g_maxLocal)
                    g_maxLocal = s.localUsage;
                ++g_samples;
            }
            // optional CSV at 10 Hz while log.enable exists
            if ((tick++ % 2) == 0)
            {
                std::error_code ec;
                const bool want = std::filesystem::exists(g_dir / "log.enable", ec);
                if (want && !csv)
                {
                    const auto name = g_dir / ("vram_" + std::to_string(s.unixMs) + ".csv");
                    csv = _wfopen(name.c_str(), L"w");
                    if (csv)
                        std::fputs("unix_ms,local_usage_mb,local_budget_mb,nonlocal_usage_mb,nonlocal_budget_mb\n", csv);
                }
                else if (!want && csv)
                {
                    std::fclose(csv);
                    csv = nullptr;
                }
                if (csv)
                {
                    std::fprintf(csv, "%lld,%.1f,%.1f,%.1f,%.1f\n", static_cast<long long>(s.unixMs), s.localUsage / 1048576.0,
                                 s.localBudget / 1048576.0, s.nonLocalUsage / 1048576.0, s.nonLocalBudget / 1048576.0);
                    std::fflush(csv);
                }
            }
        }
        Sleep(50);
    }
    if (csv)
        std::fclose(csv);
}

// native global: SdvVram() -> String
void SdvVram(RED4ext::IScriptable* aContext, RED4ext::CStackFrame* aFrame, RED4ext::CString* aOut, int64_t a4)
{
    RED4EXT_UNUSED_PARAMETER(aContext);
    RED4EXT_UNUSED_PARAMETER(a4);
    aFrame->code++; // skip ParamEnd (no parameters)
    if (!aOut)
        return;
    Sample s;
    uint64_t maxLocal, n;
    {
        std::lock_guard<std::mutex> lk(g_lock);
        s = g_last;
        maxLocal = g_maxLocal;
        n = g_samples;
    }
    char buf[192];
    std::snprintf(buf, sizeof(buf), "%lld|%.1f|%.1f|%.1f|%.1f|%.1f|%llu", static_cast<long long>(s.unixMs),
                  s.localUsage / 1048576.0, s.localBudget / 1048576.0, s.nonLocalUsage / 1048576.0,
                  s.nonLocalBudget / 1048576.0, maxLocal / 1048576.0, static_cast<unsigned long long>(n));
    *aOut = RED4ext::CString(buf);
}

void PostRegisterTypes()
{
    auto rtti = RED4ext::CRTTISystem::Get();
    auto func = RED4ext::CGlobalFunction::Create("SdvVram", "SdvVram", &SdvVram);
    func->SetReturnType("String");
    rtti->RegisterFunction(func);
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
                           reinterpret_cast<LPCWSTR>(&SdvVram), &self);
        wchar_t path[MAX_PATH]{};
        GetModuleFileNameW(self, path, MAX_PATH);
        g_dir = std::filesystem::path(path).parent_path();

        auto rtti = RED4ext::CRTTISystem::Get();
        rtti->AddRegisterCallback(RegisterTypes);
        rtti->AddPostRegisterCallback(PostRegisterTypes);
        g_stop = false;
        g_thread = std::thread(SamplerThread);
        break;
    }
    case RED4ext::v1::EMainReason::Unload:
    {
        g_stop = true;
        if (g_thread.joinable())
            g_thread.join();
        break;
    }
    }
    return true;
}

RED4EXT_C_EXPORT void RED4EXT_CALL Query(RED4ext::v1::PluginInfo* aInfo)
{
    aInfo->name = L"sdv_vram";
    aInfo->author = L"sandevistan";
    aInfo->version = RED4EXT_V1_SEMVER(0, 1, 0);
    aInfo->runtime = RED4EXT_V1_RUNTIME_VERSION_LATEST;
    aInfo->sdk = RED4EXT_V1_SDK_VERSION_CURRENT;
}

RED4EXT_C_EXPORT uint32_t RED4EXT_CALL Supports()
{
    return RED4EXT_API_VERSION_1;
}
