#!/usr/bin/env python3
"""Packs the ROM version for desktop and phone: package.py <folder with got_137.zip and map.json> <mpfrom folder> <output .vpxz> [--vlm]
--vlm puts the baked lighting (table-vlm/) on top; it needs the real files from Git LFS (git lfs pull).
table/ is only read; its script without GLF, and without GLF's timer and collections, exists only inside the package."""
import json, os, shutil, subprocess, sys, tempfile, zipfile
from pathlib import Path
here = os.path.dirname(os.path.abspath(__file__)); repo = os.path.join(here, "../.."); vlm = "--vlm" in sys.argv; rom, mpfrom, out = [a for a in sys.argv[1:] if a != "--vlm"]
NAME = os.path.splitext(os.path.basename(out))[0]
STORED = (".ogg", ".opus", ".webp", ".png", ".jpg", ".gif", ".zip", ".vpz")   # packed already
def add(z, p, n): z.write(p, n, zipfile.ZIP_STORED if p.lower().endswith(STORED) else zipfile.ZIP_DEFLATED)
with tempfile.TemporaryDirectory() as d:
    subprocess.run([sys.executable, f"{here}/build-rom.py", rom, mpfrom, f"{d}/script.vbs", "--overlay", f"{d}/overlay"], check=True)
    without = set(json.load(open(f"{d}/overlay/leave_out.json"))); os.remove(f"{d}/overlay/leave_out.json")
    pack = f"{d}/table"; shutil.copytree(f"{repo}/table", pack, ignore=shutil.ignore_patterns(".DS_Store", "cache")); shutil.copytree(f"{d}/overlay", pack, dirs_exist_ok=True); shutil.copy(f"{d}/script.vbs", pack)
    for n in without: os.remove(f"{pack}/{n}")
    if vlm:
        sys.path.insert(0, f"{here}/../vlm"); from vlm_layer import assemble
        layer = Path(repo, "table-vlm"); script = Path(f"{d}/script.vbs").read_text(encoding="utf-8").rstrip("\n") + "\n" + (layer / "vlm.vbs").read_text(encoding="utf-8")
        print("\n".join(assemble(Path(pack), layer, Path(f"{d}/baked"), script))); pack = f"{d}/baked"
    with zipfile.ZipFile(f"{d}/t.vpz", "w") as z:
        for base, _, fs in sorted(os.walk(pack)):
            for f in sorted(fs): add(z, f"{base}/{f}", os.path.relpath(f"{base}/{f}", pack))
    with zipfile.ZipFile(out, "w") as z:
        add(z, f"{d}/t.vpz", f"{NAME}/{NAME}.vpz"); z.write(f"{rom}/got_137.zip", f"{NAME}/pinmame/roms/got_137.zip", zipfile.ZIP_STORED)
        for f in sorted(os.listdir(f"{repo}/StarsHollowDMD")):
            if f != ".DS_Store": add(z, f"{repo}/StarsHollowDMD/{f}", f"{NAME}/StarsHollowDMD/{f}")
print(f"{out}: {os.path.getsize(out) / 1e6:.0f} MB")
