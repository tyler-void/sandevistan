# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Fog fix 1 ("last thread out"): an IR edit of the volumetric-fog froxel shader (render finding 6, DXIL digest
fc405c27754935d21b91934ddc40c72b, Nsight e12176aac04188c2).

Original end of the shader: every thread stores its froxel, then GroupMemoryBarrierWithGroupSync (barrier 2), then
thread 0 reads the groupshared flag gDoBlur and appends the group to one of two lists. Barrier 2 makes all 64 threads
wait for the slowest one; Nsight puts ~10 % of the shader's samples on it.

Edit (output-preserving):
  1. a new groupshared counter sdvDone, zeroed by thread 0 next to gDoBlur (before barrier 1, so it is visible to all)
  2. barrier 2 -> TGSM fence only (mode 8: orders this thread's gDoBlur atomic OR before its counter add, no sync),
     then atomicrmw add on sdvDone; the thread that sees 63 (the 64th to finish) takes the append branch
  3. the append's read of gDoBlur becomes an atomic read (atomicrmw or 0) so it sees every thread's OR
The froxel UAV writes are untouched (barrier 2 was a groupshared sync, not a UAV fence).

Every anchor must match exactly once, or the script stops without writing.
    uv run tools/py/fog_fix1.py --in <fog_orig.ll> --out <fog_fix1.ll>
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

FLAG = '@"\\01?gDoBlur@@3IA"'
DONE = '@"\\01?sdvDone@@3IA"'


def replace_once(text: str, old: str, new: str, what: str) -> str:
    n = text.count(old)
    if n != 1:
        sys.exit(f"anchor '{what}' found {n} times (need exactly 1): nothing written")
    return text.replace(old, new)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--in", dest="src", required=True, type=Path)
    ap.add_argument("--out", required=True, type=Path)
    a = ap.parse_args()
    t = a.src.read_text(encoding="utf-8")

    if t.count("  ret void") != 1:
        sys.exit("expected exactly one 'ret void' (every thread must reach the counter)")
    if "; NumThreads=(4,4,4)" not in t:
        sys.exit("expected NumThreads=(4,4,4): the last-thread test is 63")

    # 1. the counter, declared like gDoBlur (external addrspace(3) i32 = groupshared uint)
    t = replace_once(t, f"{FLAG} = external addrspace(3) global i32, align 4\n",
                     f"{FLAG} = external addrspace(3) global i32, align 4\n{DONE} = external addrspace(3) global i32, align 4\n",
                     "gDoBlur declaration")
    t = replace_once(t, f"  store i32 0, i32 addrspace(3)* {FLAG}, align 4, !tbaa !41\n  br label %536\n",
                     f"  store i32 0, i32 addrspace(3)* {FLAG}, align 4, !tbaa !41\n"
                     f"  store i32 0, i32 addrspace(3)* {DONE}, align 4\n  br label %536\n",
                     "thread-0 init of gDoBlur")

    # 2. barrier 2 + thread-0 guard -> fence + counter, last thread appends
    t = replace_once(t,
                     "  call void @dx.op.barrier(i32 80, i32 9)  ; Barrier(barrierMode)\n  br i1 %140, label %2643, label %2654\n",
                     "  call void @dx.op.barrier(i32 80, i32 8)  ; Barrier(barrierMode)\n"
                     f"  %sdv.old = atomicrmw add i32 addrspace(3)* {DONE}, i32 1 seq_cst\n"
                     "  %sdv.last = icmp eq i32 %sdv.old, 63\n"
                     "  br i1 %sdv.last, label %2643, label %2654\n",
                     "barrier 2 + thread-0 append guard")

    # 3. coherent read of the flag in the append
    t = replace_once(t, f"  %2648 = load i32, i32 addrspace(3)* {FLAG}, align 4, !tbaa !41\n",
                     f"  %2648 = atomicrmw or i32 addrspace(3)* {FLAG}, i32 0 seq_cst\n",
                     "append's read of gDoBlur")

    a.out.write_text(t, encoding="utf-8")
    print(f"written {a.out}: 4 edits applied")


if __name__ == "__main__":
    main()
