#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "pyyaml",
# ]
# ///
"""
VLM pipeline, step 3: turn VLM's exported table into a playable baked pack.

    uv run scripts/vlm/vlm_finish.py            # convert + post-process (or just the script, see below)
    uv run scripts/vlm/vlm_finish.py --play     # ...then launch it in VPinball
    uv run scripts/vlm/vlm_finish.py --edit     # ...then open it in VPinball with -LiveEdit
    uv run scripts/vlm/vlm_finish.py --full     # always convert again
    uv run scripts/vlm/vlm_finish.py --no-concat  # use table/script.vbs as it is

The baked pack's script is always rebuilt from the current game script: grunt
concat:vpx, spec.script_patches and vlm_runtime.vbs (as derive does), then the
arrays block VLM's export wrote, then the code this step adds. So a script
change needs no new bake and no new derive. The pack itself is only converted
again when the VLM export, spec.yaml, resolved.json or this file is newer than
it (or with --full); otherwise only script.vbs is rewritten.

Input:  build/vlm/<vpx_name> - VLM.vpx   (written by VLM's Export next to the .blend)
Output: build/vlm/out/<pack>/            (baked pack; the source pack is untouched)
        build/vlm/finish-report.md       (checkpoint 4)

Every run (script-only runs too): spec finish.physics_only_parts (invisible walls and
lids) are copied from the source pack, so a new or changed one needs no new bake.
So are the parts of finish.unbaked_parts (VR cabinet, room, DMD) with their meshes,
images and materials: new cabinet art needs no new derive or export.

Post-processing on the converted pack:
  - baked lights (spec finish.hide_after_bake_roles) and replaced hand lightmaps
    -> visible: false (the bake provides their glow)
  - checks every LM_ part has a 'lightmap' light
  - appends the VLM_Sync table so lightmaps follow GLF light colours
    (vlm_runtime.vbs, appended to the game script as in the derive step)
  - movables (spec blender.movables): script code that copies each VPX object's
    motion onto its baked BP_ array, and the starting visibility of parts that
    are hidden at rest (stretched sling rubbers)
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

from vlm_script import arrays_block, concat_script, patch_script_text, write_linemap

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts" / "psc" / "src"))
from psc.table import dump_json  # noqa: E402
SPEC = Path(__file__).resolve().parent / "spec.yaml"
DEFAULT_VPINBALL = "/Applications/VPinballX_BGFX.app/Contents/MacOS/VPinballX_BGFX"


def die(msg):
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def load_json(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def save_json(p, d):
    # The text VPX itself would write (json.dump prints some numbers differently)
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write(dump_json(d))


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


def bp_arrays(script):
    """{array name: [part names]} for VLM's BP_ arrays (lines may continue with '_')."""
    out = {}
    for m in re.finditer(r"^Dim (BP_\w+):\s*\1\s*=\s*Array\(((?:[^)]|\n)*?)\)", script, re.M):
        items = re.sub(r"_\s*\n\s*", " ", m.group(2))
        out[m.group(1)] = [x.strip() for x in items.split(",") if x.strip()]
    return out


def export_name(name):
    """VLM's name mangling for exported parts (vlm_export.export_name)."""
    return re.sub(r"[ .\-]", "_", name)


ANIMATE_EXPR = {            # motion -> (property set on the baked parts, value read from the driver)
    "flipper": ("RotZ", "{d}.CurrentAngle"),
    "spinner": ("RotX", "-{d}.CurrentAngle"),
    "trigger": ("TransZ", "{d}.CurrentAnimOffset"),
    "ring": ("TransZ", "{d}.CurrentRingOffset"),
}


def movables_code(movables, script, src_parts_dir, parts):
    """Script for the baked movables. Returns (new script, code block, log lines, parts to hide)."""
    log, subs, polls, hide = [], [], [], []
    rest = {}                       # part name -> {pack JSON field: value} at rest
    arrays = bp_arrays(script)
    for mv in movables.get("parts", []):
        arr = "BP_" + export_name(mv["name"])
        d, motion = mv["driver"], mv["motion"]
        if arr not in arrays:
            log.append(f"WARNING: movable {mv['name']}: {arr} not in the baked script (not baked?), no code written")
            continue
        drv = load_json(src_parts_dir / f"{d}.json") if (src_parts_dir / f"{d}.json").exists() else {}
        if motion in ANIMATE_EXPR or motion == "gate":
            if motion == "gate":            # Gate::Render: RotateX(two_way ? angle : -angle)
                prop, expr = "RotX", ("{d}.CurrentAngle" if drv.get("two_way") else "-{d}.CurrentAngle")
            else:
                prop, expr = ANIMATE_EXPR[motion]
            if motion == "ring" and mv.get("travel_vpu"):
                # VPX drops its ring by ring_drop_offset + height_scale/2 (~47 mm here, below the
                # playfield); scale the offset so the library ring travels like a real one.
                limit = drv.get("ring_drop_offset", 0.0) + 0.5 * drv.get("height_scale", 0.0)
                if limit > 0:
                    expr += f" * {mv['travel_vpu'] / limit:.4f}"
            sub = f"VLM_Mv_{export_name(mv['name'])}"
            body = f"\tDim v, x : v = {expr.format(d=d)}\n\tFor Each x In {arr} : x.{prop} = v : Next\n"
            if mv.get("back_split"):
                # The flap's back faces were baked turned over (prep: _split_back): RotX 180 at
                # rest puts them back, and they turn with the front from there.
                arr_b = "BP_" + export_name(mv["name"] + "B")
                if arr_b in arrays and prop == "RotX":
                    body += f"\tFor Each x In {arr_b} : x.RotX = 180 + v : Next\n"
                    for n in arrays[arr_b]:
                        rest[n] = {"prim_rot1_x": 180.0}
                    log.append(f"movable {mv['name']}: back faces {arr_b} follow at +180")
                else:
                    log.append(f"WARNING: movable {mv['name']}: back_split but no {arr_b} (or not a RotX motion)")
            subs.append(f"Sub {sub}\n{body}End Sub")
            hook = re.compile(rf"^([ \t]*Sub[ \t]+{re.escape(d)}_Animate\b[^\r\n':]*)$", re.M | re.I)
            if len(hook.findall(script)) == 1:
                script = hook.sub(lambda m: f"{m.group(1)} : {sub}", script)
                log.append(f"movable {mv['name']}: {motion}, called from the existing {d}_Animate")
            elif not hook.findall(script):
                subs.append(f"Sub {d}_Animate : {sub} : End Sub")
                log.append(f"movable {mv['name']}: {motion}, {d}_Animate")
            else:
                die(f"{d}_Animate is defined more than once")
        elif motion in ("transy", "droptarget"):
            props = ["TransY"] if motion == "transy" else ["TransZ", "RotX", "RotY"]
            for prop in props:
                i = len(polls)
                polls.append(f"\tv = {d}.{prop}\n\tIf v <> VLM_MvLast({i}) Then\n\t\tVLM_MvLast({i}) = v\n"
                             f"\t\tFor Each x In {arr} : x.{prop} = v : Next\n\tEnd If")
            log.append(f"movable {mv['name']}: {', '.join(props)} of {d}, every frame")
        elif motion == "visible":
            rx = re.compile(rf"\b{re.escape(d)}\.Visible\s*=\s*([^:\r\n']+?)\s*(?=$|:|')", re.M | re.I)
            script, n = rx.subn(lambda m: f"VLM_SetVis {arr}, {m.group(1)}", script)
            log.append(f"movable {mv['name']}: {n} '{d}.Visible =' line(s) now set {arr}")
            if n == 0:
                log.append(f"WARNING: movable {mv['name']}: no '{d}.Visible =' in the script, it never shows")
            if not drv.get("visible", True):
                hide += arrays[arr]
        else:
            die(f"movable {mv['name']}: unknown motion '{motion}'")
    block = ["", "' VLM movables (vlm_finish.py): baked moving parts follow their VPX objects", *subs]
    if polls:
        block += [f"Dim VLM_MvLast({len(polls) - 1})", "Sub VLM_MvPollSub", "\tDim v, x", *polls, "End Sub",
                  'Set VLM_MvPoll = GetRef("VLM_MvPollSub")']
    return script, "\n".join(block) + "\n", log, hide, rest


def convert_steps(spec, resolved, out, parts, log):
    """Pack edits after a conversion (steps 1-2). A script-only run keeps them from the last one."""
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
        # walls: visible is only the top; their sides stayed drawn (the old inlane guides' outline)
        changed = False
        for k in ("visible", "side_visible"):
            if d.get(k, False):
                d[k] = False
                changed = True
        if changed:
            save_json(p, d)
            n_hidden += 1
    log.append(f"set visible:false (and side_visible:false on walls) on {n_hidden} baked lights / replaced parts")

    # 1a. guide walls drawn in the bake as wire guides: hide the wall's visual, keep its collision
    for it in (resolved["blender"].get("wire_guides") or []):
        n = it["wall"]
        if n not in parts:
            log.append(f"WARNING: wire guide wall {n} not found in the baked pack")
            continue
        p, d = parts[n]
        d["visible"] = False
        d["side_visible"] = False
        save_json(p, d)
        log.append(f"{n}: visual hidden (drawn as a wire guide in the bake)")

    # 1a'. playfield reflections (spec finish.reflections): reflection_enabled on each bake (BM_<bake>)
    #      and every lightmap of it (LM_<coll>_<light>_<bake>), so the reflection shows the GI-lit part
    #      and not only its room-lit base. Patterns match the bake name (no BM_ prefix); `disable` wins
    #      over `enable`; anything unmatched gets `default`. Explicit overrides (1b, 1b') still apply after this.
    refl = fin.get("reflections")
    if refl:
        r_on = [re.compile(x) for x in refl.get("enable", [])]
        r_off = [re.compile(x) for x in refl.get("disable", [])]
        bakes = sorted((n[3:] for n in parts if n.startswith("BM_")), key=len, reverse=True)
        def wanted(b):
            if any(r.search(b) for r in r_off):
                return False
            if any(r.search(b) for r in r_on):
                return True
            return bool(refl.get("default", False))
        state = {b: wanted(b) for b in bakes}
        r_lm_off = [re.compile(x) for x in refl.get("disable_lightmaps", [])]   # full LM_ names
        n_bm = n_lm = 0
        for n in sorted(parts):
            if n.startswith("BM_"):
                b = n[3:]
            elif n.startswith("LM_"):
                b = next((b for b in bakes if n.endswith("_" + b)), None)   # longest bake name first
                if b is None:
                    continue
            else:
                continue
            want = state[b] and not (n.startswith("LM_") and any(r.search(n) for r in r_lm_off))
            p, d = parts[n]
            if "reflection_enabled" not in d:
                die(f"{n}: field 'reflection_enabled' not in the pack JSON")
            if d["reflection_enabled"] != want:
                d["reflection_enabled"] = want
                save_json(p, d)
            if want:
                n_bm += n.startswith("BM_")
                n_lm += n.startswith("LM_")
        off = sorted(b for b, v in state.items() if not v)
        log.append(f"reflections: on for {n_bm} of {len(bakes)} bakes and {n_lm} of their lightmaps;"
                   f" off: {', '.join(off) or 'none'}")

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

    # 1b-mat. VPX materials added to the pack (spec finish.materials): a copy of `like` with fields changed;
    #      brightness scales its base colour (an unlit bake is drawn at 2 x base colour, so 0x7F7F7F is 1 and
    #      0xFFFFFF is 2). E.g. the clear ramp's own brightness. Before the overrides that assign them.
    for name, fields in (fin.get("materials") or {}).items():
        fields = dict(fields)
        base = fields.pop("like")
        bp = out / "materials" / f"{base}.json"
        if not bp.exists():
            die(f"finish.materials: {name}: no material {base} in the baked pack")
        d = load_json(bp)
        if "brightness" in fields:
            f = float(fields.pop("brightness"))
            if not 0 <= f <= 2:
                die(f"finish.materials: {name}: brightness {f} is outside 0 to 2")
            c = d["base_color"]
            rgb = [min(255, round(((c >> s) & 255) * f)) for s in (0, 8, 16)]
            fields["base_color"] = rgb[0] | rgb[1] << 8 | rgb[2] << 16
        for k, v in fields.items():
            if k not in d:
                die(f"finish.materials: {name}: field '{k}' not in the pack JSON")
            d[k] = v
        save_json(out / "materials" / f"{name}.json", d)
        tp = out / "table.json"
        td = load_json(tp)
        if name not in td["materials"]:
            td["materials"].append(name)
            save_json(tp, td)
        log.append(f"material {name}: {base} with {fields}")

    # 1b'. the same, by regex on the part name (e.g. the playfield reflection probe on BM_Playfield)
    for pat, fields in (fin.get("part_overrides_regex_after_bake") or {}).items():
        rx_o = re.compile(pat)
        hits = sorted(n for n in parts if rx_o.search(n))
        if not hits:
            log.append(f"WARNING: no part matches override pattern {pat}")
            continue
        for n in hits:
            p, d = parts[n]
            for k, v in fields.items():
                if k not in d:
                    die(f"{n}: field '{k}' not in the pack JSON")
                d[k] = v
            save_json(p, d)
        log.append(f"{pat}: {fields} on {len(hits)} part(s)" + (f" ({', '.join(hits)})" if len(hits) <= 8 else ""))

    # 1b''. render probes added to the pack (spec finish.render_probes), e.g. a refraction probe for a
    #       clear ramp baked mostly transparent. Fields as in renderprobes/*.json; type 1 = refraction
    #       (screen space transparency), 0 = plane reflection. Before the probe exists a part naming it
    #       gets no refraction, so this runs before anything checks the parts.
    rps = fin.get("render_probes") or {}
    if rps:
        tp = out / "table.json"
        td = load_json(tp)
        names = td.setdefault("renderprobes", [])
        (out / "renderprobes").mkdir(exist_ok=True)
        for name, fields in rps.items():
            d = {"$type": "renderprobe", "type": 1, "roughness": 0,
                 "reflection_plane": {"x": 0.0, "y": 0.0, "z": 1.0, "w": 0.0},
                 "reflection_mode": 5, "disable_light_reflection": True}
            d.update(fields or {})
            save_json(out / "renderprobes" / f"{name}.json", d)
            if name not in names:
                names.append(name)
            log.append(f"render probe '{name}': {fields}")
        save_json(tp, td)

    # 1c. table.json overrides (e.g. the tone mapper)
    tov = fin.get("table_overrides") or {}
    if tov:
        tp = out / "table.json"
        td = load_json(tp)
        for k, v in tov.items():
            if k not in td:
                die(f"table.json: field '{k}' not in the pack JSON")
            td[k] = v
        save_json(tp, td)
        log.append(f"table.json: {tov}")

    # 1d. room light for raytraced ball shadows on the base bake (spec finish.room_shadow_light).
    #     VPX casts a ball shadow on a primitive only from the light named in its 'lightmap' field;
    #     the table's own room light (table.json light_*) casts none. The base bake (BM_) is lit by the
    #     room HDRI, so this invisible light stands in for it: position, height and softness fitted to
    #     Blender renders of a ball in the room-only scene (vlm_shadow_test.py + shadow_fit.py).
    rsl = fin.get("room_shadow_light")
    if rsl:
        name = rsl.get("name", "RoomLight")
        tmpl = rsl.get("template")
        if tmpl not in parts:
            die(f"room_shadow_light: template light {tmpl} not in the baked pack")
        d = json.loads(json.dumps(parts[tmpl][1]))
        if d.get("$type") != "light":
            die(f"room_shadow_light: template {tmpl} is not a light")
        x, y = float(rsl["x"]), float(rsl["y"])
        dx, dy = x - d["center"]["x"], y - d["center"]["y"]
        d["center"] = {"x": x, "y": y}
        for dp in d.get("dragpoints", []):
            dp["center"] = {"x": dp["center"]["x"] + dx, "y": dp["center"]["y"] + dy}
        # Softness: VPX uses 'light_radius' where the build knows it, else 0.45 x mesh_radius for a
        # bulb light (10 VPU for a classic light), so set both ways.
        fields = {
            "height": float(rsl["height"]), "surface": "", "bulb_light": True, "show_bulb_mesh": False,
            "static_bulb_mesh": False, "mesh_radius": float(rsl["light_radius"]) / 0.45,
            "shadows": 1, "visible": False, "show_reflection_on_ball": False, "intensity": 0.1,
            "state": 1.0, "blink_pattern": "", "timer_enabled": False, "fader": 0,
            "named_layer": "VLM_Visuals", "part_group": "",
        }
        if "light_radius" in d:
            fields["light_radius"] = float(rsl["light_radius"])
        for k, v in fields.items():
            if k in d:
                d[k] = v
        lp = out / "parts" / f"{name}.json"
        save_json(lp, d)
        parts[name] = (lp, d)
        tp = out / "table.json"
        td = load_json(tp)
        if name not in td["parts"]:
            td["parts"].append(name)
            save_json(tp, td)
        rx_l = re.compile(rsl["parts"])
        bound = sorted(n for n in parts if rx_l.search(n) and parts[n][1].get("$type") == "primitive")
        for n in bound:
            pp, pd = parts[n]
            pd["lightmap"] = name
            save_json(pp, pd)
        log.append(f"{name}: shadow light at ({x:.0f}, {y:.0f}, {rsl['height']}), radius {rsl['light_radius']}"
                   f" (from {tmpl}); lightmap of {', '.join(bound) or 'NOTHING'}")

    # 2. lightmap bindings
    lms = {n: d for n, (p, d) in parts.items() if n.startswith("LM_") and d.get("$type") == "primitive"}
    unbound = sorted(n for n, d in lms.items() if not d.get("lightmap"))
    log.append(f"{len(lms)} lightmap parts, {len(unbound)} without a 'lightmap' light")
    for n in unbound:
        log.append(f"WARNING: {n} has no lightmap binding (never driven)")


def copy_physics_only_parts(spec, out, parts):
    """Copy spec finish.physics_only_parts from the source pack into the baked pack (every run).

    A part added to the source pack after the last derive is not in VLM's export. Invisible
    physics parts need nothing baked, so they are copied over as they are, and kept in sync.
    table.json keeps its mtime: it marks when the pack was converted (see main).
    """
    names = (spec.get("finish") or {}).get("physics_only_parts") or []
    if not names:
        return []
    src_parts = ROOT / spec["pack"] / "parts"
    tp = out / "table.json"
    td = load_json(tp)
    added, updated = [], []
    for name in names:
        sp = src_parts / f"{name}.json"
        if not sp.exists():
            die(f"finish.physics_only_parts: {name} not in the source pack")
        d = load_json(sp)
        if d.get("visible", True) or d.get("side_visible", False):
            die(f"finish.physics_only_parts: {name} is visible in the source pack (only invisible parts can skip the bake)")
        group = d.get("part_group")
        if group and not (out / "parts" / f"{group}.json").exists():
            die(f"finish.physics_only_parts: {name}'s part group {group} is not in the baked pack")
        dp = out / "parts" / f"{name}.json"
        if not dp.exists():
            added.append(name)
        elif load_json(dp) != d:
            updated.append(name)
        else:
            continue
        shutil.copyfile(sp, dp)
        parts[name] = (dp, d)
    missing = [n for n in names if n not in td["parts"]]
    if missing:
        st = tp.stat()
        td["parts"].extend(missing)
        save_json(tp, td)
        os.utime(tp, (st.st_atime, st.st_mtime))
    log = []
    if added or missing:
        log.append("physics-only parts added from the source pack: " + ", ".join(sorted(set(added) | set(missing))))
    if updated:
        log.append("physics-only parts updated from the source pack: " + ", ".join(updated))
    if not log:
        log.append(f"physics-only parts: {len(names)} already current")
    return log


def copy_unbaked_parts(spec, out, parts):
    """Copy the parts of spec finish.unbaked_parts from the source pack into the baked pack (every run),
    with the meshes, images and materials they use, and the listed collections.

    The VR cabinet and room are live VPX parts that Blender leaves out, so the export holds only an old
    copy of them. Every part copied here must be left out of the bake (blender.exclude_objects), or this
    would draw it a second time over its baked version. Files are compared by content. table.json keeps
    its mtime: it marks when the pack was converted (see main).
    """
    cfg = (spec.get("finish") or {}).get("unbaked_parts") or {}
    if not cfg:
        return []
    src = ROOT / spec["pack"]
    rx = [re.compile(x) for x in cfg["parts"]]
    excluded = [re.compile(x) for x in spec["blender"]["exclude_objects"]]
    names = sorted(p.stem for p in (src / "parts").glob("*.json") if any(r.search(p.stem) for r in rx))
    tp = out / "table.json"
    td = load_json(tp)
    changed, listed = [], False

    def sync(sp, dp):
        if dp.exists() and dp.read_bytes() == sp.read_bytes():
            return
        dp.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(sp, dp)
        changed.append(f"{dp.parent.name}/{dp.name}")

    def asset(folder, name, user):
        """An image or material: <name>.json + data file. VPX names ignore case, files on disk may not."""
        found = [p for p in (src / folder).iterdir() if p.stem.lower() == name.lower()]
        if not found:
            die(f"finish.unbaked_parts: {user} uses {folder}/{name}, which is not in the source pack")
        # the same image in another format (say .webp redone as .png) replaces the old file
        for old in (out / folder).iterdir():
            if old.stem.lower() == name.lower() and old.name not in {p.name for p in found}:
                old.unlink()
                changed.append(f"{folder}/{old.name} (removed)")
        for p in found:
            sync(p, out / folder / p.name)

    images, materials = {}, {}
    for name in names:
        sp = src / "parts" / f"{name}.json"
        d = load_json(sp)
        if d["$type"] != "partgroup" and not any(r.search(name) for r in excluded):
            die(f"finish.unbaked_parts: {name} is not in blender.exclude_objects, so it may be baked")
        group = d.get("part_group")
        if group and group not in names and not (out / "parts" / f"{group}.json").exists():
            die(f"finish.unbaked_parts: {name}'s part group {group} is not in the baked pack")
        dp = out / "parts" / f"{name}.json"
        # compare the values: the exporter may write the same part with another layout
        if not dp.exists() or load_json(dp) != d:
            shutil.copyfile(sp, dp)
            changed.append(f"parts/{name}.json")
        parts[name] = (dp, d)
        if d.get("mesh"):
            sync(src / d["mesh"], out / d["mesh"])
        for k in ("image", "image_b", "normal_map"):
            if d.get(k):
                images.setdefault(d[k], name)
        if d.get("material"):
            materials.setdefault(d["material"], name)
        if name not in td["parts"]:
            td["parts"].append(name)
            listed = True
    for n, user in sorted(images.items()):
        asset("images", n, user)
    for n, user in sorted(materials.items()):
        asset("materials", n, user)
        if n.lower() not in {m.lower() for m in td["materials"]}:
            td["materials"].append(n)
            listed = True
    for n in cfg.get("collections", []):
        cp = src / "collections" / f"{n}.json"
        gone = [x for x in load_json(cp)["parts"] if not (out / "parts" / f"{x}.json").exists()]
        if gone:
            die(f"finish.unbaked_parts: collection {n} holds parts that are not in the baked pack: {', '.join(gone)}")
        sync(cp, out / "collections" / cp.name)
    if listed:
        st = tp.stat()
        save_json(tp, td)
        os.utime(tp, (st.st_atime, st.st_mtime))

    log = [f"unbaked parts (VR cabinet, room, DMD): {len(names)} checked, "
           + (f"updated from the source pack: {', '.join(changed)}" if changed else "all current")]
    stale = sorted(n for n in parts if any(r.search(n) for r in rx) and n not in names)
    if stale:
        log.append("WARNING: no longer in the source pack, still in the baked one until the next derive: " + ", ".join(stale))
    return log


def main():
    ap = argparse.ArgumentParser()
    launch = ap.add_mutually_exclusive_group()
    launch.add_argument("--play", action="store_true", help="launch the pack in VPinball (-Play)")
    launch.add_argument("--edit", action="store_true", help="open the pack in VPinball's live editor (-LiveEdit)")
    ap.add_argument("--full", action="store_true", help="convert the VLM export again even if the pack is current")
    ap.add_argument("--no-concat", action="store_true", help="use <pack>/script.vbs as it is (no grunt concat:vpx)")
    a = ap.parse_args()

    spec = yaml.safe_load(SPEC.read_text())
    build = ROOT / spec["build_dir"]
    resolved = load_json(build / "resolved.json")
    vlm_vpx = build / f"{spec['vpx_name']} - VLM.vpx"
    if not vlm_vpx.exists():
        die(f"{vlm_vpx.relative_to(ROOT)} not found: run VLM's Batch / Export first")
    exe = os.environ.get("VPINBALL", DEFAULT_VPINBALL)

    out = build / "out" / spec["pack"]
    script = out / "script.vbs"

    # Convert again only when something the conversion uses is newer than the pack.
    # out/table.json keeps its conversion time: a script-only run does not write it.
    mtime = lambda p: p.stat().st_mtime if p.exists() else 0
    inputs = [vlm_vpx, SPEC, build / "resolved.json", Path(__file__)]
    stale = [p.name for p in inputs if mtime(p) > mtime(out / "table.json")]
    convert = a.full or not script.exists() or bool(stale)

    if not a.no_concat:
        concat_script(spec["pack"])
    game_script = (ROOT / spec["pack"] / "script.vbs").read_text(encoding="utf-8")

    if convert:
        if out.exists():
            shutil.rmtree(out)
        out.mkdir(parents=True)                     # -Convert needs an existing folder for folder-pack mode
        r = subprocess.run([exe, "-Convert", str(vlm_vpx), str(out)])
        if r.returncode != 0 or not (out / "table.json").exists():
            die(f"-Convert to pack failed ({r.returncode})")
        log = [f"converted {vlm_vpx.name} -> {out.relative_to(ROOT)}/"
               + (f" ({', '.join(stale)} newer than the pack)" if stale and not a.full else "")]
    else:
        log = [f"{out.relative_to(ROOT)}/ is current: script only (--full converts again)"]
    log += copy_companions(spec, out.parent)

    # VLM's arrays: from the export just converted, or from the baked script (finish
    # only ever adds code after them)
    vlm_arrays = arrays_block(script.read_text(encoding="utf-8"), str(script.relative_to(ROOT)))

    parts = {}
    for p in (out / "parts").glob("*.json"):
        d = load_json(p)
        parts[d.get("name", p.stem)] = (p, d)

    if convert:
        convert_steps(spec, resolved, out, parts, log)
    log += copy_physics_only_parts(spec, out, parts)
    log += copy_unbaked_parts(spec, out, parts)

    fin = spec.get("finish", {})

    # 3. The script: the current game script patched as derive does (with the current
    #    vlm_runtime.vbs), VLM's arrays, then the VLM_Sync table.
    s = patch_script_text(game_script, spec.get("script_patches", []), spec.get("runtime_vbs"))
    s = s.rstrip("\n") + "\n" + vlm_arrays
    log.append(f"script: {spec['pack']}/script.vbs + {len(spec.get('script_patches', []))} script patches"
               f" + {spec.get('runtime_vbs')} + VLM's arrays")
    arrays = sorted(set(re.findall(r"^Dim (BL_\w+):", s, re.M)))
    light_col = resolved["blender"]["light_collections"]
    entries = []
    desat = [(re.compile(k), v) for k, v in (fin.get("sync_desaturate") or {}).items()]
    for n, L in sorted(resolved["lights"].items()):
        c = light_col.get(L["role"])
        if not c:
            continue
        arr = f"BL_{c}_{n}"
        if arr in arrays:
            mode = 1 if L["rgb"] else 0
            if L["rgb"]:
                # mode 1 + s: light colour moved s of the way to white (finish.sync_desaturate)
                sd = next((v for r, v in desat if r.search(n)), 0.0)
                mode = round(1 + sd, 3) if sd else 1
            entries.append(f"VLM_Add {n}, {arr}, {mode}")
    block = "\n' VLM sync table (vlm_finish.py)\n" + "\n".join(entries) + "\n"
    log.append(f"VLM_Sync: {len(entries)} lights bound to their lightmap arrays ({len(arrays)} BL_ arrays in the script)")

    # 4. movables: motion code + parts hidden at rest
    movables = resolved["blender"].get("movables") or {}
    if movables.get("enabled"):
        s, mv_block, mv_log, mv_hide, mv_rest = movables_code(movables, s, Path(resolved["pack_dir"]) / "parts", parts)
        for name, fields in mv_rest.items():
            if name not in parts:
                log.append(f"WARNING: movable part {name} not found in the baked pack")
                continue
            p, d = parts[name]
            for k, v in fields.items():
                if k not in d:
                    die(f"{name}: field '{k}' not in the pack JSON")
                d[k] = v
            save_json(p, d)
        if mv_rest:
            log.append(f"movables: rest rotation set on {len(mv_rest)} turned-over part(s)")
        block += mv_block
        log += mv_log
        n = 0
        for name in mv_hide:
            if name in parts:
                p, d = parts[name]
                if d.get("visible", True):
                    d["visible"] = False
                    save_json(p, d)
                    n += 1
            else:
                log.append(f"WARNING: movable part {name} not found in the baked pack")
        log.append(f"movables: {n} baked part(s) hidden at rest")
    # 5. parts the table script itself turns on at start (Flupper's InitFlasher sets its lit domes
    #    and flares visible), so visible:false in the pack is not enough: hide them after init.
    rx = [re.compile(x) for x in fin.get("script_hide_parts", [])]
    sh = sorted(n for n in parts if any(r.search(n) for r in rx))
    if sh:
        block += "\n' Hidden after the table's own init (vlm_finish.py: finish.script_hide_parts)\n"
        block += "".join(f"{n}.Visible = 0\n" for n in sh)
        log.append("hidden by script after init: " + ", ".join(sh))
    final = s.rstrip("\n") + "\n" + block
    script.write_text(final, encoding="utf-8")
    log.append(write_linemap(final, game_script, spec["pack"], spec.get("runtime_vbs"), script,
                             ROOT / "scripts" / "dest" / "vlm-script.vbs.linemap.json"))

    report = ["# VLM finish report", "", *[f"- {x}" for x in log], ""]
    (build / "finish-report.md").write_text("\n".join(report), encoding="utf-8")
    print("\n".join(log))

    if a.play or a.edit:
        switch = "-Play" if a.play else "-LiveEdit"
        # through scripts/vpinball.js, which rewrites VPX's script errors to point at scripts/src
        node = shutil.which("node")
        if node:
            subprocess.run([node, str(ROOT / "scripts" / "vpinball.js"), switch, str(out)], env={**os.environ, "VPINBALL": exe})
        else:
            subprocess.run([exe, switch, str(out)])


if __name__ == "__main__":
    main()
