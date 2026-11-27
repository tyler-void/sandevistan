# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Summarise a recorded play session (owner playing, recorders passive): PresentMon + GPU log + in-game VRAM log.

    uv run tools/py/play_session.py data/play/<session>

Writes <session>/summary.md and <session>/timeline.csv (one row per 10 s window). What it reports:
- what reached the screen: displayed-frame interval (MsBetweenDisplayChange) per window, p50 / p99 / max, and the count
  of displayed gaps over 33.3 ms and 50 ms (what a player feels as a stutter);
- what the game produced: present interval and GPU busy per present;
- menu / pause windows (median present interval under 6 ms) are flagged and left out of the totals;
- every displayed gap over 50 ms with its time in the session, GPU state and VRAM against the budget at that second.
"""
from __future__ import annotations

import csv
import statistics
import sys
from datetime import datetime
from pathlib import Path


def pct(v: list[float], q: float) -> float:
    if not v:
        return float("nan")
    s = sorted(v)
    return s[min(len(s) - 1, int(q * (len(s) - 1) + 0.5))]


def fnum(x: str | None) -> float | None:
    try:
        return float(x)
    except (TypeError, ValueError):   # NA cells, and a last row cut short when PresentMon stops
        return None


def main() -> None:
    d = Path(sys.argv[1])
    rows = []
    with open(d / "presentmon.csv", newline="", encoding="utf-8-sig", errors="replace") as f:
        for r in csv.DictReader(f):
            if r.get("Application", "").lower() != "cyberpunk2077.exe":
                continue
            t = fnum(r["CPUStartQPCTimeInMs"])   # with --qpc_time_ms, TimeInSeconds is in ms too; use the QPC start in s
            t = t / 1000.0 if t is not None else None
            if t is None:
                continue
            rows.append({"t": t, "present": fnum(r["MsBetweenPresents"]), "disp": fnum(r["MsBetweenDisplayChange"]),
                         "gpu": fnum(r["MsGPUBusy"]), "cpu": fnum(r["MsCPUBusy"]), "mode": r["PresentMode"],
                         "tear": r["AllowsTearing"], "sync": r["SyncInterval"]})
    if not rows:
        sys.exit("no Cyberpunk2077.exe presents in presentmon.csv")
    start_wall = datetime.fromtimestamp((d / "recorder-pids.txt").stat().st_mtime)   # recorders started together
    # GPU log: wall clock -> (util, core MHz, power W, temp C)
    gpu = []
    if (d / "gpu.csv").exists():
        with open(d / "gpu.csv", encoding="utf-8-sig") as f:
            next(f)
            for line in f:
                c = [x.strip() for x in line.split(",")]
                try:
                    gpu.append((datetime.strptime(c[0], "%Y/%m/%d %H:%M:%S.%f"), int(c[1]), int(c[2]), float(c[4]), int(c[5]), c[7]))
                except (ValueError, IndexError):
                    pass
    vram = []
    if (d / "vram.csv").exists():
        with open(d / "vram.csv", encoding="utf-8") as f:
            next(f)
            for line in f:
                c = line.strip().split(",")
                if len(c) >= 3 and fnum(c[1]) and float(c[1]) > 0:
                    vram.append((datetime.fromtimestamp(int(c[0]) / 1000), float(c[1]), float(c[2])))

    def near(seq, when):
        best = None
        for item in seq:
            if best is None or abs((item[0] - when).total_seconds()) < abs((best[0] - when).total_seconds()):
                best = item
        return best

    W = 10.0
    t0 = rows[0]["t"]
    windows: dict[int, list] = {}
    for r in rows:
        windows.setdefault(int((r["t"] - t0) // W), []).append(r)
    tl = []
    for k in sorted(windows):
        w = windows[k]
        pres = [r["present"] for r in w if r["present"]]
        disp = [r["disp"] for r in w if r["disp"] and r["disp"] > 0]
        gpub = [r["gpu"] for r in w if r["gpu"] is not None]
        med_present = statistics.median(pres) if pres else 0
        menu = med_present < 6.0      # >165 presents/s with frame generation off or on: a menu or the pause screen
        tl.append({"window_s": int(k * W), "presents_per_s": round(len(w) / W, 1), "displayed_per_s": round(len(disp) / W, 1),
                   "present_p50_ms": round(med_present, 2), "disp_p50_ms": round(pct(disp, .5), 2), "disp_p99_ms": round(pct(disp, .99), 2),
                   "disp_max_ms": round(max(disp), 1) if disp else 0, "disp_over33": sum(1 for x in disp if x > 33.3),
                   "disp_over50": sum(1 for x in disp if x > 50), "disp_stdev_ms": round(statistics.pstdev(disp), 2) if len(disp) > 1 else 0,
                   "gpu_busy_p50_ms": round(pct(gpub, .5), 2), "menu": menu})
    with open(d / "timeline.csv", "w", newline="", encoding="utf-8") as f:
        wr = csv.DictWriter(f, fieldnames=list(tl[0].keys()))
        wr.writeheader(); wr.writerows(tl)

    menu_of = {int(w["window_s"] // W): w["menu"] for w in tl}
    play = [r for r in rows if not menu_of[int((r["t"] - t0) // W)]]
    if not play:   # the whole session was menus or the pause screen (e.g. a settings change and quit)
        msg = (f"# Play session {d.name}\n\n- Recorded {(rows[-1]['t'] - t0) / 60:.1f} min from {start_wall:%H:%M:%S}: "
               "menus or pause only, no gameplay to analyse.\n")
        (d / "summary.md").write_text(msg, encoding="utf-8"); print(msg); return
    disp = [r["disp"] for r in play if r["disp"] and r["disp"] > 0]
    pres = [r["present"] for r in play if r["present"]]
    gpub = [r["gpu"] for r in play if r["gpu"] is not None]
    dur = rows[-1]["t"] - t0
    play_s = sum(W for w in tl if not w["menu"])
    modes = {}
    for r in rows:
        modes[r["mode"]] = modes.get(r["mode"], 0) + 1
    gaps = [r for r in play if r["disp"] and r["disp"] > 50]
    out = [f"# Play session {d.name}", "",
           f"- Recorded {dur / 60:.1f} min from {start_wall:%H:%M:%S}; {play_s / 60:.1f} min of play, the rest menu or pause (left out below).",
           f"- Present mode: " + ", ".join(f"{m} {n / len(rows) * 100:.0f} %" for m, n in sorted(modes.items(), key=lambda x: -x[1])),
           f"- Tearing allowed: {rows[len(rows) // 2]['tear']}, sync interval {rows[len(rows) // 2]['sync']}.", "",
           "## What reached the screen (displayed-frame interval)", "",
           f"| frames shown per s | p50 | p95 | p99 | max | gaps > 33.3 ms | gaps > 50 ms | stdev |", "|---|---|---|---|---|---|---|---|",
           f"| {len(disp) / play_s:.1f} | {pct(disp, .5):.2f} ms | {pct(disp, .95):.2f} ms | {pct(disp, .99):.2f} ms | {max(disp):.1f} ms | "
           f"{sum(1 for x in disp if x > 33.3)} | {len(gaps)} | {statistics.pstdev(disp):.2f} ms |", "",
           "## What the game produced", "",
           f"- Presents per second: {len(pres) / play_s:.1f}; present interval p50 {pct(pres, .5):.2f} ms, p99 {pct(pres, .99):.2f} ms.",
           f"- GPU busy per present: p50 {pct(gpub, .5):.2f} ms, p99 {pct(gpub, .99):.2f} ms.", ""]
    if gpu:
        cap = sum(1 for g in gpu if g[5] == "Active") / len(gpu) * 100
        out += [f"- GPU log: utilisation p50 {pct([g[1] for g in gpu], .5)} %, core p50 {pct([g[2] for g in gpu], .5)} MHz, "
                f"power p50 {pct([g[3] for g in gpu], .5):.1f} W, temperature max {max(g[4] for g in gpu)} C; power cap active {cap:.0f} % of samples.", ""]
    if vram:
        out += [f"- VRAM (in-game log): usage p50 {pct([v[1] for v in vram], .5):.0f} MB, max {max(v[1] for v in vram):.0f} MB, "
                f"budget {vram[-1][2]:.0f} MB; seconds over budget: {sum(1 for v in vram if v[1] > v[2])} of {len(vram)} samples.", ""]
    out += ["## Every displayed gap over 50 ms", "", "| session time | gap | present interval | GPU busy | GPU util / power | VRAM / budget |", "|---|---|---|---|---|---|"]
    for r in gaps:
        when = start_wall.timestamp() + (r["t"] - t0)
        wdt = datetime.fromtimestamp(when)
        g = near(gpu, wdt) if gpu else None
        v = near(vram, wdt) if vram else None
        out.append(f"| {int((r['t'] - t0) // 60)}:{int((r['t'] - t0) % 60):02d} ({wdt:%H:%M:%S}) | {r['disp']:.1f} ms | {r['present'] or 0:.1f} ms | "
                   f"{r['gpu'] or 0:.1f} ms | {f'{g[1]} % / {g[3]:.0f} W' if g else '-'} | {f'{v[1]:.0f} / {v[2]:.0f} MB' if v else '-'} |")
    (d / "summary.md").write_text("\n".join(out) + "\n", encoding="utf-8")
    print("\n".join(out))


if __name__ == "__main__":
    main()
