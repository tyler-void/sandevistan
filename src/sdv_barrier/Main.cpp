// sdv_barrier: D3D12 barrier coalescing for Cyberpunk 2077 (RED4ext plugin, sandevistan repo).
// Finding: docs/findings.md "Render-flaw hunt 3" (~438 ResourceBarrier calls per frame, ~37 % directly after another).
// The D3D12 part is CmdListHooks.cpp (C interfaces); this file is the RED4ext glue.
//
// Inert unless "<plugin dir>\barrier.enable" exists. Its lines (read at game start):
//   mode=observe | mode=coalesce | mode=off    start mode (default observe)
//   dumpcs=1                                    also dump every compute shader at pipeline creation -> shaders\
//   tally=1                                     also count dispatches per compute pipeline every 5 s -> shaders\tally.txt
//   census=1                                    memory census of resources and heaps every 30 s -> mem-census.txt
// Runtime switch: native SdvBarrier(mode: Int32) -> Bool, read back with SdvBarrierMode() -> Int32 (0 off, 1 observe, 2 coalesce; 2 is refused unless every
// command-list method was hooked). Log: "<plugin dir>\barrier-log.txt", one line of cumulative counters every 5 s.
// Built with RED4ext.SDK a34f0ad (MIT), MSVC 14.44.
#include <RED4ext/RED4ext.hpp>
#include <windows.h>
#include <atomic>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <thread>

extern "C" bool SdvBarrierInstall(bool (*attach)(void* target, void* detour, void** orig), FILE* log);
extern "C" void SdvBarrierSetMode(int mode);
extern "C" int SdvBarrierGetMode();
extern "C" void SdvBarrierStats(unsigned long long out[9]);
extern "C" void SdvBarrierWantPsoDump(const wchar_t* dir);
extern "C" void SdvPsoDumpStats(unsigned out[2]);
extern "C" void SdvTallyEnable(bool on);
extern "C" void SdvTallyDump(FILE* f, unsigned long long unixMs);
extern "C" void SdvSwapSet(bool on);
extern "C" void SdvBarrierWantCensus();
extern "C" void SdvMemCensusDump(FILE* f, unsigned long long unixMs);
extern "C" int SdvSwapCount();

namespace
{
const RED4ext::v1::Sdk* g_sdk = nullptr;
RED4ext::v1::PluginHandle g_handle = nullptr;
std::atomic<bool> g_installed{false}, g_stop{false}, g_tallyOn{false}, g_censusOn{false};
std::thread g_logThread;
std::filesystem::path g_dir;

bool Attach(void* target, void* detour, void** orig)
{
    return target && g_sdk->hooking->Attach(g_handle, target, detour, orig);
}

void SdvBarrier(RED4ext::IScriptable* aContext, RED4ext::CStackFrame* aFrame, bool* aOut, int64_t a4)
{
    RED4EXT_UNUSED_PARAMETER(aContext);
    RED4EXT_UNUSED_PARAMETER(a4);
    int32_t mode = 0;
    RED4ext::GetParameter(aFrame, &mode);
    aFrame->code++;
    bool ok = mode >= 0 && mode <= 2 && (mode != 2 || g_installed.load());
    if (ok)
        SdvBarrierSetMode(mode);
    if (aOut)
        *aOut = ok;
}

void SdvBarrierMode(RED4ext::IScriptable* aContext, RED4ext::CStackFrame* aFrame, int32_t* aOut, int64_t a4)
{
    RED4EXT_UNUSED_PARAMETER(aContext);
    RED4EXT_UNUSED_PARAMETER(a4);
    aFrame->code++;
    if (aOut)
        *aOut = SdvBarrierGetMode();
}

// native SdvShaderSwap(on: Int32) -> Bool: bind the replacement PSOs (shaders\replace\) instead of the originals.
// Refused (false) when no replacement PSO was created. SdvShaderSwapMode() -> Int32: 1 on, 0 off.
std::atomic<int> g_swapMode{0};
void SdvShaderSwap(RED4ext::IScriptable* aContext, RED4ext::CStackFrame* aFrame, bool* aOut, int64_t a4)
{
    RED4EXT_UNUSED_PARAMETER(aContext);
    RED4EXT_UNUSED_PARAMETER(a4);
    int32_t on = 0;
    RED4ext::GetParameter(aFrame, &on);
    aFrame->code++;
    const bool ok = (on == 0) || SdvSwapCount() > 0;
    if (ok)
    {
        SdvSwapSet(on != 0);
        g_swapMode = on != 0 ? 1 : 0;
    }
    if (aOut)
        *aOut = ok;
}
void SdvShaderSwapMode(RED4ext::IScriptable* aContext, RED4ext::CStackFrame* aFrame, int32_t* aOut, int64_t a4)
{
    RED4EXT_UNUSED_PARAMETER(aContext);
    RED4EXT_UNUSED_PARAMETER(a4);
    aFrame->code++;
    if (aOut)
        *aOut = g_swapMode.load();
}

void PostRegisterTypes()
{
    auto rtti = RED4ext::CRTTISystem::Get();
    auto sw = RED4ext::CGlobalFunction::Create("SdvShaderSwap", "SdvShaderSwap", &SdvShaderSwap);
    sw->AddParam("Int32", "on");
    sw->SetReturnType("Bool");
    rtti->RegisterFunction(sw);
    auto swm = RED4ext::CGlobalFunction::Create("SdvShaderSwapMode", "SdvShaderSwapMode", &SdvShaderSwapMode);
    swm->SetReturnType("Int32");
    rtti->RegisterFunction(swm);
    auto g = RED4ext::CGlobalFunction::Create("SdvBarrierMode", "SdvBarrierMode", &SdvBarrierMode);
    g->SetReturnType("Int32");
    rtti->RegisterFunction(g);
    auto f = RED4ext::CGlobalFunction::Create("SdvBarrier", "SdvBarrier", &SdvBarrier);
    f->AddParam("Int32", "mode");
    f->SetReturnType("Bool");
    rtti->RegisterFunction(f);
}
void RegisterTypes()
{
}

void LogLoop()
{
    SetThreadDescription(GetCurrentThread(), L"sdv_barrier log");
    FILE* f = _wfopen((g_dir / "barrier-log.txt").c_str(), L"a");
    if (!f)
        return;
    std::fputs("unix_ms|mode|calls|barriers|mergeable|absorbed|flushes|flushed_barriers|collisions|overflows|other_calls|cs_seen|cs_dumped\n", f);
    std::fflush(f);
    while (!g_stop.load())
    {
        for (int i = 0; i < 50 && !g_stop.load(); ++i)
            Sleep(100);
        unsigned long long s[9];
        SdvBarrierStats(s);
        FILETIME ft;
        GetSystemTimeAsFileTime(&ft);
        const unsigned long long t = ((static_cast<unsigned long long>(ft.dwHighDateTime) << 32) | ft.dwLowDateTime) / 10000ull - 11644473600000ull;
        unsigned d[2];
        SdvPsoDumpStats(d);
        std::fprintf(f, "%llu|%d|%llu|%llu|%llu|%llu|%llu|%llu|%llu|%llu|%llu|%u|%u\n", t, SdvBarrierGetMode(), s[0], s[1], s[2], s[3], s[4],
                     s[5], s[6], s[7], s[8], d[0], d[1]);
        std::fflush(f);
        static int censusTick = 0;
        if (g_censusOn.load() && ++censusTick % 6 == 0)  // every 30 s
            if (FILE* cf = _wfopen((g_dir / "mem-census.txt").c_str(), L"a"))
            {
                SdvMemCensusDump(cf, t);
                std::fclose(cf);
            }
        if (g_tallyOn.load())
            if (FILE* tf = _wfopen((g_dir / "shaders" / "tally.txt").c_str(), L"a"))
            {
                SdvTallyDump(tf, t);
                std::fclose(tf);
            }
    }
    std::fclose(f);
}
} // namespace

RED4EXT_C_EXPORT bool RED4EXT_CALL Main(RED4ext::v1::PluginHandle aHandle, RED4ext::v1::EMainReason aReason,
                                        const RED4ext::v1::Sdk* aSdk)
{
    switch (aReason)
    {
    case RED4ext::v1::EMainReason::Load:
    {
        g_sdk = aSdk;
        g_handle = aHandle;
        HMODULE self = nullptr;
        GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                           reinterpret_cast<LPCWSTR>(&LogLoop), &self);
        wchar_t path[MAX_PATH]{};
        GetModuleFileNameW(self, path, MAX_PATH);
        g_dir = std::filesystem::path(path).parent_path();
        std::error_code ec;
        const auto en = g_dir / "barrier.enable";
        if (!std::filesystem::exists(en, ec))
            break;  // inert
        int startMode = 1;
        bool dumpCs = false, tally = false, census = false;
        if (FILE* f = _wfopen(en.c_str(), L"r"))
        {
            char line[128];
            while (std::fgets(line, sizeof(line), f))
            {
                if (std::strncmp(line, "mode=coalesce", 13) == 0)
                    startMode = 2;
                else if (std::strncmp(line, "mode=observe", 12) == 0)
                    startMode = 1;
                else if (std::strncmp(line, "mode=off", 8) == 0)
                    startMode = 0;
                if (std::strncmp(line, "dumpcs=1", 8) == 0)
                    dumpCs = true;
                if (std::strncmp(line, "census=1", 8) == 0)
                    census = true;
                if (std::strncmp(line, "tally=1", 7) == 0)
                    tally = dumpCs = true;  // the tally names pipelines by the digests the dump records
            }
            std::fclose(f);
        }
        FILE* log = _wfopen((g_dir / "barrier-hooks.txt").c_str(), L"w");
        if (dumpCs)
            SdvBarrierWantPsoDump((g_dir / "shaders").wstring().c_str());
        if (census)
            SdvBarrierWantCensus();
        g_censusOn = census;
        const bool ok = SdvBarrierInstall(&Attach, log);
        g_installed = ok;
        if (!ok && startMode == 2)
            startMode = 1;  // never coalesce with an incomplete hook set
        SdvBarrierSetMode(ok ? startMode : 0);
        if (log)
        {
            std::fprintf(log, "install %s, start mode %d\n", ok ? "complete" : "INCOMPLETE (coalesce refused)", SdvBarrierGetMode());
            std::fclose(log);
        }
        auto rtti = RED4ext::CRTTISystem::Get();
        rtti->AddRegisterCallback(RegisterTypes);
        rtti->AddPostRegisterCallback(PostRegisterTypes);
        SdvTallyEnable(ok && tally);
        g_tallyOn = ok && tally;
        g_stop = false;
        g_logThread = std::thread(LogLoop);
        break;
    }
    case RED4ext::v1::EMainReason::Unload:
    {
        SdvBarrierSetMode(0);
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
    aInfo->name = L"sdv_barrier";
    aInfo->author = L"sandevistan";
    aInfo->version = RED4EXT_V1_SEMVER(0, 1, 0);
    aInfo->runtime = RED4EXT_V1_RUNTIME_VERSION_LATEST;
    aInfo->sdk = RED4EXT_V1_SDK_VERSION_CURRENT;
}

RED4EXT_C_EXPORT uint32_t RED4EXT_CALL Supports()
{
    return RED4EXT_API_VERSION_1;
}
