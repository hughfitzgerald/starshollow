#!/usr/bin/env python3
"""Packs the ROM version for desktop and phone: package.py <folder with got_137.zip and map.json> <mpfrom folder> <output .vpxz> [--pack <pack folder> --linemap <linemap.json>], the last two for the baked table
The table's pack folder is only read; its script without GLF, and without GLF's timer and collections, exists only inside the package."""
import json, os, subprocess, sys, tempfile, zipfile
here = os.path.dirname(os.path.abspath(__file__)); repo = os.path.join(here, "../.."); rom, mpfrom, out = sys.argv[1:4]; more = sys.argv[4:]
pack = more[more.index("--pack") + 1] if "--pack" in more else next(p for p in (f"{repo}/table", f"{repo}/starshollow") if os.path.exists(p)); NAME = os.path.splitext(os.path.basename(out))[0]
STORED = (".ogg", ".opus", ".webp", ".png", ".jpg", ".gif", ".zip", ".vpz")   # packed already
def add(z, p, n): z.write(p, n, zipfile.ZIP_STORED if p.lower().endswith(STORED) else zipfile.ZIP_DEFLATED)
with tempfile.TemporaryDirectory() as d:
    subprocess.run([sys.executable, f"{here}/build-rom.py", rom, mpfrom, f"{d}/script.vbs", *more, "--overlay", f"{d}/overlay"], check=True)
    own = {"script.vbs": f"{d}/script.vbs"} | {os.path.relpath(f"{b}/{f}", f"{d}/overlay"): f"{b}/{f}" for b, _, fs in os.walk(f"{d}/overlay") for f in fs if f != "leave_out.json"}
    without = set(json.load(open(f"{d}/overlay/leave_out.json"))) | set(own)
    with zipfile.ZipFile(f"{d}/t.vpz", "w") as z:
        for base, _, fs in sorted(os.walk(pack)):
            for f in sorted(fs):
                n = os.path.relpath(f"{base}/{f}", pack)
                if n not in without and f != ".DS_Store": add(z, f"{base}/{f}", n)
        for n, p in own.items(): add(z, p, n)
    with zipfile.ZipFile(out, "w") as z:
        add(z, f"{d}/t.vpz", f"{NAME}/{NAME}.vpz"); z.write(f"{rom}/got_137.zip", f"{NAME}/pinmame/roms/got_137.zip", zipfile.ZIP_STORED)
        for f in sorted(os.listdir(f"{repo}/StarsHollowDMD")):
            if f != ".DS_Store": add(z, f"{repo}/StarsHollowDMD/{f}", f"{NAME}/StarsHollowDMD/{f}")
print(f"{out}: {os.path.getsize(out) / 1e6:.0f} MB")
