// sdv_savefix: autosave stall fix for Cyberpunk 2077 (RED4ext plugin, sandevistan repo). Design: docs/design-autosave-fix.md
//
// Engine functions are found through the CDPR address DB by hash (RED4ext UniversalRelocBase), never by fixed address.
//   chunk flush       2790265091 (2.5 rva 0x2feeeb4)  void(Stream*)
//   stream finaliser  462622170  (0x2feedf4)          void(Stream*)
//   sorted gap-open   1157577262 (0x2bd3500)          void(DynArray*, u32 index)
//   LZ4 compress core 470287526  (0x2f57eac)          int(src, dst, srcSize)        reentrant: its state is on the stack
//   LZ4 bound         954926750  (0x2f57f20)          int(srcSize)
//   chunk entry push  2154699759 (0x2be2a18)          void(DynArray*, Entry*)       Entry = {u32 pos, u32 comp, u32 raw}
//   array capacity    2841579833 (0x29b410)           u32(newSize)
//   array grow        2189958280 (0xc2d2e4)           void(DynArray*, u32 newCapacity)
//
// Modes (lines in "<plugin dir>\savefix.enable", read at game start; runtime switch: native SdvSaveFix(name, on)):
//   observe=1  time every call of the three detoured functions (always on when the plugin is enabled)
//   shadowB=1  game path unchanged; each flushed chunk is ALSO compressed on a worker and compared with the chunk the
//              game wrote (compressed size from the chunk table entry; our block must decode back to the raw chunk)
//   fixB=1     flush only stashes the raw chunk and starts its compression on a worker; the finaliser waits, then writes
//              all chunks in the original order (position, table entry, bytes) exactly as the game's flush does
//   fixA=1     gap-open relocates the 0x48-byte records with memmove and zeroes the gap (no deep copies); records are
//              four heap containers + plain fields with no self-pointers (decompiled 0x408014 / 0x21d9f90 / 0x31cd2c)
// Stream fields (decompiled flush/finaliser, 2.5): +0x08 flags, +0x20 inner stream (vtbl +0x10 Write, +0x18 Tell),
//   +0x28 chunk buffer, +0x48 write pointer, +0x50 buffer-ready, +0xbc bytes in chunk, +0xc0 raw total,
//   +0xc8 chunk-entry array (+0xd0 capacity, +0xd4 count).
// Log: "<plugin dir>\savefix-log.txt". Inert unless savefix.enable exists. Built with RED4ext.SDK a34f0ad (MIT), MSVC 14.44.

#include <RED4ext/RED4ext.hpp>
#include <RED4ext/Relocation.hpp>

#include <windows.h>

#include <atomic>
#include <condition_variable>
#include <cstdio>
#include <cstring>
#include <deque>
#include <filesystem>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>

namespace
{
std::filesystem::path g_dir;
std::atomic<bool> g_stop{false};
std::thread g_writer;
double g_qpcPerMs = 0;
int64_t g_qpc0 = 0, g_unix0 = 0;
std::atomic<bool> g_fixA{false}, g_fixB{false}, g_shadowB{false};
// 0.3: g_helpersOk = every helper the fixes call resolved at load; the runtime switch refuses to turn a fix on otherwise.
// g_quiet (savefix.enable line "quiet=1", the play configuration): per-chunk / per-insert records are not logged, only
// one finalise + one deferred_write line per save and switches, so the log stays small during normal play.
std::atomic<bool> g_helpersOk{false}, g_quiet{false};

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

// ---------- lock-free event ring ----------
enum Kind : uint8_t { kFlush = 1, kFinalise, kGapOpen, kShadowOk, kShadowBad, kDeferredWrite, kFixAGap, kError };
const char* KindName(uint8_t k)
{
    static const char* n[] = {"?", "flush", "finalise", "gapopen", "shadow_ok", "SHADOW_MISMATCH", "deferred_write", "fixA_gap", "ERROR"};
    return k < 9 ? n[k] : "?";
}
struct Ev
{
    int64_t t0, t1;
    uint64_t obj;
    uint32_t tid, a, b;
    uint8_t kind;
    std::atomic<uint64_t> done;
};
constexpr size_t kRing = 1 << 17;
Ev g_ring[kRing];
std::atomic<uint64_t> g_head{0};
void Record(uint8_t kind, int64_t t0, int64_t t1, const void* obj, uint32_t a, uint32_t b)
{
    if (g_quiet.load(std::memory_order_relaxed) && (kind == kFlush || kind == kGapOpen || kind == kFixAGap || kind == kShadowOk))
        return;
    const uint64_t i = g_head.fetch_add(1);
    Ev& e = g_ring[i & (kRing - 1)];
    e.t0 = t0;
    e.t1 = t1;
    e.obj = reinterpret_cast<uint64_t>(obj);
    e.tid = GetCurrentThreadId();
    e.a = a;
    e.b = b;
    e.kind = kind;
    e.done.store(i + 1, std::memory_order_release);
}

// ---------- engine functions ----------
using Flush_t = void (*)(uint8_t*);
using Finalise_t = void (*)(uint8_t*);
using GapOpen_t = void (*)(uint8_t*, uint32_t);
using Lz4_t = int (*)(const void*, void*, int, int, int);
using Lz4Bound_t = int (*)(int);
using Push_t = void (*)(void*, void*);
using Cap_t = uint32_t (*)(uint32_t);
using Grow_t = void (*)(void*, uint32_t);
using StreamWrite_t = void (*)(void*, const void*, uint64_t);
using StreamTell_t = uint32_t (*)(void*);
Flush_t g_origFlush = nullptr;
Finalise_t g_origFinalise = nullptr;
GapOpen_t g_origGapOpen = nullptr;
Lz4_t g_lz4 = nullptr;
Lz4Bound_t g_lz4Bound = nullptr;
Push_t g_push = nullptr;
Cap_t g_cap = nullptr;
Grow_t g_grow = nullptr;

template <typename T>
T& At(uint8_t* p, size_t off)
{
    return *reinterpret_cast<T*>(p + off);
}

// ---------- LZ4 block decoder (lz4.org block format), for verifying our compressed chunks ----------
bool Lz4Decode(const uint8_t* s, size_t sLen, uint8_t* d, size_t dLen)
{
    const uint8_t* se = s + sLen;
    uint8_t* d0 = d;
    uint8_t* de = d + dLen;
    while (s < se)
    {
        const unsigned token = *s++;
        size_t lit = token >> 4;
        if (lit == 15)
        {
            unsigned b;
            do { if (s >= se) return false; b = *s++; lit += b; } while (b == 255);
        }
        if (static_cast<size_t>(de - d) < lit || static_cast<size_t>(se - s) < lit)
            return false;
        std::memcpy(d, s, lit);
        s += lit;
        d += lit;
        if (s >= se)
            break;
        if (se - s < 2)
            return false;
        const size_t off = s[0] | (s[1] << 8);
        s += 2;
        if (off == 0 || static_cast<size_t>(d - d0) < off)
            return false;
        size_t ml = (token & 15) + 4;
        if ((token & 15) == 15)
        {
            unsigned b;
            do { if (s >= se) return false; b = *s++; ml += b; } while (b == 255);
        }
        if (static_cast<size_t>(de - d) < ml)
            return false;
        const uint8_t* m = d - off;
        for (size_t i = 0; i < ml; ++i)
            *d++ = *m++;
    }
    return static_cast<size_t>(d - d0) == dLen;
}

// ---------- worker pool for chunk compression ----------
struct Job
{
    std::vector<uint8_t> raw;
    std::vector<uint8_t> out;  // "4ZLX" | u32 raw size | LZ4 block
    uint32_t gameComp = 0;     // shadow mode: compressed size the game recorded for this chunk
    bool shadow = false;
    uint8_t* stream = nullptr;
    std::atomic<bool> done{false};
    bool ok = false;
};
std::mutex g_qLock;
std::condition_variable g_qCv;
std::deque<std::shared_ptr<Job>> g_queue;
std::vector<std::thread> g_workers;
std::mutex g_doneLock;
std::condition_variable g_doneCv;

void Compress(Job& j)
{
    const int n = static_cast<int>(j.raw.size());
    j.out.resize(static_cast<size_t>(g_lz4Bound(n)) + 8);
    const int c = g_lz4(j.raw.data(), j.out.data() + 8, n, 0, 0);
    if (c <= 0)
    {
        j.ok = false;
        return;
    }
    j.out.resize(static_cast<size_t>(c) + 8);
    *reinterpret_cast<uint32_t*>(j.out.data()) = 0x584C5A34;  // "4ZLX"
    *reinterpret_cast<uint32_t*>(j.out.data() + 4) = static_cast<uint32_t>(n);
    std::vector<uint8_t> check(j.raw.size());
    j.ok = Lz4Decode(j.out.data() + 8, j.out.size() - 8, check.data(), check.size()) && check == j.raw;
}

void Worker()
{
    SetThreadDescription(GetCurrentThread(), L"sdv_savefix lz4");
    while (true)
    {
        std::shared_ptr<Job> j;
        {
            std::unique_lock<std::mutex> lk(g_qLock);
            g_qCv.wait(lk, [] { return g_stop.load() || !g_queue.empty(); });
            if (g_queue.empty())
                return;
            j = g_queue.front();
            g_queue.pop_front();
        }
        const int64_t t0 = Qpc();
        Compress(*j);
        if (j->shadow)
        {
            const bool same = j->ok && j->out.size() == j->gameComp;
            Record(same ? kShadowOk : kShadowBad, t0, Qpc(), j->stream, j->gameComp, static_cast<uint32_t>(j->out.size()));
        }
        {
            std::lock_guard<std::mutex> lk(g_doneLock);
            j->done = true;
        }
        g_doneCv.notify_all();
    }
}
void Submit(const std::shared_ptr<Job>& j)
{
    {
        std::lock_guard<std::mutex> lk(g_qLock);
        g_queue.push_back(j);
    }
    g_qCv.notify_one();
}

// deferred chunks per stream (fix B); touched only on the save thread that owns the stream
std::mutex g_pendLock;
std::unordered_map<uint8_t*, std::vector<std::shared_ptr<Job>>> g_pending;

// ---------- detours ----------
void FlushDeferred(uint8_t* s)
{
    const uint32_t bytes = At<uint32_t>(s, 0xbc);
    if (bytes == 0 || At<uint64_t>(s, 0x50) == 0)
        return;  // same guard as the game's flush
    size_t pend = 0;
    {
        std::lock_guard<std::mutex> lk(g_pendLock);
        pend = g_pending[s].size();
    }
    if (At<uint32_t>(s, 0xd4) + pend >= At<uint32_t>(s, 0xd0))
    {
        At<uint32_t>(s, 0x08) |= 0x80000;  // the game's "chunk table full" flag
        return;
    }
    auto j = std::make_shared<Job>();
    j->stream = s;
    const uint8_t* buf = At<uint8_t*>(s, 0x28);
    j->raw.assign(buf, buf + bytes);
    {
        std::lock_guard<std::mutex> lk(g_pendLock);
        g_pending[s].push_back(j);
    }
    Submit(j);
    At<uint32_t>(s, 0xc0) += bytes;  // the game's bookkeeping after a flush
    At<uint32_t>(s, 0xbc) = 0;
    At<uint8_t*>(s, 0x48) = At<uint8_t*>(s, 0x28);
}

void DetourFlush(uint8_t* s)
{
    const uint32_t bytes = At<uint32_t>(s, 0xbc);
    const uint32_t chunks = At<uint32_t>(s, 0xd4);
    const int64_t t0 = Qpc();
    if (g_fixB.load())
    {
        FlushDeferred(s);
    }
    else if (g_shadowB.load() && bytes != 0 && At<uint64_t>(s, 0x50) != 0)
    {
        auto j = std::make_shared<Job>();
        j->shadow = true;
        j->stream = s;
        const uint8_t* buf = At<uint8_t*>(s, 0x28);
        j->raw.assign(buf, buf + bytes);
        g_origFlush(s);
        const uint32_t n = At<uint32_t>(s, 0xd4);
        if (n == chunks + 1)
        {
            const uint8_t* e = At<uint8_t*>(s, 0xc8) + static_cast<size_t>(n - 1) * 12;
            j->gameComp = *reinterpret_cast<const uint32_t*>(e + 4);
            Submit(j);
        }
    }
    else
    {
        g_origFlush(s);
    }
    Record(kFlush, t0, Qpc(), s, bytes, chunks);
}

void DetourFinalise(uint8_t* s)
{
    const uint32_t chunks = At<uint32_t>(s, 0xd4);
    const int64_t t0 = Qpc();
    std::vector<std::shared_ptr<Job>> jobs;
    // fix B: the last, partial chunk is stashed like the others, so the original finaliser's own flush then sees 0 bytes
    if (g_fixB.load())
        FlushDeferred(s);
    {
        std::lock_guard<std::mutex> lk(g_pendLock);
        auto it = g_pending.find(s);
        if (it != g_pending.end())
        {
            jobs.swap(it->second);
            g_pending.erase(it);
        }
    }
    if (!jobs.empty())
    {
        const int64_t tw = Qpc();
        {
            std::unique_lock<std::mutex> lk(g_doneLock);
            g_doneCv.wait(lk, [&] {
                for (auto& j : jobs)
                    if (!j->done.load())
                        return false;
                return true;
            });
        }
        void* inner = At<void*>(s, 0x20);
        auto vt = *reinterpret_cast<void***>(inner);
        auto write = reinterpret_cast<StreamWrite_t>(vt[0x10 / 8]);
        auto tell = reinterpret_cast<StreamTell_t>(vt[0x18 / 8]);
        uint32_t bad = 0;
        for (auto& j : jobs)
        {
            if (!j->ok)
            {
                // 0.3.1: never write an unverified chunk silently. Retry on this (the save) thread with the game's own
                // LZ4; if the retry verifies, use it. If not, the bytes still come from the game's compressor (only our
                // decode check disagrees): write them, count them as bad, and log an error line.
                Compress(*j);
                if (!j->ok)
                {
                    ++bad;
                    Record(kError, Qpc(), Qpc(), s, 0xBAD, static_cast<uint32_t>(j->raw.size()));
                }
            }
            uint32_t entry[3] = {tell(inner), static_cast<uint32_t>(j->out.size()), static_cast<uint32_t>(j->raw.size())};
            g_push(s + 0xc8, entry);
            write(inner, j->out.data(), j->out.size());
        }
        Record(kDeferredWrite, tw, Qpc(), s, static_cast<uint32_t>(jobs.size()), bad);
    }
    g_origFinalise(s);
    Record(kFinalise, t0, Qpc(), s, chunks, At<uint32_t>(s, 0xd4));
}

// DynArray: +0x00 entries, +0x08 capacity (u32), +0x0c size (u32); records are 0x48 bytes
void DetourGapOpen(uint8_t* arr, uint32_t idx)
{
    const uint32_t size = At<uint32_t>(arr, 0x0c);
    const int64_t t0 = Qpc();
    if (g_fixA.load() && idx < size)
    {
        const uint32_t n = size + 1;
        if (At<uint32_t>(arr, 0x08) < n)
            g_grow(arr, g_cap(n));  // the game's own growth path (also relocates, once, amortised)
        At<uint32_t>(arr, 0x0c) = n;
        uint8_t* base = At<uint8_t*>(arr, 0x00);
        std::memmove(base + static_cast<size_t>(idx + 1) * 0x48, base + static_cast<size_t>(idx) * 0x48, static_cast<size_t>(size - idx) * 0x48);
        std::memset(base + static_cast<size_t>(idx) * 0x48, 0, 0x48);  // never destroy: the arrays now belong to idx+1
        Record(kFixAGap, t0, Qpc(), arr, size, idx);
        return;
    }
    g_origGapOpen(arr, idx);
    Record(kGapOpen, t0, Qpc(), arr, size, idx);
}

// native global: SdvSaveFix(name: String, on: Bool) -> Bool   (names: A, B, shadowB)
void SdvSaveFix(RED4ext::IScriptable* aContext, RED4ext::CStackFrame* aFrame, bool* aOut, int64_t a4)
{
    RED4EXT_UNUSED_PARAMETER(aContext);
    RED4EXT_UNUSED_PARAMETER(a4);
    RED4ext::CString name;
    bool on = false;
    RED4ext::GetParameter(aFrame, &name);
    RED4ext::GetParameter(aFrame, &on);
    aFrame->code++;
    const std::string n = name.c_str();
    bool ok = true;
    if (on && !g_helpersOk.load())
        ok = false;  // a helper did not resolve at load: never enable a fix that would call a null function
    else if (n == "A")
        g_fixA = on;
    else if (n == "B")
        g_fixB = on;
    else if (n == "shadowB")
        g_shadowB = on;
    else
        ok = false;
    if (ok)
        Record(kError, Qpc(), Qpc(), nullptr, n == "A" ? 'A' : (n == "B" ? 'B' : 'S'), on ? 1 : 0);
    if (aOut)
        *aOut = ok;
}
void PostRegisterTypes()
{
    auto rtti = RED4ext::CRTTISystem::Get();
    auto f = RED4ext::CGlobalFunction::Create("SdvSaveFix", "SdvSaveFix", &SdvSaveFix);
    f->AddParam("String", "name");
    f->AddParam("Bool", "on");
    f->SetReturnType("Bool");
    rtti->RegisterFunction(f);
}
void RegisterTypes()
{
}

void Writer()
{
    SetThreadDescription(GetCurrentThread(), L"sdv_savefix log");
    FILE* f = _wfopen((g_dir / "savefix-log.txt").c_str(), L"w");
    if (!f)
        return;
    std::fputs("unix_ms|dur_us|tid|kind|object|a|b\n"
               "# flush a=raw bytes b=chunks before; finalise a/b=chunks before/after; gapopen/fixA_gap a=array size b=index;\n"
               "# shadow_ok/SHADOW_MISMATCH a=game compressed size b=ours; deferred_write a=chunks b=bad; ERROR(kind 8)=switch log a=name b=on\n", f);
    uint64_t written = 0;
    while (true)
    {
        const bool stopping = g_stop.load();
        const uint64_t head = g_head.load(std::memory_order_acquire);
        if (head - written > kRing)
            written = head - kRing;
        while (written < head)
        {
            Ev& e = g_ring[written & (kRing - 1)];
            if (e.done.load(std::memory_order_acquire) != written + 1)
                break;
            std::fprintf(f, "%.3f|%.1f|%u|%s|%llx|%u|%u\n", static_cast<double>(g_unix0) + (e.t0 - g_qpc0) / g_qpcPerMs,
                         (e.t1 - e.t0) * 1000.0 / g_qpcPerMs, e.tid, e.kind == kError && e.a < 256 ? "switch" : KindName(e.kind),
                         static_cast<unsigned long long>(e.obj), e.a, e.b);
            ++written;
        }
        std::fflush(f);
        if (stopping)
            break;
        Sleep(500);
    }
    std::fclose(f);
}

template <typename T>
bool Bind(uint32_t hash, T& out, const char* name, FILE* log)
{
    const uintptr_t a = RED4ext::UniversalRelocBase::Resolve(hash);
    out = reinterpret_cast<T>(a);
    if (log)
        std::fprintf(log, "bind %-10s hash %u -> %s (rva 0x%llx)\n", name, hash, a ? "ok" : "FAILED",
                     static_cast<unsigned long long>(a ? a - reinterpret_cast<uintptr_t>(GetModuleHandleW(nullptr)) : 0));
    return a != 0;
}
bool AttachHook(const RED4ext::v1::Sdk* sdk, RED4ext::v1::PluginHandle h, uint32_t hash, void* detour, void** orig, const char* name, FILE* log)
{
    const uintptr_t target = RED4ext::UniversalRelocBase::Resolve(hash);
    const bool ok = target && sdk->hooking->Attach(h, reinterpret_cast<void*>(target), detour, orig);
    if (log)
        std::fprintf(log, "hook %-10s hash %u -> %s (rva 0x%llx)\n", name, hash, ok ? "attached" : "FAILED",
                     static_cast<unsigned long long>(target ? target - reinterpret_cast<uintptr_t>(GetModuleHandleW(nullptr)) : 0));
    return ok;
}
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
                           reinterpret_cast<LPCWSTR>(&DetourFlush), &self);
        wchar_t path[MAX_PATH]{};
        GetModuleFileNameW(self, path, MAX_PATH);
        g_dir = std::filesystem::path(path).parent_path();
        std::error_code ec;
        const auto en = g_dir / "savefix.enable";
        if (!std::filesystem::exists(en, ec))
            break;  // inert
        if (FILE* f = _wfopen(en.c_str(), L"r"))
        {
            char line[128];
            while (std::fgets(line, sizeof(line), f))
            {
                if (std::strncmp(line, "fixA=1", 6) == 0)
                    g_fixA = true;
                if (std::strncmp(line, "fixB=1", 6) == 0)
                    g_fixB = true;
                if (std::strncmp(line, "shadowB=1", 9) == 0)
                    g_shadowB = true;
                if (std::strncmp(line, "quiet=1", 7) == 0)
                    g_quiet = true;
            }
            std::fclose(f);
        }
        LARGE_INTEGER fr;
        QueryPerformanceFrequency(&fr);
        g_qpcPerMs = fr.QuadPart / 1000.0;
        g_qpc0 = Qpc();
        g_unix0 = UnixMsNow();
        FILE* log = _wfopen((g_dir / "savefix-hooks.txt").c_str(), L"w");
        bool ok = true;
        ok &= Bind(470287526u, g_lz4, "lz4", log);
        ok &= Bind(954926750u, g_lz4Bound, "lz4bound", log);
        ok &= Bind(2154699759u, g_push, "push", log);
        ok &= Bind(2841579833u, g_cap, "capacity", log);
        ok &= Bind(2189958280u, g_grow, "grow", log);
        g_helpersOk = ok;
        if (!ok)
        {
            g_fixA = g_fixB = g_shadowB = false;  // never run a fix with a missing piece
            if (log)
                std::fputs("a helper did not resolve: fixes disabled, observe only\n", log);
        }
        AttachHook(aSdk, aHandle, 2790265091u, reinterpret_cast<void*>(&DetourFlush), reinterpret_cast<void**>(&g_origFlush), "flush", log);
        AttachHook(aSdk, aHandle, 462622170u, reinterpret_cast<void*>(&DetourFinalise), reinterpret_cast<void**>(&g_origFinalise), "finalise", log);
        AttachHook(aSdk, aHandle, 1157577262u, reinterpret_cast<void*>(&DetourGapOpen), reinterpret_cast<void**>(&g_origGapOpen), "gapopen", log);
        if (log)
        {
            std::fprintf(log, "modes at start: fixA=%d fixB=%d shadowB=%d quiet=%d helpers=%d\n", g_fixA.load(), g_fixB.load(), g_shadowB.load(), g_quiet.load(), g_helpersOk.load());
            std::fclose(log);
        }
        auto rtti = RED4ext::CRTTISystem::Get();
        rtti->AddRegisterCallback(RegisterTypes);
        rtti->AddPostRegisterCallback(PostRegisterTypes);
        g_stop = false;
        g_writer = std::thread(Writer);
        for (int i = 0; i < 6; ++i)
            g_workers.emplace_back(Worker);
        break;
    }
    case RED4ext::v1::EMainReason::Unload:
    {
        g_stop = true;
        g_qCv.notify_all();
        for (auto& w : g_workers)
            if (w.joinable())
                w.join();
        if (g_writer.joinable())
            g_writer.join();
        break;
    }
    }
    return true;
}

RED4EXT_C_EXPORT void RED4EXT_CALL Query(RED4ext::v1::PluginInfo* aInfo)
{
    aInfo->name = L"sdv_savefix";
    aInfo->author = L"sandevistan";
    aInfo->version = RED4EXT_V1_SEMVER(0, 3, 1);
    aInfo->runtime = RED4EXT_V1_RUNTIME_VERSION_LATEST;
    aInfo->sdk = RED4EXT_V1_SDK_VERSION_CURRENT;
}

RED4EXT_C_EXPORT uint32_t RED4EXT_CALL Supports()
{
    return RED4EXT_API_VERSION_1;
}
