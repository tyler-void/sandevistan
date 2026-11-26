# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Looks up CDPR address-database hashes (the fn#<hash> names in stall reports) -> RVA and symbol, and writes a
Ghidra targets file for tools/ghidra/DecompileTargets.java.

    uv run tools/py/addr_lookup.py 742131191 2711165267 ... [--targets <out.txt>] [--prefix c_]

The database ships with the game: bin/x64/cyberpunk2077_addresses.json (entries: hash, offset "seg:hex", optional symbol).
Section bases are read from the exe's PE headers, so the RVA = section virtual address + offset.
"""
from __future__ import annotations

import argparse
import json
import struct
from pathlib import Path

GAME = Path(r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077\bin\x64")


def section_rvas(exe: Path) -> list[int]:
    b = exe.read_bytes()[:4096 * 4]
    pe = struct.unpack_from("<I", b, 0x3C)[0]
    nsec = struct.unpack_from("<H", b, pe + 6)[0]
    opt = struct.unpack_from("<H", b, pe + 20)[0]
    first = pe + 24 + opt
    return [struct.unpack_from("<I", b, first + 40 * i + 12)[0] for i in range(nsec)]


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("hashes", nargs="+", type=int)
    ap.add_argument("--targets", type=Path)
    ap.add_argument("--prefix", default="c_")
    a = ap.parse_args()
    db = json.loads((GAME / "cyberpunk2077_addresses.json").read_text(encoding="utf-8"))
    entries = db["Addresses"] if isinstance(db, dict) else db
    want = set(a.hashes)
    secs = section_rvas(GAME / "Cyberpunk2077.exe")
    found = {}
    for e in entries:
        h = int(e.get("hash", 0))
        if h in want:
            seg, off = e["offset"].split(":")
            rva = secs[int(seg) - 1] + int(off, 16)
            found[h] = (rva, e.get("symbol", ""))
    lines = []
    for h in a.hashes:
        if h in found:
            rva, sym = found[h]
            print(f"fn#{h}: rva 0x{rva:x} {sym}")
            lines.append(f"{a.prefix}fn_{h} 0x{rva:x}")
        else:
            print(f"fn#{h}: NOT FOUND")
    if a.targets:
        a.targets.write_text("\n".join(lines) + "\n", encoding="ascii")
        print(f"targets: {a.targets}")


if __name__ == "__main__":
    main()
