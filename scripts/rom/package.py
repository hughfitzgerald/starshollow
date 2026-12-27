#!/usr/bin/env python3
"""Packs the ROM version for desktop and phone: package.py <folder with got_137.zip and map.json> <mpfrom folder> <output .vpxz> [--pack <pack folder> --linemap <linemap.json>], the last two for the baked table
The table's own script.vbs is not touched; the ROM version of it exists only inside the package."""
import os, subprocess, sys, tempfile, zipfile
here = os.path.dirname(os.path.abspath(__file__)); repo = os.path.join(here, "../.."); rom, mpfrom, out = sys.argv[1:4]; more = sys.argv[4:]; pack = more[more.index("--pack") + 1] if "--pack" in more else f"{repo}/starshollow"; NAME = os.path.splitext(os.path.basename(out))[0]
STORED = (".ogg", ".opus", ".webp", ".png", ".jpg", ".gif", ".zip", ".vpz")   # packed already
def add(z, p, n): z.write(p, n, zipfile.ZIP_STORED if p.lower().endswith(STORED) else zipfile.ZIP_DEFLATED)
with tempfile.TemporaryDirectory() as d:
    subprocess.run([sys.executable, f"{here}/build-rom.py", rom, mpfrom, f"{d}/script.vbs", *more], check=True)
    with zipfile.ZipFile(f"{d}/t.vpz", "w") as z:
        for base, _, fs in sorted(os.walk(pack)):
            for f in sorted(fs):
                if f != "script.vbs": add(z, f"{base}/{f}", os.path.relpath(f"{base}/{f}", pack))
        add(z, f"{d}/script.vbs", "script.vbs")
    with zipfile.ZipFile(out, "w") as z:
        add(z, f"{d}/t.vpz", f"{NAME}/{NAME}.vpz"); z.write(f"{rom}/got_137.zip", f"{NAME}/pinmame/roms/got_137.zip", zipfile.ZIP_STORED)
        for f in sorted(os.listdir(f"{repo}/StarsHollowDMD")): add(z, f"{repo}/StarsHollowDMD/{f}", f"{NAME}/StarsHollowDMD/{f}")
print(f"{out}: {os.path.getsize(out) / 1e6:.0f} MB")
