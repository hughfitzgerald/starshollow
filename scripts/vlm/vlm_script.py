"""
Script steps shared by vlm_derive.py and vlm_finish.py.

The baked table's script is the game script (grunt concat:vpx -> <pack>/script.vbs)
with spec.script_patches applied and vlm_runtime.vbs appended (derive), plus the
arrays VLM's export writes (between ARRAYS_START and ARRAYS_END), plus what
vlm_finish.py adds. Keeping the derive part here lets vlm_finish.py rebuild the
baked script from the current game script without a new bake.
"""

import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# VLM writes its arrays between these lines (two spaces: no export prefix)
ARRAYS_START = "' VLM  Arrays - Start"
ARRAYS_END = "' VLM  Arrays - End"


def die(msg):
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def concat_script(pack):
    """Regenerate <pack>/script.vbs from scripts/src (dev mode), as build-dev.js does."""
    npx = shutil.which("npx")
    if not npx:
        die("npx not found on PATH (needed for `grunt concat:vpx`); pass --no-concat to reuse the existing script.vbs")
    r = subprocess.run([npx, "grunt", "concat:vpx"], cwd=ROOT / "scripts")
    if r.returncode != 0:
        die("grunt concat:vpx failed")
    if not (ROOT / pack / "script.vbs").exists():
        die(f"{pack}/script.vbs missing after concat")


def patch_script_text(s, patches, runtime_vbs):
    """spec.script_patches, then vlm_runtime.vbs appended. Each patch must match as often as the spec says."""
    for pt in patches:
        if "regex" in pt:
            n = len(re.findall(pt["regex"], s))
            if "min_count" in pt:                   # e.g. a rename used in many show steps
                if n < pt["min_count"]:
                    die(f"script patch regex matched {n}x (expected at least {pt['min_count']}): {pt['regex'][:60]}")
            elif n != pt.get("count", 1):
                die(f"script patch regex matched {n}x (expected {pt.get('count', 1)}): {pt['regex'][:60]}")
            s = re.sub(pt["regex"], pt["replace"], s)
        else:
            n = s.count(pt["find"])
            if n != pt.get("count", 1):
                die(f"script patch matched {n}x (expected {pt.get('count', 1)}): {pt['find'][:60]!r}")
            s = s.replace(pt["find"], pt["replace"])
    if runtime_vbs:
        s = s.rstrip("\n") + "\n" + (ROOT / runtime_vbs).read_text(encoding="utf-8")
    return s


def arrays_block(s, where):
    """VLM's arrays block, ARRAYS_START to ARRAYS_END inclusive."""
    a0, a1 = s.find(ARRAYS_START), s.find(ARRAYS_END)
    if a0 < 0 or a1 < a0 or s.find(ARRAYS_START, a0 + 1) >= 0:
        die(f"expected one '{ARRAYS_START}' ... '{ARRAYS_END}' block in {where}")
    a0 = s.rfind("\n", 0, a0) + 1
    a1 = s.find("\n", a1)
    return s[a0:] if a1 < 0 else s[a0:a1 + 1]
