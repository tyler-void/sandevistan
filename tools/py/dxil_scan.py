# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Disassembles dumped compute shaders (sdv_barrier dumpcs=1) with the Windows SDK's dxc and scans each one.

    uv run tools/py/dxil_scan.py --shaders "<game>/red4ext/plugins/sdv_barrier/shaders" --out-dir "%USERPROFILE%/Tools/shader-dis"
        [--csv data/shaders/cs-scan-2.5.csv]

The disassembly (game content) goes to --out-dir, OUTSIDE the repo. The CSV holds only derived counts per digest:
  bytes, numthreads, instruction count, dx.op.barrier calls (GroupMemoryBarrier*), groupshared globals and their bytes,
  texture loads / samples / stores, atomics, loops (back-edge branches are not counted; "phi" count is a proxy).
Used to find shaders by behaviour, e.g. the volumetric-fog shader that stalls on in-shader barriers (render finding 5).
"""
from __future__ import annotations

import argparse
import csv
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

DXC = Path(r"C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\dxc.exe")
NUMTHREADS = re.compile(r"!\{i32 (\d+), i32 (\d+), i32 (\d+)\}")
# mutable globals = groupshared memory (constants are "constant", resources are handles): the type sits between
# "global" and the initializer, e.g. '@"\01?g_x@@3PAMA" = addrspace(3) global [1024 x float] undef, align 4'
GLOBAL = re.compile(r"^@.+? = (?:\w+ )*(?:addrspace\(\d+\) )?global (.+?) (?:undef|zeroinitializer)", re.M)
ARRAY = re.compile(r"\[(\d+) x (.+)\]")
SCALAR_BYTES = {"float": 4, "i32": 4, "i16": 2, "half": 2, "i8": 1, "i1": 1, "double": 8, "i64": 8}


def type_bytes(t: str) -> int:
    t = t.strip()
    m = ARRAY.fullmatch(t)
    if m:
        return int(m[1]) * type_bytes(m[2])
    v = re.fullmatch(r"<(\d+) x (\w+)>", t)
    if v:
        return int(v[1]) * SCALAR_BYTES.get(v[2], 0)
    return SCALAR_BYTES.get(t.split()[0], 0)


def scan(path: Path, out_dir: Path) -> dict:
    dis = out_dir / (path.stem + ".ll")
    if not dis.exists():
        r = subprocess.run([str(DXC), "-dumpbin", str(path)], capture_output=True, text=True, errors="replace")
        if r.returncode != 0:
            return {"digest": path.stem.removeprefix("cs_"), "bytes": path.stat().st_size, "error": (r.stderr or "dxc failed").strip()[:80]}
        dis.write_text(r.stdout, encoding="utf-8")
    text = dis.read_text(encoding="utf-8", errors="replace")
    # numthreads: the entry point's tag-value list holds "i32 4, !{i32 X, i32 Y, i32 Z}" (tag 4 = kDxilNumThreadsTag)
    nt = re.search(r"i32 4, (![0-9]+)", text)
    threads = ""
    if nt:
        md = re.search(rf"^{re.escape(nt[1])} = !\{{i32 (\d+), i32 (\d+), i32 (\d+)\}}", text, re.M)
        if md:
            threads = f"{md[1]}x{md[2]}x{md[3]}"
    globals_ = GLOBAL.findall(text)
    body = text[text.find("define ") :] if "define " in text else ""
    return {
        "digest": path.stem.removeprefix("cs_"),
        "bytes": path.stat().st_size,
        "numthreads": threads,
        "instructions": sum(1 for line in body.splitlines() if line.startswith("  ") and "=" in line or line.startswith("  call") or line.startswith("  store") or line.startswith("  br")),
        "barriers": body.count("call void @dx.op.barrier("),  # calls only (the "declare" line is not a barrier)
        "groupshared_globals": len(globals_),
        "groupshared_bytes": sum(type_bytes(g) for g in globals_),
        "tex_loads": body.count("@dx.op.textureLoad"),
        "tex_samples": len(re.findall(r"@dx\.op\.sample\w*\.", body)),
        "tex_stores": body.count("@dx.op.textureStore"),
        "buffer_loads": body.count("@dx.op.bufferLoad") + body.count("@dx.op.rawBufferLoad"),
        "buffer_stores": body.count("@dx.op.bufferStore") + body.count("@dx.op.rawBufferStore"),
        "atomics": body.count("@dx.op.atomicBinOp") + body.count("@dx.op.atomicCompareExchange"),
        "phis": body.count(" = phi "),
        "error": "",
    }


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--shaders", required=True, type=Path)
    ap.add_argument("--out-dir", required=True, type=Path)
    ap.add_argument("--csv", type=Path)
    a = ap.parse_args()
    a.out_dir.mkdir(parents=True, exist_ok=True)
    files = sorted(a.shaders.glob("cs_*.dxil"))
    with ThreadPoolExecutor(max_workers=4) as ex:  # modest: the PC may be in use
        rows = list(ex.map(lambda p: scan(p, a.out_dir), files))
    ok = [r for r in rows if not r.get("error")]
    print(f"shaders: {len(files)}, disassembled: {len(ok)}, failed: {len(rows) - len(ok)}")
    if a.csv:
        a.csv.parent.mkdir(parents=True, exist_ok=True)
        cols = ["digest", "bytes", "numthreads", "instructions", "barriers", "groupshared_globals", "groupshared_bytes", "tex_loads",
                "tex_samples", "tex_stores", "buffer_loads", "buffer_stores", "atomics", "phis", "error"]
        with a.csv.open("w", newline="") as f:
            w = csv.DictWriter(f, fieldnames=cols)
            w.writeheader()
            for r in sorted(rows, key=lambda r: r["digest"]):
                w.writerow({c: r.get(c, "") for c in cols})
        print(f"csv: {a.csv}")
    print("--- shaders with in-shader barriers (GroupMemoryBarrier*), most first:")
    for r in sorted((r for r in ok if r["barriers"]), key=lambda r: (-r["barriers"], -r["instructions"]))[:20]:
        print(f"{r['digest']} {r['bytes']:>7} B  threads {r['numthreads']:<9} barriers {r['barriers']:>3}  groupshared {r['groupshared_bytes']:>7} B  instr {r['instructions']:>6}  texLoad {r['tex_loads']:>3} sample {r['tex_samples']:>3} store {r['tex_stores']:>3}")
    print(f"shaders with barriers: {sum(1 for r in ok if r['barriers'])} of {len(ok)}")


if __name__ == "__main__":
    main()
