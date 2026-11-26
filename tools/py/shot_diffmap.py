# /// script
# requires-python = ">=3.12"
# dependencies = ["numpy", "pillow"]
# ///
"""Writes an amplified difference map of a baseline/variant shot pair, side by side with the baseline (both downscaled),
to see WHERE two shots differ: moving NPCs/traffic (noise) or an even change over the fog (a real change).

    uv run tools/py/shot_diffmap.py --base <baseline.png> --var <variant.png> --out <map.png> [--gain 8] [--scale 0.35]
Also prints the mean difference in a grid of 4x3 tiles, so an even change shows up as similar values in every tile.
"""
from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", required=True, type=Path)
    ap.add_argument("--var", required=True, type=Path)
    ap.add_argument("--out", required=True, type=Path)
    ap.add_argument("--gain", type=float, default=8.0)
    ap.add_argument("--scale", type=float, default=0.35)
    a = ap.parse_args()
    b = np.asarray(Image.open(a.base).convert("RGB"), dtype=np.float32)
    v = np.asarray(Image.open(a.var).convert("RGB"), dtype=np.float32)
    d = np.abs(b - v).max(axis=2)
    h, w = d.shape
    print(f"mean |diff| {d.mean():.2f} levels; signed mean (variant - base) per channel: {(v - b).reshape(-1, 3).mean(axis=0).round(2)}")
    rows, cols = 3, 4
    for r in range(rows):
        cells = []
        for c in range(cols):
            t = d[r * h // rows:(r + 1) * h // rows, c * w // cols:(c + 1) * w // cols]
            cells.append(f"{t.mean():6.2f}")
        print("tile mean |diff|: " + " ".join(cells))
    heat = np.clip(d * a.gain, 0, 255).astype(np.uint8)
    sz = (int(w * a.scale), int(h * a.scale))
    left = Image.fromarray(b.astype(np.uint8)).resize(sz)
    right = Image.fromarray(heat).convert("RGB").resize(sz)
    canvas = Image.new("RGB", (sz[0], sz[1] * 2))
    canvas.paste(left, (0, 0))
    canvas.paste(right, (0, sz[1]))
    canvas.save(a.out)
    print(f"written {a.out}")


if __name__ == "__main__":
    main()
