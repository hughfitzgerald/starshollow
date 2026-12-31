#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "pyyaml",
# ]
# ///
"""
VLM pipeline, last step: turn VLM's export into the baked layer (table-vlm/), which is committed.

    uv run scripts/vlm/vlm_finish.py

Run it after a bake, or after changing the finish section of spec.yaml. It needs the files of the
last derive and export (build/vlm/), so it runs where the bake was made. Then play the result with
npm run vlm-play, which puts the layer on top of table/ (vlm_assemble.py).

Input:  build/vlm/<pack> - VLM/    VLM's export, a table pack (written next to the .blend)
        build/vlm/src/<pack>/      the pack VLM imported (derive)
        build/vlm/resolved.json    derive's decisions
Output: table-vlm/                 see vlm_layer.py
        build/vlm/finish-report.md (checkpoint 4)

The layer is the difference between the export and the pack VLM imported, plus derive's own
changes, plus the finish section of the spec:
  - baked lights (hide_after_bake_roles) and parts replaced in the bake -> visible: false
  - reflections, materials, render probes, field overrides, the room's shadow light
  - vlm.vbs: VLM's arrays, the VLM_Sync table so lightmaps follow the lights' colours, and the code
    that moves the baked moving parts with their VPX objects (blender.movables)
"""

import json
import re
import sys

import yaml

from vlm_layer import FOLDERS, GROUPS, LISTS, ROOT, Layer, die, read_docs, read_json
from vlm_script import arrays_block

SPEC = ROOT / "scripts" / "vlm" / "spec.yaml"

# What VLM's exporter changes on the table's own parts. Anything else that differs means the export
# and the derived pack don't belong together.
EXPORTER_FIELDS = {"visible", "side_visible", "cap_visible", "base_visible", "ring_visible", "skirt_visible",
                   "show_bracket", "bulb_light", "show_bulb_mesh", "height"}


def export_name(name):
    """VLM's name mangling for exported parts (vlm_export.export_name)."""
    return re.sub(r"[ .\-]", "_", name)


def read_export(export, derived, layer, log):
    """The bake's own files, and what the exporter changed on the table's parts."""
    for rel in (p.relative_to(export) for folder in FOLDERS for p in sorted((export / folder).glob("*"))):
        if rel.name.startswith(".") or (derived / rel).exists() or rel.suffix == ".json" and rel.parts[0] in LISTS:
            continue
        if rel.suffix == ".json":
            d = read_json(export / rel)
            if "import_path" in d:                      # a path on this computer: keep the file name
                d["import_path"] = d["import_path"].replace("\\", "/").rsplit("/", 1)[-1]
            layer.files[rel.as_posix()] = d
        else:
            layer.files[rel.as_posix()] = export / rel
    td = read_json(export / "table.json")
    for folder in LISTS:
        was, now = read_docs(derived / folder), read_docs(export / folder)
        new = {n: d for n, d in now.items() if n not in was}
        order = {n: i for i, n in enumerate(td.get(folder, []))}
        getattr(layer, folder).update(sorted(new.items(), key=lambda x: order.get(x[0], len(order))))
        if folder != "parts":
            continue
        n = 0
        for name, d in now.items():
            if name not in was or d == was[name]:
                continue
            fields = {k for k in {*d, *was[name]} if d.get(k) != was[name].get(k)}
            if fields - EXPORTER_FIELDS:
                die(f"{name}: {', '.join(sorted(fields - EXPORTER_FIELDS))} differ between VLM's export and the pack it was"
                    " imported from. Was derive run again since? Then run the prep step and export again")
            for k in fields:
                layer.set(name, k, d[k])
            n += 1
        log.append(f"VLM export: {len(new)} baked parts, {n} table parts hidden or changed")


def bp_arrays(script):
    """{array name: [part names]} for VLM's BP_ arrays (lines may continue with '_')."""
    out = {}
    for m in re.finditer(r"^Dim (BP_\w+):\s*\1\s*=\s*Array\(((?:[^)]|\n)*?)\)", script, re.M):
        items = re.sub(r"_\s*\n\s*", " ", m.group(2))
        out[m.group(1)] = [x.strip() for x in items.split(",") if x.strip()]
    return out


ANIMATE_EXPR = {            # motion -> (property set on the baked parts, value read from the driver)
    "flipper": ("RotZ", "{d}.CurrentAngle"),
    "spinner": ("RotX", "-{d}.CurrentAngle"),
    "trigger": ("TransZ", "{d}.CurrentAnimOffset"),
    "ring": ("TransZ", "{d}.CurrentRingOffset"),
}


def movables_code(movables, arrays_script, game_script, layer, log):
    """Script for the baked movables. Also sets their pack fields at rest."""
    subs, polls, hide, hooks = [], [], [], []
    arrays = bp_arrays(arrays_script)
    for mv in movables.get("parts", []):
        arr = "BP_" + export_name(mv["name"])
        d, motion = mv["driver"], mv["motion"]
        if arr not in arrays:
            log.append(f"WARNING: movable {mv['name']}: {arr} not in the baked script (not baked?), no code written")
            continue
        drv = layer.base.get(d)
        if drv is None:
            die(f"movable {mv['name']}: driver {d} is not in the table")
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
                        layer.set(n, "prim_rot1_x", 180.0)
                    log.append(f"movable {mv['name']}: back faces {arr_b} follow at +180")
                else:
                    log.append(f"WARNING: movable {mv['name']}: back_split but no {arr_b} (or not a RotX motion)")
            subs.append(f"Sub {sub}\n{body}End Sub")
            if re.search(rf"^[ \t]*Sub[ \t]+{re.escape(d)}_Animate\b", game_script, re.M | re.I):
                # the game script has its own _Animate for this object: it must call our sub
                hook = f"VLM_On_{d}"
                if len(re.findall(rf"\b{hook}\b", game_script, re.I)) < 3:
                    die(f"movable {mv['name']}: the game script has its own {d}_Animate, which must call the baked part."
                        f" As for the flippers: declare {hook} in scripts/src/vpx/30_ZVLM_Baked_Lighting.vbs, and call it in {d}_Animate")
                hooks.append(f'Set {hook} = GetRef("{sub}")')
                log.append(f"movable {mv['name']}: {motion}, called from the game script's {d}_Animate")
            else:
                subs.append(f"Sub {d}_Animate : {sub} : End Sub")
                log.append(f"movable {mv['name']}: {motion}, {d}_Animate")
        elif motion in ("transy", "droptarget"):
            props = ["TransY"] if motion == "transy" else ["TransZ", "RotX", "RotY"]
            for prop in props:
                i = len(polls)
                polls.append(f"\tv = {d}.{prop}\n\tIf v <> VLM_MvLast({i}) Then\n\t\tVLM_MvLast({i}) = v\n"
                             f"\t\tFor Each x In {arr} : x.{prop} = v : Next\n\tEnd If")
            log.append(f"movable {mv['name']}: {', '.join(props)} of {d}, every frame")
        elif motion == "visible":
            n = len(re.findall(rf"\bVLM_SetVisible[ \t]+{re.escape(d)}\b", game_script, re.I))
            direct = re.findall(rf"^[^'\n]*\b{re.escape(d)}\.Visible\s*=", game_script, re.M | re.I)
            if direct:
                die(f"movable {mv['name']}: the game script sets {d}.Visible directly, which would show the VPX part over the bake:"
                    f" use 'VLM_SetVisible {d}, 1' (or 0)")
            hooks.append(f'VLM_BakedAs.Add "{d.lower()}", {arr}')
            log.append(f"movable {mv['name']}: {n} 'VLM_SetVisible {d}' line(s) in the game script switch {arr}")
            if n == 0:
                log.append(f"WARNING: movable {mv['name']}: no 'VLM_SetVisible {d}' in the script, it never shows")
            if not drv.get("visible", True):
                hide += arrays[arr]
        else:
            die(f"movable {mv['name']}: unknown motion '{motion}'")
    n = sum(layer.set(name, "visible", False) for name in hide)
    log.append(f"movables: {n} baked part(s) hidden at rest")
    block = ["", "' Movables: baked moving parts follow their VPX objects", *subs]
    if polls:
        block += [f"Dim VLM_MvLast({len(polls) - 1})", "Sub VLM_MvPollSub", "\tDim v, x", *polls, "End Sub",
                  'Set VLM_MvPoll = GetRef("VLM_MvPollSub")']
    return "\n".join(block + hooks) + "\n"


def full_name(name, doc):
    """A baked part's name before VLM shortened it, if it did (VPX allows 31 characters)."""
    full = export_name(doc.get("mesh_file") or "").removeprefix("VLM_")
    return full if full.startswith(("BM_", "LM_")) else name


def finish_steps(spec, resolved, layer, log):
    """The finish section of the spec."""
    fin = spec["finish"]

    # 1. hide baked lights + replaced hand lightmaps
    roles = set(fin.get("hide_after_bake_roles", []))
    to_hide = {n for n, L in resolved["lights"].items() if L["role"] in roles}
    rx = [re.compile(x) for x in fin.get("hide_after_bake_parts", [])]
    to_hide |= {n for n in layer.names() if any(r.search(n) for r in rx)}
    # guide walls drawn in the bake as wire guides
    to_hide |= {it["wall"] for it in (resolved["blender"].get("wire_guides") or [])}
    n_hidden = 0
    for n in sorted(to_hide):
        d = layer.part(n)
        if d is None:
            log.append(f"WARNING: {n} not found in the table")
            continue
        # walls: visible is only the top; their sides stayed drawn (the old inlane guides' outline)
        n_hidden += any([layer.set(n, k, False) for k in ("visible", "side_visible") if k in d])
    log.append(f"set visible:false (and side_visible:false on walls) on {n_hidden} baked lights / replaced parts")

    # 1a. playfield reflections (spec finish.reflections): reflection_enabled on each bake (BM_<bake>)
    #     and every lightmap of it (LM_<coll>_<light>_<bake>), so the reflection shows the GI-lit part
    #     and not only its room-lit base. Patterns match the bake name (no BM_ prefix); `disable` wins
    #     over `enable`; anything unmatched gets `default`. Explicit overrides (1b, 1c) still apply after this.
    refl = fin.get("reflections")
    if refl:
        r_on = [re.compile(x) for x in refl.get("enable", [])]
        r_off = [re.compile(x) for x in refl.get("disable", [])]
        r_lm_off = [re.compile(x) for x in refl.get("disable_lightmaps", [])]   # full LM_ names
        bakes = sorted((full_name(n, d)[3:] for n, d in layer.parts.items() if n.startswith("BM_")), key=len, reverse=True)
        state = {b: not any(r.search(b) for r in r_off) and (any(r.search(b) for r in r_on) or bool(refl.get("default", False)))
                 for b in bakes}
        n_bm = n_lm = 0
        for n, d in layer.parts.items():
            full = full_name(n, d)
            if n.startswith("BM_"):
                b = full[3:]
            elif n.startswith("LM_"):
                b = next((b for b in bakes if full.endswith("_" + b)), None)    # longest bake name first
                if b is None:
                    log.append(f"WARNING: {n}: which bake it belongs to is unknown, reflections left as exported")
                    continue
            else:
                continue
            want = state[b] and not (n.startswith("LM_") and any(r.search(full) for r in r_lm_off))
            layer.set(n, "reflection_enabled", want)
            n_bm += want and n.startswith("BM_")
            n_lm += want and n.startswith("LM_")
        off = sorted(b for b, v in state.items() if not v)
        log.append(f"reflections: on for {n_bm} of {len(bakes)} bakes and {n_lm} of their lightmaps;"
                   f" off: {', '.join(off) or 'none'}")

    # 1b. field overrides by part name
    for n, fields in (fin.get("part_overrides_after_bake") or {}).items():
        if layer.part(n) is None:
            log.append(f"WARNING: override target {n} not found in the table")
            continue
        for k, v in fields.items():
            layer.set(n, k, v)
        log.append(f"{n}: {fields}")

    # 1b-mat. VPX materials added to the pack (spec finish.materials): a copy of `like` with fields changed;
    #      brightness scales its base colour (an unlit bake is drawn at 2 x base colour, so 0x7F7F7F is 1 and
    #      0xFFFFFF is 2). E.g. the clear ramp's own brightness. Before the overrides that assign them.
    for name, fields in (fin.get("materials") or {}).items():
        fields = dict(fields)
        base = fields.pop("like")
        if base in layer.materials:
            d = dict(layer.materials[base])
        elif (layer.table_dir / "materials" / f"{base}.json").exists():
            d = read_json(layer.table_dir / "materials" / f"{base}.json")
        else:
            die(f"finish.materials: {name}: no material {base}")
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
        layer.materials[name] = d
        log.append(f"material {name}: {base} with {fields}")

    # 1c. field overrides by regex on the part name (e.g. the playfield reflection probe on BM_Playfield)
    for pat, fields in (fin.get("part_overrides_regex_after_bake") or {}).items():
        hits = sorted(n for n in layer.names() if re.search(pat, n))
        if not hits:
            log.append(f"WARNING: no part matches override pattern {pat}")
            continue
        for n in hits:
            for k, v in fields.items():
                layer.set(n, k, v)
        log.append(f"{pat}: {fields} on {len(hits)} part(s)" + (f" ({', '.join(hits)})" if len(hits) <= 8 else ""))

    # 1d. render probes added to the pack (spec finish.render_probes), e.g. a refraction probe for a
    #     clear ramp baked mostly transparent. Fields as in renderprobes/*.json; type 1 = refraction
    #     (screen space transparency), 0 = plane reflection.
    for name, fields in (fin.get("render_probes") or {}).items():
        layer.renderprobes[name] = {
            "$type": "renderprobe", "type": 1, "roughness": 0,
            "reflection_plane": {"x": 0.0, "y": 0.0, "z": 1.0, "w": 0.0},
            "reflection_mode": 5, "disable_light_reflection": True, **(fields or {})}
        log.append(f"render probe '{name}': {fields}")

    # 1e. table.json overrides (e.g. the tone mapper)
    for k, v in (fin.get("table_overrides") or {}).items():
        if k not in layer.table:
            die(f"table.json: field '{k}' not in the pack JSON")
        layer.table_fields[k] = v
    log.append(f"table.json: {layer.table_fields}")

    # 1f. room light for raytraced ball shadows on the base bake (spec finish.room_shadow_light).
    #     VPX casts a ball shadow on a primitive only from the light named in its 'lightmap' field;
    #     the table's own room light (table.json light_*) casts none. The base bake (BM_) is lit by the
    #     room HDRI, so this invisible light stands in for it: position, height and softness fitted to
    #     Blender renders of a ball in the room-only scene (vlm_shadow_test.py + shadow_fit.py).
    rsl = fin.get("room_shadow_light")
    if rsl:
        name, tmpl = rsl.get("name", "RoomLight"), rsl.get("template")
        if name in layer.base:
            die(f"room_shadow_light: the table has its own part {name}")
        if layer.base.get(tmpl, {}).get("$type") != "light":
            die(f"room_shadow_light: template {tmpl} is not a light of the table")
        d = json.loads(json.dumps(layer.part(tmpl)))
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
            "light_radius": float(rsl["light_radius"]),
            "shadows": 1, "visible": False, "show_reflection_on_ball": False, "intensity": 0.1,
            "state": 1.0, "blink_pattern": "", "timer_enabled": False, "fader": 0,
            "named_layer": "VLM_Visuals", "part_group": "",
        }
        d.update({k: v for k, v in fields.items() if k in d})
        layer.parts[name] = d
        bound = sorted(n for n, p in layer.parts.items() if re.search(rsl["parts"], n) and p.get("$type") == "primitive")
        for n in bound:
            layer.set(n, "lightmap", name)
        log.append(f"{name}: shadow light at ({x:.0f}, {y:.0f}, {rsl['height']}), radius {rsl['light_radius']}"
                   f" (from {tmpl}); lightmap of {', '.join(bound) or 'NOTHING'}")

    # 2. lightmap bindings
    lms = {n: d for n, d in layer.parts.items() if n.startswith("LM_")}
    unbound = sorted(n for n, d in lms.items() if not d.get("lightmap"))
    log.append(f"{len(lms)} lightmap parts, {len(unbound)} without a 'lightmap' light")
    for n in unbound:
        log.append(f"WARNING: {n} has no lightmap binding (never driven)")


def layer_script(spec, resolved, export_script, layer, game_script, log):
    """vlm.vbs: VLM's arrays, the light sync table, the moving parts."""
    fin = spec["finish"]
    vlm_arrays = arrays_block(export_script, "VLM's export")
    names = set(re.findall(r"\b[BL]M_\w+", vlm_arrays))
    missing = sorted(names - set(layer.parts))
    if missing:
        die(f"VLM's arrays list {len(missing)} parts that are not in the export: {', '.join(missing[:5])}")
    out = ["'*******************************************",
           "'  Baked lighting: written by scripts/vlm/vlm_finish.py from the VLM bake, don't edit",
           "'  Appended to the game script by vlm_assemble.py. See 30_ZVLM_Baked_Lighting.vbs.",
           "'*******************************************", vlm_arrays.rstrip("\n"), "",
           "' VLM sync table: which lightmaps follow which light"]
    arrays = set(re.findall(r"^Dim (BL_\w+):", vlm_arrays, re.M))
    light_col = resolved["blender"]["light_collections"]
    desat = [(re.compile(k), v) for k, v in (fin.get("sync_desaturate") or {}).items()]
    n_sync = 0
    for n, L in sorted(resolved["lights"].items()):
        arr = f"BL_{light_col.get(L['role'])}_{n}"
        if arr in arrays:
            mode = 1 if L["rgb"] else 0
            if L["rgb"]:
                # mode 1 + s: light colour moved s of the way to white (finish.sync_desaturate)
                sd = next((v for r, v in desat if r.search(n)), 0.0)
                mode = round(1 + sd, 3) if sd else 1
            out.append(f"VLM_Add {n}, {arr}, {mode}")
            n_sync += 1
    log.append(f"VLM_Sync: {n_sync} lights bound to their lightmap arrays ({len(arrays)} BL_ arrays in the script)")
    text = "\n".join(out) + "\n"

    movables = resolved["blender"].get("movables") or {}
    if movables.get("enabled"):
        text += movables_code(movables, vlm_arrays, game_script, layer, log)
    # parts the table script itself turns on at start (Flupper's InitFlasher sets its lit domes
    # and flares visible), so visible:false in the pack is not enough: hide them after init.
    rx = [re.compile(x) for x in fin.get("script_hide_parts", [])]
    hidden = sorted(n for n in layer.base if any(r.search(n) for r in rx))
    if hidden:
        text += "\n' Hidden after the table's own init (finish.script_hide_parts)\n"
        text += "".join(f"{n}.Visible = 0\n" for n in hidden)
        log.append("hidden by script after init: " + ", ".join(hidden))
    return text


def main():
    if len(sys.argv) > 1:
        die("vlm_finish.py takes no arguments (to play the table: npm run vlm-play)")
    spec = yaml.safe_load(SPEC.read_text(encoding="utf-8"))
    build, table, dest = ROOT / spec["build_dir"], ROOT / spec["pack"], ROOT / spec["layer"]
    export, derived = build / f"{spec['pack']} - VLM", build / "src" / spec["pack"]
    if not (export / "table.json").exists():
        die(f"{export.relative_to(ROOT)}/ not found: run VLM's Batch / Export first")
    resolved = json.loads((build / "resolved.json").read_text(encoding="utf-8"))
    log = []

    layer = Layer(table)
    layer.baked = {}
    gone = sorted(set(resolved["overrides"]) - set(layer.base))
    if gone:
        die(f"deleted from {spec['pack']}/ since the bake: {', '.join(gone)}. Run derive, prep, bake and export again")
    for name, fields in resolved["overrides"].items():  # derive's own changes
        for k, v in fields.items():
            layer.set(name, k, v)
    read_export(export, derived, layer, log)
    both = sorted(set(layer.parts) & set(layer.base))
    if both:
        die(f"in both the bake and {spec['pack']}/: {', '.join(both)}")
    finish_steps(spec, resolved, layer, log)
    # the game script only to check its hooks: vlm_assemble.py uses the current one
    game = "\n".join(p.read_text(encoding="utf-8") for p in sorted((ROOT / "scripts" / "src" / "vpx").glob("*.vbs")))
    layer.script = layer_script(spec, resolved, (export / "script.vbs").read_text(encoding="utf-8"), layer, game, log)

    # Everything hidden because the bake draws it: vlm_assemble.py warns when one changes later
    for name, fields in layer.overrides.items():
        if any(v is False for v in fields.values()):
            layer.baked[name] = resolved["fingerprints"][name]
    # parts of the bake first, then what this step added; the groups first (VPX's order)
    layer.parts = {**{g: layer.parts[g] for g in GROUPS if g in layer.parts}, **layer.parts}

    total, changed, removed = layer.write(dest)
    log.append(f"{spec['layer']}/: {total} files, {changed} written, {removed} removed; overrides on {len(layer.overrides)} table parts")
    (build / "finish-report.md").write_text("\n".join(["# VLM finish report", "", *[f"- {x}" for x in log], ""]), encoding="utf-8")
    print("\n".join(log))


if __name__ == "__main__":
    main()
