#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "pyyaml",
# ]
# ///
"""
VLM pipeline, step 3: turn VLM's exported table into a playable baked pack.

    uv run scripts/vlm/vlm_finish.py            # convert + post-process
    uv run scripts/vlm/vlm_finish.py --play     # ...then launch it in VPinball

Input:  build/vlm/<vpx_name> - VLM.vpx   (written by VLM's Export next to the .blend)
Output: build/vlm/out/<pack>/            (baked pack; the source pack is untouched)
        build/vlm/finish-report.md       (checkpoint 4)

Post-processing on the converted pack:
  - baked lights (spec finish.hide_after_bake_roles) and replaced hand lightmaps
    -> visible: false (the bake provides their glow)
  - checks every LM_ part has a 'lightmap' light
  - appends the VLM_Sync table so lightmaps follow GLF light colours
    (vlm_runtime.vbs, already in the script from the derive step)
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[2]
SPEC = Path(__file__).resolve().parent / "spec.yaml"
DEFAULT_VPINBALL = "/Applications/VPinballX_BGFX.app/Contents/MacOS/VPinballX_BGFX"


def die(msg):
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def load_json(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def save_json(p, d):
    with open(p, "w", encoding="utf-8") as f:
        json.dump(d, f, indent=2, ensure_ascii=False)


def copy_companions(spec, dest):
    """DMD folder, backglass, ini: things the table loads from next to its pack."""
    done = []
    for name in spec.get("finish", {}).get("companion_files", []):
        src = ROOT / name
        if not src.exists():
            done.append(f"WARNING: companion {name} not found")
            continue
        dst = dest / name
        if src.is_dir():
            shutil.copytree(src, dst, dirs_exist_ok=True)
        else:
            shutil.copy2(src, dst)
        done.append(f"copied {name} next to the pack")
    return done


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--play", action="store_true")
    a = ap.parse_args()

    spec = yaml.safe_load(SPEC.read_text())
    build = ROOT / spec["build_dir"]
    resolved = load_json(build / "resolved.json")
    vlm_vpx = build / f"{spec['vpx_name']} - VLM.vpx"
    if not vlm_vpx.exists():
        die(f"{vlm_vpx.relative_to(ROOT)} not found: run VLM's Batch / Export first")
    exe = os.environ.get("VPINBALL", DEFAULT_VPINBALL)

    out = build / "out" / spec["pack"]
    if out.exists():
        shutil.rmtree(out)
    out.mkdir(parents=True)                     # -Convert needs an existing folder for folder-pack mode
    r = subprocess.run([exe, "-Convert", str(vlm_vpx), str(out)])
    if r.returncode != 0 or not (out / "table.json").exists():
        die(f"-Convert to pack failed ({r.returncode})")
    log = [f"converted {vlm_vpx.name} -> {out.relative_to(ROOT)}/"]
    log += copy_companions(spec, out.parent)

    parts = {}
    for p in (out / "parts").glob("*.json"):
        d = load_json(p)
        parts[d.get("name", p.stem)] = (p, d)

    # 1. hide baked lights + replaced hand lightmaps
    fin = spec.get("finish", {})
    roles = set(fin.get("hide_after_bake_roles", []))
    to_hide = {n for n, L in resolved["lights"].items() if L["role"] in roles}
    rx = [re.compile(x) for x in fin.get("hide_after_bake_parts", [])]
    to_hide |= {n for n in parts if any(r.search(n) for r in rx)}
    n_hidden = 0
    for n in sorted(to_hide):
        if n not in parts:
            log.append(f"WARNING: {n} not found in the baked pack")
            continue
        p, d = parts[n]
        if d.get("visible", False):
            d["visible"] = False
            save_json(p, d)
            n_hidden += 1
    log.append(f"set visible:false on {n_hidden} baked lights / replaced lightmaps")

    # 1b. field overrides on baked parts (e.g. gates whose bracket is now a baked library part:
    #     show_bracket false, the wire stays a live VPX part until movables are baked)
    for n, fields in (fin.get("part_overrides_after_bake") or {}).items():
        if n not in parts:
            log.append(f"WARNING: override target {n} not found in the baked pack")
            continue
        p, d = parts[n]
        for k, v in fields.items():
            if k not in d:
                die(f"{n}: field '{k}' not in the pack JSON")
            d[k] = v
        save_json(p, d)
        log.append(f"{n}: {fields}")

    # 2. lightmap bindings
    lms = {n: d for n, (p, d) in parts.items() if n.startswith("LM_") and d.get("$type") == "primitive"}
    unbound = sorted(n for n, d in lms.items() if not d.get("lightmap"))
    log.append(f"{len(lms)} lightmap parts, {len(unbound)} without a 'lightmap' light")
    for n in unbound:
        log.append(f"WARNING: {n} has no lightmap binding (never driven)")

    # 3. Refresh the runtime block from scripts/vlm/vlm_runtime.vbs (so runtime
    #    fixes don't need a new bake), then the VLM_Sync table after VLM's arrays.
    script = out / "script.vbs"
    s = script.read_text(encoding="utf-8")
    rt_marker = "'  ZVLM: VPX Light Mapper runtime"
    arr_marker = "' VLM  Arrays - Start"
    a0, a1 = s.find(rt_marker), s.find(arr_marker)
    if a0 < 0 or a1 < a0:
        die("runtime block or VLM arrays not found in the baked script")
    a0 = s.rfind("\n'****", 0, a0)                  # start of the block's banner
    s = s[:a0] + "\n" + (ROOT / spec["runtime_vbs"]).read_text(encoding="utf-8").strip("\n") + "\n" + s[a1:]
    log.append("refreshed the VLM runtime block from " + spec["runtime_vbs"])
    arrays = sorted(set(re.findall(r"^Dim (BL_\w+):", s, re.M)))
    light_col = resolved["blender"]["light_collections"]
    entries = []
    for n, L in sorted(resolved["lights"].items()):
        c = light_col.get(L["role"])
        if not c:
            continue
        arr = f"BL_{c}_{n}"
        if arr in arrays:
            entries.append(f"VLM_Add {n}, {arr}, {1 if L['rgb'] else 0}")
    block = "\n' VLM sync table (vlm_finish.py)\n" + "\n".join(entries) + "\n"
    script.write_text(s.rstrip("\n") + "\n" + block, encoding="utf-8")
    log.append(f"VLM_Sync: {len(entries)} lights bound to their lightmap arrays ({len(arrays)} BL_ arrays in the script)")

    report = ["# VLM finish report", "", *[f"- {x}" for x in log], ""]
    (build / "finish-report.md").write_text("\n".join(report), encoding="utf-8")
    print("\n".join(log))

    if a.play:
        subprocess.run([exe, "-Play", str(out)])


if __name__ == "__main__":
    main()
