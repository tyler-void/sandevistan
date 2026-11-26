// sdv_stall: in-process stall sampler for Cyberpunk 2077 (RED4ext plugin, sandevistan repo)
//
// Question it answers: when a frame takes > N ms (e.g. the ~180 ms autosave freeze), what is the main thread doing
// and which other threads are busy? Answer by call-stack sampling, attributed offline to engine function names.
//
// How
//   - Frame boundaries: a RED4ext game-state hook on Running (OnUpdate runs once per main-loop tick on the main
//     thread). The main thread id comes from the first OnUpdate call.
//   - Sampler thread (high-resolution waitable timer): suspends the main thread, GetThreadContext, walks the stack
//     with RtlVirtualUnwind over the modules' own .pdata (module table snapshotted outside the suspension, so no
//     loader/heap lock is ever taken while a thread is suspended), resumes. Every 4 ms normally, every 1 ms once the
//     current frame is older than 20 ms. Samples go into a ring buffer.
//   - Other threads: every 10 ms the CPU cycles of every thread are read (QueryThreadCycleTime, no suspension). While
//     the current frame is older than 35 ms, threads that ran since the last round are also stack-sampled.
//   - When OnUpdate sees a frame longer than the threshold (default 50 ms), the sampler thread writes
//     dumps\stall_<unixMs>_<ms>.txt: module list, per-thread CPU ms inside the frame, marks, and every sample in the
//     frame as module-relative addresses. tools\stall-report.ps1 symbolizes them (CDPR address database, the game
//     systems' vtables, DLL exports).
//   - systems.txt: for every game system instance (GameInstance::systemInstances) its class name and vtable slots
//     0x00..0x1A8 (SDK names e.g. 0x138 = IGameSystem::OnGameSave), so samples in those functions get a class name.
//   - Native global SdvStallMark(text: String) -> Bool: CET writes a timestamped mark into the same stream.
//   - Save trace (optional, "savetrace=1" in stall.enable): every distinct function in the game systems' vtable slots
//     0x130/0x138/0x140 (IGameSystem::OnBeforeGameSave/OnGameSave/OnAfterGameSave per SDK) is wrapped by a pointer swap in
//     its vtable (no code patch). Each call is timed (QPC start/end, thread, this) into a ring; savetrace.txt gets
//     one line per call -> a Gantt chart of a save. Restored on unload.
//   - Inert unless "<plugin dir>\stall.enable" exists at game start (no thread, no hook otherwise).
//     The file may contain "threshold_ms=<n>" and "savetrace=1" (one key per line).
// Read-only: no engine code or data is modified. Built with RED4ext.SDK a34f0ad (MIT), MSVC 14.44.

#include <RED4ext/RED4ext.hpp>

#include <windows.h>
#include <psapi.h>
#include <tlhelp32.h>

#include <algorithm>
#include <array>
#include <utility>
#include <atomic>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#pragma comment(lib, "psapi.lib")

namespace
{
constexpr int kDepth = 48;
constexpr int kMaxModules = 512;
constexpr int kMaxThreads = 512;
constexpr size_t kMainRing = 16384;  // >= 16 s at 1 ms
constexpr size_t kOtherRing = 32768;
constexpr size_t kCycleRing = 2048;  // rounds of 10 ms -> 20 s
constexpr int kMaxDumps = 400;

struct Sample
{
    int64_t qpc;
    uint32_t tid;
    uint16_t n;
    uint64_t pc[kDepth];
};

struct Mod
{
    uint64_t base, end;
    const RUNTIME_FUNCTION* pdata;
    uint32_t npdata;
    wchar_t name[64];
};

struct Thr
{
    uint32_t tid;
    HANDLE h;
    uint64_t lastCycles;
    wchar_t name[48];
    bool alive;
};

std::filesystem::path g_dir;
std::atomic<bool> g_stop{false};
std::thread g_thread;
double g_qpcPerMs = 0;
int64_t g_qpc0 = 0, g_unix0 = 0;
double g_thresholdMs = 50;
// worker-thread stacks are sampled while the current frame is older than this ("workers_after_ms=<n>" in stall.enable;
// default 35). Lower it (e.g. 18) to see what the job threads do in mildly slow frames (crowd stutter, 21-30 ms).
double g_otherAfterMs = 35;
int g_otherEveryMs = 5;

std::atomic<uint32_t> g_mainTid{0};
std::atomic<int64_t> g_lastTick{0};

// stall records: produced by OnUpdate (main thread), consumed by the sampler thread
struct Stall
{
    int64_t start, end;
};
std::mutex g_stallLock;
std::vector<Stall> g_stalls;

struct Mark
{
    int64_t qpc;
    char text[120];
};
std::mutex g_markLock;
std::vector<Mark> g_marks;  // drained by the sampler thread

// sampler-thread-only state
Mod g_mods[kMaxModules];
int g_nmods = 0;
Thr g_thr[kMaxThreads];
int g_nthr = 0;
std::vector<Sample> g_mainRing, g_otherRing;
size_t g_mainHead = 0, g_otherHead = 0;  // total written
struct CycleRound
{
    int64_t qpc;
    uint64_t cycles[kMaxThreads];
};
std::vector<CycleRound> g_cycles;
size_t g_cycleHead = 0;
std::vector<Mark> g_markHist;  // last marks, for dumps
int g_dumps = 0;
FILE* g_marksFile = nullptr;

// systems.txt text, built on the main thread, written by the sampler thread
std::mutex g_sysLock;
std::string g_sysText;
bool g_sysDirty = false;
uint32_t g_sysCount = 0;

using NtQIT_t = LONG(NTAPI*)(HANDLE, ULONG, PVOID, ULONG, PULONG);
NtQIT_t g_ntqit = nullptr;

int64_t Qpc()
{
    LARGE_INTEGER t;
    QueryPerformanceCounter(&t);
    return t.QuadPart;
}

int64_t UnixMsNow()
{
    FILETIME ft;
    GetSystemTimePreciseAsFileTime(&ft);
    ULARGE_INTEGER t;
    t.LowPart = ft.dwLowDateTime;
    t.HighPart = ft.dwHighDateTime;
    return static_cast<int64_t>((t.QuadPart - 116444736000000000ULL) / 10000ULL);
}

double QpcToUnix(int64_t q)
{
    return static_cast<double>(g_unix0) + static_cast<double>(q - g_qpc0) / g_qpcPerMs;
}

// ---------- save trace: timed wrappers swapped into game-system vtables ----------
bool g_saveTrace = false;
constexpr int kMaxWrap = 256;
using Fn4 = uint64_t (*)(void*, uint64_t, uint64_t, uint64_t);
Fn4 g_orig[kMaxWrap];
uint16_t g_wrapSlot[kMaxWrap];
int g_nwrap = 0;
struct TraceEv
{
    int64_t t0, t1;
    uint64_t self;
    uint32_t tid;
    uint16_t w;
    std::atomic<uint64_t> done;
};
constexpr size_t kTraceRing = 1 << 16;
TraceEv g_trace[kTraceRing];
std::atomic<uint64_t> g_traceHead{0};
uint64_t g_traceWritten = 0;  // sampler thread only
FILE* g_traceFile = nullptr;
struct Patch
{
    uint64_t* slot;
    uint64_t orig;
};
Patch g_patches[1024];
int g_npatch = 0;
bool g_traceInstalled = false;

int64_t QpcNow()
{
    LARGE_INTEGER t;
    QueryPerformanceCounter(&t);
    return t.QuadPart;
}

template <int N>
uint64_t Wrap(void* self, uint64_t a, uint64_t b, uint64_t c)
{
    const int64_t t0 = QpcNow();
    const uint64_t r = g_orig[N](self, a, b, c);
    const int64_t t1 = QpcNow();
    const uint64_t i = g_traceHead.fetch_add(1);
    TraceEv& e = g_trace[i & (kTraceRing - 1)];
    e.t0 = t0;
    e.t1 = t1;
    e.self = reinterpret_cast<uint64_t>(self);
    e.tid = GetCurrentThreadId();
    e.w = static_cast<uint16_t>(N);
    e.done.store(i + 1, std::memory_order_release);
    return r;
}
template <size_t... I>
constexpr std::array<Fn4, sizeof...(I)> MakeWraps(std::index_sequence<I...>)
{
    return {{&Wrap<static_cast<int>(I)>...}};
}
const std::array<Fn4, kMaxWrap> g_wraps = MakeWraps(std::make_index_sequence<kMaxWrap>{});

bool IsWrapper(uint64_t p)
{
    for (int i = 0; i < kMaxWrap; ++i)
        if (reinterpret_cast<uint64_t>(g_wraps[i]) == p)
            return true;
    return false;
}

bool PatchSlot(uint64_t* slot, uint64_t value)
{
    DWORD old = 0, tmp = 0;
    if (!VirtualProtect(slot, sizeof(uint64_t), PAGE_READWRITE, &old))
        return false;
    *slot = value;
    VirtualProtect(slot, sizeof(uint64_t), old, &tmp);
    FlushInstructionCache(GetCurrentProcess(), slot, sizeof(uint64_t));
    return true;
}

void WriteTrace()
{
    if (!g_saveTrace)
        return;
    const uint64_t head = g_traceHead.load(std::memory_order_acquire);
    if (head == g_traceWritten)
        return;
    if (!g_traceFile)
    {
        g_traceFile = _wfopen((g_dir / "savetrace.txt").c_str(), L"w");
        if (!g_traceFile)
            return;
        std::fputs("start_unix_ms|dur_ms|tid|wrapper|self\n", g_traceFile);
    }
    if (head - g_traceWritten > kTraceRing)
        g_traceWritten = head - kTraceRing;  // overrun: oldest events lost
    while (g_traceWritten < head)
    {
        TraceEv& e = g_trace[g_traceWritten & (kTraceRing - 1)];
        if (e.done.load(std::memory_order_acquire) != g_traceWritten + 1)
            break;  // still being written: next round
        std::fprintf(g_traceFile, "%.3f|%.4f|%u|%u|%llx\n", QpcToUnix(e.t0), (e.t1 - e.t0) / g_qpcPerMs, e.tid, e.w,
                     static_cast<unsigned long long>(e.self));
        ++g_traceWritten;
    }
    std::fflush(g_traceFile);
}

// ---------- modules (snapshot outside any suspension) ----------
void RefreshModules()
{
    HMODULE mods[kMaxModules];
    DWORD need = 0;
    if (!EnumProcessModules(GetCurrentProcess(), mods, sizeof(mods), &need))
        return;
    int n = static_cast<int>(std::min<DWORD>(need / sizeof(HMODULE), kMaxModules));
    Mod tmp[kMaxModules];
    int k = 0;
    for (int i = 0; i < n; ++i)
    {
        MODULEINFO mi{};
        if (!GetModuleInformation(GetCurrentProcess(), mods[i], &mi, sizeof(mi)))
            continue;
        auto base = reinterpret_cast<uint8_t*>(mi.lpBaseOfDll);
        auto dos = reinterpret_cast<IMAGE_DOS_HEADER*>(base);
        if (dos->e_magic != IMAGE_DOS_SIGNATURE)
            continue;
        auto nt = reinterpret_cast<IMAGE_NT_HEADERS64*>(base + dos->e_lfanew);
        if (nt->Signature != IMAGE_NT_SIGNATURE || nt->OptionalHeader.Magic != IMAGE_NT_OPTIONAL_HDR64_MAGIC)
            continue;
        auto& dd = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_EXCEPTION];
        Mod& m = tmp[k];
        m.base = reinterpret_cast<uint64_t>(base);
        m.end = m.base + mi.SizeOfImage;
        m.pdata = dd.Size ? reinterpret_cast<const RUNTIME_FUNCTION*>(base + dd.VirtualAddress) : nullptr;
        m.npdata = dd.Size / sizeof(RUNTIME_FUNCTION);
        wchar_t path[MAX_PATH]{};
        GetModuleFileNameW(mods[i], path, MAX_PATH);
        const wchar_t* leaf = wcsrchr(path, L'\\');
        wcsncpy_s(m.name, leaf ? leaf + 1 : path, _TRUNCATE);
        ++k;
    }
    std::sort(tmp, tmp + k, [](const Mod& a, const Mod& b) { return a.base < b.base; });
    std::memcpy(g_mods, tmp, sizeof(Mod) * k);
    g_nmods = k;
}

const Mod* FindMod(uint64_t pc)
{
    int lo = 0, hi = g_nmods - 1;
    while (lo <= hi)
    {
        int mid = (lo + hi) / 2;
        if (pc < g_mods[mid].base)
            hi = mid - 1;
        else if (pc >= g_mods[mid].end)
            lo = mid + 1;
        else
            return &g_mods[mid];
    }
    return nullptr;
}

const RUNTIME_FUNCTION* FindFunc(const Mod* m, uint64_t pc)
{
    if (!m->pdata)
        return nullptr;
    uint32_t rva = static_cast<uint32_t>(pc - m->base);
    int64_t lo = 0, hi = static_cast<int64_t>(m->npdata) - 1;
    while (lo <= hi)
    {
        int64_t mid = (lo + hi) / 2;
        const auto& f = m->pdata[mid];
        if (rva < f.BeginAddress)
            hi = mid - 1;
        else if (rva >= f.EndAddress)
            lo = mid + 1;
        else
            return &f;
    }
    return nullptr;
}

// ---------- threads (snapshot outside any suspension) ----------
void RefreshThreads()
{
    for (int i = 0; i < g_nthr; ++i)
        g_thr[i].alive = false;
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0);
    if (snap == INVALID_HANDLE_VALUE)
        return;
    THREADENTRY32 te{};
    te.dwSize = sizeof(te);
    const DWORD pid = GetCurrentProcessId(), self = GetCurrentThreadId();
    for (BOOL ok = Thread32First(snap, &te); ok; ok = Thread32Next(snap, &te))
    {
        if (te.th32OwnerProcessID != pid || te.th32ThreadID == self)
            continue;
        int idx = -1;
        for (int i = 0; i < g_nthr; ++i)
            if (g_thr[i].tid == te.th32ThreadID)
            {
                idx = i;
                break;
            }
        if (idx < 0)
        {
            if (g_nthr >= kMaxThreads)
                continue;
            HANDLE h = OpenThread(THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT | THREAD_QUERY_INFORMATION, FALSE,
                                  te.th32ThreadID);
            if (!h)
                continue;
            idx = g_nthr++;
            Thr& t = g_thr[idx];
            t.tid = te.th32ThreadID;
            t.h = h;
            t.lastCycles = 0;
            QueryThreadCycleTime(h, &t.lastCycles);
            t.name[0] = 0;
            PWSTR desc = nullptr;
            if (SUCCEEDED(GetThreadDescription(h, &desc)) && desc)
            {
                wcsncpy_s(t.name, desc, _TRUNCATE);
                LocalFree(desc);
            }
        }
        g_thr[idx].alive = true;
    }
    CloseHandle(snap);
}

bool StackBounds(HANDLE h, uint64_t& lo, uint64_t& hi)
{
    if (!g_ntqit)
        return false;

    struct TBI
    {
        LONG ExitStatus;
        PVOID TebBaseAddress;
        HANDLE UniqueProcess, UniqueThread;
        ULONG_PTR AffinityMask;
        LONG Priority, BasePriority;
    } tbi{};
    if (g_ntqit(h, 0 /*ThreadBasicInformation*/, &tbi, sizeof(tbi), nullptr) != 0 || !tbi.TebBaseAddress)
        return false;
    auto tib = reinterpret_cast<NT_TIB*>(tbi.TebBaseAddress);
    hi = reinterpret_cast<uint64_t>(tib->StackBase);
    lo = reinterpret_cast<uint64_t>(tib->StackLimit);
    return hi > lo;
}

// walk a suspended thread's stack; must not allocate or lock
int Walk(CONTEXT& c, uint64_t* out, uint64_t lo, uint64_t hi)
{
    int n = 0;
    __try
    {
        while (n < kDepth)
        {
            const uint64_t pc = c.Rip;
            if (!pc)
                break;
            out[n++] = pc;
            const Mod* m = FindMod(pc);
            if (!m)
                break;  // code outside any module (JIT, trampolines): stop rather than guess
            const RUNTIME_FUNCTION* f = FindFunc(m, pc);
            if (f)
            {
                PVOID hd = nullptr;
                DWORD64 ef = 0;
                RtlVirtualUnwind(UNW_FLAG_NHANDLER, m->base, pc, const_cast<PRUNTIME_FUNCTION>(f), &c, &hd, &ef, nullptr);
            }
            else
            {
                if (c.Rsp < lo || c.Rsp + 8 > hi)
                    break;
                c.Rip = *reinterpret_cast<uint64_t*>(c.Rsp);  // leaf function: return address on top
                c.Rsp += 8;
            }
            if (c.Rsp < lo || c.Rsp >= hi)
                break;
        }
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
    }
    return n;
}

bool SampleThread(HANDLE h, uint32_t tid, Sample& s)
{
    uint64_t lo = 0, hi = 0;
    if (!StackBounds(h, lo, hi))
        return false;
    if (SuspendThread(h) == static_cast<DWORD>(-1))
        return false;
    CONTEXT c{};
    c.ContextFlags = CONTEXT_CONTROL | CONTEXT_INTEGER;
    bool ok = GetThreadContext(h, &c) != 0;  // waits until the thread is really suspended
    int n = 0;
    if (ok)
    {
        // the stack may have grown since StackBounds: StackLimit only moves down, base is fixed
        uint64_t lo2 = c.Rsp < lo ? (c.Rsp & ~0xFFFull) : lo;
        n = Walk(c, s.pc, lo2, hi);
    }
    ResumeThread(h);
    s.qpc = Qpc();
    s.tid = tid;
    s.n = static_cast<uint16_t>(n);
    return ok && n > 0;
}

// ---------- dumps ----------
void WriteSystems()
{
    std::string text;
    {
        std::lock_guard<std::mutex> lk(g_sysLock);
        if (!g_sysDirty)
            return;
        g_sysDirty = false;
        text = g_sysText;
    }
    FILE* f = _wfopen((g_dir / "systems.txt").c_str(), L"w");
    if (!f)
        return;
    std::fputs(text.c_str(), f);
    std::fclose(f);
}

void WriteSampleLine(FILE* f, const Sample& s, int64_t frameStart)
{
    std::fprintf(f, "S|%.3f|%u|", (s.qpc - frameStart) / g_qpcPerMs, s.tid);
    for (int i = 0; i < s.n; ++i)
    {
        const Mod* m = FindMod(s.pc[i]);
        if (m)
            std::fprintf(f, "%s%d:%llx", i ? ";" : "", static_cast<int>(m - g_mods),
                         static_cast<unsigned long long>(s.pc[i] - m->base));
        else
            std::fprintf(f, "%s?:%llx", i ? ";" : "", static_cast<unsigned long long>(s.pc[i]));
    }
    std::fputc('\n', f);
}

void Dump(const Stall& st)
{
    if (g_dumps >= kMaxDumps)
        return;
    ++g_dumps;
    const double ms = (st.end - st.start) / g_qpcPerMs;
    const int64_t unixStart = static_cast<int64_t>(QpcToUnix(st.start));
    char name[96];
    std::snprintf(name, sizeof(name), "stall_%lld_%.0f.txt", static_cast<long long>(unixStart), ms);
    std::error_code ec;
    std::filesystem::create_directories(g_dir / "dumps", ec);
    FILE* f = _wfopen((g_dir / "dumps" / name).c_str(), L"w");
    if (!f)
        return;
    std::fprintf(f, "# sdv_stall dump v1\nframe_ms=%.3f\nstart_unix_ms=%.1f\nend_unix_ms=%.1f\nmain_tid=%u\n", ms,
                 QpcToUnix(st.start), QpcToUnix(st.end), g_mainTid.load());
    for (int i = 0; i < g_nmods; ++i)
        std::fprintf(f, "M|%d|%llx|%llx|%ls\n", i, static_cast<unsigned long long>(g_mods[i].base),
                     static_cast<unsigned long long>(g_mods[i].end - g_mods[i].base), g_mods[i].name);
    // per-thread CPU inside the frame from the cycle rounds bracketing it (cycles -> ms via the TSC rate is not
    // known exactly; report cycles and the share of the busiest thread instead)
    const size_t nc = std::min(g_cycleHead, kCycleRing);
    const CycleRound* a = nullptr;
    const CycleRound* b = nullptr;
    for (size_t i = 0; i < nc; ++i)
    {
        const CycleRound& r = g_cycles[(g_cycleHead - 1 - i) % kCycleRing];
        if (r.qpc >= st.end)
            b = &r;  // earliest round at/after the end
        if (r.qpc <= st.start)
        {
            a = &r;  // latest round at/before the start
            break;
        }
    }
    if (a && b)
    {
        std::fprintf(f, "cycle_window_ms=%.3f\n", (b->qpc - a->qpc) / g_qpcPerMs);
        for (int i = 0; i < g_nthr; ++i)
        {
            const uint64_t d = b->cycles[i] >= a->cycles[i] ? b->cycles[i] - a->cycles[i] : 0;
            if (d > 0)
                std::fprintf(f, "T|%u|%llu|%ls\n", g_thr[i].tid, static_cast<unsigned long long>(d), g_thr[i].name);
        }
    }
    for (const Mark& mk : g_markHist)
        if (mk.qpc >= st.start - static_cast<int64_t>(5000 * g_qpcPerMs) && mk.qpc <= st.end)
            std::fprintf(f, "K|%.3f|%s\n", (mk.qpc - st.start) / g_qpcPerMs, mk.text);
    const size_t nm = std::min(g_mainHead, kMainRing);
    for (size_t i = nm; i > 0; --i)
    {
        const Sample& s = g_mainRing[(g_mainHead - i) % kMainRing];
        if (s.qpc >= st.start && s.qpc <= st.end)
            WriteSampleLine(f, s, st.start);
    }
    const size_t no = std::min(g_otherHead, kOtherRing);
    for (size_t i = no; i > 0; --i)
    {
        const Sample& s = g_otherRing[(g_otherHead - i) % kOtherRing];
        if (s.qpc >= st.start && s.qpc <= st.end)
            WriteSampleLine(f, s, st.start);
    }
    std::fclose(f);
}

void SamplerThread()
{
    SetThreadDescription(GetCurrentThread(), L"sdv_stall sampler");
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_TIME_CRITICAL);
    HANDLE timer = CreateWaitableTimerExW(nullptr, nullptr, CREATE_WAITABLE_TIMER_HIGH_RESOLUTION, TIMER_ALL_ACCESS);
    g_mainRing.resize(kMainRing);
    g_otherRing.resize(kOtherRing);
    g_cycles.resize(kCycleRing);
    g_marksFile = _wfopen((g_dir / "marks.txt").c_str(), L"a");
    RefreshModules();
    RefreshThreads();
    HANDLE mainH = nullptr;
    int64_t lastMain = 0, lastCycle = 0, lastRefresh = Qpc(), lastOther = 0;
    const int64_t ms1 = static_cast<int64_t>(g_qpcPerMs);
    while (!g_stop.load())
    {
        if (timer)
        {
            LARGE_INTEGER due;
            due.QuadPart = -5000;  // 0.5 ms
            SetWaitableTimer(timer, &due, 0, nullptr, nullptr, FALSE);
            WaitForSingleObject(timer, 10);
        }
        else
            Sleep(1);
        const int64_t now = Qpc();
        const uint32_t mt = g_mainTid.load();
        if (!mainH && mt)
            mainH = OpenThread(THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT | THREAD_QUERY_INFORMATION, FALSE, mt);
        const int64_t tick = g_lastTick.load();
        const double age = tick ? (now - tick) / g_qpcPerMs : 0;

        // main thread: every 4 ms, every 1 ms once the frame is older than 20 ms
        const int64_t period = age > 20 ? ms1 : 4 * ms1;
        if (mainH && now - lastMain >= period)
        {
            lastMain = now;
            Sample& s = g_mainRing[g_mainHead % kMainRing];
            if (SampleThread(mainH, mt, s))
                ++g_mainHead;
        }
        // all threads: cycle round every 10 ms; stacks of running threads every 5 ms while the frame is > 35 ms old
        if (now - lastCycle >= 10 * ms1)
        {
            lastCycle = now;
            CycleRound& r = g_cycles[g_cycleHead % kCycleRing];
            r.qpc = now;
            for (int i = 0; i < g_nthr; ++i)
            {
                ULONG64 cy = 0;
                if (g_thr[i].alive && QueryThreadCycleTime(g_thr[i].h, &cy))
                    r.cycles[i] = cy;
                else
                    r.cycles[i] = 0;
            }
            ++g_cycleHead;
        }
        if (age > g_otherAfterMs && now - lastOther >= g_otherEveryMs * ms1)
        {
            lastOther = now;
            for (int i = 0; i < g_nthr; ++i)
            {
                Thr& t = g_thr[i];
                if (!t.alive || t.tid == mt)
                    continue;
                ULONG64 cy = 0;
                if (!QueryThreadCycleTime(t.h, &cy))
                    continue;
                const bool ran = cy != t.lastCycles;
                t.lastCycles = cy;
                if (!ran)
                    continue;
                Sample& s = g_otherRing[g_otherHead % kOtherRing];
                if (SampleThread(t.h, t.tid, s))
                    ++g_otherHead;
            }
        }
        else if (age <= g_otherAfterMs)
        {
            // keep lastCycles fresh so the first hitch round only samples threads that ran during the hitch
            if (now - lastOther >= 20 * ms1)
            {
                lastOther = now;
                for (int i = 0; i < g_nthr; ++i)
                    if (g_thr[i].alive)
                        QueryThreadCycleTime(g_thr[i].h, &g_thr[i].lastCycles);
            }
        }

        // housekeeping only between frames' long phases: never while a frame is stalling
        if (age < 20)
        {
            static std::vector<Stall> pending;
            {
                std::lock_guard<std::mutex> lk(g_stallLock);
                pending.insert(pending.end(), g_stalls.begin(), g_stalls.end());
                g_stalls.clear();
            }
            std::vector<Stall> todo;
            for (size_t i = 0; i < pending.size();)
            {
                if ((now - pending[i].end) / g_qpcPerMs >= 15)
                {
                    todo.push_back(pending[i]);
                    pending.erase(pending.begin() + i);
                }
                else
                    ++i;
            }
            std::vector<Mark> marks;
            {
                std::lock_guard<std::mutex> lk(g_markLock);
                marks.swap(g_marks);
            }
            for (const Mark& mk : marks)
            {
                g_markHist.push_back(mk);
                if (g_marksFile)
                {
                    std::fprintf(g_marksFile, "%.1f|%s\n", QpcToUnix(mk.qpc), mk.text);
                    std::fflush(g_marksFile);
                }
            }
            if (g_markHist.size() > 256)
                g_markHist.erase(g_markHist.begin(), g_markHist.begin() + (g_markHist.size() - 256));
            for (const Stall& st : todo)
                Dump(st);
            WriteSystems();
            WriteTrace();
            if (now - lastRefresh >= 2000 * ms1)
            {
                lastRefresh = now;
                RefreshThreads();
                RefreshModules();
            }
        }
    }
    WriteTrace();
    if (g_traceFile)
        std::fclose(g_traceFile);
    if (g_marksFile)
        std::fclose(g_marksFile);
    if (mainH)
        CloseHandle(mainH);
    if (timer)
        CloseHandle(timer);
}

// ---------- main thread: frame ticks and the game-system vtable map ----------
// SEH-guarded raw reads of GameInstance::systemInstances (SDK offset 0x38) and each instance's vtable
bool ReadSystems(char* buf, size_t cap, uint32_t* count)
{
    size_t len = 0;
    *count = 0;
    __try
    {
        auto engine = RED4ext::CGameEngine::Get();
        if (!engine || !engine->framework || !engine->framework->gameInstance)
            return false;
        auto gi = engine->framework->gameInstance;
        auto& arr = gi->systemInstances;
        const uint32_t cnt = arr.Size();
        if (cnt == 0 || cnt > 4000 || !arr.Data())
            return false;
        auto exe = reinterpret_cast<uint64_t>(GetModuleHandleW(nullptr));
        len += std::snprintf(buf + len, cap - len, "# exe_base=%llx systems=%u (slots: 0x130 OnBeforeGameSave, 0x138 OnGameSave, 0x140 OnAfterGameSave per SDK a34f0ad)\n",
                             static_cast<unsigned long long>(exe), cnt);
        for (uint32_t i = 0; i < cnt && len + 2048 < cap; ++i)
        {
            RED4ext::IScriptable* inst = arr.Data()[i].instance;
            if (!inst)
                continue;
            auto cls = inst->GetType();
            const char* cname = cls ? cls->GetName().ToString() : "?";
            auto vt = *reinterpret_cast<uint64_t**>(inst);
            len += std::snprintf(buf + len, cap - len, "Y|%s|%llx", cname ? cname : "?", static_cast<unsigned long long>(reinterpret_cast<uint64_t>(vt) - exe));
            for (int s = 0; s <= 0x1A8 / 8; ++s)
                len += std::snprintf(buf + len, cap - len, "|%llx", static_cast<unsigned long long>(vt[s] - exe));
            len += std::snprintf(buf + len, cap - len, "\nI|%llx|%s\n", static_cast<unsigned long long>(reinterpret_cast<uint64_t>(inst)), cname ? cname : "?");
            ++*count;
        }
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        return false;
    }
    return true;
}

// wraps every distinct function in slots 0x130/0x138/0x140 of every game system; appends W lines (wrapper -> slot, rva)
bool InstallSaveTrace(char* out, size_t cap)
{
    size_t len = 0;
    const int slots[3] = {0x130, 0x138, 0x140};
    __try
    {
        auto engine = RED4ext::CGameEngine::Get();
        if (!engine || !engine->framework || !engine->framework->gameInstance)
            return false;
        auto& arr = engine->framework->gameInstance->systemInstances;
        const uint32_t cnt = arr.Size();
        if (cnt == 0 || cnt > 4000 || !arr.Data())
            return false;
        const auto exe = reinterpret_cast<uint64_t>(GetModuleHandleW(nullptr));
        for (uint32_t i = 0; i < cnt; ++i)
        {
            RED4ext::IScriptable* inst = arr.Data()[i].instance;
            if (!inst)
                continue;
            auto vt = *reinterpret_cast<uint64_t**>(inst);
            for (int k = 0; k < 3; ++k)
            {
                uint64_t* slot = &vt[slots[k] / 8];
                const uint64_t fn = *slot;
                if (IsWrapper(fn) || fn < exe || fn - exe > 0x10000000)
                    continue;  // already wrapped (shared vtable) or not engine code
                int w = -1;
                for (int j = 0; j < g_nwrap; ++j)
                    if (reinterpret_cast<uint64_t>(g_orig[j]) == fn && g_wrapSlot[j] == slots[k])
                        w = j;
                if (w < 0)
                {
                    if (g_nwrap >= kMaxWrap)
                        continue;
                    w = g_nwrap++;
                    g_orig[w] = reinterpret_cast<Fn4>(fn);
                    g_wrapSlot[w] = static_cast<uint16_t>(slots[k]);
                    len += std::snprintf(out + len, cap - len, "W|%d|%x|%llx\n", w, slots[k], static_cast<unsigned long long>(fn - exe));
                }
                if (g_npatch < 1024 && PatchSlot(slot, reinterpret_cast<uint64_t>(g_wraps[w])))
                    g_patches[g_npatch++] = {slot, fn};
            }
        }
    }
    __except (EXCEPTION_EXECUTE_HANDLER)
    {
        return false;
    }
    out[len] = 0;
    return true;
}

void RemoveSaveTrace()
{
    for (int i = g_npatch - 1; i >= 0; --i)
        PatchSlot(g_patches[i].slot, g_patches[i].orig);
    g_npatch = 0;
}

int g_frameNo = 0;
bool OnRunningUpdate(RED4ext::CGameApplication*)
{
    const int64_t now = Qpc();
    if (!g_mainTid.load())
        g_mainTid = GetCurrentThreadId();
    const int64_t prev = g_lastTick.exchange(now);
    if (prev && (now - prev) / g_qpcPerMs > g_thresholdMs)
    {
        std::lock_guard<std::mutex> lk(g_stallLock);
        if (g_stalls.size() < 64)
            g_stalls.push_back({prev, now});
    }
    // vtable map: every ~600 frames, rebuilt when the number of systems changes
    if ((++g_frameNo % 600) == 0)
    {
        static std::vector<char> buf(1 << 20);
        uint32_t n = 0;
        if (ReadSystems(buf.data(), buf.size(), &n) && n != g_sysCount)
        {
            g_sysCount = n;
            std::string text(buf.data());
            // save trace: install once the world's systems exist (>= 100 of them; the main menu has fewer)
            if (g_saveTrace && !g_traceInstalled && n >= 100)
            {
                static std::vector<char> wbuf(1 << 16);
                if (InstallSaveTrace(wbuf.data(), wbuf.size()))
                {
                    g_traceInstalled = true;
                    text += "# savetrace wrappers: W|wrapper|slot|fn_rva\n";
                    text += wbuf.data();
                }
            }
            std::lock_guard<std::mutex> lk(g_sysLock);
            g_sysText.assign(text);
            g_sysDirty = true;
        }
    }
    return false;
}
bool OnRunningEnter(RED4ext::CGameApplication*)
{
    return true;
}
bool OnRunningExit(RED4ext::CGameApplication*)
{
    return true;
}

// native global: SdvStallMark(text: String) -> Bool
void SdvStallMark(RED4ext::IScriptable* aContext, RED4ext::CStackFrame* aFrame, bool* aOut, int64_t a4)
{
    RED4EXT_UNUSED_PARAMETER(aContext);
    RED4EXT_UNUSED_PARAMETER(a4);
    RED4ext::CString text;
    RED4ext::GetParameter(aFrame, &text);
    aFrame->code++;  // ParamEnd
    Mark mk{};
    mk.qpc = Qpc();
    std::snprintf(mk.text, sizeof(mk.text), "%s", text.c_str());
    for (char* p = mk.text; *p; ++p)
        if (*p == '\n' || *p == '\r' || *p == '|')
            *p = ' ';
    bool ok = false;
    if (g_qpcPerMs > 0)
    {
        std::lock_guard<std::mutex> lk(g_markLock);
        if (g_marks.size() < 1024)
        {
            g_marks.push_back(mk);
            ok = true;
        }
    }
    if (aOut)
        *aOut = ok;
}

void PostRegisterTypes()
{
    auto rtti = RED4ext::CRTTISystem::Get();
    auto func = RED4ext::CGlobalFunction::Create("SdvStallMark", "SdvStallMark", &SdvStallMark);
    func->AddParam("String", "text");
    func->SetReturnType("Bool");
    rtti->RegisterFunction(func);
}

void RegisterTypes()
{
}

RED4ext::v1::GameState g_state{&OnRunningEnter, &OnRunningUpdate, &OnRunningExit};
} // namespace

RED4EXT_C_EXPORT bool RED4EXT_CALL Main(RED4ext::v1::PluginHandle aHandle, RED4ext::v1::EMainReason aReason,
                                        const RED4ext::v1::Sdk* aSdk)
{
    switch (aReason)
    {
    case RED4ext::v1::EMainReason::Load:
    {
        HMODULE self = nullptr;
        GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                           reinterpret_cast<LPCWSTR>(&SdvStallMark), &self);
        wchar_t path[MAX_PATH]{};
        GetModuleFileNameW(self, path, MAX_PATH);
        g_dir = std::filesystem::path(path).parent_path();
        std::error_code ec;
        const auto en = g_dir / "stall.enable";
        if (!std::filesystem::exists(en, ec))
            break;  // inert
        if (FILE* f = _wfopen(en.c_str(), L"r"))
        {
            char line[128];
            while (std::fgets(line, sizeof(line), f))
            {
                double t = 0;
                if (std::sscanf(line, "threshold_ms=%lf", &t) == 1 && t >= 10)
                    g_thresholdMs = t;
                double w = 0;
                if (std::sscanf(line, "workers_after_ms=%lf", &w) == 1 && w >= 5)
                {
                    g_otherAfterMs = w;
                    g_otherEveryMs = w < 30 ? 2 : 5;
                }
                if (std::strncmp(line, "savetrace=1", 11) == 0)
                    g_saveTrace = true;
            }
            std::fclose(f);
        }
        LARGE_INTEGER fr;
        QueryPerformanceFrequency(&fr);
        g_qpcPerMs = fr.QuadPart / 1000.0;
        g_qpc0 = Qpc();
        g_unix0 = UnixMsNow();
        g_ntqit = reinterpret_cast<NtQIT_t>(GetProcAddress(GetModuleHandleW(L"ntdll.dll"), "NtQueryInformationThread"));
        auto rtti = RED4ext::CRTTISystem::Get();
        rtti->AddRegisterCallback(RegisterTypes);
        rtti->AddPostRegisterCallback(PostRegisterTypes);
        aSdk->gameStates->Add(aHandle, RED4ext::EGameStateType::Running, &g_state);
        g_stop = false;
        g_thread = std::thread(SamplerThread);
        break;
    }
    case RED4ext::v1::EMainReason::Unload:
    {
        RemoveSaveTrace();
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
    aInfo->name = L"sdv_stall";
    aInfo->author = L"sandevistan";
    aInfo->version = RED4EXT_V1_SEMVER(0, 2, 0);
    aInfo->runtime = RED4EXT_V1_RUNTIME_VERSION_LATEST;
    aInfo->sdk = RED4EXT_V1_SDK_VERSION_CURRENT;
}

RED4EXT_C_EXPORT uint32_t RED4EXT_CALL Supports()
{
    return RED4EXT_API_VERSION_1;
}
