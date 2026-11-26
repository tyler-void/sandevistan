# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Finds code that references a global (or a string constant) by RIP-relative addressing, without a full disassembly.

    uv run tools/py/xref_global.py 0x3bf6728 [--targets <ghidra targets file>] [--prefix x_]
    uv run tools/py/xref_global.py --string AutoSavePeriod        (looks the zero-terminated ASCII text up first)
    uv run tools/py/xref_global.py 0x3c0a390 --span 0x50          (any field of a 0x50-byte object)

Scans the exe's executable sections for a 32-bit displacement d at offset i with rva(i) + 4 + d == target (the common
"mov/lea reg, [rip+d]" forms, where the displacement is the instruction's last field), keeps hits whose preceding
byte is a RIP-relative ModRM, and names the containing function by the nearest lower entry of CDPR's address database.
Displacements followed by an immediate (e.g. cmp byte [rip+d], imm8) are also tried.
"""
from __future__ import annotations

import argparse
import bisect
import json
import struct
from pathlib import Path

GAME = Path(r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077\bin\x64")
KINDS = {0x8B: "load", 0x8D: "lea", 0x89: "store", 0x3B: "cmp", 0x39: "cmp", 0x80: "cmp/op imm8", 0x83: "op imm8", 0xC6: "store imm8",
         0xB6: "load byte", 0x38: "cmp byte", 0x3A: "cmp byte", 0x88: "store byte", 0x8A: "load byte", 0x10: "movss/sd load", 0x11: "movss/sd store",
         0x2F: "comiss", 0x59: "mulss", 0x5E: "divss", 0x5C: "subss", 0x58: "addss", 0x2A: "cvtsi2ss", 0xC7: "store imm32", 0x03: "add", 0x2B: "sub"}


def scan(exe: bytes, secs: list, funcs: list, starts: list, target: int, prefix: str, span: int = 1) -> list[str]:
    hits: dict = {}
    for va, vsize, rptr, rsize, chars in secs:
        if not chars & 0x20000000:  # executable only
            continue
        data = exe[rptr:rptr + min(rsize, vsize)]
        for extra in ((0,) if span > 1 else (0, 1, 4)):  # no immediate, imm8, imm32 after the displacement (a span already covers them)
            for i in range(3, len(data) - 4 - extra):
                d = struct.unpack_from("<i", data, i)[0]
                off = va + i + 4 + extra + d - target
                if off < 0 or off >= span:
                    continue
                if data[i - 1] & 0xC7 != 0x05:  # ModRM mod=00, rm=101: RIP-relative
                    continue
                rva = va + i
                frva, fhash = funcs[bisect.bisect_right(starts, rva) - 1]
                hits.setdefault((frva, fhash), []).append((rva, KINDS.get(data[i - 2], f"op {data[i - 2]:02x}") + (f" +0x{off:x}" if span > 1 else "")))
    print(f"references to rva 0x{target:x}: {sum(len(v) for v in hits.values())} in {len(hits)} functions")
    lines = []
    for (frva, fhash), refs in sorted(hits.items()):
        print(f"  fn#{fhash} rva 0x{frva:x}: " + ", ".join(f"0x{r:x} {k}" for r, k in refs[:8]))
        lines.append(f"{prefix}fn_{frva:x} 0x{frva:x}")
    return lines


def callers(exe: bytes, secs: list, funcs: list, starts: list, target: int, prefix: str) -> list[str]:
    """Direct callers (E8 call / E9 jmp rel32) of a function, and data slots holding its absolute address (vtables)."""
    lines = []
    for va, vsize, rptr, rsize, chars in secs:
        data = exe[rptr:rptr + min(rsize, vsize)]
        if chars & 0x20000000:
            for op, name in ((0xE8, "call"), (0xE9, "jmp")):
                i = data.find(bytes([op]))
                while i != -1 and i + 5 <= len(data):
                    if va + i + 5 + struct.unpack_from("<i", data, i + 1)[0] == target:
                        frva, fhash = funcs[bisect.bisect_right(starts, va + i) - 1]
                        print(f"  {name} at 0x{va + i:x} in fn#{fhash} rva 0x{frva:x}")
                        lines.append(f"{prefix}fn_{frva:x} 0x{frva:x}")
                    i = data.find(bytes([op]), i + 1)
        else:
            needle = struct.pack("<Q", 0x140000000 + target)
            i = data.find(needle)
            while i != -1:
                print(f"  address stored at rva 0x{va + i:x} (data slot, e.g. a vtable entry)")
                i = data.find(needle, i + 1)
    return lines


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("target", help="rva in hex (0x3bf6728), or with --string the ASCII text to look up first")
    ap.add_argument("--string", action="store_true", help="target is a zero-terminated ASCII string: list its rvas and the code referencing each")
    ap.add_argument("--span", type=lambda v: int(v, 0), default=1, help="also match the next N-1 bytes after the target (fields of an object)")
    ap.add_argument("--calls", action="store_true", help="target is a function: list direct callers and data slots that hold its address")
    ap.add_argument("--targets", type=Path)
    ap.add_argument("--prefix", default="x_")
    a = ap.parse_args()
    exe = (GAME / "Cyberpunk2077.exe").read_bytes()
    pe = struct.unpack_from("<I", exe, 0x3C)[0]
    nsec = struct.unpack_from("<H", exe, pe + 6)[0]
    opt = struct.unpack_from("<H", exe, pe + 20)[0]
    secs = []
    for i in range(nsec):
        o = pe + 24 + opt + 40 * i
        vsize, va, rsize, rptr = struct.unpack_from("<IIII", exe, o + 8)
        chars = struct.unpack_from("<I", exe, o + 36)[0]
        secs.append((va, vsize, rptr, rsize, chars))
    db = json.loads((GAME / "cyberpunk2077_addresses.json").read_text(encoding="utf-8"))
    entries = db["Addresses"] if isinstance(db, dict) else db
    sec_va = [s[0] for s in secs]
    funcs = sorted((sec_va[int(e["offset"].split(":")[0]) - 1] + int(e["offset"].split(":")[1], 16), int(e["hash"])) for e in entries)
    starts = [f[0] for f in funcs]
    if a.string:
        needle = b"\0" + a.target.encode("ascii") + b"\0"
        targets = []
        for va, vsize, rptr, rsize, chars in secs:
            data = exe[rptr:rptr + min(rsize, vsize)]
            i = data.find(needle)
            while i != -1:
                targets.append(va + i + 1)
                i = data.find(needle, i + 1)
        print(f"string '{a.target}': {len(targets)} place(s): " + ", ".join(f"0x{t:x}" for t in targets))
    else:
        targets = [int(a.target, 16)]
    lines: list[str] = []
    for t in targets:
        if a.calls:
            print(f"callers of rva 0x{t:x}:")
            lines += callers(exe, secs, funcs, starts, t, a.prefix)
        else:
            lines += scan(exe, secs, funcs, starts, t, a.prefix, a.span)
    if a.targets:
        a.targets.write_text("\n".join(dict.fromkeys(lines)) + "\n", encoding="ascii")


if __name__ == "__main__":
    main()
