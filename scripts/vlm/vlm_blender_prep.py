"""
VLM pipeline, step 2: prepare the Blender scene (run INSIDE Blender, safe to rerun).

    # From Blender's Python console, the Text Editor, or the Blender MCP:
    import runpy; runpy.run_path("<repo>/scripts/vlm/vlm_blender_prep.py",
                                 init_globals={"RESOLVED": "<repo>/build/vlm/resolved.json"})

Needs the VPX Light Mapper add-on. Reads build/vlm/resolved.json (written by
vlm_derive.py), so it needs nothing outside Blender's own Python.

What it does, every run:
  1. Opens/creates build/vlm/<name>.blend, then VLM Import (first run) or Update.
  2. Cleans up what Update leaves behind (stray VPX.Import.* collections, VLM
     output parts from a baked source, insert cups, generic bulb meshes).
  3. Sorts lights into GI / L / FL (Split), hides excluded lights, flasher lights,
     excluded parts and movables (first pass keeps moving parts live in VPX).
  4. Builds the paired inserts: clear plastic body traced from the playfield hole,
     a light-stopping well, a coloured POINT above and a white AREA disk below,
     both driven by the same VPX light. Import flags locked so Update keeps them.
  5. Playfield material (clear over the inserts) + camera holdout mask, world,
     render and VLM bake settings.
  6. Writes build/vlm/blender-report.md (checkpoint 2).
It never bakes. Run "Batch All" yourself once the viewport looks right.
"""

import json
import math
import os
import re

import bmesh
import bpy
import mathutils

R = json.load(open(globals().get("RESOLVED") or os.environ["VLM_RESOLVED"]))
B = R["blender"]
S = R["vpu_m"]
report = []


def note(msg):
    report.append(msg)
    print("[vlm prep]", msg)


# ------------------------------------------------------------------ helpers

def col(name, parent=None):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        (parent or bpy.context.scene.collection).children.link(c)
    elif parent is not None and c.name not in parent.children:
        for p in [p for p in bpy.data.collections if c.name in p.children] + ([bpy.context.scene.collection] if c.name in bpy.context.scene.collection.children else []):
            p.children.unlink(c)
        parent.children.link(c)
    return c


def move_to(obj, c):
    for u in list(obj.users_collection):
        u.objects.unlink(obj)
    c.objects.link(obj)


def lock(obj):
    obj.vlmSettings.import_mesh = False
    obj.vlmSettings.import_transform = False


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def vpx_rgb(c, linear=True):
    rgb = ((c & 255) / 255, ((c >> 8) & 255) / 255, ((c >> 16) & 255) / 255)
    return tuple(srgb_to_linear(x) for x in rgb) if linear else rgb


def vpx_xy(center):
    return center["x"] * S, -center["y"] * S


def light_nodes(ld, temp_k, tint=None):
    """Emission colour = Blackbody(temp) x tint (white if None). Rebuilt every run."""
    ld.use_nodes = True
    nt = ld.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputLight")
    em = nt.nodes.new("ShaderNodeEmission")
    bb = nt.nodes.new("ShaderNodeBlackbody")
    bb.inputs["Temperature"].default_value = temp_k
    if tint is None:
        nt.links.new(bb.outputs[0], em.inputs["Color"])
    else:
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs[6].default_value = (*tint, 1.0)      # A
        nt.links.new(bb.outputs[0], mix.inputs[7])     # B
        nt.links.new(mix.outputs[2], em.inputs["Color"])
    em.inputs["Strength"].default_value = 1.0
    nt.links.new(em.outputs[0], out.inputs[0])
    ld.color = (1, 1, 1)


def material(name, build):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        build(m)
    return m


# ------------------------------------------------------------------ 1. file + import

def open_or_create():
    blend = R["blend"]
    if bpy.data.filepath == blend:
        return
    if os.path.exists(blend):
        bpy.ops.wm.open_mainfile(filepath=blend)
        return
    bpy.ops.wm.read_homefile(use_empty=True)
    os.makedirs(os.path.dirname(blend), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    note(f"created {blend}")


def apply_initial_settings():
    """First import only: afterwards the .blend owns these (e.g. Render Ratio 100% for the final bake)."""
    sc = bpy.context.scene
    vs = sc.vlmSettings
    ini = B.get("initial_settings", {})
    vs.render_height = ini.get("render_height", 4096)
    vs.render_ratio = ini.get("render_ratio", 10)
    vs.tex_size = str(ini.get("tex_size", "8192"))
    vs.denoise_prefilter = ini.get("denoise_prefilter", "FAST")
    sc.cycles.samples = ini.get("samples", 512)
    sc.cycles.preview_samples = ini.get("preview_samples", 512)
    note(f"initial settings: PF render height {vs.render_height} at {vs.render_ratio}%, texture {vs.tex_size}, "
         f"{sc.cycles.samples} samples, denoise {vs.denoise_prefilter}")


def import_or_update():
    vs = bpy.context.scene.vlmSettings
    vs.process_inserts = bool(B.get("convert_inserts", False))
    vs.use_pf_translucency_map = False
    # VLM's importer switches modes on objects: give it a window / 3D view context even
    # when this runs from a timer or right after opening the file.
    ov = {}
    wm = bpy.context.window_manager
    if wm.windows:
        win = wm.windows[0]
        area = next((a for a in win.screen.areas if a.type == "VIEW_3D"), None)
        ov = {"window": win, "screen": win.screen}
        if area:
            ov.update(area=area, region=next((r for r in area.regions if r.type == "WINDOW"), None))
    with bpy.context.temp_override(**ov):
        if bpy.data.collections.get("VLM.Bake") is None:
            note(f"VLM Import of {R['vpx']}")
            r = bpy.ops.vlm.new_from_vpx_operator("EXEC_DEFAULT", filepath=R["vpx"])
            apply_initial_settings()
        else:
            vs.table_file = bpy.path.relpath(R["vpx"])
            note("VLM Update")
            r = bpy.ops.vlm.update_operator("EXEC_DEFAULT")
    if "FINISHED" not in r:
        raise RuntimeError(f"VLM import/update returned {r}")


# ------------------------------------------------------------------ 2. cleanup

def cleanup():
    vlm_parts = set(R.get("vlm_output_parts", []))
    n_out = n_sub = 0
    for o in list(bpy.data.objects):
        v = o.vlmSettings.vpx_object
        if v and v in vlm_parts:                # VLM output inside a baked source table
            bpy.data.objects.remove(o)
            n_out += 1
        elif o.vlmSettings.vpx_subpart in ("InsertCup", "Bulb", "Socket"):
            bpy.data.objects.remove(o)
            n_sub += 1
    if n_out:
        note(f"deleted {n_out} VLM output objects imported from the baked source")
    if n_sub:
        note(f"deleted {n_sub} insert cups / generic bulb meshes")


def report_new_parts():
    """Update puts new parts in VPX.Import.* at the scene root (outside VLM.Bake): report them."""
    scene_root = bpy.context.scene.collection
    for c in [c for c in scene_root.children if c.name.startswith("VPX.Import.") and c.name != "VPX.Import.Hidden"]:
        if c.name == "VPX.Import.Lights":
            continue                              # lights are sorted below
        if c.all_objects:
            note(f"NEW PARTS not in any bake collection ({c.name}): " + ", ".join(sorted(o.name for o in c.all_objects)[:40]))
        else:
            bpy.data.collections.remove(c)


# ------------------------------------------------------------------ 3. sort lights + exclusions

def sort_and_exclude():
    hidden = col("VPX.Import.Hidden")
    hidden.hide_render = True
    lc = bpy.context.view_layer.layer_collection.children.get(hidden.name)
    if lc is not None:
        lc.hide_viewport = True                   # eye icon off: keeps the viewport readable
    lights_root = col("VLM.Lights")
    bake_root = col("VLM.Bake")
    role_cols = {}
    for role, name in B["light_collections"].items():
        c = col(name, lights_root)
        c.vlmSettings.light_mode = "split"
        role_cols[role] = c
    flashers = set(R["additive_flashers"]) - set(B.get("keep_flasher_lights", []))
    rx_obj = [re.compile(x) for x in B.get("exclude_objects", [])]
    rx_mat = [re.compile(x) for x in B.get("exclude_materials", [])]

    unknown = []
    for o in [o for o in bpy.data.objects if o.type == "LIGHT" and o.vlmSettings.vpx_object]:
        v = o.vlmSettings.vpx_object
        if v == "VPX.Env":
            move_to(o, hidden)
            continue
        info = R["lights"].get(v)
        if v in flashers and info is None:
            move_to(o, hidden)
            continue
        if info is None:
            unknown.append(o.name)
            continue
        if info["role"] == "exclude":
            move_to(o, hidden)
        else:
            if o.name not in role_cols[info["role"]].objects:
                move_to(o, role_cols[info["role"]])
            for x in [o] + [p for p in bpy.data.objects if p.vlmSettings.vpx_object == v and p.type == "LIGHT"]:
                x.vlmSettings.is_rgb_led = info["rgb"]
    if unknown:
        note("lights with no role in resolved.json (left where they are): " + ", ".join(sorted(unknown)))

    n = 0
    for o in [o for o in bpy.data.objects if o.vlmSettings.vpx_object and o.name not in hidden.all_objects]:
        v = o.vlmSettings.vpx_object
        mats = [m.name.casefold() for m in getattr(o.data, "materials", []) if m] if o.type in ("MESH", "CURVE") else []
        if (v and any(r.search(v) for r in rx_obj)) or any(r.search(m.removeprefix("vpx.mat.")) for m in mats for r in rx_mat):
            move_to(o, hidden)
            n += 1
    note(f"moved {n} excluded parts to VPX.Import.Hidden")

    mov = bpy.data.collections.get("Movables")
    if mov is not None and not B.get("bake_movables", False):
        k = 0
        for o in list(mov.all_objects):
            move_to(o, hidden)
            k += 1
        if k:
            note(f"moved {k} movable parts to Hidden (they stay live VPX parts; bake_movables is off)")

    for c in ("All Lights", "VPX.Import.Lights"):
        c = bpy.data.collections.get(c)
        if c is not None:
            for o in list(c.all_objects):
                note(f"light left in {c.name}: {o.name}")
            if not c.all_objects:
                bpy.data.collections.remove(c)
    return role_cols


# ------------------------------------------------------------------ 3b. wire ramp heights

def fix_wire_ramps():
    """VLM's importer puts the upper wires RADY above the lower ones and the lower wires
    on the ramp surface. VPX (ramp.cpp PrepareHabitrail) lifts the lower wires 3 VPU and
    the upper wires RADY/2. Re-applied whenever Update regenerated the curve (tagged)."""
    n = 0
    for name, w in R.get("wire_ramps", {}).items():
        o = next((o for o in bpy.data.objects if o.vlmSettings.vpx_object == name and o.vlmSettings.vpx_subpart == "" and o.type == "CURVE"), None)
        if o is None or o.data.get("vlm_wire_fix"):
            continue
        sp = o.data.splines
        n_bottom = 2
        expected = {1: 4, 2: 2, 3: 3, 4: 3}[w["type"]]
        if len(sp) != expected:
            note(f"wire ramp {name}: {len(sp)} wires, expected {expected}; not adjusted")
            continue
        for i, spline in enumerate(sp):
            dz = 3.0 if i < n_bottom else (w["wire_distance_y"] * 0.5 - w["wire_distance_y"])
            for bp in spline.bezier_points:
                bp.co.z += dz * S
                bp.handle_left.z += dz * S
                bp.handle_right.z += dz * S
        o.data["vlm_wire_fix"] = True
        n += 1
    if n:
        note(f"wire ramps: moved wires to VPX heights on {n} ramp(s)")


# ------------------------------------------------------------------ 3c. wall side texture coordinates

def fix_wall_side_uvs():
    """VPX maps a wall's side image once around the outline: u = 0 at drag point 0,
    growing with perimeter length in drag point order (DragPointCurve::GetTextureCoords).
    VLM's importer gets the start/direction wrong on some walls (e.g. DeanSign: the front
    face showed the short end's slice of the image). Recompute u on the side faces."""
    fixed, skipped = [], []
    for name, w in R.get("side_textured_walls", {}).items():
        if not isinstance(w, dict):
            continue
        o = next((o for o in bpy.data.objects if o.vlmSettings.vpx_object == name and o.vlmSettings.vpx_subpart == "" and o.type == "MESH"), None)
        if o is None:
            continue
        if not all(p[2] for p in w["points"]):
            skipped.append(name)                  # explicit texture coordinates: not handled
            continue
        if any(len(p) > 4 and p[4] for p in w["points"]):
            continue                              # curved outline: VLM's own mapping is kept (not verified against VPX)
        me = o.data
        if not me.uv_layers:
            continue
        mw = o.matrix_world
        key = lambda co: (round(co.x, 5), round(co.y, 5))
        sides = [p for p in me.polygons if abs(p.normal.z) < 0.5]
        adj, pos = {}, {}
        face_ends = {}
        for p in sides:
            ks = []
            for vi in p.vertices:
                co = mw @ me.vertices[vi].co
                k = key(co)
                pos[k] = co
                if k not in ks:
                    ks.append(k)
            if len(ks) != 2:
                continue
            a, b = ks
            adj.setdefault(a, set()).add(b)
            adj.setdefault(b, set()).add(a)
            face_ends[p.index] = (a, b)
        if len(adj) < 3 or any(len(v) != 2 for v in adj.values()):
            skipped.append(name)
            continue
        dp = [mathutils.Vector((x * S, -y * S)) for x, y, *_ in w["points"]]
        start = min(adj, key=lambda k: (mathutils.Vector(k) - dp[0]).length)
        nxt = min(adj[start], key=lambda k: (mathutils.Vector(k) - dp[1]).length)
        ring, prev, cur = [start], start, nxt
        while cur != start:
            ring.append(cur)
            prev, cur = cur, next(k for k in adj[cur] if k != prev)
        cum = [0.0]
        for i in range(1, len(ring) + 1):
            a, b = ring[i - 1], ring[i % len(ring)]
            cum.append(cum[-1] + (mathutils.Vector(a) - mathutils.Vector(b)).length)
        total = cum[-1]
        idx = {k: i for i, k in enumerate(ring)}
        uv = me.uv_layers.active.data
        for p in sides:
            if p.index not in face_ends:
                continue
            a, b = face_ends[p.index]
            ia, ib = idx[a], idx[b]
            if (ia + 1) % len(ring) == ib:
                ua, ub = cum[ia] / total, cum[ia + 1] / total
            else:
                ub, ua = cum[ib] / total, cum[ib + 1] / total
            for li in p.loop_indices:
                k = key(mw @ me.vertices[me.loops[li].vertex_index].co)
                uv[li].uv = ((ua if k == a else ub), uv[li].uv[1])
        fixed.append(name)
    if fixed:
        note(f"wall side UVs recomputed (VPX mapping) on {len(fixed)} wall(s)")
    if skipped:
        note("wall side UVs NOT checked (explicit texture coords or unusual mesh): " + ", ".join(skipped))


# ------------------------------------------------------------------ 4. GI + fixtures

def setup_gi(role_cols):
    cfg = B["gi"]
    for o in role_cols["gi"].objects:
        if o.type != "LIGHT":
            continue
        o.data.energy = cfg["energy_w"]
        o.data.shadow_soft_size = cfg.get("radius_m", o.data.shadow_soft_size)
        light_nodes(o.data, cfg["blackbody_k"])
        o.vlmSettings.import_mesh = False      # keep energy + nodes across Update; position still follows VPX


def setup_fixtures(role_cols):
    cfg = B.get("fixture", {})
    if "radius_m" not in cfg:
        return
    for o in role_cols["fixture"].objects:
        if o.type == "LIGHT" and o.data.type in ("POINT", "SPOT"):
            o.data.shadow_soft_size = cfg["radius_m"]


# ------------------------------------------------------------------ 4b. materials from other .blend files

def _copy_modifiers(src, dst, overrides=None):
    """overrides: {modifier name: {input name: value}} applied after the copy (spec modifier_inputs).
    Modifiers dst has that the reference doesn't (VLM's import Bevel) are turned off: a bevel ahead
    of Extrude Plastic merges the slab's faces, so the plastic extrudes 6.4 mm thick (top 2.4 mm
    above the VPX height, through Ramp009) and the decal print is lost."""
    for d in dst.modifiers:
        if d.name not in src.modifiers:
            d.show_viewport = d.show_render = False
    for m in src.modifiers:                         # create or re-sync (settings follow the reference every run)
        n = dst.modifiers.get(m.name) or dst.modifiers.new(m.name, m.type)
        for p in m.bl_rna.properties:
            if p.is_readonly or p.identifier in ("name", "type"):
                continue
            try:
                setattr(n, p.identifier, getattr(m, p.identifier))
            except Exception:
                pass
        if m.type == "NODES" and m.node_group:
            props = getattr(m, "properties", None)          # Blender 5.x: modifier.properties.inputs.<id>
            for item in m.node_group.interface.items_tree:
                if getattr(item, "in_out", None) != "INPUT" or item.socket_type == "NodeSocketGeometry":
                    continue
                k = item.identifier
                try:
                    if props is not None and hasattr(props, "inputs"):
                        si, di = getattr(props.inputs, k), getattr(n.properties.inputs, k)
                        for attr in ("type", "attribute_name", "value"):
                            if hasattr(si, attr):
                                setattr(di, attr, getattr(si, attr))
                    else:                                    # Blender 4.x: ID properties
                        n[k] = m[k]
                except Exception as e:
                    note(f"modifier {m.name}: could not copy input {item.name} ({e})")
            for iname, val in (overrides or {}).get(m.name, {}).items():
                ids = [i.identifier for i in m.node_group.interface.items_tree
                       if getattr(i, "in_out", None) == "INPUT" and i.name == iname]
                if not ids:
                    note(f"modifier {m.name}: no input named {iname}")
                    continue
                getattr(n.properties.inputs, ids[0]).value = val


def _match_face_materials(ref, dst):
    """Give dst's faces the reference's top / side / bottom material indices. VLM imports a wall with
    one material on every face; the plastic modifiers (Extrude, Apply Decal) key off the index, so a
    wall with all faces on index 0 is treated as all top: it extrudes the wrong way and loses the print."""
    if ref.type != "MESH" or dst.type != "MESH":
        return
    def role(n):
        return "top" if n.z > 0.5 else "bottom" if n.z < -0.5 else "side"
    idx = {}
    for p in ref.data.polygons:
        idx.setdefault(role(p.normal), p.material_index)
    if len(set(idx.values())) < 2:
        return
    for p in dst.data.polygons:
        p.material_index = idx.get(role(p.normal), p.material_index)


def fix_missing_images():
    """Appended library materials keep paths relative to their own .blend, often Windows-style
    ("//textures\\Scratches.jpeg"); in this file they point nowhere and render magenta. Find each
    missing file by name next to the source .blend files and in the parts library's Shared/Textures."""
    roots = set()
    if B.get("insert_library"):
        lib = os.path.dirname(os.path.expanduser(B["insert_library"]))
        roots |= {lib, os.path.join(os.path.dirname(lib), "Shared")}
    for rule in B.get("materials", []):
        roots.add(os.path.dirname(os.path.expanduser(rule["source"])))
    index = {}
    for r in roots:
        for d, _, fs in os.walk(r):
            for f in fs:
                index.setdefault(f.casefold(), os.path.join(d, f))
    fixed, missing = [], []
    for img in bpy.data.images:
        if img.source != "FILE" or img.packed_file or not img.filepath:
            continue
        if os.path.exists(bpy.path.abspath(img.filepath)):
            continue
        base = re.split(r"[\\/]", img.filepath)[-1].casefold()
        if base in index:
            img.filepath = index[base]
            img.reload()
            fixed.append(img.name)
        elif img.users:
            missing.append(img.name)
    if fixed:
        note(f"relinked missing images: {', '.join(fixed)}")
    if missing:
        note(f"images still missing (render magenta): {', '.join(missing)}")


def _relink_images(mat):
    """Appended materials bring their own copy of a VPX.Tex.* image: use this scene's."""
    for n in mat.node_tree.nodes:
        img = getattr(n, "image", None)
        if img is None:
            continue
        base = re.sub(r"\.\d{3}$", "", img.name)
        if base != img.name and bpy.data.images.get(base):
            n.image = bpy.data.images[base]


def setup_materials():
    """spec blender.materials: append a material (or a reference object's materials and
    modifiers) from another .blend once, then assign by object name or VPX material."""
    bake_root = col("VLM.Bake")
    for rule in B.get("materials", []):
        tag = rule["name"]
        ref_name = f"VLM.Ref.{tag}"
        ref = bpy.data.objects.get(ref_name)
        mats = [m for m in bpy.data.materials if m.get("vlm_rule") == tag]
        if ref is not None and not [m for m in ref.data.materials if m]:
            # A reference whose mesh lost its materials (VLM Update rewrote a same-named VPX.* mesh
            # in an earlier run) is useless: drop it and append it again.
            note(f"materials '{tag}': reference lost its materials, re-appending")
            bpy.data.objects.remove(ref)
            ref, mats = None, []
        if not mats and ref is None:
            path = os.path.expanduser(rule["source"])
            if not os.path.exists(path):
                note(f"materials '{tag}': source not found {path}")
                continue
            with bpy.data.libraries.load(path, link=False) as (src, dst):
                if "source_object" in rule:
                    dst.objects = [rule["source_object"]]
                else:
                    dst.materials = [rule["source_material"]]
            if "source_object" in rule:
                ref = dst.objects[0]
                ref.name = ref_name
                ref.use_fake_user = True
                ref.vlmSettings.vpx_object = ""          # never matched as a table part
                ref.data.name = ref_name                 # a VPX.* mesh name would be rewritten by VLM Update
                mats = [m for m in ref.data.materials if m]
            else:
                mats = [dst.materials[0]]
            for m in mats:
                m["vlm_rule"] = tag
                m.use_fake_user = True                   # survive even if every user loses it
                _relink_images(m)
            note(f"materials '{tag}': appended {', '.join(m.name for m in mats)} from {os.path.basename(path)}")
        targets = []
        named = set(rule.get("objects", []))
        for o in bpy.data.objects:                # named objects: anywhere (brings them back from Hidden)
            if o.name.startswith("VLM.Ref."):
                for c in list(o.users_collection):     # references stay out of the scene (fake user keeps them)
                    c.objects.unlink(o)
                o.vlmSettings.vpx_object = ""
                continue
            if o.type in ("MESH", "CURVE") and o.vlmSettings.vpx_object in named and o.vlmSettings.vpx_subpart == "":
                targets.append(o)
        for o in bake_root.all_objects:
            if o.type not in ("MESH", "CURVE") or o in targets:
                continue
            if rule.get("vpx_materials"):
                names = [m.name.casefold().removeprefix("vpx.mat.") for m in o.data.materials if m]
                if any(n == vm or n.startswith(vm + ".") for n in names for vm in rule["vpx_materials"]):
                    targets.append(o)
        for o in targets:
            if ref is not None:                   # same slot layout as the reference object
                o.data.materials.clear()
                first = next((m for m in ref.data.materials if m), None)
                for m in ref.data.materials:            # empty reference slots would render default grey
                    o.data.materials.append(m or first)
                if rule.get("copy_modifiers"):
                    _match_face_materials(ref, o)
                    _copy_modifiers(ref, o, rule.get("modifier_inputs"))
            else:
                for i in range(len(o.data.materials)):
                    o.data.materials[i] = mats[0]
                if not o.data.materials:
                    o.data.materials.append(mats[0])
            if rule.get("collection") or o.name not in bake_root.all_objects:
                c = col(rule.get("collection", "Parts"), bake_root)
                if o.name not in c.objects:
                    move_to(o, c)
        note(f"materials '{tag}': {len(targets)} object(s)")


def setup_gi_bulbs(role_cols):
    cfg = B.get("gi_bulb_mesh", {})
    if not cfg.get("enabled"):
        return
    lib = os.path.expanduser(cfg["library"])
    name = cfg["object"]
    src = bpy.data.objects.get(name)
    if src is None:
        with bpy.data.libraries.load(lib, link=False) as (data_from, data_to):
            data_to.objects = [name]
        src = data_to.objects[0]
    parts = col("Parts", col("VLM.Bake"))
    for o in role_cols["gi"].objects:
        bn = f"GIBulb.{o.vlmSettings.vpx_object}"
        b = bpy.data.objects.get(bn) or bpy.data.objects.new(bn, src.data)
        if bn not in parts.objects:
            parts.objects.link(b)
        b.location = (o.location.x, o.location.y, 0.0)
    note(f"placed {len(role_cols['gi'].objects)} {name} bulb meshes")


# ------------------------------------------------------------------ 5. paired inserts

def build_prism(name, poly_xy, z_top, depth, mat, walls_only=False, cap_bottom=True):
    me = bpy.data.meshes.get(name) or bpy.data.meshes.new(name)
    bm = bmesh.new()
    top = [bm.verts.new((x, y, z_top)) for x, y in poly_xy]
    bot = [bm.verts.new((x, y, z_top - depth)) for x, y in poly_xy]
    n = len(poly_xy)
    if not walls_only:
        bm.faces.new(top)
    if cap_bottom:
        bm.faces.new(list(reversed(bot)))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((top[i], bot[i], bot[j], top[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if walls_only:                                 # light-stopper well: normals point inward
        for f in bm.faces:
            f.normal_flip()
    bm.to_mesh(me)
    bm.free()
    me.materials.clear()
    me.materials.append(mat)
    return me


INSERT_MAT_VERSION = 2


def insert_plastic_mat(color_int):
    """Acrylic insert: mostly clear, a little milky (readable when unlit), with a
    starburst moulded into the underside (radial bump on downward faces only),
    which refracts into the classic sunburst when lit from below."""
    cfg = B["insert"]
    rgb = vpx_rgb(color_int)
    name = f"VLM Insert Plastic {color_int:06x}"
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    if m.get("vlm_version") == INSERT_MAT_VERSION and m.get("vlm_cfg") == json.dumps(cfg, sort_keys=True):
        return m
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, Lk = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    p = N("ShaderNodeBsdfPrincipled")
    p.inputs["Base Color"].default_value = (*rgb, 1)
    p.inputs["Roughness"].default_value = cfg.get("plastic_roughness", 0.15)
    p.inputs["Transmission Weight"].default_value = cfg.get("plastic_transmission", 0.88)
    p.inputs["IOR"].default_value = 1.49                       # acrylic
    tc = N("ShaderNodeTexCoord")
    sep = N("ShaderNodeSeparateXYZ"); Lk(tc.outputs["Object"], sep.inputs[0])
    ang = N("ShaderNodeMath"); ang.operation = "ARCTAN2"
    Lk(sep.outputs["Y"], ang.inputs[0]); Lk(sep.outputs["X"], ang.inputs[1])
    mul = N("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = cfg.get("starburst_rays", 24)
    Lk(ang.outputs[0], mul.inputs[0])
    sin = N("ShaderNodeMath"); sin.operation = "SINE"; Lk(mul.outputs[0], sin.inputs[0])
    ab = N("ShaderNodeMath"); ab.operation = "ABSOLUTE"; Lk(sin.outputs[0], ab.inputs[0])
    geo = N("ShaderNodeNewGeometry")
    sepn = N("ShaderNodeSeparateXYZ"); Lk(geo.outputs["Normal"], sepn.inputs[0])
    down = N("ShaderNodeMath"); down.operation = "LESS_THAN"; down.inputs[1].default_value = -0.5
    Lk(sepn.outputs["Z"], down.inputs[0])
    strength = N("ShaderNodeMath"); strength.operation = "MULTIPLY"; strength.inputs[1].default_value = cfg.get("starburst_strength", 1.0)
    Lk(down.outputs[0], strength.inputs[0])
    bump = N("ShaderNodeBump"); bump.inputs["Distance"].default_value = 0.0006
    Lk(ab.outputs[0], bump.inputs["Height"]); Lk(strength.outputs[0], bump.inputs["Strength"])
    Lk(bump.outputs["Normal"], p.inputs["Normal"])
    Lk(p.outputs[0], out.inputs[0])
    m["vlm_version"] = INSERT_MAT_VERSION
    m["vlm_cfg"] = json.dumps(cfg, sort_keys=True)
    return m


def stopper_mat():
    def build(m):
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = (0.8, 0.8, 0.8, 1)   # white-painted insert well
        p.inputs["Roughness"].default_value = 0.8
    return material("VLM Insert Well", build)


# ---- library insert meshes (pinball-parts Inserts.blend) ---------------------------

LIB_COLORS = {                                   # library plastic materials and their nominal colour
    "Insert - White Clear": (1, 1, 1), "Insert - Red": (1, 0, 0), "Insert - Green": (0, 1, 0),
    "Insert - Blue": (0, 0, 1), "Insert - Amber": (1, 0.55, 0), "Insert - Yellow": (1, 1, 0),
}


def _outline_frame(pts):
    """Minimum-area rectangle of 2D points: (center, long-axis unit vector, long, short, tip unit vector or None)."""
    import itertools
    hull = pts if len(pts) < 4 else _hull(pts)
    best = None
    for i in range(len(hull)):
        e = hull[(i + 1) % len(hull)] - hull[i]
        if e.length < 1e-9:
            continue
        u = e.normalized(); v = mathutils.Vector((-u.y, u.x))
        a = [p.dot(u) for p in pts]; b = [p.dot(v) for p in pts]
        area = (max(a) - min(a)) * (max(b) - min(b))
        if best is None or area < best[0]:
            best = (area, u, v, min(a), max(a), min(b), max(b))
    _, u, v, a0, a1, b0, b1 = best
    if (a1 - a0) < (b1 - b0):
        u, v, a0, a1, b0, b1 = v, -u, b0, b1, -a1, -a0
    center = u * (a0 + a1) / 2 + v * (b0 + b1) / 2
    L = a1 - a0
    def width(lo, hi):
        sel = [p.dot(v) for p in pts if lo <= p.dot(u) <= hi]
        return (max(sel) - min(sel)) if sel else 0
    w_hi, w_lo = width(a1 - 0.15 * L, a1), width(a0, a0 + 0.15 * L)
    tip = None
    if abs(w_hi - w_lo) > 0.15 * (b1 - b0):        # clearly tapered: the narrow end is the tip
        tip = u if w_hi < w_lo else -u
    return center, u, L, b1 - b0, tip


def _hull(pts):
    P = sorted(set((round(p.x, 7), round(p.y, 7)) for p in pts))
    if len(P) < 3:
        return [mathutils.Vector(p) for p in P]
    def cross(o, a, b): return (a[0]-o[0])*(b[1]-o[1]) - (a[1]-o[1])*(b[0]-o[0])
    lo, hi = [], []
    for p in P:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0: lo.pop()
        lo.append(p)
    for p in reversed(P):
        while len(hi) >= 2 and cross(hi[-2], hi[-1], p) <= 0: hi.pop()
        hi.append(p)
    return [mathutils.Vector(p) for p in lo[:-1] + hi[:-1]]


def library_insert(lib_name):
    """Append a library insert once; keep a modifier-applied copy of its mesh plus its top-outline frame."""
    mname = f"VLM.Insert.{lib_name}"
    me = bpy.data.meshes.get(mname)
    if me is not None and "vlm_top" in me:
        return me
    path = os.path.expanduser(B["insert_library"])
    with bpy.data.libraries.load(path, link=False) as (src, dst):
        if lib_name not in src.objects:
            raise RuntimeError(f"library insert '{lib_name}' not in {path}")
        dst.objects = [lib_name]
        dst.materials = [m for m in LIB_COLORS if m in src.materials]
    ref = dst.objects[0]
    bpy.context.scene.collection.objects.link(ref)            # evaluate modifiers (mirror)
    ref.location = (0, 0, 0); ref.rotation_euler = (0, 0, 0)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ref.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    me.name = mname
    bpy.data.objects.remove(ref)
    pv = [p for p in me.polygons if p.material_index == 0]
    zmax = max(me.vertices[i].co.z for p in pv for i in p.vertices)
    top = [me.vertices[i].co.xy.copy() for p in pv for i in p.vertices if me.vertices[i].co.z > zmax - 0.0003]
    c, u, L, W, tip = _outline_frame(top)
    me["vlm_top"] = {"z": zmax, "c": list(c), "u": list(u), "tip": list(tip) if tip else None, "L": L, "W": W}
    me.use_fake_user = True
    note(f"library insert appended: {lib_name} (top {L*1000:.1f} x {W*1000:.1f} mm)")
    return me


_LIB_MASK = {}
_CELL = 0.00025


def _pip(px, py, poly):
    """Even-odd point-in-polygon for numpy arrays of points."""
    import numpy as np
    inside = np.zeros(px.shape, bool)
    n = len(poly)
    for i in range(n):
        x0, y0 = poly[i]; x1, y1 = poly[(i + 1) % n]
        if y0 == y1:
            continue
        c = ((y0 > py) != (y1 > py)) & (px < (x1 - x0) * (py - y0) / (y1 - y0) + x0)
        inside ^= c
    return inside


def _library_mask(me):
    """Raster of the library insert's plastic top (union of its top faces), centred on its area centroid."""
    import numpy as np
    if me.name in _LIB_MASK:
        return _LIB_MASK[me.name]
    z = me["vlm_top"]["z"]
    faces = [[me.vertices[i].co.xy.copy() for i in p.vertices] for p in me.polygons
             if p.material_index == 0 and all(me.vertices[i].co.z > z - 0.0003 for i in p.vertices)]
    xs = [v.x for f in faces for v in f]; ys = [v.y for f in faces for v in f]
    x0, y0 = min(xs) - _CELL, min(ys) - _CELL
    nx, ny = int((max(xs) - x0) / _CELL) + 2, int((max(ys) - y0) / _CELL) + 2
    gx, gy = np.meshgrid(x0 + (np.arange(nx) + 0.5) * _CELL, y0 + (np.arange(ny) + 0.5) * _CELL)
    m = np.zeros(gx.shape, bool)
    for f in faces:
        fx = [v.x for v in f]; fy = [v.y for v in f]
        sel = (gx >= min(fx)) & (gx <= max(fx)) & (gy >= min(fy)) & (gy <= max(fy))
        if sel.any():
            m[sel] |= _pip(gx[sel], gy[sel], [(v.x, v.y) for v in f])
    c = mathutils.Vector((gx[m].mean(), gy[m].mean()))
    _LIB_MASK[me.name] = (m, x0, y0, c, int(m.sum()))
    return _LIB_MASK[me.name]


def _fit_library(me, poly):
    """Best rotation (and mirror) of the library top onto the hole polygon, by silhouette overlap (IoU).
    Returns (angle, mirror, lib_centroid, hole_centroid, fraction of the hole covered by the insert top)."""
    import numpy as np
    m, x0, y0, lc, n_lib = _library_mask(me)
    xs = [p[0] for p in poly]; ys = [p[1] for p in poly]
    gx, gy = np.meshgrid(np.arange(min(xs), max(xs), _CELL) + _CELL / 2, np.arange(min(ys), max(ys), _CELL) + _CELL / 2)
    inside = _pip(gx, gy, poly)
    hx, hy = gx[inside], gy[inside]
    hc = mathutils.Vector((hx.mean(), hy.mean()))
    dx, dy = hx - hc.x, hy - hc.y
    best = (-1, 0, False)
    for mirror in (False, True):
        for deg in range(0, 360):
            a = math.radians(deg)
            # hole point -> library frame: inverse rotate, then (optionally) mirror y
            lx = math.cos(a) * dx + math.sin(a) * dy
            ly = -math.sin(a) * dx + math.cos(a) * dy
            if mirror:
                ly = -ly
            ix = ((lx + lc.x - x0) / _CELL).astype(int); iy = ((ly + lc.y - y0) / _CELL).astype(int)
            ok = (ix >= 0) & (iy >= 0) & (ix < m.shape[1]) & (iy < m.shape[0])
            inter = int(m[iy[ok], ix[ok]].sum())
            iou = inter / (len(hx) + n_lib - inter)
            if iou > best[0] + 1e-9:
                best = (iou, a, mirror, inter / len(hx))
    iou, a, mirror, cover = best
    return a, mirror, lc, hc, cover


def library_color_material(color_int):
    rgb = vpx_rgb(color_int, linear=False)
    name = min(LIB_COLORS, key=lambda m: sum((a - b) ** 2 for a, b in zip(LIB_COLORS[m], rgb)))
    return bpy.data.materials.get(name)


def setup_inserts(role_cols):
    cfg = B["insert"]
    under = col("UnderPF", col("VLM.Bake"))
    under.vlmSettings.bake_mode = "group"
    under.vlmSettings.is_opaque = False
    under.vlmSettings.depth_bias = 500
    lcol = role_cols["insert"]
    smat = stopper_mat()
    built = n_lib = 0
    lib_for = {n: g["library"] for g in R.get("insert_holes", {}).get("groups", []) for n in g["inserts"]}
    for name, ins in R["inserts"].items():
        L = R["lights"][name]
        cx, cy = vpx_xy(L["center"])
        poly = [(x * S, -y * S) for x, y in ins["polygon_vpu"]]
        # polygon winding: make it counter-clockwise seen from above (+Z)
        area = sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))
        if area < 0:
            poly.reverse()
        local = [(x - cx, y - cy) for x, y in poly]
        bname = f"INS.{name}"
        wname = f"INS.{name}.Well"
        lib_name = lib_for.get(name)

        if lib_name:
            # library insert, unscaled, aligned to the hole (centre, axis, tip)
            me = library_insert(lib_name)
            t = me["vlm_top"]
            _, _, hL, hW, _ = _outline_frame([mathutils.Vector(p) for p in poly])
            ang, mirror, lc, hc, cover = _fit_library(me, poly)
            mir = mathutils.Matrix(((1, 0), (0, -1 if mirror else 1)))
            rot = mathutils.Matrix.Rotation(ang, 2) @ mir
            body = bpy.data.objects.get(bname)
            if body is None or body.data is not me:
                if body is not None:
                    bpy.data.objects.remove(body)
                body = bpy.data.objects.new(bname, me)
            if bname not in under.objects:
                under.objects.link(body)
            loc2 = hc - rot @ lc
            body.location = (loc2.x, loc2.y, -0.00025 - t["z"])
            body.rotation_euler = (0, 0, ang)
            body.scale = (1, -1 if mirror else 1, 1)
            body.vlmSettings.indirect_only = False
            cm = library_color_material(L["color"])
            if cm and body.material_slots:
                body.material_slots[0].link = "OBJECT"
                body.material_slots[0].material = cm
            # flat bake target over the hole: VLM projects the detailed insert onto it
            tname = f"INS.{name}.BT"
            tme = build_prism(tname, [(x, y) for x, y in poly], 0.0, 0.0005, smat)
            tgt = bpy.data.objects.get(tname) or bpy.data.objects.new(tname, tme)
            tgt.data = tme
            setup = col("VLM Setup")
            if tname not in setup.objects:
                move_to(tgt, setup) if tgt.users_collection else setup.objects.link(tgt)
            tgt.location = (0, 0, -0.00025)
            body.vlmSettings.bake_to = tgt
            if bpy.data.objects.get(wname):                 # traced-insert leftovers
                bpy.data.objects.remove(bpy.data.objects[wname])
            n_lib += 1
            if mirror:
                note(f"insert {name}: {lib_name} mirrored to match the hole")
            if cover < 0.97:                                # holes are ~1.5 mm smaller than the top, so ~100% expected
                note(f"insert {name}: {lib_name} covers only {cover:.0%} of its hole")
            if abs(hL - t["L"]) > 0.004 or abs(hW - t["W"]) > 0.004:
                note(f"insert {name}: hole {hL*1000:.1f}x{hW*1000:.1f} mm vs {lib_name} top {t['L']*1000:.1f}x{t['W']*1000:.1f} mm")
        else:
            # traced insert (no library part assigned)
            body = bpy.data.objects.get(bname)
            me = build_prism(bname, local, -0.00025, cfg["body_depth_m"], insert_plastic_mat(L["color"]))
            if body is None or body.data.name != bname:
                if body is not None:
                    bpy.data.objects.remove(body)
                body = bpy.data.objects.new(bname, me)
            body.data = me
            if bname not in under.objects:
                move_to(body, under) if body.users_collection else under.objects.link(body)
            body.location = (cx, cy, 0.0)
            body.rotation_euler = (0, 0, 0)
            body.vlmSettings.indirect_only = False
            body.vlmSettings.bake_to = None
            well = bpy.data.objects.get(wname)
            wme = build_prism(wname, local, -0.00025 - cfg["body_depth_m"] * 0.5, cfg["well_depth_m"], smat, walls_only=True)
            if well is None:
                well = bpy.data.objects.new(wname, wme)
            well.data = wme
            if wname not in under.objects:
                move_to(well, under) if well.users_collection else under.objects.link(well)
            well.location = (cx, cy, 0.0)
            well.vlmSettings.indirect_only = True

        # top light: the POINT VLM imported for this VPX light
        tops = [o for o in bpy.data.objects if o.type == "LIGHT" and o.vlmSettings.vpx_object == name and o.vlmSettings.vpx_subpart == ""]
        if not tops:
            note(f"insert {name}: no imported light found, skipped")
            continue
        top = tops[0]
        if top.data.type != "POINT":
            top.data.type = "POINT"
        if top.data.users > 1:
            top.data = top.data.copy()
        top.data.energy = cfg["top_energy_w"]
        top.data.shadow_soft_size = cfg["top_radius_m"]
        light_nodes(top.data, cfg["blackbody_k"], tint=vpx_rgb(L["color"]))
        top.location = (cx, cy, cfg["top_z_m"])
        lock(top)
        if top.name not in lcol.objects:
            move_to(top, lcol)

        # under light: AREA disk, same VPX light, own subpart so Update never matches it
        uname = f"{name}.Under"
        u = next((o for o in bpy.data.objects if o.type == "LIGHT" and o.vlmSettings.vpx_object == name and o.vlmSettings.vpx_subpart == "Under"), None)
        if u is None:
            ld = bpy.data.lights.new(uname, "AREA")
            u = bpy.data.objects.new(uname, ld)
            lcol.objects.link(u)
        u.data.shape = "DISK"
        fit = cfg.get("under_fit", 0.8) * min(ins["size_mm"]) / 1000.0     # stay inside the well
        u.data.size = min(cfg["under_size_m"], fit)
        u.data.energy = cfg["under_energy_w"]
        light_nodes(u.data, cfg["blackbody_k"])
        u.location = (cx, cy, cfg["under_z_m"])
        u.rotation_euler = (0.0, math.pi, 0.0)       # emit upward
        u.vlmSettings.vpx_object = name
        u.vlmSettings.vpx_subpart = "Under"
        u.vlmSettings.is_rgb_led = top.vlmSettings.is_rgb_led
        lock(u)
        if u.name not in lcol.objects:
            move_to(u, lcol)
        built += 1
    note(f"built {built} paired inserts ({n_lib} library parts, {built - n_lib} traced) + POINT + AREA")


# ------------------------------------------------------------------ 6. playfield, world, render

def setup_playfield():
    pf = next((o for o in bpy.data.objects if o.vlmSettings.vpx_object == "Playfield" and o.vlmSettings.vpx_subpart == "" and o.type == "MESH"), None)
    if pf is None:
        note("PLAYFIELD NOT FOUND")
        return
    pfc = bpy.data.collections.get("Playfield")
    if pfc is not None:
        pfc.vlmSettings.is_opaque = False

    img = bpy.data.images.load(R["playfield_image"], check_existing=True)
    img.reload()
    hole = bpy.data.images.load(R["hole_mask"], check_existing=True)
    hole.reload()
    hole.colorspace_settings.name = "Non-Color"

    m = bpy.data.materials.get("VLM Playfield") or bpy.data.materials.new("VLM Playfield")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, Lk = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    p = N("ShaderNodeBsdfPrincipled")
    t_img = N("ShaderNodeTexImage"); t_img.image = img; t_img.interpolation = "Cubic"
    t_hole = N("ShaderNodeTexImage"); t_hole.image = hole
    # print alpha inside the hole: 1 = printed decal, 0 = clear insert
    inv = N("ShaderNodeMath"); inv.operation = "SUBTRACT"; inv.inputs[0].default_value = 1.0
    Lk(t_img.outputs["Alpha"], inv.inputs[1])                      # 1 - alpha
    mul = N("ShaderNodeMath"); mul.operation = "MULTIPLY"
    Lk(t_hole.outputs["Color"], mul.inputs[0]); Lk(inv.outputs[0], mul.inputs[1])
    # clear = hole x (1 - print); printed areas in the hole stay a bit translucent
    tw = N("ShaderNodeMath"); tw.operation = "MULTIPLY_ADD"
    Lk(t_hole.outputs["Color"], tw.inputs[0]); tw.inputs[1].default_value = 0.35
    Lk(mul.outputs[0], tw.inputs[2])                                # 0.35*hole + clear
    clamp = N("ShaderNodeClamp"); Lk(tw.outputs[0], clamp.inputs[0])
    Lk(clamp.outputs[0], p.inputs["Transmission Weight"])
    mix = N("ShaderNodeMix"); mix.data_type = "RGBA"
    Lk(mul.outputs[0], mix.inputs["Factor"])
    Lk(t_img.outputs["Color"], mix.inputs[6]); mix.inputs[7].default_value = (1, 1, 1, 1)
    Lk(mix.outputs[2], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = 0.35
    Lk(p.outputs[0], out.inputs[0])
    m.surface_render_method = "BLENDED"
    if pf.data.materials:
        pf.data.materials[0] = m
    else:
        pf.data.materials.append(m)

    # Camera-ray holdout just under the playfield = alpha in the playfield bake over the inserts
    setup = col("VLM Setup")
    lc = bpy.context.view_layer.layer_collection.children.get("VLM Setup")
    if lc:
        lc.exclude = True
    mk = bpy.data.objects.get("Playfield.Mask")
    if mk is None:
        mk = bpy.data.objects.new("Playfield.Mask", pf.data.copy())
        setup.objects.link(mk)
    mk.data = pf.data.copy()
    mk.matrix_world = pf.matrix_world @ mathutils.Matrix.Translation((0, 0, -0.0001))

    def build(hm):
        nt = hm.node_tree
        nt.nodes.clear()
        o = nt.nodes.new("ShaderNodeOutputMaterial")
        lp = nt.nodes.new("ShaderNodeLightPath")
        mixs = nt.nodes.new("ShaderNodeMixShader")
        tr = nt.nodes.new("ShaderNodeBsdfTransparent")
        ho = nt.nodes.new("ShaderNodeHoldout")
        nt.links.new(lp.outputs["Is Camera Ray"], mixs.inputs[0])
        nt.links.new(tr.outputs[0], mixs.inputs[1])
        nt.links.new(ho.outputs[0], mixs.inputs[2])
        nt.links.new(mixs.outputs[0], o.inputs[0])
    mk.data.materials.clear()
    mk.data.materials.append(material("VLM Layer Separator", build))
    pf.vlmSettings.bake_mask = mk
    note("playfield: VLM Playfield material (clear over inserts) + Playfield.Mask holdout")


def setup_world_render():
    sc = bpy.context.scene
    wcfg = B["world"]
    w = bpy.data.worlds.get("VLM Room") or bpy.data.worlds.new("VLM Room")
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputWorld")
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Strength"].default_value = wcfg["strength"]
    path = os.path.expanduser(wcfg.get("hdri", ""))
    if path and os.path.exists(path):
        env = nt.nodes.new("ShaderNodeTexEnvironment")
        env.image = bpy.data.images.load(path, check_existing=True)
        nt.links.new(env.outputs[0], bg.inputs["Color"])
    else:
        bg.inputs["Color"].default_value = (0.5, 0.5, 0.5, 1)
        note(f"HDRI not found ({path}); grey world")
    nt.links.new(bg.outputs[0], out.inputs[0])
    sc.world = w
    for c in col("VLM.Lights").children:
        if c.vlmSettings.light_mode == "solid":
            c.vlmSettings.world = w

    sc.unit_settings.scale_length = 1.0
    sc.render.engine = "CYCLES"
    sc.cycles.device = "GPU"
    r = B["render"]
    sc.render.film_transparent = r["film_transparent"]
    sc.cycles.film_transparent_glass = r["transparent_glass"]
    sc.cycles.film_transparent_roughness = r["roughness_threshold"]
    try:
        sc.view_settings.view_transform = B.get("view_transform", "AgX")
    except TypeError:
        pass
    vs = sc.vlmSettings
    vs.export_mode = B.get("export_mode", "hide")
    if sc.camera is not None:
        bpy.ops.vlm.fitcamera("EXEC_DEFAULT", inclination=B.get("camera_inclination", 15.0))
        note(f"camera fitted (inclination {B.get('camera_inclination', 15.0)}), render {sc.render.resolution_x}x{sc.render.resolution_y}")


def preview():
    """Quick all-lights-on Cycles render from the bake camera -> build/vlm/preview.png (checkpoint 2)."""
    sc = bpy.context.scene
    keep = (sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage,
            sc.cycles.samples, sc.render.filepath, sc.render.film_transparent)
    lcs = {lc.name: lc.exclude for lc in bpy.context.view_layer.layer_collection.children}
    try:
        for lc in bpy.context.view_layer.layer_collection.children:
            lc.exclude = lc.name not in ("VLM.Bake", "VLM.Lights")
        f = B.get("preview_height", 1200) / sc.render.resolution_y
        sc.render.resolution_x, sc.render.resolution_y = int(keep[0] * f), int(keep[1] * f)
        sc.render.resolution_percentage = 100
        sc.cycles.samples = 32
        sc.render.film_transparent = False
        sc.render.filepath = os.path.join(os.path.dirname(R["blend"]), "preview.png")
        bpy.ops.render.render(write_still=True)
        note(f"preview render: {sc.render.filepath}")
    finally:
        (sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage,
         sc.cycles.samples, sc.render.filepath, sc.render.film_transparent) = keep
        for lc in bpy.context.view_layer.layer_collection.children:
            lc.exclude = lcs.get(lc.name, lc.exclude)


# ------------------------------------------------------------------ 7. report

def write_report(role_cols):
    bakes = [c.name for c in col("VLM.Bake").children]
    too_long = []
    for c in col("VLM.Lights").children:
        if c.vlmSettings.light_mode != "split":
            continue
        for v in sorted({o.vlmSettings.vpx_object for o in c.all_objects}):
            for b in bakes:
                n = f"LM_{c.name}_{v}_{b}".replace(".", "_").replace(" ", "_").replace("-", "_")
                if len(n) > 31:
                    too_long.append(n)
    if too_long:
        note("LIGHTMAP NAMES OVER 31 CHARS: " + ", ".join(too_long))
    lines = ["# VLM Blender prep report", "", *[f"- {x}" for x in report], "", "## Light collections", ""]
    for c in col("VLM.Lights").children:
        objs = sorted(c.all_objects, key=lambda o: o.name)
        lines.append(f"- **{c.name}** ({c.vlmSettings.light_mode}, {len({o.vlmSettings.vpx_object for o in objs})} scenarios, {len(objs)} lights)")
    lines += ["", "## Bake collections", ""]
    for c in col("VLM.Bake").children:
        objs = [o for o in c.all_objects if not o.hide_render]
        lines.append(f"- **{c.name}** ({c.vlmSettings.bake_mode}, {'opaque' if c.vlmSettings.is_opaque else 'non-opaque'}, depth bias {c.vlmSettings.depth_bias}): "
                     f"{sum(not o.vlmSettings.indirect_only for o in objs)} baked, {sum(o.vlmSettings.indirect_only for o in objs)} indirect")
    path = os.path.join(os.path.dirname(R["blend"]), "blender-report.md")
    open(path, "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))


def main():
    open_or_create()
    import_or_update()
    cleanup()
    role_cols = sort_and_exclude()
    fix_wire_ramps()
    fix_wall_side_uvs()
    setup_gi(role_cols)
    setup_fixtures(role_cols)
    setup_materials()
    setup_gi_bulbs(role_cols)
    setup_inserts(role_cols)
    fix_missing_images()
    setup_playfield()
    setup_world_render()
    report_new_parts()
    if B.get("preview", True):
        preview()
    write_report(role_cols)
    bpy.ops.wm.save_mainfile()


main()
