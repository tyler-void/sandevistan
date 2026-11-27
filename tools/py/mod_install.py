# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Install downloaded Nexus archives into the game the way this repo's rules ask, with a dry run first.

    uv run tools/py/mod_install.py plan    <archive> [<archive> ...]     # report only, writes nothing
    uv run tools/py/mod_install.py install <archive> [<archive> ...]     # extract to a new temp dir, copy, record

Rules applied (CLAUDE.md, "Installing a mod"):
- the archive is listed and every script / config file in it is scanned before anything is copied
  (patterns that run programs, open sockets or load native code from Lua are reported);
- files are extracted into a new empty temp directory, then copied into the game WITHOUT overwriting existing files:
  a file that already exists is skipped and reported as a conflict;
- every copied path is written to installed/<slug>.txt together with the archive's SHA-256.
Archives with a FOMOD installer (fomod/ModuleConfig.xml) or with no recognisable game layout are not installed: they
need a choice, and are reported instead. A single wrapper folder around the game layout is stripped.
.zip is read with Python's zipfile; .rar and .7z with Windows' bsdtar (libarchive).
"""
from __future__ import annotations

import hashlib
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

GAME = Path(r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077")
REPO = Path(__file__).resolve().parents[2]
ROOTS = {"archive", "bin", "r6", "red4ext", "engine", "mods"}
TEXT = {".lua", ".reds", ".yaml", ".yml", ".xl", ".ini", ".json", ".txt", ".xml", ".tweak", ".toml", ".cfg"}
NOTE = re.compile(rb"loadstring")   # reported, not blocking: CET mods use it to parse their own saved data (read before installing)
RISKY = re.compile(rb"os\.execute|io\.popen|require\s*\(?\s*['\"](?:ffi|socket)|ShellExecute|powershell|cmd\.exe|https?://[^\s\"']+\.(?:exe|dll|ps1)", re.I)
TAR = r"C:\Windows\System32\tar.exe"


def slug(archive: Path) -> str:
    name = re.split(r"\s\d{3,6}\s|-\d{2,6}-", archive.stem)[0]
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")[:48]


def listing(archive: Path) -> list[str]:
    if archive.suffix.lower() == ".zip":
        with zipfile.ZipFile(archive) as z:
            return [i.filename.replace("\\", "/") for i in z.infolist() if not i.is_dir()]
    out = subprocess.run([TAR, "-tf", str(archive)], capture_output=True, text=True, errors="replace")
    return [x.replace("\\", "/") for x in out.stdout.splitlines() if x and not x.endswith("/")]


DOC = re.compile(r"^(license|licence|readme|changelog|credits)[^/]*$|^[^/]+\.(txt|md|pdf|png|jpg|url)$", re.I)


def game_files(files: list[str]) -> list[str]:
    """Drop documentation lying next to the game layout (LICENSE, README, screenshots): it is never copied."""
    return [f for f in files if not DOC.match(f)]


def strip_prefix(files: list[str]) -> str:
    """The wrapper folder(s) to strip so that every file starts with a game root; '' if none; None if no game layout."""
    prefix = ""
    for _ in range(3):
        rest = [f[len(prefix):] for f in files]
        tops = {r.split("/", 1)[0].lower() for r in rest}
        if tops and tops <= ROOTS:
            return prefix
        firsts = {r.split("/", 1)[0] for r in rest if "/" in r}
        if len(firsts) == 1 and all("/" in r for r in rest):
            prefix += firsts.pop() + "/"
            continue
        return None
    return None


def extract(archive: Path, dest: Path) -> None:
    if archive.suffix.lower() == ".zip":
        with zipfile.ZipFile(archive) as z:
            z.extractall(dest)
    else:
        subprocess.run([TAR, "-xf", str(archive), "-C", str(dest)], check=True, capture_output=True)


def analyse(archive: Path) -> dict:
    files = listing(archive)
    r = {"archive": archive, "slug": slug(archive), "files": files, "fomod": any(f.lower().startswith("fomod/") or "/fomod/" in f.lower() for f in files)}
    files = [f for f in files if not DOC.match(f.split("/", 1)[-1] if f.count("/") == 1 and strip_prefix([f]) is None else f)]
    files = game_files(files)
    r["files"] = files
    pre = strip_prefix([f for f in files if not f.lower().startswith("fomod/")])
    r["prefix"] = pre
    if pre is None or r["fomod"]:
        r["targets"] = []
        return r
    r["targets"] = [f[len(pre):] for f in files]
    r["roots"] = sorted({t.split("/", 2)[0] + "/" + (t.split("/", 2)[1] if t.count("/") >= 1 else "") for t in r["targets"]})
    r["conflicts"] = [t for t in r["targets"] if (GAME / t).is_file()]
    r["native"] = [t for t in r["targets"] if t.lower().endswith((".dll", ".exe", ".asi"))]
    return r


def scan_text(archive: Path, files: list[str], tmp: Path) -> list[str]:
    hits = []
    for f in files:
        p = tmp / f
        if p.suffix.lower() in TEXT and p.is_file():
            data = p.read_bytes()
            for m in RISKY.finditer(data):
                hits.append(f"{f}: {m.group(0).decode('latin-1')}")
            if NOTE.search(data):
                print(f"   note: {f} uses loadstring (read it: it should only parse the mod's own data)")
    return hits


def main() -> None:
    mode, archives = sys.argv[1], [Path(a) for a in sys.argv[2:]]
    for a in archives:
        r = analyse(a)
        head = f"== {a.name}  ->  {r['slug']}  ({len(r['files'])} files)"
        if r["fomod"]:
            print(head + "\n   FOMOD installer: needs a choice, not installed"); continue
        if r["prefix"] is None:
            print(head + "\n   no game layout recognised: not installed; top entries: " + ", ".join(sorted({f.split('/')[0] for f in r['files']})[:6])); continue
        print(head + (f"  [strip '{r['prefix']}']" if r["prefix"] else ""))
        print("   into: " + ", ".join(r["roots"]))
        if r["native"]:
            print("   native code (cannot be read, comes from the owner's own download): " + ", ".join(r["native"]))
        if r["conflicts"]:
            print(f"   already in the game, will be skipped: {len(r['conflicts'])}: " + ", ".join(r["conflicts"][:5]))
        with tempfile.TemporaryDirectory(prefix="sdv-mod-") as td:
            tmp = Path(td)
            extract(a, tmp)
            hits = scan_text(a, r["files"], tmp)
            print("   script scan: " + ("; ".join(hits[:6]) if hits else "nothing that runs programs or opens sockets"))
            if mode != "install":
                continue
            if hits:
                print("   NOT INSTALLED: script scan hits need a human look"); continue
            copied, skipped = [], []
            for src_rel, dst_rel in zip(r["files"], [f[len(r["prefix"]):] for f in r["files"]]):
                src, dst = tmp / src_rel, GAME / dst_rel
                if not src.is_file():
                    continue
                if dst.is_file():
                    skipped.append(dst_rel); continue
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(src, dst)
                copied.append(dst_rel)
            sha = hashlib.sha256(a.read_bytes()).hexdigest().upper()
            rec = REPO / "installed" / f"{r['slug']}.txt"
            lines = [f"# {a.name} (sha256 {sha}), installed by tools/py/mod_install.py: {len(copied)} files copied, {len(skipped)} skipped (already present)"]
            lines += [p.replace("/", "\\") for p in copied]
            if skipped:
                lines += ["# skipped, already present (not overwritten):"] + ["#   " + p.replace("/", "\\") for p in skipped]
            rec.write_text("\n".join(lines) + "\n", encoding="utf-8")
            print(f"   INSTALLED: {len(copied)} copied, {len(skipped)} skipped -> installed/{rec.name}")


if __name__ == "__main__":
    main()
