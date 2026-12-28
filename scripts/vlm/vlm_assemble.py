#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "pyyaml",
# ]
# ///
"""
Assemble the playable VLM table: table/ with the baked layer (table-vlm/) on top.

    uv run scripts/vlm/vlm_assemble.py            # just assemble
    uv run scripts/vlm/vlm_assemble.py --play     # ...then launch it in VPinball
    uv run scripts/vlm/vlm_assemble.py --edit     # ...then open it in VPinball with -LiveEdit
    uv run scripts/vlm/vlm_assemble.py --no-concat  # use table/script.vbs as it is

Output: build/vlm/out/table/, a complete table pack. It is generated: edit table/ (npm run edit)
and scripts/src instead, changes saved there are lost the next time. Needs no Blender, bake
files or VPinball: any change to the table or the script is picked up by assembling again.
It warns when a baked part changed since the bake.
"""

import argparse
import os
import shutil
import subprocess

import yaml

from vlm_layer import ROOT, assemble, die
from vlm_script import concat_script, write_linemap

SPEC = ROOT / "scripts" / "vlm" / "spec.yaml"
DEFAULT_VPINBALL = "/Applications/VPinballX_BGFX.app/Contents/MacOS/VPinballX_BGFX"


def copy_companions(spec, dest):
    """DMD folder, backglass, ini: things the table loads from next to its pack."""
    done = []
    for name in spec["finish"].get("companion_files", []):
        src = ROOT / name
        if not src.exists():
            done.append(f"WARNING: companion {name} not found")
        elif src.is_dir():
            shutil.copytree(src, dest / name, dirs_exist_ok=True)
        else:
            shutil.copy2(src, dest / name)
    return done


def main():
    ap = argparse.ArgumentParser()
    launch = ap.add_mutually_exclusive_group()
    launch.add_argument("--play", action="store_true", help="launch the table in VPinball (-Play)")
    launch.add_argument("--edit", action="store_true", help="open the table in VPinball's live editor (-LiveEdit)")
    ap.add_argument("--no-concat", action="store_true", help="use table/script.vbs as it is (no grunt concat:vpx)")
    a = ap.parse_args()

    spec = yaml.safe_load(SPEC.read_text(encoding="utf-8"))
    table, layer = ROOT / spec["pack"], ROOT / spec["layer"]
    out = ROOT / spec["build_dir"] / "out" / spec["pack"]
    if not (layer / "overrides.json").exists():
        die(f"no baked layer ({spec['layer']}/): bake in Blender, then run vlm-finish")
    if not a.no_concat:
        concat_script(spec["pack"])

    game = (table / "script.vbs").read_text(encoding="utf-8")
    baked = (layer / "vlm.vbs").read_text(encoding="utf-8")
    game = game.rstrip("\n") + "\n"
    out.mkdir(parents=True, exist_ok=True)
    log = assemble(table, layer, out, game + baked)
    log += copy_companions(spec, out.parent)
    log.append(write_linemap(game, baked, spec["pack"], f"{spec['layer']}/vlm.vbs", out / "script.vbs",
                             ROOT / "scripts" / "dest" / "vlm-script.vbs.linemap.json"))
    print("\n".join(log))
    print(f"Assembled {out.relative_to(ROOT)}/")

    if a.play or a.edit:
        if a.edit:
            print(f"Note: this is a generated copy. To keep changes, edit {spec['pack']}/ instead (npm run edit).")
        switch = "-Play" if a.play else "-LiveEdit"
        exe = os.environ.get("VPINBALL", DEFAULT_VPINBALL)
        # through scripts/vpinball.js, which rewrites VPX's script errors to point at scripts/src
        node = shutil.which("node")
        if node:
            subprocess.run([node, str(ROOT / "scripts" / "vpinball.js"), switch, str(out)], env={**os.environ, "VPINBALL": exe})
        else:
            subprocess.run([exe, switch, str(out)])


if __name__ == "__main__":
    main()
