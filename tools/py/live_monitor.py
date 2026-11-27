# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Live view of a play session, one line per window, for watching while the owner plays.

    PresentMon ... --output_stdout | uv run tools/py/live_monitor.py --gpu <gpu.csv> --vram-dir <sdv_vram folder> [--window 10]

Reads PresentMon CSV rows from stdin (Cyberpunk2077.exe only) and prints, every --window seconds of frames:
    frames shown per s, typical (p50) and worst (p99) shown-frame interval, gaps over 50 ms,
    GPU busy share of the frame time (low = the GPU waits on the game: a CPU or streaming stall),
    GPU power and temperature (last line of the GPU log), VRAM usage against budget (last line of the in-game log).
Lines are flagged: STUTTER (any gap over 50 ms), CPU-BOUND (GPU busy under 80 % of the frame time), VRAM-OVER (usage > budget).
Menus (over 150 frames shown per s) print as one short line. Exits when stdin ends (PresentMon stops with the game).
"""
from __future__ import annotations

import argparse
import csv
import sys
from pathlib import Path


def last_line(p: Path) -> list[str] | None:
    try:
        with open(p, "rb") as f:
            f.seek(0, 2); size = f.tell(); f.seek(max(0, size - 512))
            lines = f.read().decode("utf-8", "replace").strip().splitlines()
        return [x.strip() for x in lines[-1].split(",")] if lines else None
    except OSError:
        return None


def pct(v: list[float], q: float) -> float:
    s = sorted(v)
    return s[min(len(s) - 1, int(q * (len(s) - 1) + 0.5))] if s else 0.0


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--gpu", type=Path)
    ap.add_argument("--vram-dir", type=Path)
    ap.add_argument("--window", type=float, default=10.0)
    a = ap.parse_args()
    rd = csv.DictReader(sys.stdin)
    t_start = t_win = None
    disp: list[float] = []
    pres: list[float] = []
    gbusy: list[float] = []
    for r in rd:
        if (r.get("Application") or "").lower() != "cyberpunk2077.exe":
            continue
        try:
            t = float(r["CPUStartQPCTimeInMs"]) / 1000.0
        except (TypeError, ValueError, KeyError):
            continue
        if t_start is None:
            t_start = t_win = t
        for key, out in (("MsBetweenDisplayChange", disp), ("MsBetweenPresents", pres), ("MsGPUBusy", gbusy)):
            try:
                v = float(r[key])
                if v > 0 or key == "MsGPUBusy":
                    out.append(v)
            except (TypeError, ValueError, KeyError):
                pass
        if t - t_win < a.window:
            continue
        span = t - t_win
        el = t - t_start
        stamp = f"{int(el // 60)}:{int(el % 60):02d}"
        shown = len(disp) / span
        if shown > 150:
            print(f"{stamp} menu or pause ({shown:.0f} frames/s)", flush=True)
        else:
            busy = (sum(gbusy) / sum(pres) * 100) if pres and sum(pres) > 0 else 0
            over50 = sum(1 for x in disp if x > 50)
            g = last_line(a.gpu) if a.gpu else None
            gtxt = f"GPU {g[4]} W {g[5]} C" if g and len(g) > 5 else "GPU -"
            vtxt, vover = "VRAM -", False
            if a.vram_dir:
                files = sorted(a.vram_dir.glob("vram_*.csv"), key=lambda p: p.stat().st_mtime)
                v = last_line(files[-1]) if files else None
                if v and len(v) > 2:
                    try:
                        use, bud = float(v[1]), float(v[2])
                        vtxt, vover = f"VRAM {use / 1024:.2f}/{bud / 1024:.2f} GB", use > bud
                    except ValueError:
                        pass
            flags = [f for f, on in (("STUTTER", over50 > 0), ("CPU-BOUND", busy < 80), ("VRAM-OVER", vover)) if on]
            print(f"{stamp} {shown:5.1f} fps shown | frame p50 {pct(disp, .5):5.1f} ms p99 {pct(disp, .99):6.1f} ms | "
                  f"gaps>50ms {over50} | GPU busy {busy:3.0f} % | {gtxt} | {vtxt}" + (f"  << {' '.join(flags)}" if flags else ""), flush=True)
        disp.clear(); pres.clear(); gbusy.clear()
        t_win = t
    print("game closed: monitor ended", flush=True)


if __name__ == "__main__":
    main()
