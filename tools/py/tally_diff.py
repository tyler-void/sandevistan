# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Names the compute pipelines a live toggle turns off (e.g. volumetric fog), from an sdv_barrier tally=1 run.

Run with uv (no global installs):
    uv run tools/py/tally_diff.py --run-dir data/sweeps/<run> --tally <tally.txt> --index data/shaders/cs-index-2.5.txt

Inputs
  timeline.txt  sweep block starts: "2026-11-26T18:41:31.027|148.2 measuring p1_001_variant_VolumetricFog" (local time)
  tally.txt     5 s windows written by sdv_barrier: unix_ms|digest|dispatches|thread_groups (UTC)
  index         digest|bytes|api|...   (one line per dumped compute shader)

Each tally window covers (previous stamp, its stamp]. It is used only if it lies entirely inside one baseline or
variant block; windows that cross a block boundary are dropped. Per pipeline: dispatches/s and thread groups/s in
baseline vs variant. "Gone" = dispatched in baseline, never in variant.
"""
from __future__ import annotations

import argparse
import re
from collections import defaultdict
from datetime import datetime
from pathlib import Path

BLOCK = re.compile(r"^(\S+)\|\S+ (measuring|shot|sweep_done)(?: \S*_(baseline|variant)_)?")


def read_blocks(timeline: Path) -> list[tuple[int, str]]:
    blocks = []
    for line in timeline.read_text(encoding="utf-8", errors="replace").splitlines():
        m = BLOCK.match(line)
        if not m:
            continue
        # naive local timestamp -> epoch ms (astimezone() applies the machine's zone, as the log was written locally)
        t = int(datetime.strptime(m[1], "%Y-%m-%dT%H:%M:%S.%f").astimezone().timestamp() * 1000)
        state = m[3] if m[2] == "measuring" and m[3] else "other"
        blocks.append((t, state))
    return sorted(blocks)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--run-dir", required=True, type=Path)
    ap.add_argument("--tally", required=True, type=Path)
    ap.add_argument("--index", required=True, type=Path)
    ap.add_argument("--top", type=int, default=30)
    a = ap.parse_args()

    blocks = read_blocks(a.run_dir / "timeline.txt")
    size = {}
    for line in a.index.read_text().splitlines():
        c = line.split("|")
        if len(c) >= 2:
            size[c[0]] = int(c[1])

    windows: dict[int, list[tuple[str, int, int]]] = defaultdict(list)
    for line in a.tally.read_text().splitlines():
        c = line.split("|")
        if len(c) == 4 and c[0].isdigit():
            windows[int(c[0])].append((c[1], int(c[2]), int(c[3])))

    acc = {"baseline": defaultdict(lambda: [0, 0]), "variant": defaultdict(lambda: [0, 0])}
    secs = {"baseline": 0.0, "variant": 0.0}
    stamps = sorted(windows)
    for t0, t1 in zip(stamps, stamps[1:]):
        before = [b for b in blocks if b[0] <= t0]
        after = [b for b in blocks if b[0] > t0]
        if not before or before[-1][1] not in acc:
            continue
        if after and after[0][0] < t1:  # crosses a block boundary
            continue
        state = before[-1][1]
        secs[state] += (t1 - t0) / 1000
        for digest, n, g in windows[t1]:
            acc[state][digest][0] += n
            acc[state][digest][1] += g

    print(f"windows used: baseline {secs['baseline']:.0f} s, variant {secs['variant']:.0f} s")
    if not secs["baseline"] or not secs["variant"]:
        print("not enough windows inside baseline/variant blocks")
        return
    digests = set(acc["baseline"]) | set(acc["variant"])
    rows = []
    for d in digests:
        b, v = acc["baseline"].get(d, [0, 0]), acc["variant"].get(d, [0, 0])
        rows.append((d, size.get(d), b[0] / secs["baseline"], v[0] / secs["variant"], b[1] / secs["baseline"], v[1] / secs["variant"]))
    print(f"pipelines dispatched: {len(rows)}")

    print("--- gone in the variant (run in baseline, never in variant), by thread groups/s:")
    gone = sorted((r for r in rows if r[2] > 0 and r[3] == 0), key=lambda r: -r[4])
    for d, sz, bd, _, bg, _ in gone[: a.top]:
        print(f"{d} {sz or 0:>7} B  disp/s {bd:7.1f}  groups/s {bg:12.0f}")
    print("--- largest drops among pipelines present in both:")
    both = sorted((r for r in rows if r[2] > 0 and r[3] > 0), key=lambda r: -(r[4] - r[5]))
    for d, sz, _, _, bg, vg in both[:8]:
        print(f"{d} {sz or 0:>7} B  groups/s {bg:12.0f} -> {vg:12.0f}")
    print("--- new in the variant (never in baseline):")
    new = sorted((r for r in rows if r[2] == 0 and r[3] > 0), key=lambda r: -r[5])
    for d, sz, _, vd, _, vg in new[:8]:
        print(f"{d} {sz or 0:>7} B  disp/s {vd:7.1f}  groups/s {vg:12.0f}")


if __name__ == "__main__":
    main()
