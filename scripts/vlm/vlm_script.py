"""
Script steps shared by vlm_derive.py, vlm_finish.py and vlm_assemble.py.

The VLM table's script is the game script (grunt concat:vpx -> table/script.vbs) followed by the
baked layer's table-vlm/vlm.vbs, which vlm_finish.py writes from the arrays of VLM's export
(between ARRAYS_START and ARRAYS_END) and the spec. The game script itself is not modified: it
has the hooks the layer needs (scripts/src/vpx/30_ZVLM_Baked_Lighting.vbs).
"""

import json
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


def arrays_block(s, where):
    """VLM's arrays block, ARRAYS_START to ARRAYS_END inclusive."""
    a0, a1 = s.find(ARRAYS_START), s.find(ARRAYS_END)
    if a0 < 0 or a1 < a0 or s.find(ARRAYS_START, a0 + 1) >= 0:
        die(f"expected one '{ARRAYS_START}' ... '{ARRAYS_END}' block in {where}")
    a0 = s.rfind("\n", 0, a0) + 1
    a1 = s.find("\n", a1)
    return s[a0:] if a1 < 0 else s[a0:a1 + 1]


DEV_LINEMAP = ROOT / "scripts" / "dest" / "script.vbs.linemap.json"


def write_linemap(game, baked, pack, baked_file, script_path, map_path):
    """Line map for the VLM table's script (the game script, then the layer's vlm.vbs), so
    scripts/vpinball.js can point VPX script errors at scripts/src. Same format as the dev map
    that grunt linemap:vpx writes, which it extends.
    """
    n_game = game.count("\n")
    n_baked = baked.count("\n") + 1
    files = [{"file": f"{pack}/script.vbs", "start": 1, "lines": n_game}]
    if DEV_LINEMAP.exists() and DEV_LINEMAP.stat().st_mtime + 1 >= (ROOT / pack / "script.vbs").stat().st_mtime:
        files = json.loads(DEV_LINEMAP.read_text(encoding="utf-8"))["files"]
        # the last source's trailing blank lines may be gone from the joined script
        files = [f for f in files if f["start"] <= n_game]
        files[-1]["lines"] = n_game + 1 - files[-1]["start"]
    files.append({"file": baked_file, "start": n_game + 1, "lines": n_baked})
    map_path.parent.mkdir(parents=True, exist_ok=True)
    map_path.write_text(json.dumps({"script": Path(script_path).resolve().relative_to(ROOT).as_posix(),
                                    "totalLines": n_game + n_baked, "files": files}, indent=1), encoding="utf-8")
    return f"line map: {len(files)} files -> {map_path.relative_to(ROOT).as_posix()}"
