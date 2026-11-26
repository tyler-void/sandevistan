# /// script
# requires-python = ">=3.12"
# dependencies = ["pandas"]
# ///
"""Are the slow frames GPU-bound or CPU-bound? From a sweep run's PresentMon capture (presentmon*.csv).

    uv run tools/py/slow_frames.py --run-dir data/sweeps/<run> [--slow-ms 21] [--app Cyberpunk2077.exe]

Per frame PresentMon 2.x gives MsBetweenPresents (frame time), MsGPUBusy (GPU working on this frame), MsCPUBusy
(CPU work before present) and MsCPUWait / MsGPUWait where present. A slow frame with GPU busy ~ frame time is GPU
work; a slow frame where GPU busy stays normal and CPU busy rises is a CPU-side stall.
Frames are compared: normal (below the median + 1 ms) vs slow (>= --slow-ms), excluding loading (> 200 ms).
"""
from __future__ import annotations

import argparse
from pathlib import Path

import pandas as pd


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--run-dir", required=True, type=Path)
    ap.add_argument("--slow-ms", type=float, default=21.0)
    ap.add_argument("--app", default="Cyberpunk2077.exe")
    a = ap.parse_args()
    f = sorted(a.run_dir.glob("presentmon*.csv"))[0]
    df = pd.read_csv(f, low_memory=False)
    df = df[df["Application"] == a.app]
    ft = "MsBetweenPresents" if "MsBetweenPresents" in df.columns else "FrameTime"
    cols = [c for c in ["MsGPUBusy", "MsGPUWait", "MsCPUBusy", "MsCPUWait", "MsUntilDisplayed", "MsInPresentAPI", "MsRenderPresentLatency"] if c in df.columns]
    for c in [ft, *cols]:
        df[c] = pd.to_numeric(df[c], errors="coerce")
    # in-world part only: drop the first 150 s (launch, menu, load, travel) and anything > 200 ms
    t = "TimeInSeconds" if "TimeInSeconds" in df.columns else ("CPUStartTime" if "CPUStartTime" in df.columns else None)
    if t:
        df[t] = pd.to_numeric(df[t], errors="coerce")
        df = df[df[t] > df[t].min() + 150]
    df = df[(df[ft] > 0) & (df[ft] < 200)]
    med = df[ft].median()
    normal = df[df[ft] <= med + 1.0]
    slow = df[df[ft] >= a.slow_ms]
    print(f"{f.name}: frames {len(df)}, median {med:.2f} ms; normal {len(normal)}, slow (>= {a.slow_ms} ms) {len(slow)} = {100 * len(slow) / len(df):.2f} %")
    print(f"{'':<22}{'normal':>10}{'slow':>10}{'diff':>10}")
    for c in [ft, *cols]:
        n, s = normal[c].mean(), slow[c].mean()
        print(f"{c:<22}{n:>10.2f}{s:>10.2f}{s - n:>+10.2f}")
    if "MsGPUBusy" in df.columns:
        gpu_bound = (slow["MsGPUBusy"] >= slow[ft] - 1.5).mean() * 100
        print(f"slow frames whose GPU busy time is within 1.5 ms of the frame time (GPU-bound): {gpu_bound:.0f} %")
        # the frame BEFORE a slow frame: did the GPU run long there (work spilling over)?
        idx = df.index.get_indexer(slow.index)
        prev = df.iloc[[i - 1 for i in idx if i > 0]]
        print(f"frame before a slow frame: frame time {prev[ft].mean():.2f} ms, GPU busy {prev['MsGPUBusy'].mean():.2f} ms")
    for lo, hi in ((a.slow_ms, 30), (30, 50), (50, 200)):
        b = df[(df[ft] >= lo) & (df[ft] < hi)]
        if len(b) and "MsGPUBusy" in df.columns:
            print(f"  {lo:>5.0f}-{hi:<4.0f} ms: {len(b):5d} frames, GPU busy {b['MsGPUBusy'].mean():6.2f}, CPU busy {b['MsCPUBusy'].mean() if 'MsCPUBusy' in b else float('nan'):6.2f}")


if __name__ == "__main__":
    main()
