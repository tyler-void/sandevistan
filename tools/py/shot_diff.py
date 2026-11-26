# /// script
# requires-python = ">=3.12"
# dependencies = ["numpy", "pillow", "flip-evaluator"]
# ///
"""Baseline vs variant screenshot pairs of a sweep run, scored against a noise reference.

    uv run tools/py/shot_diff.py --shots logs/sweeps/<run> [--noise logs/sweeps/<placebo run>]

Pairs: <loc>_p1_001_baseline_<name>.png vs <loc>_p1_001_variant_<name>.png (the sweep's pass-1 shots).
Per pair: NVIDIA FLIP mean (LDR, perceptual; flip-evaluator = NVlabs' official package), mean absolute difference in
8-bit levels, and the share of pixels differing by more than 8 levels.
The noise reference is a run whose variant cannot change the image (e.g. sdv_barrier coalescing): its pairs show the
difference caused only by the scene moving between the two shots (NPCs, traffic, time of day).
"""
from __future__ import annotations

import argparse
import re
from pathlib import Path

import numpy as np
from PIL import Image

PAIR = re.compile(r"^(L\d+)_p1_001_baseline_(.+)\.png$")


def load(p: Path) -> np.ndarray:
    return np.asarray(Image.open(p).convert("RGB"), dtype=np.float32) / 255.0


def flip_mean(a: np.ndarray, b: np.ndarray) -> float | None:
    try:
        import flip_evaluator as flip
    except ImportError:
        return None
    _, mean, _ = flip.evaluate(a, b, "LDR")
    return float(mean)


def score_dir(d: Path) -> list[tuple[str, float | None, float, float]]:
    out = []
    for base in sorted(d.glob("L*_p1_001_baseline_*.png")):
        m = PAIR.match(base.name)
        if not m:
            continue
        var = d / f"{m[1]}_p1_001_variant_{m[2]}.png"
        if not var.exists():
            continue
        a, b = load(base), load(var)
        if a.shape != b.shape:
            out.append((m[1], None, float("nan"), float("nan")))
            continue
        diff = np.abs(a - b) * 255.0
        out.append((m[1], flip_mean(a, b), float(diff.mean()), float((diff.max(axis=2) > 8).mean() * 100)))
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--shots", required=True, type=Path)
    ap.add_argument("--noise", type=Path)
    a = ap.parse_args()
    for label, d in (("variant", a.shots), ("noise reference", a.noise)):
        if d is None:
            continue
        print(f"--- {label}: {d.name}")
        for loc, fl, mad, share in score_dir(d):
            fl_s = f"{fl:.4f}" if fl is not None else "n/a"
            print(f"{loc}: FLIP {fl_s}   mean |diff| {mad:.2f} levels   pixels > 8 levels {share:.2f} %")


if __name__ == "__main__":
    main()
