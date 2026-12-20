"""
Script steps shared by vlm_derive.py and vlm_finish.py.

The baked table's script is the game script (grunt concat:vpx -> <pack>/script.vbs)
with spec.script_patches applied and vlm_runtime.vbs appended (derive), plus the
arrays VLM's export writes (between ARRAYS_START and ARRAYS_END), plus what
vlm_finish.py adds. Keeping the derive part here lets vlm_finish.py rebuild the
baked script from the current game script without a new bake.
"""

import difflib
import json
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
    r = subprocess.run([npx, "grunt", "concat:vpx", "linemap:vpx"], cwd=ROOT / "scripts")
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


DEV_LINEMAP = ROOT / "scripts" / "dest" / "script.vbs.linemap.json"


def write_linemap(final, game, pack, runtime_vbs, script_path, map_path):
    """Line map for a baked script, so scripts/vpinball.js can point VPX script errors at scripts/src.

    Lines of the baked script that came unchanged from the game script (or vlm_runtime.vbs) map
    to their source file, through the dev line map grunt linemap:vpx writes. Everything else
    (lines a script patch changed, VLM's arrays, what vlm_finish.py adds) maps to the baked
    script itself. Same format as the dev map, plus srcStart for ranges that don't start at line 1.
    """
    rel = lambda p: Path(p).resolve().relative_to(ROOT).as_posix()
    game_file = f"{pack}/script.vbs"
    dev = None
    if DEV_LINEMAP.exists() and DEV_LINEMAP.stat().st_mtime + 1 >= (ROOT / game_file).stat().st_mtime:
        dev = json.loads(DEV_LINEMAP.read_text(encoding="utf-8"))["files"]

    # origin of each reference line: (file, line)
    ref, origin = game.split("\n"), []
    k = 0
    for i in range(len(ref)):
        n = i + 1
        while dev and k < len(dev) and n >= dev[k]["start"] + dev[k]["lines"]:
            k += 1
        if dev and k < len(dev) and dev[k]["start"] <= n:
            origin.append((dev[k]["file"], n - dev[k]["start"] + 1))
        else:
            origin.append((game_file, n))
    if runtime_vbs:
        rt = (ROOT / runtime_vbs).read_text(encoding="utf-8").split("\n")
        ref += rt
        origin += [(runtime_vbs, j + 1) for j in range(len(rt))]

    out = final.split("\n")
    baked = rel(script_path)
    per_line = [(baked, j + 1) for j in range(len(out))]
    sm = difflib.SequenceMatcher(None, ref, out)
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == "equal":
            for d in range(i2 - i1):
                per_line[j1 + d] = origin[i1 + d]
        elif tag == "replace" and i2 - i1 == j2 - j1:
            # autojunk can leave runs of common lines (blank lines, End Sub) unmatched: pair equal ones
            for d in range(i2 - i1):
                if ref[i1 + d] == out[j1 + d]:
                    per_line[j1 + d] = origin[i1 + d]

    # runs of consecutive lines from one file
    files = []
    for j, (f, n) in enumerate(per_line):
        last = files[-1] if files else None
        if last and last["file"] == f and last["srcStart"] + last["lines"] == n:
            last["lines"] += 1
        else:
            files.append({"file": f, "start": j + 1, "lines": 1, "srcStart": n})
    map_path.parent.mkdir(parents=True, exist_ok=True)
    map_path.write_text(json.dumps({"script": baked, "totalLines": len(out), "files": files}, indent=1), encoding="utf-8")
    mapped = sum(1 for f, _ in per_line if f != baked)
    return f"line map: {mapped}/{len(out)} baked lines traced to source -> {rel(map_path)}"
