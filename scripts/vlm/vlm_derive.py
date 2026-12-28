#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "pillow",
#   "numpy",
#   "scipy",
#   "scikit-image",
#   "pyyaml",
# ]
# ///
"""
VLM pipeline, step 1: derive the VLM source table from the pack.

    uv run scripts/vlm/vlm_derive.py              # full run
    uv run scripts/vlm/vlm_derive.py --no-concat  # reuse table/script.vbs as is
    uv run scripts/vlm/vlm_derive.py --no-convert # skip VPinball -Convert

Reads scripts/vlm/spec.yaml. Never writes the source pack (except the usual
generated table/script.vbs, via `grunt concat:vpx`, like build-dev.js).

Writes, under build/vlm/:
    src/<pack>/          the derived pack (renames, light overrides, hidden parts,
                         flattened playfield image, patched script + VLM runtime)
    <vpx_name>.vpx       the derived pack converted for VLM import
    resolved.json        everything the Blender step needs (light roles, insert
                         outlines, exclusions), so Blender needs no YAML/Pillow
    derive-report.md     checkpoint 1: what VLM will do with each light, name lints
"""

import argparse
import json
import math
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
import yaml
from PIL import Image
from scipy import ndimage
from skimage import measure

from vlm_script import concat_script, patch_script_text

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts" / "psc" / "src"))
from psc.table import dump_json  # noqa: E402
SPEC = Path(__file__).resolve().parent / "spec.yaml"
VPU_M = 0.0254 * 1.0625 / 50.0          # 1 VPX unit in metres (VLM global_scale)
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


def part_name(path, doc):
    return doc.get("name", path.stem)


# --------------------------------------------------------------------- steps

def copy_pack(src, dst):
    if dst.exists():
        shutil.rmtree(dst)
    shutil.copytree(src, dst)


def load_parts(pack_dir):
    parts = {}
    for p in sorted((pack_dir / "parts").glob("*.json")):
        d = load_json(p)
        parts[part_name(p, d)] = (p, d)
    return parts


def apply_renames(pack_dir, renames, log):
    """Rename parts in the derived copy and every reference to them."""
    if not renames:
        return
    parts = load_parts(pack_dir)
    for old, new in renames.items():
        if old not in parts:
            die(f"rename: part '{old}' not found")
        if new in parts:
            die(f"rename: target name '{new}' already exists")
        if len(new) > 31:
            die(f"rename: '{new}' is longer than 31 chars")
    # 1. rename the part files (a 'name' property only exists when the file name differs)
    for old, new in renames.items():
        p, d = parts[old]
        d.pop("name", None)
        p.unlink()
        save_json(p.with_name(f"{new}.json"), d)
        log.append(f"renamed part {old} -> {new}")

    # 2. every string value equal to an old name, in parts, collections and table.json
    def fix(o):
        if isinstance(o, dict):
            return {k: fix(v) for k, v in o.items()}
        if isinstance(o, list):
            return [fix(v) for v in o]
        if isinstance(o, str) and o in renames:
            return renames[o]
        return o

    files = list((pack_dir / "parts").glob("*.json")) + list((pack_dir / "collections").glob("*.json")) + [pack_dir / "table.json"]
    for p in files:
        d = load_json(p)
        nd = fix(d)
        if nd != d:
            save_json(p, nd)


def light_role(name, doc, roles):
    for r in roles:
        if "names" in r and name in r["names"]:
            return r
        if "regex" in r and re.search(r["regex"], name):
            return r
        if "part_group" in r and doc.get("part_group") == r["part_group"]:
            return r
    return None


def vlm_branch(doc, pf_image):
    """Mirror vlm_import.py light classification (see VLM Prep Guide §2.1)."""
    name = doc["_name"]
    bulb = doc.get("bulb_light", False)
    halo = doc.get("bulb_halo_height", 0.0)
    image = doc.get("image", "")
    surface = doc.get("surface", "")
    is_gi = name.casefold().startswith("gi")
    is_insert = (not is_gi and (bulb or image == pf_image or image == "")
                 and (not bulb or halo == 0) and surface in ("", "<None>"))
    if is_insert:
        return "insert"
    return "bulb" if bulb else "emitter-mesh"


def apply_light_overrides(pack_dir, spec, log):
    parts = load_parts(pack_dir)
    overrides = spec.get("light_overrides", {})
    lights = {}
    unassigned = []
    counts = {}
    for name, (p, d) in parts.items():
        if d.get("$type") != "light":
            continue
        r = light_role(name, d, spec["light_roles"])
        if r is None:
            unassigned.append(name)
            continue
        role = r["role"]
        changed = []
        for k, v in overrides.get(role, {}).items():
            if k not in d:
                die(f"override key '{k}' not found on light {name} (pack field names changed?)")
            if d[k] != v:
                changed.append(f"{k}: {d[k]} -> {v}")
                d[k] = v
        if changed:
            save_json(p, d)
            for c in changed:
                key = f"[{role}] {c}"
                counts[key] = counts.get(key, 0) + 1
        lights[name] = {"role": role, "rgb": bool(r.get("rgb", False)), "doc": d}
    # Lights mounted on a wall or plastic ('surface'): VLM ignores the surface and puts the bulb at its
    # halo height over the playfield. Fold the surface's top into the halo (VPX draws them at the same
    # height either way), so VLM imports them where they are.
    rx = [re.compile(x) for x in spec.get("surface_lights_to_halo", [])]
    for name, (p, d) in parts.items():
        if d.get("$type") != "light" or not d.get("surface") or not any(r.search(name) for r in rx):
            continue
        sp = parts.get(d["surface"])
        if sp is None or sp[1].get("$type") != "surface":
            die(f"surface_lights_to_halo: {name} sits on '{d['surface']}', which is not a wall")
        top = sp[1]["height_top"]
        log.append(f"{name}: surface {d['surface']} ({top:.1f}) folded into the halo: {d['bulb_halo_height']:.1f} -> {d['bulb_halo_height'] + top:.1f} VPU")
        d["bulb_halo_height"] = d["bulb_halo_height"] + top
        d["surface"] = ""
        save_json(p, d)
    for k, n in sorted(counts.items()):
        log.append(f"{k} on {n} light(s)")
    if unassigned:
        die("lights without a role in spec.light_roles: " + ", ".join(sorted(unassigned)))
    return lights


def hide_parts(pack_dir, patterns, log):
    parts = load_parts(pack_dir)
    rx = [re.compile(x) for x in patterns]
    n = 0
    for name, (p, d) in parts.items():
        if any(r.search(name) for r in rx):
            if "visible" not in d:
                die(f"hide_parts: {name} ({d['$type']}) has no 'visible' field")
            if d["visible"]:
                d["visible"] = False
                save_json(p, d)
                n += 1
    log.append(f"hid {n} parts matching {patterns}")


def find_image(pack_dir, name):
    side = pack_dir / "images" / f"{name}.json"
    if not side.exists():
        die(f"image '{name}' has no sidecar")
    hits = [p for p in (pack_dir / "images").glob(f"{name}.*") if p.suffix != ".json"]
    if len(hits) != 1:
        die(f"image '{name}': expected one data file, found {hits}")
    return hits[0]


def composite_playfield(pack_dir, cfg, log):
    base_p = find_image(pack_dir, cfg["base"])
    over_p = find_image(pack_dir, cfg["overlay"])
    base = Image.open(base_p).convert("RGBA")
    over = Image.open(over_p).convert("RGBA")
    if base.size != over.size:
        die(f"playfield_composite: size mismatch {base.size} vs {over.size}; needs a UV mapping step")
    hole_alpha = np.array(base.getchannel("A"))           # insert outlines come from the base image
    out = Image.alpha_composite(base, over)
    fmt = {".webp": "WEBP", ".png": "PNG"}.get(base_p.suffix.lower())
    if fmt is None:
        die(f"playfield_composite: unsupported format {base_p.suffix}")
    out.save(base_p, fmt, **({"lossless": True} if fmt == "WEBP" else {}))
    log.append(f"composited {over_p.name} over {base_p.name} ({base.size[0]}x{base.size[1]})")
    return hole_alpha, base.size


def insert_outlines(lights, hole_alpha, img_size, table, log):
    """Trace the playfield-image hole under each insert light -> polygon in VPX units."""
    W, H = img_size
    tw = table["right"] - table["left"]
    th = table["bottom"] - table["top"]
    sx, sy = tw / W, th / H
    lab, _ = ndimage.label(hole_alpha < 128)
    out = {}
    used = {}
    for name, L in lights.items():
        if L["role"] != "insert":
            continue
        c = L["doc"]["center"]
        px, py = int((c["x"] - table["left"]) / sx), int((c["y"] - table["top"]) / sy)
        if not (0 <= px < W and 0 <= py < H):
            die(f"insert {name} is outside the playfield image")
        r = lab[py, px]
        if r == 0:
            die(f"insert {name}: playfield image is opaque at its centre (no hole to trace)")
        if r in used:
            die(f"inserts {used[r]} and {name} share one playfield hole")
        used[r] = name
        mask = ndimage.binary_fill_holes(lab == r)
        if mask.sum() > 0.01 * W * H:
            die(f"insert {name}: hole region is implausibly large ({mask.sum()} px)")
        # sub-pixel outline: blur the binary mask slightly, trace the 0.5 level
        padded = ndimage.gaussian_filter(np.pad(mask, 2).astype(float), 1.0)
        cs = measure.find_contours(padded, 0.5)
        cs.sort(key=len, reverse=True)
        poly = measure.approximate_polygon(cs[0], tolerance=0.35)
        if len(poly) > 3 and np.allclose(poly[0], poly[-1]):
            poly = poly[:-1]
        # contour coords are (row, col) in the padded image; pixel centres at +0.5
        pts = [((col - 2 + 0.5) * sx + table["left"], (row - 2 + 0.5) * sy + table["top"]) for row, col in poly]
        xs, ys = [p[0] for p in pts], [p[1] for p in pts]
        out[name] = {
            "polygon_vpu": [[round(x, 3), round(y, 3)] for x, y in pts],
            "size_mm": [round((max(xs) - min(xs)) * VPU_M * 1000, 1), round((max(ys) - min(ys)) * VPU_M * 1000, 1)],
        }
    log.append(f"traced {len(out)} insert outlines")
    insert_mask = ndimage.binary_fill_holes(np.isin(lab, list(used)))
    return out, insert_mask


def patch_script(script_path, patches, runtime_vbs, log):
    s = patch_script_text(script_path.read_text(encoding="utf-8"), patches, runtime_vbs)
    script_path.write_text(s, encoding="utf-8")
    log.append(f"applied {len(patches)} script patches" + (f" + appended {runtime_vbs}" if runtime_vbs else ""))


def additive_flashers(pack_dir):
    out = []
    for name, (p, d) in load_parts(pack_dir).items():
        if d.get("$type") == "flasher" and d.get("add_blend"):
            out.append(name)
    return sorted(out)


def name_lints(lights, spec):
    """Longest LM_<collection>_<light>_<bake> per light, against the 31-char limit."""
    bcfg = spec["blender"]
    bakes = ["Playfield", "Parts", "Overlay", "UnderPF", "Plastics"]
    if bcfg.get("bake_movables"):
        bakes.append("<movable object name>")
    problems = []
    for name, L in lights.items():
        col = bcfg["light_collections"].get(L["role"])
        if not col:
            continue
        for b in bakes:
            n = f"LM_{col}_{name}_{b}".replace(".", "_").replace(" ", "_").replace("-", "_")
            if len(n) > 31:
                problems.append(n)
    return problems


def resolve_script_consts(bcfg, log):
    """blender.gi.play_color_const: the VBScript Const (an "RRGGBB" string) that GLF sets the GI to
    during play, read from scripts/src so the bake follows the game. Written to blender.gi.play_color."""
    gi = bcfg.get("gi") or {}
    name = gi.get("play_color_const")
    if not name:
        return bcfg
    rx = re.compile(r'^\s*Const\s+' + re.escape(name) + r'\s*=\s*"([0-9A-Fa-f]{6})"', re.M | re.I)
    hits = [(f, m.group(1)) for f in sorted((ROOT / "scripts" / "src").rglob("*.vbs"))
            for m in rx.finditer(f.read_text(encoding="utf-8", errors="replace"))]
    if len(hits) != 1:
        die(f"blender.gi.play_color_const: expected one 'Const {name} = \"RRGGBB\"' in scripts/src, found {len(hits)}")
    bcfg = json.loads(json.dumps(bcfg))
    bcfg["gi"]["play_color"] = hits[0][1].lower()
    log.append(f"GI play colour: {name} = {hits[0][1].lower()} ({hits[0][0].relative_to(ROOT)})")
    return bcfg


def psc_play_colors(spec, log):
    """Each light's default play colour ("rrggbb") as PSC resolves it from hardware.yaml (its own entry,
    else a group colour): the colour GLF lights it in unless a show sets another. Uses PSC's own code
    (scripts/psc), so group colours resolve exactly as `psc map` shows them. Keyed by source light name."""
    cfg_path = ROOT / spec.get("psc_config", "scripts/src/psc/hardware.yaml")
    sys.path.insert(0, str(ROOT / "scripts" / "psc" / "src"))
    try:
        from psc.config import load_config
        from psc.errors import PscError
        from psc.hwmap import build_map
        from psc.table import Table
    finally:
        sys.path.pop(0)
    try:
        cfg = load_config(cfg_path)
        hw = build_map(cfg, Table(cfg.table_dir))
    except PscError as e:
        die(f"PSC ({cfg_path.relative_to(ROOT)}): {e}")
    colors = {l.name: l.color.lower() for l in hw.lights.values() if l.color}
    log.append(f"PSC play colours: {len(colors)} light(s) from {cfg_path.relative_to(ROOT)}")
    return colors


def convert(pack_dir, vpx_out):
    exe = os.environ.get("VPINBALL", DEFAULT_VPINBALL)
    if not Path(exe).exists():
        die(f"VPinball not found at {exe} (set VPINBALL)")
    if vpx_out.exists():
        vpx_out.unlink()
    r = subprocess.run([exe, "-Convert", str(pack_dir), str(vpx_out)])
    if r.returncode != 0 or not vpx_out.exists():
        die(f"-Convert failed ({r.returncode})")


# --------------------------------------------------------------------- main

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--no-concat", action="store_true")
    ap.add_argument("--no-convert", action="store_true")
    a = ap.parse_args()

    spec = yaml.safe_load(SPEC.read_text())
    pack = spec["pack"]
    src_pack = ROOT / pack
    build = ROOT / spec["build_dir"]
    der = build / "src" / pack
    build.mkdir(parents=True, exist_ok=True)
    log = []

    if not a.no_concat:
        concat_script(pack)
    copy_pack(src_pack, der)
    log.append(f"copied {pack}/ -> {der.relative_to(ROOT)}/")
    for name in spec.get("finish", {}).get("companion_files", []):   # DMD folder etc. next to the derived pack
        src = ROOT / name
        if src.is_dir():
            shutil.copytree(src, der.parent / name, dirs_exist_ok=True)
        elif src.exists():
            shutil.copy2(src, der.parent / name)

    table = load_json(der / "table.json")
    pf_image = table.get("image", "")

    apply_renames(der, spec.get("renames", {}), log)
    lights = apply_light_overrides(der, spec, log)
    hide_parts(der, spec.get("hide_parts", []), log)
    hole_alpha, img_size = composite_playfield(der, spec["playfield_composite"], log)
    # Insert hole mask (white = hole), from the playfield image's alpha BEFORE the
    # overlay was composited: the Blender playfield material uses it to make the
    # playfield clear over the inserts while the composited print stays printed.
    # Only the insert holes: other transparent areas of the art (drop target slots, ...) would
    # turn clear too, and a dropped target showed through the playfield. Those get their own
    # mask and are made dark and solid, like a real slot.
    inserts, insert_mask = insert_outlines(lights, hole_alpha, img_size, table, log)
    hole_mask_path = build / "pf_hole_mask.png"
    Image.fromarray(np.where(insert_mask, 255, 0).astype(np.uint8), "L").save(hole_mask_path)
    other = (hole_alpha < 128) & ~insert_mask
    other_mask_path = build / "pf_other_holes.png"
    Image.fromarray(np.where(other, 255, 0).astype(np.uint8), "L").save(other_mask_path)
    n_other = ndimage.label(other)[1]
    log.append(f"playfield holes: {len(inserts)} insert holes (clear), {n_other} other transparent area(s) made dark and solid (drop target slots, ...)")
    patch_script(der / "script.vbs", spec.get("script_patches", []), spec.get("runtime_vbs"), log)

    # resolved.json for the Blender step
    rev = {v: k for k, v in spec.get("renames", {}).items()}
    play = psc_play_colors(spec, log)
    # rgb inserts are baked white and coloured by GLF: look-dev previews them in their PSC colour
    nocolor = sorted(n for n, L in lights.items() if L["role"] == "insert" and L["rgb"] and rev.get(n, n) not in play)
    if nocolor:
        die(f"rgb inserts with no PSC colour (add them to hardware.yaml): {', '.join(nocolor)}")
    resolved = {
        "repo": str(ROOT),
        "pack_dir": str(der),
        "vpx": str(build / f"{spec['vpx_name']}.vpx"),
        "blend": str(build / f"{spec['vpx_name']}.blend"),
        "vpu_m": VPU_M,
        "playfield_image": str(find_image(der, pf_image)),
        "hole_mask": str(hole_mask_path),
        "other_holes_mask": str(other_mask_path),
        "table": {k: table[k] for k in ("left", "top", "right", "bottom")},
        "blender": resolve_script_consts(spec["blender"], log),
        "lights": {
            n: {
                "role": L["role"], "rgb": L["rgb"], "source_name": rev.get(n, n),
                "center": L["doc"]["center"], "color": L["doc"]["color"],
                "play_color": play.get(rev.get(n, n)),
                "halo": L["doc"]["bulb_halo_height"], "surface": L["doc"]["surface"],
                "vlm_branch": vlm_branch({**L["doc"], "_name": n}, pf_image),
            } for n, L in sorted(lights.items())
        },
        "inserts": inserts,
        "insert_holes": spec.get("insert_holes", {}),
        "additive_flashers": additive_flashers(der),
        # wire ramps: VLM's importer places the wires differently from VPX (fixed by the prep step)
        "wire_ramps": {n: {"type": d["type"], "wire_distance_y": d["wire_distance_y"]}
                       for n, (p, d) in load_parts(der).items()
                       if d.get("$type") == "ramp" and d.get("type") in (1, 2, 3, 4)},
        # walls with a side image: VLM's side UVs don't follow VPX's (fixed by the prep step)
        "side_textured_walls": {n: {"points": [[dp["center"]["x"], dp["center"]["y"], dp.get("auto_texture", True), dp.get("texture_coordinate", 0.0), dp.get("smooth", False)] for dp in d["dragpoints"]]}
                                for n, (p, d) in load_parts(der).items()
                                if d.get("$type") == "surface" and d.get("side_image") and d.get("side_visible", True)},
        # parts a previous VLM export added (the source pack may already be baked)
        "vlm_output_parts": sorted(n for n, (p, d) in load_parts(der).items()
                                   if d.get("part_group", d.get("named_layer", "")) in ("VLM_Visuals", "VLM_Lightmaps", "VLM.Visuals", "VLM.Lightmaps")),
    }
    # Not a pack file: full precision, in Python's own format
    (build / "resolved.json").write_text(json.dumps(resolved, indent=2, ensure_ascii=False), encoding="utf-8")

    # Report (checkpoint 1)
    lints = name_lints(lights, spec)
    rows = []
    for n, L in sorted(lights.items(), key=lambda kv: (kv[1]["role"], kv[0])):
        d = L["doc"]
        rows.append(f"| {n} | {L['role']}{' (rgb)' if L['rgb'] else ''} | {resolved['lights'][n]['vlm_branch']} | "
                    f"{d['bulb_light']} | {d['bulb_halo_height']} | {d['surface'] or ''} | {d['intensity']} | "
                    f"{inserts.get(n, {}).get('size_mm', '')} |")
    bad = [n for n, L in lights.items() if L["role"] == "insert" and resolved["lights"][n]["vlm_branch"] != "bulb"]
    bad += [n for n, L in lights.items() if L["role"] in ("gi", "fixture") and resolved["lights"][n]["vlm_branch"] != "bulb"]
    report = [
        "# VLM derive report", "",
        f"Source: `{pack}/` → `{der.relative_to(ROOT)}/`", "",
        "## Actions", *[f"- {x}" for x in log], "",
        "## Problems", *([f"- light imports on the wrong VLM path: {', '.join(sorted(bad))}"] if bad else []),
        *([f"- name over 31 chars: `{x}`" for x in lints]), *([] if bad or lints else ["- none"]), "",
        f"## Additive flashers ({len(resolved['additive_flashers'])}): each becomes a Blender light; the prep step hides it",
        ", ".join(resolved["additive_flashers"]), "",
        "## Lights", "",
        "| light | role | VLM path | bulb | halo | surface | intensity | insert size mm |",
        "|---|---|---|---|---|---|---|---|", *rows,
    ]
    (build / "derive-report.md").write_text("\n".join(report) + "\n", encoding="utf-8")

    if not a.no_convert:
        convert(der, Path(resolved["vpx"]))
        log.append(f"converted -> {Path(resolved['vpx']).relative_to(ROOT)}")

    print("\n".join(log))
    print(f"\nReport: {(build / 'derive-report.md').relative_to(ROOT)}")
    if bad or lints:
        print("PROBLEMS found, see the report", file=sys.stderr)
        sys.exit(2)


if __name__ == "__main__":
    main()
