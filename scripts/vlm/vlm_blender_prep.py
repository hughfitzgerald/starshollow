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
  3. Sorts lights into GI / L / FL (Split), hides excluded lights, flasher lights and
     excluded parts; builds the movables (MV.*, spec blender.movables) in Movables.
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
from mathutils.bvhtree import BVHTree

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
    """Emission colour = Blackbody(temp) x tint (white if None). temp_k None: no blackbody, the
    emission colour is the tint (white if None). Rebuilt every run."""
    ld.use_nodes = True
    nt = ld.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputLight")
    em = nt.nodes.new("ShaderNodeEmission")
    if temp_k is None:
        em.inputs["Color"].default_value = (*(tint or (1.0, 1.0, 1.0)), 1.0)
        em.inputs["Strength"].default_value = 1.0
        nt.links.new(em.outputs[0], out.inputs[0])
        ld.color = (1, 1, 1)
        return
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
    try:                                             # Color Management > View: yours after the first import
        sc.view_settings.view_transform = ini.get("view_transform", "Standard")
    except TypeError:
        pass
    note(f"initial settings: PF render height {vs.render_height} at {vs.render_ratio}%, texture {vs.tex_size}, "
         f"{sc.cycles.samples} samples, denoise {vs.denoise_prefilter}")


def import_or_update():
    try:
        from vpx_lightmapper import vlm_vpz  # noqa: F401
    except ImportError:
        raise RuntimeError("this VLM can't read table packs: use the perf-prs build (hughfitzgerald/vpx_lightmapper) and restart Blender")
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
            note(f"VLM Import of {R['pack_dir']}")
            r = bpy.ops.vlm.new_from_vpx_operator("EXEC_DEFAULT", filepath=R["pack_dir"])
            apply_initial_settings()
        else:
            vs.table_file = bpy.path.relpath(R["pack_dir"])     # VLM exports next to the .blend, as "<pack> - VLM"
            note("VLM Update")
            r = bpy.ops.vlm.update_operator("EXEC_DEFAULT")
    if "FINISHED" not in r:
        raise RuntimeError(f"VLM import/update returned {r}")


# ------------------------------------------------------------------ 1b. VPX normals

_NORMALS_DONE = {}                      # object name -> True, for the check at the end of prep


def _pack_mesh_normals(path):
    """Vertex positions and normals of a pack mesh (.glb), in VLM's import space: the importer's
    (-x, -y, -z) of VPX's coordinates, in VPX units. The .glb has metres and y / z swapped."""
    import struct
    import numpy as np
    with open(path, "rb") as f:
        b = f.read()
    n = struct.unpack("<I", b[12:16])[0]
    j, start = json.loads(b[20:20 + n]), 20 + n + 8
    at = j["meshes"][0]["primitives"][0]["attributes"]

    def read(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        if a["componentType"] != 5126 or a["type"] != "VEC3" or v.get("byteStride", 12) != 12:
            raise ValueError("unexpected vertex format")
        o = start + v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(b, np.float32, a["count"] * 3, o).reshape(-1, 3).astype(np.float64)
    return -read(at["POSITION"])[:, (0, 2, 1)] / S, -read(at["NORMAL"])[:, (0, 2, 1)]


def restore_primitive_normals():
    """VLM's importer sets a primitive's VPX normals only on Blender before 4.1, so on 5.x every imported mesh
    is flat-shaded: screws, nuts, posts, the gazebo and the mug baked with visible facets (VLM_UPSTREAM_ISSUES.md
    #21). Put them back from the pack's meshes. Each face corner takes the normal of the pack vertex at its place
    that is closest to the face's own, so hard edges stay hard. A mesh a later step has changed is skipped and
    reported. Runs right after Update, which reimports the meshes, and before anything copies them."""
    import numpy as np
    from mathutils.kdtree import KDTree
    done, skipped, no_normals = 0, [], []
    seen = set()
    for o in bpy.data.objects:
        v = getattr(o, "vlmSettings", None)
        if o.type != "MESH" or v is None or not v.vpx_object or v.vpx_subpart or o.data in seen or not o.data.polygons:
            continue
        d = pack_part(v.vpx_object)
        if d.get("$type") != "primitive" or not d.get("use_mesh") or not d.get("mesh") or o.name != v.vpx_object:
            continue
        me = o.data
        seen.add(me)
        try:
            P, N = _pack_mesh_normals(os.path.join(R["pack_dir"], d["mesh"]))
        except Exception as e:
            skipped.append(f"{o.name} ({e})")
            continue
        ln = np.linalg.norm(N, axis=1)
        if (ln < 1e-6).mean() > 0.02:
            no_normals.append(o.name)
            continue
        N = N / np.maximum(ln, 1e-9)[:, None]
        kd = KDTree(len(P))
        for i, p in enumerate(P):
            kd.insert(p, i)
        kd.balance()
        tol = 2e-4 * float(np.linalg.norm(np.ptp(P, axis=0)))
        near = [[h[1] for h in kd.find_range(x.co, tol)] for x in me.vertices]
        miss = sum(not n for n in near) / len(near)
        if miss > 0.02:
            skipped.append(f"{o.name} ({miss:.0%} of its points moved)")
            continue
        out = [None] * len(me.loops)
        for f in me.polygons:
            fn = np.array(f.normal)
            for li, vi in zip(f.loop_indices, f.vertices):
                c = near[vi]
                out[li] = tuple(N[c[int(np.argmax(N[c] @ fn))]]) if c else tuple(fn)
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        me.normals_split_custom_set(out)
        me.update()
        _NORMALS_DONE[o.name] = True
        done += 1
    note(f"VPX normals put back on {done} imported primitive(s)")
    if skipped:
        note(f"VPX normals NOT put back (mesh differs from the pack's): {', '.join(sorted(skipped))}")
    if no_normals:
        note(f"no normals in the pack mesh: {', '.join(sorted(no_normals))}")


def check_primitive_normals():
    """Report baked parts whose VPX normals a later step dropped (bmesh loses custom normals)."""
    bake = col("VLM.Bake").all_objects
    lost = sorted(n for n in _NORMALS_DONE if n in bake and not bake[n].hide_render and not bake[n].data.has_custom_normals)
    if lost:
        note(f"VPX normals lost again in a later prep step: {', '.join(lost)}")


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
    rc = bpy.data.collections.get("VLM.Result")
    lc = bpy.context.view_layer.layer_collection.children.get(rc.name) if rc else None
    if lc is not None and lc.hide_viewport:
        lc.hide_viewport = False                  # VLM's Meshes can't convert curves in a hidden VLM.Result (VLM_UPSTREAM_ISSUES #16)
        note("VLM.Result eye icon turned back on (the batch's Meshes step needs it)")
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
    if mov is not None:
        # Whatever VLM's import put there (bumper rings, gate wires, spinner plates, triggers) is a
        # source at most: the baked movables are the MV.* objects built by setup_movables.
        k = 0
        for o in list(mov.all_objects):
            if not o.get("vlm_mov"):
                move_to(o, hidden)
                k += 1
        if k:
            note(f"moved {k} parts VLM imported as movables to Hidden (setup_movables builds the baked ones)")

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

def vpx_bytes_rgb(hexstr):
    """'RRGGBB' as VPX applies a Color to a primitive: bytes / 255, read as linear (no sRGB decode)."""
    return tuple(int(hexstr[i:i + 2], 16) / 255 for i in (0, 2, 4))


def luminance(rgb):
    return 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]


def setup_gi(role_cols):
    cfg = B["gi"]
    mult = [(re.compile(k), v) for k, v in (cfg.get("energy_mult") or {}).items()]
    radii = [(re.compile(k), v) for k, v in (cfg.get("radius_by_light") or {}).items()]
    done = []
    white = bool(cfg.get("white_bake"))
    scale, tint = 1.0, None
    if white:
        # Baked white; VPX tints the lightmaps with the light's Color bytes (VLM_Sync mode 1). Divide by
        # the play colour's luminance so that, coloured, the GI is as bright as energy_w of luminance-1 light.
        tint = vpx_bytes_rgb(cfg.get("play_color") or "ffffff")
        scale = 1.0 / luminance(tint)
        note(f"GI baked white; play colour {cfg.get('play_color')} = linear {tuple(round(x, 3) for x in tint)}, "
             f"luminance {luminance(tint):.3f}: bake energy x{scale:.3f}")
    for o in role_cols["gi"].objects:
        if o.type != "LIGHT":
            continue
        k = next((v for r, v in mult if r.search(o.vlmSettings.vpx_object or o.name)), 1.0)
        o.data.energy = cfg["energy_w"] * k * scale
        if k != 1.0:
            done.append(f"{o.name} {o.data.energy:.3f} W")
        name = o.vlmSettings.vpx_object or o.name
        o.data.shadow_soft_size = next((v for r, v in radii if r.search(name)), cfg.get("radius_m", o.data.shadow_soft_size))
        light_nodes(o.data, None if white else cfg["blackbody_k"])
        # what the game tints it with: look-dev renders preview with this (vlm_lookdev.py)
        if white:
            o.data["vlm_play_tint"] = list(tint)
        elif "vlm_play_tint" in o.data:
            del o.data["vlm_play_tint"]
        o.vlmSettings.import_mesh = False      # keep energy + nodes across Update; position still follows VPX
    if done:
        note("GI energy x: " + ", ".join(done))


def setup_fixtures(role_cols):
    cfg = B.get("fixture", {})
    if "radius_m" not in cfg:
        return
    for o in role_cols["fixture"].objects:
        if o.type == "LIGHT" and o.data.type in ("POINT", "SPOT"):
            o.data.shadow_soft_size = cfg["radius_m"]
    mult = [(re.compile(k), v) for k, v in (cfg.get("energy_mult") or {}).items()]
    absolute = [(re.compile(k), v) for k, v in (cfg.get("energy_w") or {}).items()]
    done = []
    for o in role_cols["fixture"].objects:
        if o.type != "LIGHT":
            continue
        name = o.vlmSettings.vpx_object or o.name
        k = next((v for r, v in mult if r.search(name)), 1.0)
        w = next((v for r, v in absolute if r.search(name)), None)   # energy_w wins over energy_mult
        # base = the import energy; kept on the light so re-runs don't compound (an Update that
        # resets the energy shows up as a value we didn't set, and becomes the new base)
        if abs(o.data.energy - o.data.get("vlm_energy_set", -1.0)) > 1e-6:
            o.data["vlm_energy_base"] = o.data.energy
        o.data.energy = w if w is not None else o.data["vlm_energy_base"] * k
        o.data["vlm_energy_set"] = o.data.energy
        if k != 1.0 or w is not None:
            done.append(f"{o.name} {o.data.energy:.2f} W")
    if done:
        note("fixture energy x: " + ", ".join(done))
    # Lights inside a coloured library bulb: white incandescent emission (the sleeve gives the colour),
    # small enough to sit inside the bulb. VLM's Update replaces the light data, so this runs every time.
    rules = [(re.compile(r["regex"]), r) for r in cfg.get("bulb_lights") or []]
    bl = []
    for o in role_cols["fixture"].objects:
        name = o.vlmSettings.vpx_object or o.name
        r = next((r for rx, r in rules if rx.search(name)), None) if o.type == "LIGHT" else None
        if r is None:
            continue
        tint = None
        if r.get("tint") == "play":                   # coloured light, as VPW's Spider-Man sign bulbs
            pc = (R["lights"].get(name) or {}).get("play_color")
            if pc:
                tint = tuple(srgb_to_linear(int(pc[i:i + 2], 16) / 255) for i in (0, 2, 4))
            else:
                note(f"WARNING: bulb light {o.name}: tint play but no play colour")
        light_nodes(o.data, r.get("blackbody_k"), tint=tint)
        if "radius_m" in r:
            o.data.shadow_soft_size = r["radius_m"]
        if "visible_camera" in r:                      # Bumpers.blend's bulb light: not seen directly
            o.visible_camera = r["visible_camera"]
        bl.append(o.name)
    if bl:
        note(f"bulb lights (white incandescent, coloured by their bulb, or tint: play): {', '.join(sorted(bl))}")


def setup_light_exclude():
    """spec blender.light_exclude: {light: [objects]} - Cycles light linking, so the light doesn't
    light those objects (a GI bulb shining into the scoop's throat)."""
    for lname, objs in (B.get("light_exclude") or {}).items():
        L = next((o for o in bpy.data.objects if o.type == "LIGHT" and (o.vlmSettings.vpx_object == lname or o.name == lname)
                  and o.name not in col("VPX.Import.Hidden").objects), None)
        if L is None:
            note(f"WARNING: light_exclude: light {lname} not found")
            continue
        cname = f"VLM.LightLink.{lname}"
        c = bpy.data.collections.get(cname) or bpy.data.collections.new(cname)   # not linked to the scene
        for o in list(c.objects):
            c.objects.unlink(o)
        found = []
        for n in objs:
            o = bpy.data.objects.get(n)
            if o is None:
                note(f"WARNING: light_exclude {lname}: no object {n}")
                continue
            c.objects.link(o)
            found.append(n)
        for item in c.collection_objects:          # one entry per object (index lookups only)
            item.light_linking.link_state = "EXCLUDE"
        L.light_linking.receiver_collection = c
        note(f"light {L.name} does not light: {', '.join(found)}")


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


def _align_top_to_vpx(o, extra=0.0):
    """Move an object so its evaluated top (after the plastic Extrude/Bevel modifiers) is at the
    VPX part's height_top: VPX draws plastics only at that height, and ramps that pass over
    them are built against it (Ramp009 clears Wall009 by under a millimetre)."""
    top = pack_part(o.vlmSettings.vpx_object).get("height_top")
    if top is None:
        return
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    oe = o.evaluated_get(dg)
    me = oe.to_mesh()
    zmax = max((o.matrix_world @ v.co).z for v in me.vertices) if me.vertices else None
    oe.to_mesh_clear()
    if zmax is not None:
        o.location.z += top * S + extra - zmax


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
        stem = re.sub(r"\.\d{3}$", "", img.name).casefold()   # library file pointing at its author's disk: go by the image's name
        hit = index.get(base) or next((v for k, v in index.items() if os.path.splitext(k)[0] == stem), None)
        if hit:
            img.filepath = hit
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


_PART_CACHE = {}


def pack_part(name):
    """The VPX part's JSON from the derived pack (or {})."""
    if name not in _PART_CACHE:
        p = os.path.join(R["pack_dir"], "parts", f"{name}.json")
        try:
            with open(p) as f:
                _PART_CACHE[name] = json.load(f)
        except Exception:
            _PART_CACHE[name] = {}
    return _PART_CACHE[name]


def vpx_material_names(o):
    """VPX material(+image) names VLM gave the object, remembered on the object the first time
    they are seen: after a material rule has replaced them they are gone from the mesh."""
    cur = [m.name.casefold().removeprefix("vpx.mat.") for m in o.data.materials if m and m.name.startswith("VPX.Mat.")]
    if cur:
        o["vlm_vpx_mats"] = cur
    return list(o.get("vlm_vpx_mats", cur))


def _tinted(mat, tag, color):
    """Copy of a library material with its RGB colour nodes set (e.g. Plastic - Clear -> pink)."""
    name = f"{mat.name} - {tag}"
    m = bpy.data.materials.get(name) or mat.copy()
    m.name = name
    for n in m.node_tree.nodes:
        if n.bl_idname == "ShaderNodeRGB":
            n.outputs[0].default_value = (*color[:3], 1.0)
        elif n.bl_idname == "ShaderNodeBsdfPrincipled" and not n.inputs["Base Color"].is_linked:
            n.inputs["Base Color"].default_value = (*color[:3], 1.0)
    m["vlm_rule"] = tag
    m.use_fake_user = True
    return m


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
        if rule.get("color") and mats:
            mats = [_tinted(mats[0], tag, rule["color"])]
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
                names = vpx_material_names(o)
                if any(n == vm or n.startswith(vm + ".") for n in names for vm in rule["vpx_materials"]):
                    if "allow_images" in rule:              # keep parts that carry real art (apron, covers...)
                        part = pack_part(o.vlmSettings.vpx_object)
                        imgs = {part.get(k) for k in ("image", "side_image")} - {None, ""}
                        if imgs - set(rule["allow_images"]):
                            continue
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
                if rule.get("align_top") == "vpx":
                    _align_top_to_vpx(o, rule.get("top_offset_m", {}).get(o.vlmSettings.vpx_object, 0.0))
            else:
                for i in range(len(o.data.materials)):
                    o.data.materials[i] = mats[0]
                if not o.data.materials:
                    o.data.materials.append(mats[0])
            if o.get("vlm_mov"):                  # movables stay in Movables (pink ramp's collection: Parts)
                continue
            if rule.get("collection") or o.name not in bake_root.all_objects:
                c = col(rule.get("collection", "Parts"), bake_root)
                if o.name not in c.objects:
                    move_to(o, c)
        if rule.get("uv_box"):
            for o in targets:
                _box_uv(o, *rule["uv_box"])
        if "modifiers" in rule:
            for o in targets:
                _clear_part_modifiers(o, rule.get("modifiers"))
        if "see_through" in rule or "haze" in rule or "edge_glass" in rule:
            for m in {m for m in (ref.data.materials if ref is not None else mats) if m}:
                _see_through(m, rule.get("see_through"), rule.get("haze"), rule.get("edge_glass"))
            note(f"materials '{tag}': see-through {rule.get('see_through')}, haze {rule.get('haze')}, edge glass {bool(rule.get('edge_glass'))}")
        if "layer_separator" in rule:
            for o in targets:
                _layer_separator(o, rule.get("layer_separator"))
        note(f"materials '{tag}': {len(targets)} object(s)")


def _box_uv(o, along, across):
    """Box-mapped UVs in table space, the texture's U along the part's longer horizontal side:
    `along` / `across` texture repeats per metre. Overwrites the active UV layer (what the library
    materials' Texture Coordinate node reads)."""
    me, M = o.data, o.matrix_world
    pts = [M @ v.co for v in me.vertices]
    ext = [max(p[i] for p in pts) - min(p[i] for p in pts) for i in (0, 1)]
    L, C = (0, 1) if ext[0] >= ext[1] else (1, 0)
    uvl = next((u for u in me.uv_layers if u.active_render), None) or me.uv_layers.new(name="UVMap")
    N = M.to_3x3().inverted().transposed()
    for f in me.polygons:
        n = N @ f.normal
        k = max(range(3), key=lambda i: abs(n[i]))
        a, b = {2: (L, C), C: (L, 2), L: (C, 2)}[k]          # top, long side, end
        for li in f.loop_indices:
            p = pts[me.loops[li].vertex_index]
            uvl.data[li].uv = (p[a] * along if a == L else p[a] * across, p[b] * across)


def _clear_part_modifiers(obj, cfg):
    """spec materials[].modifiers: shape a clear part so its edges catch light (the Gnarlybot ramps:
    Bevel, Solidify, Bevel, Subdivision on rebuilt meshes). VPX ramps import as hard 216-face shells with
    unmerged vertices and inconsistent normals, so: Weld (weld_mm), consistent outward normals
    (fix_normals, on the mesh data), Bevel limited by angle (width_mm, angle_deg, segments) and smooth
    shading. Modifiers are named VLM.*, replaced every run; cfg None/false removes them."""
    for md in [md for md in obj.modifiers if md.name.startswith("VLM.")]:
        obj.modifiers.remove(md)
    if not cfg:
        return
    cfg = cfg if isinstance(cfg, dict) else {}
    if cfg.get("fix_normals", True):
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(obj.data)
        bm.free()
    if cfg.get("weld_mm"):
        w = obj.modifiers.new("VLM.Weld", "WELD")
        w.merge_threshold = cfg["weld_mm"] / 1000.0
    bv = cfg.get("bevel")
    if bv:
        b = obj.modifiers.new("VLM.Bevel", "BEVEL")
        b.limit_method = "ANGLE"
        b.angle_limit = math.radians(bv.get("angle_deg", 30))
        b.width = bv.get("width_mm", 1.5) / 1000.0
        b.segments = bv.get("segments", 3)
        b.use_clamp_overlap = True
    if cfg.get("smooth", True):
        for p in obj.data.polygons:
            p.use_smooth = True
    if cfg.get("weighted_normal"):
        # face-area weighted normals, as VPW's Spider-Man has on every part: big flat faces stay flat
        # next to a bevel instead of shading toward it; sharp edges (the ramp shell's corners) kept
        wn = obj.modifiers.new("VLM.WeightedNormal", "WEIGHTED_NORMAL")
        wn.mode = "FACE_AREA"
        wn.weight = 50
        wn.keep_sharp = True
    note(f"clear part shape: {obj.name} {cfg}")


def _edge_mask_group():
    """'VLM Clean Edges': 1 where a bevelled shading normal (radius) leaves the surface normal by more
    than contrast, i.e. on edges and tight bends; 0 on flat or gently curved areas. Our version of the
    Gnarlybot ramps' 'Clean Edges' group."""
    ng = bpy.data.node_groups.get("VLM Clean Edges")
    if ng is not None:
        return ng
    ng = bpy.data.node_groups.new("VLM Clean Edges", "ShaderNodeTree")
    ng.interface.new_socket("Radius", in_out="INPUT", socket_type="NodeSocketFloat")
    ng.interface.new_socket("Contrast", in_out="INPUT", socket_type="NodeSocketFloat")
    ng.interface.new_socket("Mask", in_out="OUTPUT", socket_type="NodeSocketFloat")
    N, L = ng.nodes.new, ng.links.new
    gi, go = N("NodeGroupInput"), N("NodeGroupOutput")
    geo = N("ShaderNodeNewGeometry")
    bev = N("ShaderNodeBevel")
    cr = N("ShaderNodeVectorMath"); cr.operation = "CROSS_PRODUCT"
    ln = N("ShaderNodeVectorMath"); ln.operation = "LENGTH"
    hi = N("ShaderNodeMath"); hi.operation = "ADD"; hi.inputs[1].default_value = 0.001
    mr = N("ShaderNodeMapRange"); mr.clamp = True
    L(gi.outputs["Radius"], bev.inputs["Radius"])
    L(bev.outputs["Normal"], cr.inputs[0]); L(geo.outputs["Normal"], cr.inputs[1])
    L(cr.outputs["Vector"], ln.inputs[0])
    L(gi.outputs["Contrast"], hi.inputs[0])
    L(ln.outputs["Value"], mr.inputs["Value"]); L(gi.outputs["Contrast"], mr.inputs["From Min"]); L(hi.outputs[0], mr.inputs["From Max"])
    L(mr.outputs["Result"], go.inputs["Mask"])
    return ng


def _see_through(mat, cfg, haze=None, edge=None):
    """spec materials[].see_through: mix the material toward a Transparent BSDF, so a clear part bakes
    mostly transparent (real alpha) and not as an opaque picture of what its refraction rays saw
    (the playfield, which then covered the ball in VPX). Face-on the mix is 'clarity' transparent;
    toward grazing angles (side walls, bevels, edges) the original glass comes back, by
    (1 - LayerWeight.Facing ** edge_power). VPX's refraction probe adds the light bending at runtime.
    Idempotent: nodes are named VLM.See.*; cfg None/empty removes them."""
    nt = mat.node_tree
    out = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output), None)
    if out is None or not out.inputs["Surface"].is_linked:
        note(f"WARNING: see_through {mat.name}: no linked material output")
        return
    src = out.inputs["Surface"].links[0].from_socket
    while src is not None and src.node.name in ("VLM.See.Mix", "VLM.Haze.Mix", "VLM.Edge.Mix", "VLM.Lit.Mix"):     # back to the original shader
        src = src.node.inputs[1].links[0].from_socket if src.node.inputs[1].is_linked else None
    for n in [n for n in nt.nodes if n.name.startswith(("VLM.See.", "VLM.Haze.", "VLM.Edge.", "VLM.Lit."))]:
        nt.nodes.remove(n)
    # (VLM.Lit.*: the lit_glass try of 26 Dec 2026, dropped; still cleaned out of a .blend that has it)
    if src is None:
        note(f"WARNING: see_through {mat.name}: lost the original shader")
        return
    if haze:
        # spec materials[].haze: a grain of white diffuse in the clear plastic (VPW's ramp recipe: "glossy
        # transparency with a grain of white diffuse"). It is what makes a clear ramp read in VPX: the bake
        # gets a few % alpha everywhere, lit by the room and every lightmap, like slightly milky acrylic.
        h = haze if isinstance(haze, dict) else {"amount": float(haze)}
        # translucent: share of the haze that is a Translucent BSDF (lit by light coming through from the
        # other side) rather than Diffuse. Plain diffuse haze read as a smoky, darker sheet with the GI on: the
        # bulbs sit at playfield level, under the ramp, and diffuse only lights from the side facing the light.
        hd = nt.nodes.new("ShaderNodeBsdfDiffuse"); hd.name = hd.label = "VLM.Haze.Diffuse"
        c = h.get("color", [1.0, 1.0, 1.0])
        hd.inputs["Color"].default_value = (c[0], c[1], c[2], 1.0)
        hshader = hd.outputs[0]
        tf = h.get("translucent", 0.0)
        if tf:
            ht = nt.nodes.new("ShaderNodeBsdfTranslucent"); ht.name = ht.label = "VLM.Haze.Translucent"
            ht.inputs["Color"].default_value = (c[0], c[1], c[2], 1.0)
            hx = nt.nodes.new("ShaderNodeMixShader"); hx.name = hx.label = "VLM.Haze.Kind"
            hx.inputs[0].default_value = tf
            nt.links.new(hd.outputs[0], hx.inputs[1]); nt.links.new(ht.outputs[0], hx.inputs[2])
            hshader = hx.outputs[0]
        hm = nt.nodes.new("ShaderNodeMixShader"); hm.name = hm.label = "VLM.Haze.Mix"
        hm.inputs[0].default_value = h.get("amount", 0.05)
        hd.location = (out.location.x - 300, out.location.y - 400); hm.location = (out.location.x - 120, out.location.y - 200)
        nt.links.new(src, hm.inputs[1]); nt.links.new(hshader, hm.inputs[2])
        src = hm.outputs[0]
    if edge:
        # spec materials[].edge_glass (the Gnarlybot ramps' material): flat areas keep the clear plastic
        # (+ haze); edges and tight bends ('VLM Clean Edges' mask) get glass with a grain of white diffuse
        # and a mirror gloss on top, so the outline catches the room light where no lightmap reaches.
        e = edge if isinstance(edge, dict) else {}
        pc = next((n for n in nt.nodes if n.type == "GROUP" and n.node_tree and n.node_tree.name.startswith("Plastic - Clear")), None)
        if pc is not None:
            for k, sock in (("speckles", "Speckles"), ("scratch", "Scratch")):
                if k in e and sock in pc.inputs:
                    pc.inputs[sock].default_value = e[k]
        x0, y0 = out.location.x, out.location.y
        def nn(t, name, dx, dy):
            n = nt.nodes.new(t); n.name = n.label = name; n.location = (x0 + dx, y0 + dy); return n
        gl = nn("ShaderNodeBsdfGlass", "VLM.Edge.Glass", -700, -500)
        gl.inputs["Roughness"].default_value = e.get("glass_roughness", 0.01); gl.inputs["IOR"].default_value = e.get("glass_ior", 1.55)
        di = nn("ShaderNodeBsdfDiffuse", "VLM.Edge.Diffuse", -700, -650); di.inputs["Color"].default_value = (1, 1, 1, 1)
        m1 = nn("ShaderNodeMixShader", "VLM.Edge.GrainMix", -500, -550); m1.inputs[0].default_value = e.get("diffuse", 0.04)
        nt.links.new(gl.outputs[0], m1.inputs[1]); nt.links.new(di.outputs[0], m1.inputs[2])
        go = nn("ShaderNodeBsdfGlossy", "VLM.Edge.Gloss", -500, -700)
        go.inputs["Color"].default_value = (0.8, 0.8, 0.8, 1); go.inputs["Roughness"].default_value = e.get("gloss_roughness", 0.01)
        m2 = nn("ShaderNodeMixShader", "VLM.Edge.GlossMix", -320, -600); m2.inputs[0].default_value = e.get("gloss", 0.12)
        nt.links.new(m1.outputs[0], m2.inputs[1]); nt.links.new(go.outputs[0], m2.inputs[2])
        mk = nn("ShaderNodeGroup", "VLM.Edge.Mask", -320, -350); mk.node_tree = _edge_mask_group()
        mk.inputs["Radius"].default_value = e.get("radius_mm", 8.0) / 1000.0; mk.inputs["Contrast"].default_value = e.get("contrast", 0.004)
        em = nn("ShaderNodeMixShader", "VLM.Edge.Mix", -150, -300)
        nt.links.new(mk.outputs["Mask"], em.inputs[0]); nt.links.new(src, em.inputs[1]); nt.links.new(m2.outputs[0], em.inputs[2])
        src = em.outputs[0]
    if not cfg:
        nt.links.new(src, out.inputs["Surface"])
        return
    def node(t, name, loc):
        n = nt.nodes.new(t); n.name = n.label = name; n.location = (out.location.x + loc[0], out.location.y + loc[1])
        return n
    lw = node("ShaderNodeLayerWeight", "VLM.See.Facing", (-800, -300))
    lw.inputs["Blend"].default_value = cfg.get("edge_blend", 0.5)
    pw = node("ShaderNodeMath", "VLM.See.EdgePow", (-600, -300)); pw.operation = "POWER"
    pw.inputs[1].default_value = cfg.get("edge_power", 3.0)
    inv = node("ShaderNodeMath", "VLM.See.Inv", (-450, -300)); inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    fac = node("ShaderNodeMath", "VLM.See.Clarity", (-300, -300)); fac.operation = "MULTIPLY"
    fac.inputs[1].default_value = cfg.get("clarity", 0.9)
    fac.use_clamp = True
    tr = node("ShaderNodeBsdfTransparent", "VLM.See.Transparent", (-300, -150))
    mix = node("ShaderNodeMixShader", "VLM.See.Mix", (-150, 0))
    nt.links.new(lw.outputs["Facing"], pw.inputs[0])
    nt.links.new(pw.outputs[0], inv.inputs[1])
    nt.links.new(inv.outputs[0], fac.inputs[0])
    nt.links.new(fac.outputs[0], mix.inputs[0])
    nt.links.new(src, mix.inputs[1])
    nt.links.new(tr.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])


def _layer_separator(obj, cfg):
    """spec materials[].layer_separator: a VLM 'layer separator' (bake mask) for a clear part.
    VLM renders a part's bake mask with it, camera-visible, while everything else is indirect only, so
    light refracted through the clear part used to find the playfield and bake it into the part (opaque in
    VPX, covering the ball). The separator is the part's faces, each moved offset_mm to the side away from
    the camera (and enlarged a little so neighbours overlap), with a holdout for every ray except shadow
    rays: light that went through the glass hits it and becomes alpha; shadow rays pass, so the playfield
    keeps the ramp's shadow. The part keeps its full glass shading; VPX's refraction probe bends what is
    behind it. In the excluded 'VLM Setup' collection; rebuilt every run. cfg None/false removes it.
    Tested 14 Dec 2026 (renders with VLM.Result and VPX.Import.Hidden excluded, as the batch has them):
    Ramp001 median alpha 0.03 with this holdout. Playfield.Mask's camera-ray-only holdout, and a
    transmission-ray-only one, caught nothing: with Film Transparent Glass the refracted rays carry other flags."""
    name = f"{obj.name}.Separator"
    old = bpy.data.objects.get(name)
    if old is not None:
        me_old = old.data
        bpy.data.objects.remove(old)
        if me_old.users == 0:
            bpy.data.meshes.remove(me_old)
    if not cfg:
        if obj.vlmSettings.bake_mask and obj.vlmSettings.bake_mask.name == name:
            obj.vlmSettings.bake_mask = None
        note(f"layer separator: none on {obj.name}")
        return
    cfg = cfg if isinstance(cfg, dict) else {}
    cam = bpy.context.scene.camera
    if cam is None:
        note(f"WARNING: layer separator {obj.name}: no scene camera")
        return
    eye = cam.matrix_world.translation
    setup = col("VLM Setup")
    lc = bpy.context.view_layer.layer_collection.children.get("VLM Setup")
    if lc:
        lc.exclude = True
    deps = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(obj.evaluated_get(deps))   # modifiers applied
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.transform(obj.matrix_world)                                  # world space (metres), whatever the import scale
    off = cfg.get("offset_mm", 0.3) / 1000.0
    grow = cfg.get("overlap", 0.04)
    bm.normal_update()
    bmesh.ops.split_edges(bm, edges=list(bm.edges))                 # each face moves on its own
    for f in bm.faces:
        c = f.calc_center_median()
        n = f.normal.copy()
        if n.dot(c - eye) < 0:                                      # point it away from the camera
            n.negate()
        for v in f.verts:
            v.co = c + (v.co - c) * (1.0 + grow) + n * off
    bm.to_mesh(me)
    bm.free()
    me.name = name
    me.materials.clear()

    # holdout: "transmission" (VPW's Layer Separator, as in the Spider-Man table): a holdout for
    # transmission rays only, transparent for every other ray. Made for an unwrapped (UV) bake of
    # the clear part, where the ray leaving the glass toward the separator is a transmission ray:
    # what the glass would show behind it becomes alpha, while light and shadows pass. With a
    # camera render the refracted rays carry other flags and it catches nothing (14 Dec 2026).
    # Otherwise ("all_but_shadow", the earlier default): a holdout for every ray but shadow rays.
    mode = cfg.get("holdout", "all_but_shadow")

    def build(hm):
        nt = hm.node_tree
        nt.nodes.clear()
        o = nt.nodes.new("ShaderNodeOutputMaterial")
        lp = nt.nodes.new("ShaderNodeLightPath")
        mixs = nt.nodes.new("ShaderNodeMixShader")
        tr = nt.nodes.new("ShaderNodeBsdfTransparent")
        ho = nt.nodes.new("ShaderNodeHoldout")
        if mode == "transmission":                                  # factor 1 = holdout
            nt.links.new(lp.outputs["Is Transmission Ray"], mixs.inputs[0])
            nt.links.new(tr.outputs[0], mixs.inputs[1])
            nt.links.new(ho.outputs[0], mixs.inputs[2])
        else:                                                       # factor 1 (shadow ray) = transparent
            nt.links.new(lp.outputs["Is Shadow Ray"], mixs.inputs[0])
            nt.links.new(ho.outputs[0], mixs.inputs[1])
            nt.links.new(tr.outputs[0], mixs.inputs[2])
        nt.links.new(mixs.outputs[0], o.inputs[0])
    mname = "VLM Glass Separator (transmission)" if mode == "transmission" else "VLM Glass Separator"
    old_m = bpy.data.materials.get(mname)
    if old_m is not None and old_m.users == 0:
        bpy.data.materials.remove(old_m)                            # rebuilt, so a mode change takes
    me.materials.append(material(mname, build))
    sep = bpy.data.objects.new(name, me)
    sep.vlmSettings.vpx_object = ""             # never matched as a table part
    setup.objects.link(sep)
    obj.vlmSettings.bake_mask = sep
    note(f"layer separator: {name} ({cfg.get('offset_mm', 0.3)} mm behind each face from the camera, "
         f"{'holdout for transmission rays' if mode == 'transmission' else 'holdout except shadow rays'}) as {obj.name}'s bake mask")


# VLM settings a bake collection can take over from another one (bake_collections <name>.like).
BAKE_COL_LIKE_KEYS = ("is_opaque", "use_static_rendering", "depth_bias", "refraction_probe", "reflection_probe",
                      "reflection_strength", "refraction_thickness")


def rename_bake_collections():
    """spec blender.bake_collection_renames {old: new}: rename a bake collection kept from an earlier
    run (its objects and VLM settings go with it), so the baked part becomes BM_<new>. Skipped once
    the new name exists. Run before setup_materials, whose 'collection:' rules name the new one."""
    for old, new in (B.get("bake_collection_renames") or {}).items():
        c = bpy.data.collections.get(old)
        if c is None or bpy.data.collections.get(new) is not None:
            continue
        c.name = new
        note(f"bake collection {old} renamed {new} ({len(c.all_objects)} object(s))")


def setup_bake_collections():
    """spec blender.bake_collections: VLM settings of bake collections under VLM.Bake (created if
    missing), e.g. a non-opaque 'ClearRamp' collection for the clear ramp. like: <collection>
    copies that collection's settings first (BAKE_COL_LIKE_KEYS); the listed fields win.
    Run after setup_materials, whose 'collection:' rules fill them."""
    bake_root = col("VLM.Bake")
    for name, fields in (B.get("bake_collections") or {}).items():
        c = col(name, bake_root)
        fields = dict(fields or {})
        like = fields.pop("like", None)
        if like:
            src = bpy.data.collections.get(like)
            if src is None:
                note(f"WARNING: bake_collections {name}: like '{like}' not found")
            else:
                for k in BAKE_COL_LIKE_KEYS:
                    if hasattr(src.vlmSettings, k):
                        setattr(c.vlmSettings, k, getattr(src.vlmSettings, k))
        for k, v in fields.items():
            if not hasattr(c.vlmSettings, k):
                note(f"WARNING: bake_collections {name}: VLM has no setting '{k}'")
                continue
            setattr(c.vlmSettings, k, v)
        note(f"bake collection {name}: {fields} ({len(c.all_objects)} object(s))")


def _lib_matrix(o):
    """The template's transform in its library file (recorded when it was appended)."""
    v = o["vlm_lib_matrix"]
    return mathutils.Matrix([v[0:4], v[4:8], v[8:12], v[12:16]])


def _library_object(path, name):
    """Append a library object once and keep it out of the scene (fake user), as a template.
    Its library transform is recorded on it (vlm_lib_matrix): the helpers below move templates
    around to evaluate them, and a template appended before that was recorded is re-appended."""
    key = f"VLM.Lib.{name}"
    o = bpy.data.objects.get(key)
    if o is not None and "vlm_lib_matrix" not in o:
        o.name = f"{key}.stale"
        o.use_fake_user = False
        for mname in (f"VLM.LibRaw.{name}",):
            if bpy.data.meshes.get(mname) is not None:
                bpy.data.meshes[mname].name = f"{mname}.stale"
        o = None
    if o is None:
        with bpy.data.libraries.load(os.path.expanduser(path), link=False) as (src, dst):
            if name not in src.objects:
                raise RuntimeError(f"'{name}' not in {path}")
            dst.objects = [name]
        o = dst.objects[0]
        o.name = key
        o.use_fake_user = True
        o["vlm_lib_matrix"] = [x for row in o.matrix_basis for x in row]
        for c in list(o.users_collection):
            c.objects.unlink(o)
    return o


def setup_wire_ramps():
    """spec blender.wire_ramps: smooth the imported wire-ramp curves and give them the library's
    'Wire Ramps' geometry-nodes wires (round chrome wire, proper diameter) instead of VLM's
    6-step bevelled curve. Each spline is one wire (2 Wires / 4 Wires off), so the VPX wire
    layout and our height fix are kept. Dragpoints VPX marks smooth get auto handles; the
    others stay sharp (vector handles)."""
    cfg = B.get("wire_ramps")
    if not cfg:
        return
    tpl = _library_object(cfg["library"], cfg["template"])
    gmod = next(m for m in tpl.modifiers if m.type == "NODES")
    n = 0
    for o in bpy.data.objects:
        if o.type != "CURVE" or not o.users_collection or o.vlmSettings.vpx_subpart:
            continue
        part = pack_part(o.vlmSettings.vpx_object)
        if part.get("$type") != "ramp" or part.get("type", 0) == 0:
            continue
        smooth = [dp.get("smooth", True) for dp in part.get("dragpoints", [])]
        c = o.data
        c.resolution_u = cfg.get("resolution", 24)
        c.bevel_depth = 0.0                                   # the wires come from the GN modifier now
        min_gap = cfg.get("min_point_gap_m", 0.003)
        for sp in list(c.splines):
            if sp.type != "BEZIER":
                continue
            # Dragpoints only a few mm apart (Ramp010 starts with two 2 mm apart to make a sharp
            # corner) leave a tiny segment that the wire geometry and bevel turn into spikes:
            # drop points closer than min_gap to the previous kept one (never the ends).
            pts = [(bp.co.copy(), smooth[i] if i < len(smooth) else True) for i, bp in enumerate(sp.bezier_points)]
            keep = [pts[0]]
            for co, sm in pts[1:-1]:
                if (co - keep[-1][0]).length >= min_gap:
                    keep.append((co, sm))
            if (pts[-1][0] - keep[-1][0]).length < min_gap and len(keep) > 1:
                keep.pop()
            keep.append(pts[-1])
            if len(keep) != len(pts):
                ns = c.splines.new("BEZIER")
                ns.bezier_points.add(len(keep) - 1)
                for bp, (co, sm) in zip(ns.bezier_points, keep):
                    bp.co = co
                ns.use_cyclic_u = sp.use_cyclic_u
                ns.material_index = sp.material_index
                c.splines.remove(sp)
                sp = ns
                note(f"wire ramps: {o.name}: dropped {len(pts) - len(keep)} point(s) closer than {min_gap*1000:.0f} mm")
            for bp, (co, sm) in zip(sp.bezier_points, keep):
                h = "AUTO" if sm else "VECTOR"
                bp.handle_left_type = bp.handle_right_type = h
        _copy_modifiers(tpl, o, {gmod.name: cfg.get("inputs", {})})
        n += 1
    note(f"wire ramps: {n} curve(s) smoothed and given library wires ({cfg['template']})")
    _join_wire_ends()


def _join_wire_ends():
    """Single-wire ramps used as end loops / extensions (Ramp010 continues Ramp003's lower wires,
    Ramp006 its upper ones) start and end on another wire ramp's wire ends. VPX heights don't
    line up exactly (lower wires sit +3 VPU, upper +RADY/2, a 1-wire at its own height), so
    a visible step appears at the joint: put the loop at the height of the wires it meets."""
    curves = [o for o in bpy.data.objects if o.type == "CURVE" and o.users_collection and not o.vlmSettings.vpx_subpart
              and pack_part(o.vlmSettings.vpx_object).get("$type") == "ramp"
              and pack_part(o.vlmSettings.vpx_object).get("type", 0) != 0]
    ends = []                                   # (curve, world point) of every wire end
    for o in curves:
        for sp in o.data.splines:
            for bp in (sp.bezier_points[0], sp.bezier_points[-1]):
                ends.append((o, o.matrix_world @ bp.co))
    for o in curves:
        if pack_part(o.vlmSettings.vpx_object).get("type") != 5 or len(o.data.splines) != 1:
            continue
        sp = o.data.splines[0]
        zs = []
        for bp in (sp.bezier_points[0], sp.bezier_points[-1]):
            w = o.matrix_world @ bp.co
            near = [e for c, e in ends if c is not o and (e.xy - w.xy).length < 0.002]
            if near:
                zs.append(min(near, key=lambda e: abs(e.z - w.z)).z)
        if len(zs) != 2:
            continue
        inv = o.matrix_world.inverted()
        old = (o.matrix_world @ sp.bezier_points[0].co).z
        for bp in sp.bezier_points:
            t = 0.5                                     # constant-height loop between the two joints
            z = zs[0] * (1 - t) + zs[1] * t
            wpt = o.matrix_world @ bp.co
            lp = inv @ mathutils.Vector((wpt.x, wpt.y, z))
            for attr in ("co", "handle_left", "handle_right"):
                v = getattr(bp, attr)
                setattr(bp, attr, mathutils.Vector((v.x, v.y, lp.z)))
        note(f"wire ramps: {o.name} joined to the wires it continues ({old*1000:.1f} -> {zs[0]*1000:.1f}/{zs[1]*1000:.1f} mm)")


def _surface_z(vpx_name, xy):
    """Top of a table part's evaluated mesh straight under xy (0 if it is not there)."""
    o = next((o for o in bpy.data.objects if o.vlmSettings.vpx_object == vpx_name and not o.vlmSettings.vpx_subpart
              and o.type in ("MESH", "CURVE")), None)
    if o is None:
        return 0.0
    dg = bpy.context.evaluated_depsgraph_get()
    oe = o.evaluated_get(dg)
    inv = o.matrix_world.inverted()
    origin = inv @ mathutils.Vector((xy.x, xy.y, 1.0))
    direction = (inv.to_3x3() @ mathutils.Vector((0, 0, -1))).normalized()
    hit, loc, _, _ = oe.ray_cast(origin, direction)
    return (o.matrix_world @ loc).z if hit else 0.0


def setup_ramp_starts():
    """spec blender.ramp_starts: a library ramp-entry flap at the bottom end of each listed ramp,
    facing up the ramp, rivets under the ramp lip. Width scaled to the ramp's bottom width
    (length and thickness kept). On a ramp rebuilt as a shell (ramp_shells) the floor's corners are
    rounded (fillet_mm), so the flap is as wide as the flat part of the floor where it lies, less
    fillet_clearance_mm each side: its edges stay clear of the rounded corners."""
    cfg = B.get("ramp_starts")
    if not cfg:
        return
    parts = col("Parts", col("VLM.Bake"))
    for item in cfg["ramps"]:
        rname = item["ramp"]
        part = pack_part(rname)
        dps = part.get("dragpoints", [])
        if len(dps) < 2:
            note(f"ramp start: {rname} not found in the pack")
            continue
        tpl = _library_object(cfg["library"], item.get("part", cfg["part"]))
        p0 = mathutils.Vector(vpx_xy(dps[0]["center"]))
        p1 = mathutils.Vector(vpx_xy(dps[1]["center"]))
        d = (p1 - p0).normalized()
        off = item.get("offset_m", cfg.get("offset_m", -0.003))
        # On a ramp with rows (VPX flat ramp, shelled or not): centre and direction from the ramp's own floor
        # centre line at the flap, not the straight line between the first two dragpoints. On a smooth
        # ramp (Ramp009) that line runs off the curve and the flap sat 3.8 mm off centre (16 Dec 2026).
        frame = _ramp_frame(rname, off)
        if frame is not None:
            c_at, d = frame
            p0 = c_at - d * off
        name = f"RampStart.{rname}"
        o = bpy.data.objects.get(name) or bpy.data.objects.new(name, tpl.data)
        o.data = tpl.data
        if name not in parts.objects:
            move_to(o, parts) if o.users_collection else parts.objects.link(o)
        _copy_modifiers(tpl, o)
        ang = math.atan2(d.y, d.x) - math.pi / 2          # library +Y (rivet side) points up the ramp, under its lip
        o.rotation_euler = (0, 0, ang)
        width = part.get("width_bottom", 0) * S
        tys = [v.co.y for v in tpl.data.vertices]
        txs = [v.co.x for v in tpl.data.vertices]
        x_mid = (min(txs) + max(txs)) / 2                 # the library flap's mesh isn't centred on its origin
        lib_w = max(txs) - min(txs)
        sx = (width / lib_w) if width and item.get("fit_width", True) else 1.0
        # Shelled ramp: the widest scale at which every point of the flap stays on the flat part of the floor
        # where it lies (the ramp narrows and bends going up, and the flap narrows too: 37 mm at the front,
        # 35 mm at the back), clr inside the rounded corners. Found by bisection on the flap's own outline.
        clr = cfg.get("fillet_clearance_mm", 0.5) / 1000
        flat = None
        if _ramp_floor_span(rname, (p0 + d * off).xy) is not None:
            side_v = mathutils.Vector((d.y, -d.x))
            base = (p0 + d * off).xy
            pts = [(v.co.x - x_mid, v.co.y) for v in tpl.data.vertices]

            def fits(k):
                for x, y in pts:
                    sp = _ramp_floor_span(rname, base + side_v * (x * k) + d.xy * y)
                    if sp is None:
                        continue
                    sL, sR, rr = sp
                    if sL < rr + clr or sR < rr + clr:
                        return False
                return True
            lo_k, hi_k = 0.0, sx
            if fits(hi_k):
                lo_k = hi_k
            else:
                for _ in range(30):
                    mid = (lo_k + hi_k) / 2
                    lo_k, hi_k = (mid, hi_k) if fits(mid) else (lo_k, mid)
            flat = lo_k
            sx = lo_k
        o.scale = (sx, 1, 1)
        # Flap lies ON the ramp lip: front edge on the playfield, rivet edge (+Y ~13 mm) on top of
        # the ramp floor, so it is pitched up by the ramp's height there.
        loc = (p0 + d * off).xy
        side = mathutils.Vector((d.y, -d.x))              # library +X in the world (rotation about Z by ang)
        loc = loc - side * (x_mid * o.scale.x)
        ymin, ymax = min(v.co.y for v in tpl.data.vertices), max(v.co.y for v in tpl.data.vertices)
        rivet = loc + d.xy * 0.013
        zr = _surface_z(rname, rivet) + 0.0003
        pitch = math.atan2(zr, 0.013 - ymin)
        o.rotation_euler = (pitch, 0, ang)
        o.location = (loc.x, loc.y, -math.sin(pitch) * ymin)
        o.vlmSettings.vpx_object = ""
        note(f"ramp start: {rname} <- {tpl.name.removeprefix('VLM.Lib.')} (width x{o.scale.x:.3f}, "
             f"{o.scale.x * lib_w * 1000:.1f} mm at its front edge"
             + (f", {clr * 1000:.1f} mm inside the floor's rounded corners)" if flat is not None else ")"))


def _ramp_frame(rname, dist):
    """Centre point and direction (xy, world) of a VPX flat ramp's floor centre line, dist metres up
    the ramp from its first row (negative: before it, along the first row's direction). None if the
    ramp's rows aren't found."""
    o = next((x for x in bpy.data.objects if x.type == "MESH" and x.vlmSettings.vpx_object == rname
              and x.vlmSettings.vpx_subpart == ""), None)
    rows = _shell_rows(o) if o is not None else None
    if not rows or len(rows) < 2:
        return None
    mids = [((r[0] + r[1]) / 2).xy for r in rows]
    for a, b in zip(mids, mids[1:]):
        seg = (b - a).length
        if seg < 1e-9:
            continue
        if dist <= seg:
            dd = (b - a).normalized()
            return mathutils.Vector((a.x, a.y, 0)) + mathutils.Vector((dd.x, dd.y, 0)) * dist, mathutils.Vector((dd.x, dd.y, 0))
        dist -= seg
    a, b = mids[-2], mids[-1]
    dd = (b - a).normalized()
    return mathutils.Vector((b.x, b.y, 0)) + mathutils.Vector((dd.x, dd.y, 0)) * dist, mathutils.Vector((dd.x, dd.y, 0))


def _ramp_floor_span(rname, at):
    """Where 'at' (xy, world) lies across a shelled ramp's floor: (distance from the left wall, from the
    right wall, the rounded corner's radius there, clamped as _shell_profile does), with the rows
    interpolated. None if the ramp isn't shelled (ramp_shells) or its rows aren't found."""
    rs = B.get("ramp_shells") or {}
    if rname not in (rs.get("ramps") or {}):
        return None
    rcfg = (rs.get("ramps") or {}).get(rname) or {}
    r = rcfg.get("fillet_mm", rs.get("fillet_mm", 6.0)) / 1000
    o = next((x for x in bpy.data.objects if x.type == "MESH" and x.vlmSettings.vpx_object == rname
              and x.vlmSettings.vpx_subpart == ""), None)
    rows = _shell_rows(o) if o is not None else None
    if not rows or len(rows) < 2:
        return None
    best = None
    for i in range(len(rows) - 1):
        a, b = (rows[i][0] + rows[i][1]) / 2, (rows[i + 1][0] + rows[i + 1][1]) / 2
        ab = (b - a).xy
        t = max(0.0, min(1.0, (at - a.xy).dot(ab) / ab.length_squared)) if ab.length_squared else 0.0
        dist = (at - (a.xy + ab * t)).length
        if best is None or dist < best[0]:
            L = rows[i][0].xy.lerp(rows[i + 1][0].xy, t)
            R = rows[i][1].xy.lerp(rows[i + 1][1].xy, t)
            W = (R - L).length
            H = min(rows[i][2].z - rows[i][0].z, rows[i][3].z - rows[i][1].z)
            sL = (at - L).dot((R - L).normalized())
            best = (dist, sL, W - sL, max(0.0005, min(r, 0.45 * W, 0.8 * H)))
    return best[1:]


def audit_images():
    """Parts whose VPX definition has art (image / side_image) but whose Blender materials
    show no image at all, unless a spec material rule replaced them on purpose."""
    def has_image(nt, depth=0):
        for n in nt.nodes:
            if getattr(n, "image", None):
                return True
            if n.bl_idname == "ShaderNodeGroup" and n.node_tree and depth < 4 and has_image(n.node_tree, depth + 1):
                return True
        return False
    bad = []
    for o in col("VLM.Bake").all_objects:
        if o.type not in ("MESH", "CURVE") or not o.data or o.vlmSettings.vpx_subpart:
            continue
        mats = [m for m in o.data.materials if m]
        if any(m.get("vlm_rule") for m in mats):
            continue
        part = pack_part(o.vlmSettings.vpx_object)
        art = {part.get(k) for k in ("image", "side_image")} - {None, ""}
        if art and not any(m.node_tree and has_image(m.node_tree) for m in mats):
            bad.append(f"{o.name} ({', '.join(sorted(art))})")
    note("parts missing their VPX art: " + (", ".join(bad) if bad else "none"))


def _baked_library_mesh(path, name):
    """Library object with its modifiers and object scale applied, as one mesh (cached), plus
    a raster of its footprint seen from above (for outline fitting)."""
    import numpy as np
    mname = f"VLM.LibMesh.{name}"
    me = bpy.data.meshes.get(mname)
    if me is None:
        tpl = _library_object(path, name)
        bpy.context.scene.collection.objects.link(tpl)
        tpl.matrix_basis = _lib_matrix(tpl)
        sc_ = tpl.matrix_basis.to_scale()
        tpl.location = (0, 0, 0); tpl.rotation_euler = (0, 0, 0)
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(tpl.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        me.transform(mathutils.Matrix.Diagonal((*sc_, 1.0)))
        tpl.matrix_basis = _lib_matrix(tpl)
        bpy.context.scene.collection.objects.unlink(tpl)
        me.name = mname
        me.use_fake_user = True
    if mname not in _LIB_MASK:
        faces = [[me.vertices[i].co.xy.copy() for i in p.vertices] for p in me.polygons]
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
        _LIB_MASK[mname] = (m, x0, y0, mathutils.Vector((gx[m].mean(), gy[m].mean())), int(m.sum()))
    return me


def _raw_library_mesh(path, name):
    """Library object's mesh with its modifiers applied, in the object's own space (no object
    transform), plus the object's transform in the library file (for keeping the library's
    relative layout). Evaluated where it sits in the library, with the objects its modifiers use
    (lattices, ...), so deforms that depend on placement come out right."""
    tpl = _library_object(path, name)
    mname = f"VLM.LibRaw.{name}"
    me = bpy.data.meshes.get(mname)
    if me is None:
        sc = bpy.context.scene.collection
        tpl.matrix_basis = _lib_matrix(tpl)
        helpers = [m.object for m in tpl.modifiers if getattr(m, "object", None) is not None]
        linked = [x for x in [tpl] + helpers if x.name not in sc.objects]
        for x in linked:
            sc.objects.link(x)
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(tpl.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        for x in linked:
            sc.objects.unlink(x)
        me.name = mname
        me.use_fake_user = True
    return me, _lib_matrix(tpl)

def _palette_material(m, tag, palette):
    """Copy of a library material whose colour comes from a palette node group (e.g. the flasher
    'Flasher - Colors' group with White/Red/Amber/Yellow/Green/Blue/Purple outputs), rewired to
    the named output."""
    name = f"{m.name} - {palette}"
    c = bpy.data.materials.get(name)
    if c is None:
        c = m.copy(); c.name = name
        nt = c.node_tree
        for l in list(nt.links):
            fn = l.from_node
            if fn.bl_idname == "ShaderNodeGroup" and palette in fn.outputs and l.from_socket.name != palette \
                    and l.from_socket.name in [o.name for o in fn.outputs]:
                to = l.to_socket
                nt.links.remove(l)
                nt.links.new(fn.outputs[palette], to)
        c.use_fake_user = True
    return c


def _library_material(path, name, tag=None, color=None, palette=None):
    m = next((x for x in bpy.data.materials if x.get("vlm_lib") == name), None)
    if m is None:
        with bpy.data.libraries.load(os.path.expanduser(path), link=False) as (src, dst):
            if name not in src.materials:
                raise RuntimeError(f"material '{name}' not in {path}")
            dst.materials = [name]
        m = dst.materials[0]
        m["vlm_lib"] = name
        m.use_fake_user = True
        _relink_images(m)
    if palette:
        m = _palette_material(m, tag, palette)
    if color:
        m = _tinted(m, tag or "tint", color)
    return m


def _anchor_matrix(kind, name, cfg):
    """World placement (4x4, no scale) of an assembly anchor, or None."""
    if kind == "vpx_center":                       # bumper-like parts: centre + orientation, on the playfield
        vp = pack_part(name)
        if not vp.get("center"):
            return None
        x, y = vpx_xy(vp["center"])
        rot = math.radians(-vp.get("orientation", 0.0))
        return mathutils.Matrix.Translation((x, y, 0.0)) @ mathutils.Matrix.Rotation(rot, 4, "Z")
    o = bpy.data.objects.get(name)
    if o is None:
        return None
    loc, q, _ = o.matrix_world.decompose()
    if kind == "object_base":
        # Base of a mesh whose "up" is one of its local axes (Flupper domes: local -Y; ears along
        # local Z). Library parts are +Z up with ears along X, so map X->ear axis, Z->up axis.
        axes = {"X": mathutils.Vector((1, 0, 0)), "Y": mathutils.Vector((0, 1, 0)), "Z": mathutils.Vector((0, 0, 1))}
        def ax(spec):
            return axes[spec[-1]] * (-1 if spec.startswith("-") else 1)
        up_l, ear_l = ax(cfg.get("up_axis", "Z")), ax(cfg.get("ear_axis", "X"))
        vs = [v.co for v in o.data.vertices]
        lo = mathutils.Vector([min(v[i] for v in vs) for i in range(3)])
        hi = mathutils.Vector([max(v[i] for v in vs) for i in range(3)])
        c = (lo + hi) / 2
        i = max(range(3), key=lambda k: abs(up_l[k]))
        c[i] = lo[i] if up_l[i] > 0 else hi[i]          # the end opposite to "up"
        R3 = o.matrix_world.to_3x3()
        z = (R3 @ up_l).normalized(); x = (R3 @ ear_l).normalized(); y = z.cross(x)
        rot = mathutils.Matrix((x, y, z)).transposed().to_4x4()
        return mathutils.Matrix.Translation(o.matrix_world @ c) @ rot
    if kind == "object":                          # object origin and rotation (e.g. VLM gate bracket = axle)
        return mathutils.Matrix.Translation(loc) @ q.to_matrix().to_4x4()
    if kind == "light":                           # light position, upright
        return mathutils.Matrix.Translation(loc)
    raise ValueError(kind)


def setup_assemblies(after_lights=False):
    """spec blender.assemblies: library parts placed as a group at an anchor taken from the table
    (bumper centre, Flupper flasher base, gate bracket axle, GI light). Parts keep their library
    size and their layout relative to each other ('offset_from'); the table visuals they replace
    are left out of the bake. Re-run safe: objects are named AS.<assembly>.<anchor>.<part>."""
    bpy.context.view_layer.update()                   # anchors read matrix_world: lights moved by hole_lights etc.
    bake_parts = col("Parts", col("VLM.Bake"))
    hidden = col("VPX.Import.Hidden")
    made = set()
    mine = set()                                      # assembly names handled in this pass
    for a in B.get("assemblies", []):
        # after_lights: placed in a second pass, after place_fixture_lights has moved the anchor
        # lights (sign bulbs: the lights go onto their signs by light_at_object)
        if bool(a.get("after_lights", False)) != after_lights:
            continue
        mine.add(a["name"])
        lib = a["library"]
        n_placed = 0
        for anchor in a["anchors"]:
            aname = anchor if isinstance(anchor, str) else anchor["name"]
            acfg = {} if isinstance(anchor, str) else anchor
            A = _anchor_matrix(a["anchor"], aname, a)
            if A is None:
                note(f"assembly {a['name']}: anchor {aname} not found")
                continue
            if acfg.get("rot_deg"):                       # turn the whole group about the anchor
                A = A @ mathutils.Matrix.Rotation(math.radians(acfg["rot_deg"]), 4, "Z")
            if acfg.get("rot_xyz_deg", a.get("rot_xyz_deg")):   # tip the group over (e.g. a bulb facing a panel)
                A = A @ mathutils.Euler([math.radians(v) for v in acfg.get("rot_xyz_deg", a.get("rot_xyz_deg"))]).to_matrix().to_4x4()
            digits = re.sub(r"\D", "", aname)
            for item in acfg.get("parts", a["parts"]):
                item = {"part": item} if isinstance(item, str) else item
                me, Mlib = _raw_library_mesh(lib, item["part"])

                def placed(M):                         # a part placed on its own: library origin = assembly
                    loc, q, sc = M.decompose()         # origin, keeping its height (unless keep_height: false),
                    zl = loc.z if a.get("keep_height", True) else 0.0     # rotation and scale
                    return mathutils.Matrix.Translation((0, 0, zl)) @ q.to_matrix().to_4x4() @ mathutils.Matrix.Diagonal((*sc, 1))
                if item.get("offset_from"):            # where the library has it relative to the placed reference part
                    _, Mref = _raw_library_mesh(lib, item["offset_from"])
                    rel = placed(Mref) @ Mref.inverted() @ Mlib
                else:
                    rel = placed(Mlib)
                off = mathutils.Matrix.Translation(item.get("offset_m", a.get("offset_m", (0, 0, 0))))
                oname = f"AS.{a['name']}.{aname}.{item['part']}"
                o = bpy.data.objects.get(oname) or bpy.data.objects.new(oname, me)
                o.data = me
                made.add(oname)
                tcol = col(item["collection"], col("VLM.Bake")) if item.get("collection") else bake_parts
                if oname not in tcol.objects:
                    move_to(o, tcol) if o.users_collection else tcol.objects.link(o)
                sc_ = acfg.get("scale", {}).get(item["part"]) if isinstance(acfg.get("scale"), dict) else acfg.get("scale")
                S4 = mathutils.Matrix.Diagonal((*(sc_ or (1, 1, 1)), 1.0))
                o.matrix_world = A @ off @ rel @ S4
                o.vlmSettings.vpx_object = ""
                mat = acfg.get("part_materials", {}).get(item["part"]) or acfg.get("material") or item.get("material") \
                    or a.get("material")
                if mat and o.material_slots:
                    color = mat.get("color")
                    if color == "light":                   # the anchor light's VPX colour
                        info = R["lights"].get(aname)
                        if info is None:
                            note(f"WARNING: assembly {a['name']}: {aname} is not a light, no colour")
                            color = None
                        else:
                            color = vpx_rgb(info["color"])
                    mm = _library_material(mat.get("library", lib), mat["name"], f"{a['name']} {aname}", color, mat.get("palette"))
                    k = 0                                  # slot: by its library material's name (prefix), else the first
                    if mat.get("slot"):
                        k = next((i for i, s in enumerate(o.data.materials) if s and s.name.startswith(mat["slot"])), None)
                        if k is None:
                            note(f"WARNING: assembly {a['name']}: {item['part']} has no '{mat['slot']}' slot")
                            k = 0
                    o.material_slots[k].link = "OBJECT"
                    o.material_slots[k].material = mm
                n_placed += 1
            for pat in a.get("replaces", []):
                tname = pat.format(name=aname, n=digits)
                for t in bpy.data.objects:
                    if t.name == tname and t.users_collection and t.name not in hidden.objects:
                        move_to(t, hidden)
        note(f"assembly {a['name']}: {n_placed} library part(s) at {len(a['anchors'])} anchor(s)")
    others = {a["name"] for a in B.get("assemblies", [])} - mine
    gone = [o for o in bpy.data.objects if o.name.startswith("AS.") and o.name not in made
            and not any(o.name.startswith(f"AS.{n}.") for n in others)]
    for o in gone:                                    # parts dropped from the spec
        bpy.data.objects.remove(o)
    if gone:
        note(f"assemblies: removed {len(gone)} part(s) no longer in the spec")


# ------------------------------------------------------------------ 4d. ramp shells

SHELL_ATTR = "vlm_shell"          # point attribute: the mesh is a shell built by build_ramp_shell
SHELL_ROWS = "vlm_shell_rows"     # object property: the VPX ramp's rows, kept for later runs
# face kinds (face attribute vlm_shell_kind = side * 10 + kind; side 0 left, 1 right, 2 middle)
K_INNER, K_FLANGE, K_WALL, K_FLOOR, K_CAP = 0, 1, 2, 3, 4


def _shell_rows(o):
    """The VPX ramp's rows as [floor left, floor right, top left, top right] in world space. A freshly
    imported VPX flat ramp has 16 vertices per row: the first 4N are the rows, bottom to top (floor
    edges, then the wall tops above them); then the same rows 0.5 mm lower (the floor's underside) and
    the walls' other sides. Kept on the object, because once the mesh is a shell the
    rows are gone; an Update that re-imports the ramp drops the shell attribute and they are re-read."""
    me = o.data
    if SHELL_ATTR in me.attributes and o.get(SHELL_ROWS):
        flat = list(o[SHELL_ROWS])
        return [[mathutils.Vector(flat[i + 3 * k:i + 3 * k + 3]) for k in range(4)] for i in range(0, len(flat), 12)]
    mw = o.matrix_world
    V = [mw @ v.co for v in me.vertices]
    rows = [V[4 * i:4 * i + 4] for i in range(len(V) // 16)]
    # sanity: walls are vertical (top straight above floor) and the rows run in order
    if not rows or any((r[2].xy - r[0].xy).length > 1e-5 or (r[3].xy - r[1].xy).length > 1e-5 for r in rows):
        return None
    o[SHELL_ROWS] = [c for r in rows for v in r for c in v]
    return rows


def _shell_profile(W, HL, HR, p, seg, mode="shell"):
    """Closed cross-section of a vacuum-formed ramp, counter-clockwise, in (s across from the left
    floor edge, h up from the floor). The inside stays on the VPX ramp's surface (floor h=0, walls
    s=0 and s=W) except the rounded floor corners (radius r, inside the channel: a ball against a
    wall clears the corner by 0.41 x its radius, so r below the ball radius never touches it).
    Walls tL/tR and floor tF thick, outward; each wall top turns out into a flange fL/fR wide (0:
    square top). Always the same point count (a zero flange collapses), so rows can be joined.
    mode "filled": the same outline with the channel filled up to the wall tops (the crop cutter, see
    setup_ramp_shells); "interior": the channel alone, closed across the wall tops (inside the walls).
    Returns [(s, h, sharp, kind of the segment to the next point, tag)]; tag marks the flange's outer
    corners ('R0'/'R1' right top/bottom, 'L1'/'L0' left bottom/top), which _shell_bmesh smooths."""
    tL, tR, tF, fL, fR, r = p["tL"], p["tR"], p["tF"], p["fL"], p["fR"], p["r"]
    r = max(0.0005, min(r, 0.45 * W, 0.8 * min(HL, HR)))
    P = []

    def arc(cx, cy, rx, ry, a0, a1, kinds):
        for k in range(seg + 1):
            a = math.radians(a0 + (a1 - a0) * k / seg)
            P.append((cx + rx * math.cos(a), cy + ry * math.sin(a), False,
                      kinds[0] if k < seg / 2 else kinds[1]))

    P.append((0.0, HL, True, (0, K_INNER)))
    arc(r, r, r, r, 180, 270, ((2, K_INNER), (2, K_INNER)))              # inner left fillet
    arc(W - r, r, r, r, 270, 360, ((2, K_INNER), (2, K_INNER)))          # inner right fillet
    n_in = len(P)                                                         # P[0:n_in]: the channel's inside
    P.append((W, HR, True, (1, K_FLANGE)))                                # flange top, right
    P.append((W + tR + fR, HR, True, (1, K_FLANGE), "R0"))
    P.append((W + tR + fR, HR - tR, True, (1, K_FLANGE), "R1"))
    P.append((W + tR, HR - tR, True, (1, K_WALL)))                       # outer wall, right
    arc(W - r, r, r + tR, r + tF, 0, -90, ((1, K_WALL), (2, K_FLOOR)))  # outer right corner
    arc(r, r, r + tL, r + tF, 270, 180, ((2, K_FLOOR), (0, K_WALL)))    # floor underside, outer left corner
    P.append((-tL, HL - tL, True, (0, K_FLANGE)))                        # flange, left
    P.append((-tL - fL, HL - tL, True, (0, K_FLANGE), "L1"))
    P.append((-tL - fL, HL, True, (0, K_FLANGE), "L0"))
    P = [q if len(q) == 5 else q + (None,) for q in P]
    if mode == "filled":
        return [P[0]] + P[n_in:]
    if mode == "interior":
        return P[:n_in] + [(W, HR, True, (2, K_CAP), None)]
    return P


def _smooth_flange_edges(pts, prof, rows):
    """The flange's outer edge (and the matching underside corner) follows the ramp in plan. On the inside
    of a tight bend (Ramp001 before the wire ramp: radius ~25 mm, the edge 24 mm from the centre line) the
    offset edge folds back over itself and the flange top showed a pinched fan of triangles. Cut every
    loop out of the edge (its rows meet at the crossing), then round what is left with a few passes of
    smoothing over the rows around it, as the wall's side already looks. The edge never comes closer to
    the wall than the wall thickness + 0.5 mm. pts: per row, the world points of the profile (changed)."""
    tags = {q[4]: k for k, q in enumerate(prof) if q[4]}
    m = len(pts)
    if m < 4:
        return 0
    moved = 0
    for top, bot, sgn in (("R0", "R1", 1), ("L0", "L1", -1)):
        if top not in tags:
            continue
        kt, kb = tags[top], tags[bot]
        kin = tags.get("R0") - 1 if sgn > 0 else 0                    # the wall's inner top (flange starts there)
        E = [p[kt].xy.copy() for p in pts]
        E0 = [e.copy() for e in E]
        T = []
        for i in range(m):
            a, b = pts[max(0, i - 1)][kin].xy, pts[min(m - 1, i + 1)][kin].xy
            T.append((b - a).normalized() if (b - a).length > 1e-9 else mathutils.Vector((0, 0)))
        changed = set()
        i = 0
        while i < m - 2:                                               # loops: the edge crosses itself
            hit = None
            for j in range(min(m - 2, i + 25), i + 1, -1):
                x = mathutils.geometry.intersect_line_line_2d(E[i], E[i + 1], E[j], E[j + 1])
                if x is not None:
                    hit = (j, x)
                    break
            if hit:
                j, x = hit
                for k in range(i + 1, j + 1):
                    E[k] = x.copy()
                changed.update(range(i + 1, j + 1))
                i = j
            else:
                i += 1
        for k in range(m - 1):                                         # no step backward along the ramp
            if (E[k + 1] - E[k]).dot(T[k]) < 0:
                E[k + 1] = E[k].copy()
                changed.add(k + 1)
        if not changed:
            continue
        lo, hi = max(1, min(changed) - 4), min(m - 2, max(changed) + 4)
        for _ in range(40):
            E = E[:lo] + [E[k] + ((E[k - 1] + E[k + 1]) / 2 - E[k]) * 0.5 for k in range(lo, hi + 1)] + E[hi + 1:]
        for k in range(lo, hi + 1):                                    # stay outside the wall
            w = pts[k][kin].xy
            a = (pts[k][kt].xy - w)
            if a.length < 1e-9:
                continue
            a.normalize()
            d = (E[k] - w).dot(a)
            floor_d = min((E0[k] - w).dot(a), _flange_min_reach(pts[k], prof, kin, a))
            if d < floor_d:
                E[k] = E[k] + a * (floor_d - d)
        for k in range(m):
            d = E[k] - E0[k]
            if d.length > 1e-9:
                for kk in (kt, kb):
                    pts[k][kk].x += d.x
                    pts[k][kk].y += d.y
                moved += 1
    return moved


def _flange_min_reach(row_pts, prof, kin, a):
    """How far out from the wall's inner top the flange edge must reach at least: the wall's outer face
    (the most outward non-flange point of the profile on that side) + 0.5 mm."""
    w = row_pts[kin].xy
    return max((row_pts[k].xy - w).dot(a) for k, q in enumerate(prof) if not q[4]) + 0.0005


def _shell_bmesh(o, rows, params, cfg, mode="shell"):
    """Sweep the profile along the rows (world space -> object space). Faces carry
    vlm_shell_kind (side * 10 + kind) and vlm_shell_row. mode: see _shell_profile."""
    seg = cfg.get("fillet_segments", 4)
    floor_min = cfg.get("floor_min_z_m", 0.0)
    up = mathutils.Vector((0, 0, 1))
    inv = o.matrix_world.inverted()
    bm = bmesh.new()
    tag = bm.verts.layers.int.new(SHELL_ATTR)
    fk = bm.faces.layers.int.new("vlm_shell_kind")
    fr_ = bm.faces.layers.int.new("vlm_shell_row")
    uvl = bm.loops.layers.uv.new("UVMap")
    rings, info, along, prev, dist, profs, allp = [], None, [], None, 0.0, [], []
    inset = cfg.get("interior_inset_m", 0.0003) if mode == "interior" else 0.0
    for i, (fl, fr, tl, tr) in enumerate(rows):
        W = (fr.xy - fl.xy).length
        a = mathutils.Vector(((fr - fl).x, (fr - fl).y, 0.0)).normalized()
        HL, HR = tl.z - fl.z, tr.z - fr.z
        prof = _shell_profile(W - 2 * inset, HL - 2 * inset, HR - 2 * inset, params[i], seg, mode)
        if inset:                                    # interior: the channel shrunk by inset all round
            prof = [(q[0] + inset, q[1] + inset) + tuple(q[2:]) for q in prof]
        info = info or prof
        profs.append(prof)
        if len(prof) != len(info):
            raise RuntimeError(f"ramp shell {o.name}: profile size changed at row {i}")
        mid = (fl + fr) / 2
        dist += (mid - prev).length if prev is not None else 0.0
        prev = mid
        ring = []
        for s, h, *_ in prof:
            p = fl + a * s + up * h
            if h < 0 and p.z < floor_min:            # floor underside never below the playfield (thin at the entry)
                p.z = floor_min
            ring.append(p)
        allp.append(ring)
        along.append(dist)
    if mode != "interior":
        _smooth_flange_edges(allp, info, rows)
    for ring_p in allp:
        ring = []
        for p in ring_p:
            v = bm.verts.new(inv @ p)
            v[tag] = 1
            ring.append(v)
        rings.append(ring)
    n = len(info)
    for i in range(len(rings) - 1):
        ra, rb = rings[i], rings[i + 1]
        for k in range(n):
            k2 = (k + 1) % n
            f = bm.faces.new((ra[k], ra[k2], rb[k2], rb[k]))
            f.smooth = True
            side, kind = info[k][3]
            f[fk] = side * 10 + kind
            f[fr_] = i
            for lp, uv in zip(f.loops, ((k / n, along[i]), ((k + 1) / n, along[i]), ((k + 1) / n, along[i + 1]), (k / n, along[i + 1]))):
                lp[uvl].uv = (uv[0], uv[1] * 4.0)
    caps = []
    for ring, prof, i, flip in ((rings[0], profs[0], 0, True), (rings[-1], profs[-1], len(rings) - 2, False)):
        # end cap: the (concave) cross-section, triangulated in 2D without its collapsed points
        keep = [k for k in range(n) if k == 0 or (ring[k].co - ring[k - 1].co).length > 1e-7]
        if (ring[keep[-1]].co - ring[keep[0]].co).length <= 1e-7:
            keep.pop()
        pts2 = [mathutils.Vector((prof[k][0], prof[k][1], 0.0)) for k in keep]
        for tri in mathutils.geometry.tessellate_polygon([pts2]):
            vs = [ring[keep[j]] for j in tri]
            if flip:
                vs.reverse()
            try:
                f = bm.faces.new(vs)
            except ValueError:
                continue
            f[fk] = 20 + K_CAP
            f[fr_] = i
            caps.append(f)
    for i in range(len(rings) - 1):                  # sharp along the profile's corners
        for k in range(n):
            if info[k][2]:
                e = bm.edges.get((rings[i][k], rings[i + 1][k]))
                if e:
                    e.smooth = False
    for f in caps:                                   # flat end caps, sharp rims
        f.smooth = False
    for ring in (rings[0], rings[-1]):
        for k in range(n):
            e = bm.edges.get((ring[k], ring[(k + 1) % n]))
            if e:
                e.smooth = False
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)   # collapsed (zero) flanges
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-7)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def _world_bvh(o):
    dg = bpy.context.evaluated_depsgraph_get()
    oe = o.evaluated_get(dg)
    try:
        me = oe.to_mesh()
    except RuntimeError:
        return None
    if me is None or not me.polygons:
        oe.to_mesh_clear()
        return None
    mw = o.matrix_world
    bvh = BVHTree.FromPolygons([mw @ v.co for v in me.vertices], [p.vertices[:] for p in me.polygons])
    oe.to_mesh_clear()
    return bvh


def _bbox_world(o):
    bb = [o.matrix_world @ mathutils.Vector(c) for c in o.bound_box]
    return (mathutils.Vector([min(v[i] for v in bb) for i in range(3)]),
            mathutils.Vector([max(v[i] for v in bb) for i in range(3)]))


def build_ramp_shell(o, cfg, obstacles):
    """A VPX flat ramp (zero-thickness floor and walls) as a solid vacuum-formed shell swept along
    the VPX rows: same inside surface, walls and floor wall_mm thick, floor corners rounded
    (fillet_mm), out-turned flanges (flange_mm), closed ends. Where the added plastic would run into
    a neighbour (obstacles: [(name, bvh, bbox)]) the shell gives way locally, in steps: the flange
    goes, then the wall or floor thins down to min_mm. Returns (mesh written?, notes)."""
    rows = _shell_rows(o)
    if not rows or len(rows) < 2:
        return False, ["not a VPX flat ramp mesh (rows not found)"], None
    t = cfg.get("wall_mm", 2.0) / 1000
    tmin = cfg.get("min_mm", 0.5) / 1000
    base = {"tL": t, "tR": t, "tF": cfg.get("floor_mm", cfg.get("wall_mm", 2.0)) / 1000,
            "fL": cfg.get("flange_mm", 5.0) / 1000, "fR": cfg.get("flange_mm", 5.0) / 1000,
            "r": cfg.get("fillet_mm", 6.0) / 1000}
    params = [dict(base) for _ in rows]
    for side_key, side_rows in (("no_flange_left", "fL"), ("no_flange_right", "fR")):
        for a, b in cfg.get(side_key, []):           # spec: row ranges without a flange
            for i in range(max(0, a), min(len(rows), b + 1)):
                params[i][side_rows] = 0.0
    spread = cfg.get("spread_rows", 1)
    gave = {}
    for it in range(8):
        bm = _shell_bmesh(o, rows, params, cfg)
        bm.transform(o.matrix_world)
        bm.faces.ensure_lookup_table()
        fk = bm.faces.layers.int["vlm_shell_kind"]
        fr_ = bm.faces.layers.int["vlm_shell_row"]
        lo = mathutils.Vector([min(v.co[i] for v in bm.verts) for i in range(3)])
        hi = mathutils.Vector([max(v.co[i] for v in bm.verts) for i in range(3)])
        bvh = BVHTree.FromBMesh(bm)
        changed = False
        for name, ob, (olo, ohi) in obstacles:
            if any(olo[i] > hi[i] or ohi[i] < lo[i] for i in range(3)):
                continue
            for a_i, _ in bvh.overlap(ob):
                f = bm.faces[a_i]
                code = f[fk]
                side, kind = divmod(code, 10)
                if kind == K_INNER or kind == K_CAP:
                    continue
                row = f[fr_]
                for j in range(max(0, row - spread), min(len(rows), row + spread + 2)):
                    p = params[j]
                    keys = []
                    if kind == K_FLOOR:
                        keys = ["tF"]
                    elif kind == K_FLANGE:
                        keys = ["fL" if side == 0 else "fR"]
                    elif kind == K_WALL:
                        # the wall itself is hit: thin it. Taking the flange off first (as before 16 Dec
                        # 2026) fixed nothing and cost the flange wherever a part stood next to the wall
                        # (the mug beside Ramp001: flange off though the mug is 20 mm below it).
                        keys = ["tL" if side == 0 else "tR"]
                    for key in keys:
                        new = 0.0 if key[0] == "f" else min(p[key], tmin)
                        if new != p[key]:
                            p[key] = new
                            changed = True
                            gave.setdefault(name, set()).add(key)
        bm.free()
        if not changed:
            break
    # where the shell gave way, ease back to full size along the ramp instead of in a step: no flange or
    # wall grows faster than taper (mm per mm along the ramp), like a trimmed flange
    taper = cfg.get("taper", 0.15)
    mids = [(r[0] + r[1]) / 2 for r in rows]
    s_along = [0.0]
    for a, b in zip(mids, mids[1:]):
        s_along.append(s_along[-1] + (b - a).length)
    for key in ("fL", "fR", "tL", "tR", "tF"):
        cut = [p[key] for p in params]
        for i, p in enumerate(params):
            p[key] = min(cut[j] + abs(s_along[i] - s_along[j]) * taper for j in range(len(params)))
    bm = _shell_bmesh(o, rows, params, cfg)
    me = o.data
    bm.to_mesh(me)
    bm.free()
    notes = [f"{len(rows)} rows, wall {t * 1000:.1f} mm, fillet {base['r'] * 1000:.1f} mm, flange {base['fL'] * 1000:.1f} mm"]
    for name, keys in sorted(gave.items()):
        notes.append(f"gives way to {name} ({', '.join(sorted(keys))})")
    nf = sum(1 for p in params if p["fL"] == 0) + sum(1 for p in params if p["fR"] == 0)
    notes.append(f"flange kept on {2 * len(rows) - nf} of {2 * len(rows)} row sides")
    # spec full_flange: the walls are tall enough for the flange to run start to finish; say so if not
    full = sorted(n for n, keys in gave.items() if keys & {"fL", "fR"})
    if cfg.get("full_flange") and full:
        notes.append("WARNING: flange gives way to " + ", ".join(full) + " (full_flange)")
    return True, notes, params


def _bracket_seats(o, rname):
    """Gate brackets standing on this ramp: the gap between each bracket's feet and the shell under them
    (the flange top), so a wall-height change that leaves a gate floating or sunk shows in the report."""
    rows = _shell_rows(o)
    if not rows:
        return []
    bvh = _world_bvh(o)
    lo, hi = _bbox_world(o)
    out = []
    for x in bpy.data.objects:
        if not (x.name.startswith("AS.gate brackets.") and x.type == "MESH") or x.hide_render:
            continue
        blo, bhi = _bbox_world(x)
        if any(blo[i] > hi[i] or bhi[i] < lo[i] for i in range(2)):
            continue
        mw = x.matrix_world
        zb = blo.z
        feet = [mw @ v.co for v in x.data.vertices if (mw @ v.co).z < zb + 0.0005]
        gaps = []
        for p in feet:
            hit = bvh.ray_cast(p + mathutils.Vector((0, 0, 0.0001)), mathutils.Vector((0, 0, -1)), 0.05)
            if hit[0] is not None:
                gaps.append((p.z - hit[0].z) * 1000)
        if gaps:   # the lowest feet stand on the flange; the rest of the bottom is over the channel
            out.append(f"{x.name.split('.')[2]} bracket {min(gaps):+.1f} mm above the shell")
    return out


def _refresh_after_shell(o, rname):
    """The shell replaced the mesh after setup_materials / setup_unwrapped had used it: rebuild the
    ramp's layer separator and its unwrap (Ramp001 is a UV bake) from the new mesh."""
    for rule in B.get("materials", []):
        if rname in rule.get("objects", []) and rule.get("layer_separator") is not None:
            _layer_separator(o, rule["layer_separator"])
    ub = B.get("unwrapped_bake") or {}
    if rname in ub:
        opt = ub[rname] or {}
        me = o.data
        if ART_UV not in me.uv_layers:                # the shell's own mapping stands in for the VPX one
            me.uv_layers.active = me.uv_layers["UVMap"]
            me.uv_layers.new(name=ART_UV, do_init=True)
        if opt.get("unwrap") == "smart":
            _smart_unwrap(o)
        else:
            _face_unwrap(o)
        me.uv_layers.active = me.uv_layers["UVMap"]
        for uv in me.uv_layers:
            uv.active_render = uv.name == "UVMap"
        _set_bake_size(o, opt)


def _cutter_object(o, rname, rows, params, cfg):
    """VLM.RampCutter.<ramp>: the ramp's solid outline with the channel filled (wall tops across),
    grown by crop_clearance_mm all round, in the excluded 'VLM Setup' collection. Parts that reach into
    the ramp are cut by it (Boolean), so they stop just short of the ramp's plastic."""
    g = cfg.get("crop_clearance_mm", 0.3) / 1000
    pc = [dict(p, tL=p["tL"] + g, tR=p["tR"] + g, tF=p["tF"] + g,
               fL=p["fL"] + g if p["fL"] > 0 else 0.0, fR=p["fR"] + g if p["fR"] > 0 else 0.0) for p in params]
    rows_g = [[r[0], r[1], r[2] + mathutils.Vector((0, 0, g)), r[3] + mathutils.Vector((0, 0, g))] for r in rows]
    bm = _shell_bmesh(o, rows_g, pc, cfg, mode="filled")
    name = f"VLM.RampCutter.{rname}"
    c = bpy.data.objects.get(name)
    me = c.data if c is not None else bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if c is None:
        c = bpy.data.objects.new(name, me)
    c.vlmSettings.vpx_object = ""                      # never matched as a table part
    c.matrix_world = o.matrix_world.copy()
    c.display_type = "WIRE"
    c.hide_render = True
    setup = col("VLM Setup")
    lc = bpy.context.view_layer.layer_collection.children.get("VLM Setup")
    if lc:
        lc.exclude = True
    if setup not in c.users_collection:
        for uc in list(c.users_collection):
            uc.objects.unlink(c)
        setup.objects.link(c)
    return c


def _before_noexp(x, md):
    """Move modifier md up to just before the first '... NoExp' modifier of x. VLM's Meshes step
    applies a part's modifiers in order and stops at the first one with 'NoExp' in its name
    (vlm_meshes_baker.py: render-only modifiers, like the plastics' decal and bevel); everything after
    it is dropped from the exported mesh. A crop placed after the plastics' 'Apply Decal - NoExp' was
    rendered but not exported, so the baked Wall009 / Wall010 poked through the ramp walls in VPX
    (16 Dec 2026)."""
    names = [m.name for m in x.modifiers]
    first = next((i for i, n in enumerate(names) if "NoExp" in n and n != md.name), None)
    cur = names.index(md.name)
    if first is None or cur < first:
        return
    with bpy.context.temp_override(object=x, active_object=x):
        bpy.ops.object.modifier_move_to_index(modifier=md.name, index=first)


def setup_ramp_shells():
    """spec blender.ramp_shells: VPX flat ramps rebuilt as solid vacuum-formed plastic, the VPW way (a
    modelled ramp for the visuals, the VPX ramp kept for collision; finish hides its visual as before).
    Run late, once the library parts, assemblies and movables it must clear exist. Rebuilt every run
    from the VPX rows, so spec changes take effect.
    - crop (16 Dec 2026): a static part that reaches into the ramp's channel (a plastic, a post, a guide
      through the wall or floor) is cut short of the ramp instead: Boolean modifier VLM.ClipRamp.<ramp>
      against VLM.RampCutter.<ramp> (the ramp's outline with the channel filled). The shell doesn't give
      way to it. clip: parts always cut that way (the buildings).
    - ignore: parts it may overlap (the ramp-start flap under its lip, the playfield).
    - no_crop (regex on the object name): parts that belong in the channel and are never cut (the ramp
      diverters, the gate wires) or stand on the flange (the gate brackets).
    - Everything else (those, wire ramps, parts touching only the outside of the plastic) is an obstacle
      the shell gives way to (build_ramp_shell)."""
    cfg_all = B.get("ramp_shells") or {}
    defaults = {k: v for k, v in cfg_all.items() if k != "ramps"}
    ramps = cfg_all.get("ramps") or {}
    bake_root = col("VLM.Bake")
    # this run decides the cuts again from the parts' own shapes: our cuts off while measuring
    ours = [(x, md) for x in bpy.data.objects for md in x.modifiers if md.name.startswith("VLM.ClipRamp.")]
    for x, md in ours:
        md.show_viewport = False
        md.show_render = False
    bpy.context.view_layer.update()
    keep = set()
    for rname, rcfg in ramps.items():
        cfg = dict(defaults)
        cfg.update(rcfg or {})
        o = next((x for x in bpy.data.objects if x.type == "MESH" and x.vlmSettings.vpx_object == rname
                  and x.vlmSettings.vpx_subpart == ""), None)
        if o is None:
            note(f"WARNING: ramp shell {rname}: ramp mesh not found")
            continue
        clip = set(cfg.get("clip", []))
        ign = [re.compile(r) for r in cfg.get("ignore", [])]
        no_crop = [re.compile(r) for r in cfg.get("no_crop", [r"^MV\.(Div|Gate)", r"^AS\.gate brackets\."])]
        mname = f"VLM.ClipRamp.{rname}"
        rows = _shell_rows(o)
        if not rows or len(rows) < 2:
            note(f"WARNING: ramp shell {rname}: not a VPX flat ramp mesh (rows not found)")
            continue
        # the channel, closed across the wall tops and shrunk a little (a part resting on the plastic isn't in it)
        t = cfg.get("wall_mm", 2.0) / 1000
        p0 = {"tL": t, "tR": t, "tF": t, "fL": 0.0, "fR": 0.0, "r": cfg.get("fillet_mm", 6.0) / 1000}
        bmi = _shell_bmesh(o, rows, [dict(p0) for _ in rows], cfg, mode="interior")
        bmi.transform(o.matrix_world)
        inside = BVHTree.FromBMesh(bmi)
        ilo = mathutils.Vector([min(v.co[i] for v in bmi.verts) for i in range(3)])
        ihi = mathutils.Vector([max(v.co[i] for v in bmi.verts) for i in range(3)])
        bmi.free()
        obstacles, crop = [], []
        for x in bake_root.all_objects:
            n = x.vlmSettings.vpx_object or x.name
            if x == o or x.type not in ("MESH", "CURVE") or x.hide_render or n == rname:
                continue
            if any(r.search(x.name) or r.search(n) for r in ign):
                continue
            croppable = x.type == "MESH" and not any(r.search(x.name) for r in no_crop)
            if n in clip:
                if x.type == "MESH":
                    crop.append(x)
                continue
            bvh = _world_bvh(x)
            if bvh is None:
                continue
            lo, hi = _bbox_world(x)
            near = not any(lo[i] > ihi[i] or hi[i] < ilo[i] for i in range(3))
            if croppable and near and inside.overlap(bvh):
                crop.append(x)                         # reaches into the channel: cut it, don't bend the ramp
                continue
            obstacles.append((x.name, bvh, (lo, hi)))
        ok, notes, params = build_ramp_shell(o, cfg, obstacles)
        if not ok:
            note(f"WARNING: ramp shell {rname}: {notes[0]}")
            continue
        _refresh_after_shell(o, rname)
        notes += _bracket_seats(o, rname)
        cutter = _cutter_object(o, rname, rows, params, cfg)
        slo, shi = _bbox_world(cutter)
        cut = []
        for x in crop:
            xlo, xhi = _bbox_world(x)
            if any(xlo[i] > shi[i] or xhi[i] < slo[i] for i in range(3)):    # not near this ramp
                continue
            md = x.modifiers.get(mname) or x.modifiers.new(mname, "BOOLEAN")
            md.operation = "DIFFERENCE"
            md.solver = "EXACT"
            md.object = cutter
            md.use_hole_tolerant = True                # the pack's building meshes aren't closed
            md.show_viewport = True
            md.show_render = True
            _before_noexp(x, md)
            keep.add((x.name, mname))
            cut.append(x.name)
        note(f"ramp shell {o.name}: " + "; ".join(notes) + (f"; cropped at the ramp: {', '.join(sorted(cut))}" if cut else ""))
    for x, md in ours:                                 # cuts no longer needed come off
        if (x.name, md.name) not in keep:
            x.modifiers.remove(md)


# ------------------------------------------------------------------ 4c. movables

def purge_movables():
    """Delete the MV.* objects before VLM Update. They carry their source's VPX name (so the
    export hides that VPX part), and Update skips every VPX part that maps to more than one
    object: left in place, they would freeze their sources. setup_movables rebuilds them."""
    n = 0
    for o in [o for o in bpy.data.objects if o.get("vlm_mov")]:
        me = o.data
        bpy.data.objects.remove(o)
        if me is not None and me.users == 0:
            bpy.data.meshes.remove(me)
        n += 1
    return n


def _mv_rot_z(p, drv, src):
    """Pivot rotation about Z (Blender radians) for a movable: VLM exports RotZ (or ObjRotZ) as
    -degrees(rotation_euler.z), so this makes the exported rest value the VPX one the script
    drives (flipper start angle, gate/spinner/trigger rotation, primitive Z rotation)."""
    m = p["motion"]
    if m == "flipper":
        return -math.radians(drv["start_angle"])
    if m in ("gate", "spinner", "trigger"):
        return -math.radians(drv.get("rotation", 0.0))
    if m == "ring":
        return -math.radians(drv.get("orientation", 0.0))
    if m in ("transy", "droptarget"):
        # TransY is applied before the rotations: the baked part must have the same Z rotation
        # (RotZ + ObjRotZ) and no X/Y rotation, or the copied TransY moves it another way.
        if any(abs(drv.get(k, 0.0)) > 1e-6 for k in ("prim_rot1_x", "prim_rot1_y", "prim_rot2_x", "prim_rot2_y")):
            raise RuntimeError(f"movable {p['name']}: {p['driver']} has an X/Y rotation; transy needs Z-only rotations")
        return -math.radians(drv.get("prim_rot1_z", 0.0) + drv.get("prim_rot2_z", 0.0))
    return 0.0


def _mv_library_mesh(p, lib, drv):
    raw, Mlib = _raw_library_mesh(lib["library"], lib["part"])
    me = raw.copy()
    me.transform(mathutils.Matrix.Diagonal((*Mlib.to_scale(), 1.0)))
    me.name = f"MV.LibMesh.{p['name']}"
    R = mathutils.Euler([math.radians(a) for a in lib.get("rot_deg", (0, 0, 0))]).to_matrix().to_4x4()
    sx = 1.0
    if lib.get("ref_length_vpu") and drv.get("length"):
        sx = drv["length"] / lib["ref_length_vpu"]      # uniform: a short gate also gets a shorter wire
    me.transform(mathutils.Matrix.Diagonal((sx, sx, sx, 1.0)) @ R)
    me.use_fake_user = False
    return me, sx


def _mv_blade_mesh(p, drv, F, cfg):
    """spec movables part `blade`: a flat blade for a VPX flipper that has no visual of its own
    (VLM imports no flippers): the diverters. A stadium outline (rounded ends) from the pivot to
    flipper_radius_max, `thickness_vpu` thick (at least the flipper's own base/end radius), standing
    `height` VPU on the flipper's surface, built where the flipper is at rest (start_angle) and
    re-expressed in the pivot frame F. VPX draws a flipper at angle a pointing along (sin a, -cos a)
    in table coordinates. Its material comes from the flipper's VPX material through the
    blender.materials rules (metal0.8.metal3 -> steel, as the wall guides; ombra -> pink ramp)."""
    opts = {**(cfg.get("blade") or {}), **(p["blade"] if isinstance(p["blade"], dict) else {})}
    t = max(opts.get("thickness_vpu", 4.5), 2 * drv.get("base_radius", 0.0), 2 * drv.get("end_radius", 0.0))
    r = t / 2 * S
    L = drv["flipper_radius_max"] * S
    seg = int(opts.get("cap_segments", 8))
    surf = pack_part(drv["surface"]) if drv.get("surface") else {}
    z0 = surf.get("height_top", 0.0) * S
    z1 = z0 + drv.get("height", 50.0) * S
    a = math.radians(drv["start_angle"])
    d = mathutils.Vector((math.sin(a), math.cos(a), 0.0))        # Blender y = -VPX y
    n = mathutils.Vector((d.y, -d.x, 0.0))
    cx, cy = vpx_xy(drv["center"])
    c0 = mathutils.Vector((cx, cy, 0.0))
    ring = []                                                   # outline, counter-clockwise from above
    for k in range(seg + 1):                                    # tip cap: from -n round to +n
        th = -math.pi / 2 + math.pi * k / seg
        ring.append(c0 + d * L + (d * math.cos(th) + n * math.sin(th)) * r)
    for k in range(seg + 1):                                    # pivot cap: from +n round to -n
        th = math.pi / 2 + math.pi * k / seg
        ring.append(c0 + (d * math.cos(th) + n * math.sin(th)) * r)
    bm = bmesh.new()
    bot = [bm.verts.new((v.x, v.y, z0)) for v in ring]
    top = [bm.verts.new((v.x, v.y, z1)) for v in ring]
    m = len(ring)
    for i in range(m):
        j = (i + 1) % m
        bm.faces.new((bot[i], bot[j], top[j], top[i]))
    bm.faces.new(top)
    bm.faces.new(list(reversed(bot)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv = bm.loops.layers.uv.new("UVMap")                        # sides: along the outline x height; caps: plan
    per = [0.0]
    for i in range(m):
        per.append(per[-1] + (ring[(i + 1) % m] - ring[i]).length)
    for f in bm.faces:
        side = abs(f.normal.z) < 0.5
        for lp in f.loops:
            co = lp.vert.co
            if side:
                i = (bot + top).index(lp.vert) % m
                u = per[i]
                if i == 0 and any(l.vert in (bot[m - 1], top[m - 1]) for l in f.loops):
                    u = per[m]                                  # the seam face closes at the full length
                lp[uv].uv = (u, co.z - z0)
            else:
                lp[uv].uv = ((co - c0).dot(d), (co - c0).dot(n))
    me = bpy.data.meshes.new(f"MV.Mesh.{p['name']}")
    bm.to_mesh(me)
    bm.free()
    me.transform(F.inverted())
    return me, f"blade {t:.1f} x {drv['flipper_radius_max']:.0f} x {drv.get('height', 50.0):.0f} VPU on z {z0 / S:.0f}"


def _strip_suffix(n):
    return re.sub(r"\.\d{3}$", "", n)


def _library_material_by_prefix(path, name):
    """A material from a library file whose name is `name` (ignoring .NNN suffixes)."""
    m = next((x for x in bpy.data.materials if x.get("vlm_lib") == name), None)
    if m is None:
        with bpy.data.libraries.load(os.path.expanduser(path), link=False) as (src, dst):
            hit = next((x for x in src.materials if _strip_suffix(x) == name), None)
            if hit is None:
                raise RuntimeError(f"material '{name}' not in {path}")
            dst.materials = [hit]
        m = dst.materials[0]
        m["vlm_lib"] = name
        m.use_fake_user = True
        _relink_images(m)
    return m


def _sample(points, n=1500):
    step = max(1, len(points) // n)
    return points[::step]


def _chamfer(a, b):
    """Mean nearest-neighbour distance between two point sets, both ways."""
    from mathutils.kdtree import KDTree
    def one_way(src, dst):
        t = KDTree(len(dst))
        for i, v in enumerate(dst):
            t.insert(v, i)
        t.balance()
        return sum(t.find(v)[2] for v in src) / len(src)
    return 0.5 * (one_way(a, b) + one_way(b, a))


def _mv_fit_library(p, lib, src_me):
    """Library part fitted to the current part (src_me, in the movable's pivot frame): best of
    4 Z rotations (and a mirror if allowed) by shape distance. fit.translate: center (default;
    X/Y centres matched, Z by fit.z: center/top/bottom) or none (library origin = pivot, e.g. a
    flipper's axle). fit.scale: none (default) or source (stretched to the current part's size)."""
    fit = lib.get("fit", {})
    raw, Mlib = _raw_library_mesh(lib["library"], lib["part"])
    raw = raw.copy()
    raw.transform(mathutils.Matrix.Diagonal((*Mlib.to_scale(), 1.0)))
    src = _sample([v.co.copy() for v in src_me.vertices])
    lo = mathutils.Vector([min(v[i] for v in src) for i in range(3)])
    hi = mathutils.Vector([max(v[i] for v in src) for i in range(3)])
    best = None
    for mirror in ([False, True] if fit.get("mirror") else [False]):
        for k in range(4):
            M = mathutils.Matrix.Rotation(k * math.pi / 2, 4, "Z") @ mathutils.Matrix.Diagonal((-1 if mirror else 1, 1, 1, 1))
            pts = [M @ v.co for v in raw.vertices]
            plo = mathutils.Vector([min(v[i] for v in pts) for i in range(3)])
            phi = mathutils.Vector([max(v[i] for v in pts) for i in range(3)])
            S = mathutils.Matrix.Identity(4)
            if fit.get("scale") == "source":
                S = mathutils.Matrix.Diagonal([(hi[i] - lo[i]) / max(phi[i] - plo[i], 1e-6) for i in range(3)] + [1])
                plo, phi = S @ plo, S @ phi
            t = mathutils.Vector((0, 0, 0))
            if fit.get("translate", "center") == "center":
                for i in (0, 1):
                    t[i] = (lo[i] + hi[i]) / 2 - (plo[i] + phi[i]) / 2
                z = fit.get("z", "center")
                t[2] = {"top": hi.z - phi.z, "bottom": lo.z - plo.z}.get(z, (lo.z + hi.z) / 2 - (plo.z + phi.z) / 2)
            X = mathutils.Matrix.Translation(t) @ S @ M
            d = _chamfer(src, _sample([X @ v.co for v in raw.vertices]))
            if best is None or d < best[0]:
                best = (d, X, mirror, k)
    d, X, mirror, k = best
    me = raw
    me.name = f"MV.LibMesh.{p['name']}"
    me.use_fake_user = False
    me.transform(X)
    if mirror:
        me.flip_normals()
    for slot, repl in (lib.get("materials") or {}).items():          # library material swaps
        mm = _library_material_by_prefix(repl.get("library", lib["library"]), repl["name"])
        for i, m in enumerate(me.materials):
            if m and _strip_suffix(m.name) == slot:
                me.materials[i] = mm
    return me, f"rot {k * 90}°{', mirrored' if mirror else ''}, {d * 1000:.1f} mm from the current part"


def _keep_components_with(me, pattern):
    """Keep only the connected pieces of a library part that use a material matching `pattern`
    (regex on the material name). Used on the library standups from 15 to 16 Dec 2026 to drop their
    switch blades and rubber pad (as VPW's Spider-Man bakes the bare VPX target mesh); taken off on
    16 Dec 2026, the blades hold the face up. Kept for any library part that needs it."""
    rx = re.compile(pattern)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    seen, drop, kept = set(), [], 0
    for f in bm.faces:
        if f.index in seen:
            continue
        stack, comp = [f], []
        while stack:
            g = stack.pop()
            if g.index in seen:
                continue
            seen.add(g.index)
            comp.append(g)
            for e in g.edges:
                stack.extend(h for h in e.link_faces if h.index not in seen)
        mats = {me.materials[x.material_index].name for x in comp if x.material_index < len(me.materials) and me.materials[x.material_index]}
        if any(rx.search(m) for m in mats):
            kept += 1
        else:
            drop.extend(comp)
    if drop:
        bmesh.ops.delete(bm, geom=drop, context="FACES")
    bm.to_mesh(me)
    bm.free()
    return f"kept {kept} piece(s) with /{pattern}/, dropped {len(drop)} face(s)"


def _transfer_art(dst, src, slot, mode="stretch"):
    """Put the current part's art on a library part. On each side of the part's thin axis, the
    current part's flat art face (|normal| > 0.98: not rods or bevels) gives the art rectangle and
    its orientation; that rectangle is stretched over the library part's flat face on the same
    side (faces of material `slot`), which then gets the current part's material and these UVs.
    mode "metric" keeps the art at its real size and position instead of stretching it.
    Both meshes are in the same pivot frame."""
    import numpy as np
    pts = [v.co for v in src.vertices]
    ext = [max(v[i] for v in pts) - min(v[i] for v in pts) for i in range(3)]
    ax = ext.index(min(ext))                                # thin axis = face normal
    pa, pb = [i for i in range(3) if i != ax]
    suv = src.uv_layers.active
    smat = next((m for m in src.materials if m), None)
    if suv is None or smat is None:
        return "current part has no UVs or material"

    def rect(cos):
        return (min(c[0] for c in cos), max(c[0] for c in cos), min(c[1] for c in cos), max(c[1] for c in cos))

    sides = {}
    for sign in (1, -1):
        A, U, cos = [], [], []
        for poly in src.polygons:
            if poly.normal[ax] * sign > 0.98:
                for li in poly.loop_indices:
                    co = src.vertices[src.loops[li].vertex_index].co
                    A.append((co[pa], co[pb], 1.0))
                    U.append(tuple(suv.data[li].uv))
                    cos.append((co[pa], co[pb]))
        if len(A) >= 3:
            sides[sign] = (np.linalg.lstsq(np.array(A), np.array(U), rcond=None)[0], rect(cos))
    if not sides:
        return "no flat art face on the current part"
    # The art gets its own UV layer and a copy of the material that reads it explicitly, so the
    # mesh's 'UVMap' stays free (library UVs, or VLM's unwrapped bake).
    uvl = dst.uv_layers.get(ART_UV) or dst.uv_layers.new(name=ART_UV)
    amat = _art_material(smat)
    if amat.name not in [m.name for m in dst.materials if m]:
        dst.materials.append(amat)
    mi = [i for i, m in enumerate(dst.materials) if m and m.name == amat.name][0]
    n = 0
    for sign, (fit, (sa0, sa1, sb0, sb1)) in sides.items():
        polys = [p for p in dst.polygons if dst.materials[p.material_index]
                 and _strip_suffix(dst.materials[p.material_index].name) == slot and p.normal[ax] * sign > 0.7]
        flat = [dst.vertices[i].co for p in polys if p.normal[ax] * sign > 0.95 for i in p.vertices]
        if not flat:
            continue
        da0, da1, db0, db1 = rect([(c[pa], c[pb]) for c in flat])
        for poly in polys:
            for li in poly.loop_indices:
                co = dst.vertices[dst.loops[li].vertex_index].co
                if mode == "metric":
                    a, b = co[pa], co[pb]
                else:
                    a = sa0 + (co[pa] - da0) / max(da1 - da0, 1e-9) * (sa1 - sa0)
                    b = sb0 + (co[pb] - db0) / max(db1 - db0, 1e-9) * (sb1 - sb0)
                uvl.data[li].uv = tuple(np.array((a, b, 1.0)) @ fit)
            poly.material_index = mi
            n += 1
    return f"art from {smat.name} on {n} face(s)"


ART_UV = "ArtUV"


def _art_material(smat):
    """Copy of a table material whose image textures read the ArtUV layer (cached)."""
    name = f"{smat.name} - art"
    m = bpy.data.materials.get(name)
    if m is None:
        m = smat.copy()
        m.name = name
        nt = m.node_tree
        for n in [n for n in nt.nodes if n.bl_idname == "ShaderNodeTexImage" and not n.inputs["Vector"].is_linked]:
            uv = nt.nodes.new("ShaderNodeUVMap")
            uv.uv_map = ART_UV
            uv.location = (n.location.x - 200, n.location.y)
            nt.links.new(uv.outputs["UV"], n.inputs["Vector"])
        for n in list(nt.nodes):
            if n.bl_idname == "ShaderNodeUVMap" and n.uv_map in ("", "UVMap"):
                n.uv_map = ART_UV          # e.g. the library Ball Guide's brushed direction
            elif n.bl_idname == "ShaderNodeTexCoord" and n.outputs["UV"].is_linked:
                uv = nt.nodes.new("ShaderNodeUVMap")
                uv.uv_map = ART_UV
                uv.location = (n.location.x, n.location.y - 220)
                for l in list(n.outputs["UV"].links):
                    nt.links.new(uv.outputs["UV"], l.to_socket)
        m.use_fake_user = True
    return m


def _reads_default_uv(m):
    """Does this material read the mesh's default UV layer (an image with no vector input, a
    UV Map node on '' / 'UVMap', a Texture Coordinate UV link)? Top-level nodes only."""
    if m is None or not m.use_nodes or m.name.endswith(" - art"):
        return False
    for n in m.node_tree.nodes:
        if n.bl_idname == "ShaderNodeTexImage" and not n.inputs["Vector"].is_linked:
            return True
        if n.bl_idname == "ShaderNodeUVMap" and n.uv_map in ("", "UVMap"):
            return True
        if n.bl_idname == "ShaderNodeTexCoord" and n.outputs["UV"].is_linked:
            return True
    return False


def _keep_uvs_on_artuv(o):
    """Before 'UVMap' is overwritten by a bake unwrap: keep the mapping the materials read on
    ArtUV (a library part's own UVs, a VPX part's art) and point those materials at ArtUV.
    Faces whose art was already moved to ArtUV (_transfer_art) keep it."""
    me = o.data
    src = me.uv_layers.get("UVMap")
    if src is None:
        return
    if ART_UV not in me.uv_layers:
        me.uv_layers.active = src
        me.uv_layers.new(name=ART_UV, do_init=True)
    else:
        art, s = me.uv_layers[ART_UV].data, src.data
        for poly in me.polygons:
            mat = me.materials[poly.material_index] if poly.material_index < len(me.materials) else None
            if mat is None or not mat.name.endswith(" - art"):
                for li in poly.loop_indices:
                    art[li].uv = s[li].uv
    for i, sl in enumerate(o.material_slots):
        if _reads_default_uv(sl.material):
            am = _art_material(sl.material)
            if sl.link == "OBJECT":
                sl.material = am
            else:
                me.materials[i] = am
    me.uv_layers.active = me.uv_layers["UVMap"]
    for uv in me.uv_layers:
        uv.active_render = uv.name == "UVMap"


def _bake_px_per_m(o):
    """Texels per metre that VLM's camera render gives a surface facing the camera at this part's
    place: the render size VLM uses (render height fitted to the playfield, at 100%, since VLM
    scales unwrapped bake sizes by the render ratio itself) over the camera footprint there."""
    sc = bpy.context.scene
    cam, vs = sc.camera, sc.vlmSettings
    mv = cam.matrix_world.normalized().inverted()
    cs = math.tan(cam.data.angle / 2.0)
    pw, ph = vs.playfield_width * 0.0254, vs.playfield_height * 0.0254
    vv = []
    for c in ((0.0, -ph, 0.0), (pw, -ph, 0.0), (0.0, 0.0, 0.0), (pw, 0.0, 0.0)):
        q = mv @ mathutils.Vector(c)
        vv.append(-q.y * ((1.0 / cs) / (q.z or 1e-5)) / 2.0)
    rh = vs.render_height / (max(vv) - min(vv))
    ar = sc.render.resolution_x / sc.render.resolution_y
    k = rh * ar if ar > 1.0 else rh                # pixels per unit of VLM's projected coordinate (square pixels)
    bb = [o.matrix_world @ mathutils.Vector(b) for b in o.bound_box]
    depth = -(mv @ (sum(bb, mathutils.Vector()) / 8)).z
    return k / (2.0 * cs * max(depth, 1e-3))


def _set_bake_size(o, opt):
    """size: [w, h] as given, or 'auto' (the default): a square texture with the camera's texel
    density (_bake_px_per_m) on the part's UVMap unwrap, times density (default
    blender.unwrapped_density, else 1), rounded up to 16 and kept within 64..4096."""
    st = o.vlmSettings
    size = (opt or {}).get("size", "auto")
    if size != "auto":
        st.bake_width, st.bake_height = size
        return f"{st.bake_width}x{st.bake_height}"
    me, mw = o.data, o.matrix_world
    uvl = me.uv_layers["UVMap"].data
    aw = au = 0.0
    for poly in me.polygons:
        pts = [mw @ me.vertices[i].co for i in poly.vertices]
        aw += sum(((pts[j] - pts[0]).cross(pts[j + 1] - pts[0])).length / 2 for j in range(1, len(pts) - 1))
        uv = [uvl[li].uv for li in poly.loop_indices]
        au += abs(sum(uv[j].x * uv[j - 1].y - uv[j - 1].x * uv[j].y for j in range(len(uv)))) / 2
    if au <= 0 or aw <= 0:
        st.bake_width = st.bake_height = 256
        return "256x256 (auto: empty unwrap)"
    dens = (opt or {}).get("density", B.get("unwrapped_density", 1.0))
    px = _bake_px_per_m(o)
    side = math.sqrt(aw / au) * px * dens
    side = int(min(4096, max(64, math.ceil(side / 16) * 16)))
    st.bake_width = st.bake_height = side
    return f"{side}x{side} (auto: {px / 1000:.1f} px/mm x {dens:g})"


def _uv_fill(o, layer="UVMap"):
    """Share of the 0..1 UV square the unwrap covers."""
    me = o.data
    uvl = me.uv_layers[layer].data
    a = 0.0
    for poly in me.polygons:
        uv = [uvl[li].uv for li in poly.loop_indices]
        a += abs(sum(uv[j].x * uv[j - 1].y - uv[j - 1].x * uv[j].y for j in range(len(uv)))) / 2
    return a


def _grid_cut(o, step_m):
    """Cut the mesh along planes x, y = k * step_m (world-aligned, the mesh carries no rotation).
    A curved guide's top is one long bent face: unwrapped whole, its bounding box filled the
    texture and the part got 6% of it. In pieces it packs tightly. Flat cuts are not beveled by
    an angle-limited bevel modifier. UVs and ArtUV are interpolated across the cuts. The cut edges
    are split, so smart project (which ignores seams) makes each piece its own island."""
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    lo = [min(v.co[i] for v in bm.verts) for i in range(2)]
    hi = [max(v.co[i] for v in bm.verts) for i in range(2)]
    n = 0
    for ax in range(2):
        k = math.floor(lo[ax] / step_m) + 1
        while k * step_m < hi[ax]:
            co = mathutils.Vector((0, 0, 0))
            co[ax] = k * step_m
            no = mathutils.Vector((0, 0, 0))
            no[ax] = 1.0
            geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
            res = bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-6, plane_co=co, plane_no=no)
            cut_edges = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
            if cut_edges:
                bmesh.ops.split_edges(bm, edges=cut_edges)
            k += 1
            n += 1
    bm.to_mesh(me)
    bm.free()
    me["vlm_cut"] = step_m
    return n


def _curve_to_mesh(o):
    """Replace a curve object by a mesh of it (other modifiers applied), so it can carry a UV
    unwrap. Modifiers named *NoExp* (left out of VLM's export) stay live on the mesh."""
    keep = [m for m in o.modifiers if "NoExp" in m.name]
    for m in keep:
        m.show_viewport = m.show_render = False
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    n = bpy.data.objects.new(o.name + ".mesh", me)
    n.matrix_world = o.matrix_world
    for c in o.users_collection:
        c.objects.link(n)
    for k in o.keys():
        n[k] = o[k]
    for pr in o.vlmSettings.bl_rna.properties:
        if not pr.is_readonly and pr.identifier != "rna_type":
            try:
                setattr(n.vlmSettings, pr.identifier, getattr(o.vlmSettings, pr.identifier))
            except Exception:
                pass
    for m in keep:
        nm = n.modifiers.new(m.name, m.type)
        for pr in m.bl_rna.properties:
            if not pr.is_readonly and pr.identifier not in ("rna_type", "name", "type"):
                try:
                    setattr(nm, pr.identifier, getattr(m, pr.identifier))
                except Exception:
                    pass
        nm.show_viewport = nm.show_render = True
    n.hide_render, n.hide_viewport = o.hide_render, o.hide_viewport
    name = o.name
    bpy.data.objects.remove(o)
    n.name = name
    return n


def _smart_unwrap(o, layer="UVMap"):
    """Fresh non-overlapping unwrap of the whole mesh into `layer` (for VLM's unwrapped bake)."""
    me = o.data
    uvl = me.uv_layers.get(layer) or me.uv_layers.new(name=layer)
    me.uv_layers.active = uvl
    wm = bpy.context.window_manager
    ov = {}
    if wm.windows:
        win = wm.windows[0]
        area = next((a for a in win.screen.areas if a.type == "VIEW_3D"), None)
        ov = {"window": win, "screen": win.screen}
        if area:
            ov.update(area=area, region=next((r for r in area.regions if r.type == "WINDOW"), None))
    vl = bpy.context.view_layer
    prev = vl.objects.active
    vl.objects.active = o
    with bpy.context.temp_override(**ov, active_object=o, object=o, selected_objects=[o], selected_editable_objects=[o]):
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
        bpy.ops.object.mode_set(mode="OBJECT")
    vl.objects.active = prev

def _lane_center_shift(F, x_local, heights_m, reach=0.12):
    """How far to move a part along its pivot's X axis (a spinner's axle) so the point at local
    x = x_local sits midway between the walls on either side. Ray casts at each height; only
    heights with a wall on both sides count, and the median of their offsets is used. Movables
    (MV.*) are seen through. Returns (shift, [(height, left, right), ...]) in metres."""
    sc = bpy.context.scene
    dg = bpy.context.evaluated_depsgraph_get()
    ax = (F.to_3x3() @ mathutils.Vector((1, 0, 0))).normalized()
    base = F @ mathutils.Vector((x_local, 0, 0))

    def cast(org, d):
        travelled = 0.0
        while travelled < reach:
            ok, loc, _, _, ob, _ = sc.ray_cast(dg, org, d, distance=reach - travelled)
            if not ok:
                return None
            travelled += (loc - org).length
            if not ob.get("vlm_mov"):
                return travelled
            org = loc + d * 1e-4
        return None

    rows = []
    for z in heights_m:
        org = mathutils.Vector((base.x, base.y, z))
        dr, dl = cast(org, ax), cast(org, -ax)
        if dr is not None and dl is not None:
            rows.append((z, dl, dr))
    if not rows:
        return 0.0, rows
    offs = sorted((dr - dl) / 2 for _, dl, dr in rows)
    return offs[len(offs) // 2], rows

def setup_movables():
    """spec blender.movables: one object per moving part in VLM's split 'Movables' collection.
    Each is a copy of its VPX visual (or a library part) re-expressed around a pivot whose
    rotation is the VPX rest value, so vlm_finish.py's script can copy the VPX object's motion
    straight onto the baked BM_/LM_ parts (RotZ = flipper angle, RotX = gate angle, ...).
    The source visuals go to Hidden. Rebuilt on every run (purge_movables runs before Update)."""
    cfg = B.get("movables") or {}
    if not cfg.get("enabled"):
        return
    bake_root = col("VLM.Bake")
    mov = col("Movables", bake_root)
    vs = mov.vlmSettings
    vs.bake_mode = "split"
    vs.is_opaque = True
    if hasattr(vs, "is_moveable"):
        vs.is_moveable = True                 # keep the pivot transform on the results (this VLM build)
    vs.use_static_rendering = False           # static pre-rendered parts can't move in VPX
    hidden = col("VPX.Import.Hidden")
    libs = cfg.get("libraries", {})
    built, missing, lib_notes = [], [], []
    for p in cfg.get("parts", []):
        if p.get("blade"):                     # no VPX visual to copy (VLM imports no flippers): built here
            drv = pack_part(p["driver"])
            if not drv or p["motion"] != "flipper":
                missing.append(f"{p['name']} ({'driver ' + p['driver'] if not drv else 'blade needs motion: flipper'})")
                continue
            x, y = vpx_xy(drv["center"])
            F = mathutils.Matrix.Translation((x, y, 0.0)) @ mathutils.Matrix.Rotation(_mv_rot_z(p, drv, None), 4, "Z")
            me, how = _mv_blade_mesh(p, drv, F, cfg)
            lib_notes.append(f"{p['name']} <- {how}")
            o = bpy.data.objects.new(p["name"], me)
            mov.objects.link(o)
            o.matrix_world = F
            o["vlm_mov"] = p["name"]
            o["vlm_mov_motion"] = p["motion"]
            m = (drv.get("material") or "").casefold()
            o["vlm_vpx_mats"] = [m + (f".{drv['image'].casefold()}" if drv.get("image") else "")] if m else []
            st = o.vlmSettings
            st.vpx_object = p["driver"]
            st.vpx_subpart = "Mov"
            lock(o)
            st.is_movable = True
            st.use_obj_pos = False
            st.hide_from_others = bool(p.get("hide_from_others", False))
            st.use_bake = False
            if o.name != p["name"]:
                raise RuntimeError(f"movable name {p['name']} is taken (got {o.name})")
            built.append(p["name"])
            continue
        src = next((o for o in bpy.data.objects if o.name == p["source"] and not o.get("vlm_mov")), None)
        if src is None:                        # by VPX name (Update renames objects after their part)
            sname, _, sub = p["source"].partition(".")
            src = next((o for o in bpy.data.objects if o.vlmSettings.vpx_object == sname
                        and o.vlmSettings.vpx_subpart == sub and not o.get("vlm_mov")), None)
        drv = pack_part(p["driver"])
        if src is None or not drv:
            missing.append(f"{p['name']} ({'source ' + p['source'] if src is None else 'driver ' + p['driver']})")
            continue
        loc = src.matrix_world.translation.copy()
        if p["motion"] == "ring":
            x, y = vpx_xy(drv["center"])
            loc = mathutils.Vector((x, y, loc.z))
        elif p["motion"] == "visible":            # pivot only matters for the export: put it on the part
            bb = [src.matrix_world @ mathutils.Vector(c) for c in src.bound_box]
            loc = sum(bb, mathutils.Vector()) / 8
        F = mathutils.Matrix.Translation(loc) @ mathutils.Matrix.Rotation(_mv_rot_z(p, drv, src), 4, "Z")
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(src.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        me.transform(F.inverted() @ src.matrix_world)
        me.name = f"MV.Mesh.{p['name']}"
        lib = libs.get(p.get("library")) if p.get("library") else None
        if lib and "fit" in lib:
            cur = me
            me, how = _mv_fit_library(p, lib, cur)
            if lib.get("art"):
                how += "; " + _transfer_art(me, cur, lib["art"]["slot"], lib["art"].get("map", "stretch"))
            if lib.get("keep_components_with"):
                how += "; " + _keep_components_with(me, lib["keep_components_with"])
            bpy.data.meshes.remove(cur)
            lib_notes.append(f"{p['name']} <- {lib['part']} ({how})")
        elif lib:
            bpy.data.meshes.remove(me)
            me, sx = _mv_library_mesh(p, lib, drv)
            lib_notes.append(f"{p['name']} <- {lib['part']}" + (f" (x{sx:.2f})" if abs(sx - 1) > 1e-3 else ""))
        if p.get("center_in_lane"):
            # Visual only: slide the part along its axle so its face (the art faces, else the
            # whole part) is midway between the lane walls. The VPX part keeps the position
            # chosen for collision; it is hidden in the baked table.
            vpx_m = [i for i, m in enumerate(me.materials) if m and m.name.startswith("VPX.Mat.")]
            xs = [me.vertices[i].co.x for poly in me.polygons if not vpx_m or poly.material_index in vpx_m for i in poly.vertices]
            xc = (min(xs) + max(xs)) / 2
            hs = [h / 1000 for h in p["center_in_lane"].get("heights_mm", (10, 15, 20, 25))]
            shift, rows = _lane_center_shift(F, xc, hs)
            F = mathutils.Matrix.Translation(F.to_3x3() @ mathutils.Vector((shift, 0, 0))) @ F
            walls = ", ".join(f"{z * 1000:.0f} mm: {l * 1000:.1f}/{r * 1000:.1f}" for z, l, r in rows) or "no walls found"
            note(f"movable {p['name']}: face centred in its lane, moved {shift * 1000:+.1f} mm along the axle (walls at {walls})")
        o = bpy.data.objects.new(p["name"], me)
        mov.objects.link(o)
        o.matrix_world = F
        o["vlm_mov"] = p["name"]
        o["vlm_mov_motion"] = p["motion"]
        if p.get("library"):
            o["vlm_vpx_mats"] = []                     # library materials: no VPX material rule applies
        else:
            names = vpx_material_names(src) if src.type in ("MESH", "CURVE") else []
            if not names:                              # source lost its VPX.Mat names: rebuild them from the pack
                sp = pack_part(src.vlmSettings.vpx_object)
                m = (sp.get("material") or "").casefold()
                names = [m + (f".{sp['image'].casefold()}" if sp.get("image") else "")] if m else []
            o["vlm_vpx_mats"] = names
        st = o.vlmSettings
        st.vpx_object = src.vlmSettings.vpx_object
        st.vpx_subpart = "Ring" if p["motion"] == "ring" else "Mov"   # Ring: the exporter hides a bumper ring by subpart
        lock(o)
        st.is_movable = True                       # "Use as pivot": the object origin is the part origin in VPX
        st.use_obj_pos = p["motion"] in ("gate", "spinner")   # yaw as ObjRotZ, so the script's RotX swings about the axle
        st.hide_from_others = bool(p.get("hide_from_others", False))
        ub = p.get("unwrapped_bake")
        st.use_bake = bool(ub)
        if ub:
            # Camera renders only texture the side the table camera sees: a spinner flap turned
            # over showed its front art mirrored, or nothing. VLM's unwrapped bake textures every
            # face in UV space (size is scaled by the render ratio).
            _keep_uvs_on_artuv(o)
            _smart_unwrap(o)
            note(f"movable {p['name']}: unwrapped bake {_set_bake_size(o, ub)}")
        if o.name != p["name"]:
            raise RuntimeError(f"movable name {p['name']} is taken (got {o.name})")
        if p.get("back_split"):
            ob = _split_back(o, p, mov)
            built.append(ob.name)
        if src.users_collection and src.name not in hidden.objects:
            move_to(src, hidden)
        zmin = min((F @ v.co).z for v in me.vertices) if me.vertices else 0.0
        if p["motion"] in ("gate", "spinner") and zmin < 0.002:
            note(f"WARNING: movable {p['name']} reaches {zmin * 1000:.1f} mm (into the playfield)")
        built.append(p["name"])
    note(f"movables: {len(built)} part(s) in Movables (split)")
    for x in lib_notes:
        note(f"movable library part: {x}")
    if missing:
        note("MOVABLES NOT BUILT: " + ", ".join(missing))


def _split_back(o, p, mov):
    """spec movables part `back_split`: a spinner flap's back is baked where it is at rest, facing
    up-table, away from almost every light, so a spinning flap flashed a dark back at the player.
    The back faces of its plastic (not the metal: half an axle turned over would leave a gap) go to
    a second movable <name>B whose mesh is turned 180 deg about the axle (local X), so they bake
    facing the player, lit like the front. vlm_finish.py gives that part RotX 180 at rest and
    drives it with 180 - angle, which puts the faces back where they belong.
    Needs the flap centred on its axle (true for the library flap: z -12..+12 mm)."""
    me = o.data
    keep = {i for i, m in enumerate(me.materials) if m and not m.name.startswith("Metal")}
    bm = bmesh.new()
    bm.from_mesh(me)
    back = [f for f in bm.faces if f.material_index in keep and f.normal.y > 0.5]
    if not back:
        bm.free()
        note(f"WARNING: back_split {o.name}: no back faces found")
        return o
    bb = bm.copy()
    bmesh.ops.delete(bm, geom=back, context="FACES")
    bm.to_mesh(me)
    bm.free()
    bb.faces.ensure_lookup_table()
    drop = [f for f in bb.faces if not (f.material_index in keep and f.normal.y > 0.5)]
    bmesh.ops.delete(bb, geom=drop, context="FACES")
    bmesh.ops.rotate(bb, verts=bb.verts, cent=(0, 0, 0), matrix=mathutils.Matrix.Rotation(math.pi, 3, "X"))
    mb = bpy.data.meshes.new(f"MV.Mesh.{p['name']}B")
    bb.to_mesh(mb)
    bb.free()
    for m in me.materials:
        mb.materials.append(m)
    ob = bpy.data.objects.new(p["name"] + "B", mb)
    mov.objects.link(ob)
    ob.matrix_world = o.matrix_world
    for k in ("vlm_mov_motion", "vlm_vpx_mats"):
        if k in o:
            ob[k] = o[k]
    ob["vlm_mov"] = p["name"] + "B"
    so, sb = o.vlmSettings, ob.vlmSettings
    for k in ("vpx_object", "vpx_subpart", "is_movable", "use_obj_pos", "hide_from_others", "use_bake", "bake_width", "bake_height"):
        setattr(sb, k, getattr(so, k))
    lock(ob)
    if so.use_bake:                       # fresh unwraps: the front lost faces, the back is new
        _smart_unwrap(o)
        _smart_unwrap(ob)
        for x in (o, ob):                 # to_mesh above reset the render layer to the first (ArtUV)
            for uv in x.data.uv_layers:
                uv.active_render = uv.name == "UVMap"
        ub = p.get("unwrapped_bake") or {}
        note(f"movable {p['name']}: re-unwrapped after the split: {_set_bake_size(o, ub)}, {ob.name} {_set_bake_size(ob, ub)}")
    note(f"movable {p['name']}: {len(mb.polygons)} back face(s) split to {ob.name}, baked turned over (facing the player)")
    return ob


def place_fixture_lights(role_cols):
    """spec blender.fixture.light_at_object: rules {regex, object, at: center|top|origin, offset_m}.
    center: the light goes to the centre of the part;
    top: x/y kept, z = the part's top + offset_m;
    origin: the part's origin + offset_m along its own Z (a library bulb's filament: Flasher.Bulb.R89
    has its light 8.7 mm up its axis in Flashers.blend), so it follows a part that hangs sideways. object is a name prefix, formatted with the
    regex groups ({0}). Runs after setup_assemblies, which builds the flasher parts."""
    rules = B.get("fixture", {}).get("light_at_object") or []
    if isinstance(rules, dict):
        rules = [rules]
    dg = bpy.context.evaluated_depsgraph_get()
    moved = []
    for rule in rules:
        rx = re.compile(rule["regex"])
        for o in role_cols["fixture"].objects:
            m = rx.match(o.vlmSettings.vpx_object or o.name) if o.type == "LIGHT" else None
            if not m:
                continue
            prefix = rule["object"].format(*m.groups())
            t = next((x for x in bpy.data.objects if x.name.startswith(prefix) and x.type == "MESH"), None)
            if t is None:
                note(f"WARNING: light_at_object: no {prefix}* for {o.name}")
                continue
            te = t.evaluated_get(dg)
            me = te.to_mesh()
            vs = [t.matrix_world @ v.co for v in me.vertices]
            te.to_mesh_clear()
            old = o.matrix_world.translation.copy()
            if rule.get("at") == "origin":
                c = t.matrix_world @ mathutils.Vector((0, 0, rule.get("offset_m", 0.0) / max(t.matrix_world.to_scale().z, 1e-9)))
            elif rule.get("at", "center") == "top":
                c = mathutils.Vector((old.x, old.y, max(v.z for v in vs) + rule.get("offset_m", 0.0)))
            else:
                c = sum(vs, mathutils.Vector()) / max(1, len(vs))
            o.matrix_world.translation = c
            moved.append(f"{o.name} {(c - old).length * 1000:.0f} mm")
    if moved:
        note("fixture lights placed: " + ", ".join(moved))


def _face_unwrap(o, layer="UVMap", margin=0.02):
    """Unwrap each face flat, in world size (the object may have a non-uniform scale, which made
    smart_project squash the signs into a 2-pixel-wide strip), packed in rows by height."""
    me = o.data
    uvl = me.uv_layers.get(layer) or me.uv_layers.new(name=layer)
    mw = o.matrix_world
    items = []
    for p in me.polygons:
        pts = [mw @ me.vertices[i].co for i in p.vertices]
        n = (mw.to_3x3().inverted().transposed() @ p.normal).normalized()
        ax = (pts[1] - pts[0]).normalized()
        ay = n.cross(ax).normalized()
        uv = [((q - pts[0]).dot(ax), (q - pts[0]).dot(ay)) for q in pts]
        mu, mv = min(u for u, _ in uv), min(v for _, v in uv)
        uv = [(u - mu, v - mv) for u, v in uv]
        w, h = max(u for u, _ in uv), max(v for _, v in uv)
        items.append((p, uv, w, h))
    # shelf pack, tallest first, into a square whose side we search for
    order = sorted(items, key=lambda t: -t[3])
    total = sum(w * h for _, _, w, h in items)
    side = math.sqrt(total) * 1.05
    while True:
        gap = side * margin
        x = y = row_h = 0.0
        place = {}
        for p, uv, w, h in order:
            if x + w > side and x > 0:
                x, y, row_h = 0.0, y + row_h + gap, 0.0
            place[p.index] = (x, y)
            x += w + gap
            row_h = max(row_h, h)
        if y + row_h <= side:
            break
        side *= 1.05
    for p, uv, w, h in items:
        ox, oy = place[p.index]
        for li, (u, v) in zip(p.loop_indices, uv):
            uvl.data[li].uv = ((ox + u) / side, (oy + v) / side)


def setup_backings():
    """spec blender.backings: dark planes baked into Parts under openings that look through the
    table (a drop hole with no mechanism under it). Without one, VPX draws whatever is below the
    playfield through the hole, lit by VPX's own lighting. Rebuilt every run (objects BK.<name>)."""
    for o in [o for o in bpy.data.objects if o.name.startswith("BK.")]:
        me = o.data
        bpy.data.objects.remove(o)
        if me is not None and me.users == 0:
            bpy.data.meshes.remove(me)
    items = B.get("backings") or []
    if not items:
        return
    def build(m):
        nt = m.node_tree
        p = nt.nodes.get("Principled BSDF")
        p.inputs["Base Color"].default_value = (0.02, 0.02, 0.02, 1)
        p.inputs["Roughness"].default_value = 0.9
    mat = material("VLM Backing", build)
    parts = col("Parts", col("VLM.Bake"))
    done = []
    for it in items:
        (x0, x1), (y0, y1), z = it["x"], it["y"], it["z_mm"] / 1000
        me = bpy.data.meshes.new(f"BK.{it['name']}")
        vs = [vpx_xy({"x": x, "y": y}) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
        me.from_pydata([(x, y, z) for x, y in vs], [], [(0, 3, 2, 1) if vs[0][1] > vs[2][1] else (0, 1, 2, 3)])
        me.materials.append(mat)
        me.update()
        if me.polygons[0].normal.z < 0:
            me.flip_normals()
        o = bpy.data.objects.new(f"BK.{it['name']}", me)
        parts.objects.link(o)
        o.vlmSettings.vpx_object = ""
        done.append(f"{o.name} (x {x0}-{x1}, y {y0}-{y1}, z {it['z_mm']} mm)")
    note("backings: " + ", ".join(done))


def setup_plastic_glow():
    """spec blender.plastic_glow: printed plastics glow over the GI under them. Edits the library
    'Decal' group(s) used by the 'Plastic - Print' materials, every run (nodes named VLM.Glow.*):
    output = shadow ray ? Transparent(shadow_pass) : mix(original, Translucent(print colour), alpha x translucency).
    The camera sees the back of the plastic's clear outer shell, so the mix goes on the group output
    (both sides), not on the print branch only."""
    cfg = B.get("plastic_glow")
    if not cfg:
        return
    groups = {n.node_tree for m in bpy.data.materials if m.use_nodes and m.name.startswith("Plastic - Print")
              for n in m.node_tree.nodes if n.type == "GROUP" and n.node_tree and n.node_tree.name.startswith("Decal")}
    for nt in groups:
        N, L = nt.nodes.new, nt.links.new
        gout = nt.nodes.get("Group Output")
        gin = nt.nodes.get("Group Input")
        # the original output shader: what feeds the group output once our nodes are out of the way
        ours = [n for n in nt.nodes if n.name.startswith("VLM.Glow")]
        src = None
        mixn = nt.nodes.get("VLM.Glow.Mix")
        if mixn is not None and mixn.inputs[1].is_linked:
            src = mixn.inputs[1].links[0].from_socket
        for n in ours:
            nt.nodes.remove(n)
        if src is None:
            src = gout.inputs[0].links[0].from_socket if gout.inputs[0].is_linked else None
        if src is None or gin is None:
            note(f"WARNING: plastic_glow: {nt.name} has no output shader")
            continue
        gm = N("ShaderNodeGamma"); gm.name = "VLM.Glow.Gamma"; gm.inputs["Gamma"].default_value = 0.5
        L(gin.outputs["Color"], gm.inputs["Color"])
        tr = N("ShaderNodeBsdfTranslucent"); tr.name = "VLM.Glow.Translucent"; L(gm.outputs[0], tr.inputs["Color"])
        fa = N("ShaderNodeMath"); fa.name = "VLM.Glow.Amount"; fa.operation = "MULTIPLY"
        fa.inputs[1].default_value = cfg.get("translucency", 0.35)
        L(gin.outputs["Alpha"], fa.inputs[0])               # printed areas only: clear plastic stays clear
        mx = N("ShaderNodeMixShader"); mx.name = "VLM.Glow.Mix"
        L(fa.outputs[0], mx.inputs[0]); L(src, mx.inputs[1]); L(tr.outputs[0], mx.inputs[2])
        lp = N("ShaderNodeLightPath"); lp.name = "VLM.Glow.LightPath"
        sp = cfg.get("shadow_pass", 0.5)
        tp = N("ShaderNodeBsdfTransparent"); tp.name = "VLM.Glow.ShadowPass"; tp.inputs["Color"].default_value = (sp, sp, sp, 1)
        ms = N("ShaderNodeMixShader"); ms.name = "VLM.Glow.ShadowMix"
        L(lp.outputs["Is Shadow Ray"], ms.inputs[0]); L(mx.outputs[0], ms.inputs[1]); L(tp.outputs[0], ms.inputs[2])
        for l in list(gout.inputs[0].links):
            nt.links.remove(l)
        L(ms.outputs[0], gout.inputs[0])
    note(f"plastic glow: {', '.join(sorted(g.name for g in groups)) or 'no Decal group found'} "
         f"(translucency {cfg.get('translucency', 0.35)}, shadow pass {cfg.get('shadow_pass', 0.5)})")


def _panel_material(name, img, cfg):
    """Frosted printed plastic sheet (rebuilt every run). Camera / bounce rays:
    mix(clear frosted plastic, printed ink, ink cover = image alpha), the ink being
    mix(rough tinted transmission + reflection, Translucent(print), translucency).
    Shadow rays: Transparent in mix(white, print, cover) x shadow_pass, so the bulbs behind light it.
    plastic_key (sRGB 0-255): art pixels of that colour are not ink but the plastic itself, clear
    frosted plastic tinted that colour (ink cover = alpha x distance from it, mapped by key_range)."""
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    ior = cfg.get("ior", 1.49)
    key = cfg.get("plastic_key")
    plastic = (*(srgb_to_linear(c / 255) for c in key), 1.0) if key else (1, 1, 1, 1)
    clear = N("ShaderNodeBsdfPrincipled"); clear.name = "Clear"
    clear.inputs["Base Color"].default_value = plastic
    clear.inputs["Roughness"].default_value = cfg.get("frost_roughness", 0.35)
    clear.inputs["Transmission Weight"].default_value = 1.0
    clear.inputs["IOR"].default_value = ior
    lp = N("ShaderNodeLightPath")
    sp = cfg.get("shadow_pass", 0.8)
    tp = N("ShaderNodeBsdfTransparent"); tp.name = "ShadowPass"
    ms = N("ShaderNodeMixShader")
    L(lp.outputs["Is Shadow Ray"], ms.inputs[0]); L(tp.outputs[0], ms.inputs[2])
    L(ms.outputs[0], out.inputs["Surface"])
    if img is None:                                      # edges: clear frosted plastic, no print
        tp.inputs["Color"].default_value = (sp * plastic[0], sp * plastic[1], sp * plastic[2], 1)
        L(clear.outputs[0], ms.inputs[1])
    else:
        tex = N("ShaderNodeTexImage"); tex.image = img; tex.interpolation = "Linear"
        uv = N("ShaderNodeUVMap"); uv.uv_map = "UVMap"; L(uv.outputs[0], tex.inputs["Vector"])
        cover = tex.outputs["Alpha"]
        if key:                                          # the key colour is plastic, not ink
            dist = N("ShaderNodeVectorMath"); dist.operation = "DISTANCE"
            dist.inputs[1].default_value = plastic[:3]
            L(tex.outputs["Color"], dist.inputs[0])
            kr = N("ShaderNodeMapRange")
            kr.inputs["From Min"].default_value, kr.inputs["From Max"].default_value = cfg.get("key_range", (0.02, 0.08))
            L(dist.outputs["Value"], kr.inputs["Value"])
            cv = N("ShaderNodeMath"); cv.operation = "MULTIPLY"; cv.name = "Ink Cover"
            L(tex.outputs["Alpha"], cv.inputs[0]); L(kr.outputs[0], cv.inputs[1])
            cover = cv.outputs[0]
        ink = N("ShaderNodeBsdfPrincipled"); ink.name = "Ink"
        L(tex.outputs["Color"], ink.inputs["Base Color"])
        ink.inputs["Roughness"].default_value = cfg.get("print_roughness", 0.45)
        ink.inputs["Transmission Weight"].default_value = cfg.get("print_transmission", 0.35)
        ink.inputs["IOR"].default_value = ior
        tr = N("ShaderNodeBsdfTranslucent"); L(tex.outputs["Color"], tr.inputs["Color"])
        mi = N("ShaderNodeMixShader"); mi.inputs[0].default_value = cfg.get("translucency", 0.5)
        L(ink.outputs[0], mi.inputs[1]); L(tr.outputs[0], mi.inputs[2])
        mc = N("ShaderNodeMixShader")
        L(cover, mc.inputs[0]); L(clear.outputs[0], mc.inputs[1]); L(mi.outputs[0], mc.inputs[2])
        L(mc.outputs[0], ms.inputs[1])
        tint = N("ShaderNodeMix"); tint.data_type = "RGBA"
        tint.inputs[6].default_value = plastic                            # A: no ink, the plastic
        L(cover, tint.inputs["Factor"]); L(tex.outputs["Color"], tint.inputs[7])
        mul = N("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"
        mul.inputs["Factor"].default_value = 1.0
        mul.inputs[6].default_value = (sp, sp, sp, 1)
        L(tint.outputs[2], mul.inputs[7]); L(mul.outputs[2], tp.inputs["Color"])
    m.surface_render_method = "DITHERED"
    m["vlm_rule"] = "translucent_panels"
    return m


def setup_translucent_panels():
    """spec blender.translucent_panels: printed plastic sheets with bulbs behind them (the backwall),
    given a frosted, back-lit print material (_panel_material) and moved to a non-opaque bake
    collection. Faces that carried the VPX side image get the print; the top edge clear plastic;
    the invisible bottom stays as it is."""
    done = []
    for vname, cfg in (B.get("translucent_panels") or {}).items():
        objs = [o for o in bpy.data.objects if o.type == "MESH" and o.vlmSettings.vpx_object == vname
                and o.name not in col("VPX.Import.Hidden").objects]
        if not objs:
            note(f"WARNING: translucent_panels: no object for {vname}")
            continue
        img = next((i for i in bpy.data.images if i.name.casefold() == f"vpx.tex.{cfg['image']}".casefold()), None) \
            or bpy.data.images.get(cfg["image"])
        if img is None:
            note(f"WARNING: translucent_panels: {vname}: no image {cfg['image']}")
            continue
        printed = _panel_material(f"VLM Panel - {vname}", img, cfg)
        edge = _panel_material(f"VLM Panel - {vname} - Edge", None, cfg)
        for o in objs:
            for sl in o.material_slots:
                mn = (sl.material.name if sl.material else "").casefold()
                if "invisible" in mn:
                    continue
                uses_img = sl.material is not None and sl.material.use_nodes and any(
                    n.bl_idname == "ShaderNodeTexImage" and n.image == img for n in sl.material.node_tree.nodes)
                sl.link = "OBJECT"
                sl.material = printed if (uses_img or sl.material == printed) else edge
            if cfg.get("collection"):
                c = col(cfg["collection"], col("VLM.Bake"))
                if o.name not in c.objects:
                    move_to(o, c)
            done.append(o.name)
    if done:
        note(f"translucent panels: {', '.join(done)}")


def _top_loops(o):
    """Outlines of a flat part's top, table space, largest first (the outer one, then its holes)."""
    from collections import Counter
    me, M = o.data, o.matrix_world
    P = [M @ v.co for v in me.vertices]
    zt = max(p.z for p in P)
    key = [(round(p.x, 5), round(p.y, 5)) for p in P]
    edges = Counter()
    for f in me.polygons:
        vs = list(f.vertices)
        if all(P[i].z > zt - 0.0008 for i in vs):
            for a, b in zip(vs, vs[1:] + vs[:1]):
                if key[a] != key[b]:
                    edges[frozenset((key[a], key[b]))] += 1
    adj = {}
    for e, n in edges.items():
        if n == 1:
            a, b = e
            adj.setdefault(a, []).append(b)
            adj.setdefault(b, []).append(a)
    loops, seen = [], set()
    for s0 in adj:
        if s0 in seen:
            continue
        lp, c = [s0], s0
        seen.add(s0)
        while True:
            nx = [q for q in adj[c] if q not in seen]
            if not nx:
                break
            c = nx[0]
            seen.add(c)
            lp.append(c)
        if len(lp) > 2:
            loops.append(lp)
    def area(lp):
        return abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(lp, lp[1:] + lp[:1]))) / 2
    return sorted(loops, key=area, reverse=True), zt


def _straighten(loop, a, b):
    """The outline with the shorter way round between its points nearest a and b replaced by a straight edge."""
    i, j = sorted(min(range(len(loop)), key=lambda k: (loop[k][0] - x) ** 2 + (loop[k][1] - y) ** 2) for x, y in (a, b))
    def length(pts):
        return sum(math.dist(p, q) for p, q in zip(pts, pts[1:]))
    inner, outer = loop[i:j + 1], loop[j:] + loop[:i + 1]
    return outer if length(inner) < length(outer) else inner


def _apron_plastic(cfg):
    """Black moulded plastic with a fine grain (Spider-Man's apron_plastic: base 0.019, bump on the grain)."""
    m = bpy.data.materials.get("VLM Apron Plastic") or bpy.data.materials.new("VLM Apron Plastic")
    m.use_nodes = True
    _apron_nodes(m, cfg, None)
    return m


def _apron_nodes(m, cfg, img, uv="ArtUV", card=False):
    nt = m.node_tree
    nt.nodes.clear()
    N, Lk = nt.nodes.new, nt.links.new
    out, p = N("ShaderNodeOutputMaterial"), N("ShaderNodeBsdfPrincipled")
    Lk(p.outputs[0], out.inputs[0])
    k = cfg.get("color", 0.019)
    p.inputs["Base Color"].default_value = (k, k, k, 1)
    p.inputs["Roughness"].default_value = 0.45 if card else cfg.get("roughness", 0.2)
    p.inputs["Specular IOR Level"].default_value = cfg.get("specular", 0.36)
    if img is not None:
        t, u = N("ShaderNodeTexImage"), N("ShaderNodeUVMap")
        u.uv_map = uv
        t.image, t.interpolation, t.extension = img, "Cubic", "EXTEND"
        Lk(u.outputs[0], t.inputs[0])
        if card:                                          # paper: just the image
            Lk(t.outputs["Color"], p.inputs["Base Color"])
            return
        # ink on black plastic: wherever the art is black the plastic itself shows
        sep, m1, m2 = N("ShaderNodeSeparateColor"), N("ShaderNodeMath"), N("ShaderNodeMath")
        m1.operation = m2.operation = "MAXIMUM"
        Lk(t.outputs["Color"], sep.inputs[0])
        Lk(sep.outputs[0], m1.inputs[0]); Lk(sep.outputs[1], m1.inputs[1])
        Lk(m1.outputs[0], m2.inputs[0]); Lk(sep.outputs[2], m2.inputs[1])
        r = N("ShaderNodeMapRange")
        r.inputs["From Min"].default_value, r.inputs["From Max"].default_value = 0.02, 0.12
        Lk(m2.outputs[0], r.inputs["Value"])
        mx = N("ShaderNodeMix"); mx.data_type = "RGBA"
        Lk(r.outputs[0], mx.inputs["Factor"])
        mx.inputs[6].default_value = (k, k, k, 1)
        Lk(t.outputs["Color"], mx.inputs[7]); Lk(mx.outputs[2], p.inputs["Base Color"])
    g, no, bu = N("ShaderNodeNewGeometry"), N("ShaderNodeTexNoise"), N("ShaderNodeBump")
    no.inputs["Scale"].default_value = cfg.get("grain_scale", 1400)
    no.inputs["Detail"].default_value = 2
    bu.inputs["Strength"].default_value = cfg.get("grain", 0.12)
    bu.inputs["Distance"].default_value = 0.0002
    Lk(g.outputs["Position"], no.inputs["Vector"]); Lk(no.outputs[0], bu.inputs["Height"])
    Lk(bu.outputs[0], p.inputs["Normal"])


def setup_apron():
    """spec blender.apron: the apron and plunger cover modelled as moulded plastic shells with the
    cards in recesses (after VPW's Spider-Man), from the VPX parts' top outlines. AP.*, rebuilt every run."""
    for o in [o for o in bpy.data.objects if o.name.startswith("AP.")]:
        me = o.data
        bpy.data.objects.remove(o)
        if me and me.users == 0:
            bpy.data.meshes.remove(me)
    cfg = B.get("apron")
    if not cfg:
        return
    ddir = os.path.join(R["repo"], cfg.get("decals_dir", "build/art"))
    jpath = os.path.join(ddir, "apron.json")
    if not os.path.exists(jpath):
        note(f"WARNING: apron: {jpath} missing, run `npm run svg-to-playfield`; the VPX apron is NOT in the bake")
        return
    J = json.load(open(jpath))
    t = R["table"]
    def to_m(x, y):                                       # SVG page units -> table metres
        return ((t["left"] + x / J["page"][0] * (t["right"] - t["left"])) * S,
                -(t["top"] + y / J["page"][1] * (t["bottom"] - t["top"])) * S)
    def load(path):
        img = bpy.data.images.load(path, check_existing=True)
        img.reload()
        return img
    def mat(name, img, card=False):
        m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        m.use_nodes = True
        _apron_nodes(m, pl, img, card=card)
        return m
    pl = cfg.get("plastic", {})
    plastic = _apron_plastic(pl)
    scene, parts = bpy.context.scene.collection, col("Parts", col("VLM.Bake"))
    rec, cut = cfg.get("card_recess_mm", 3.3) / 1000, cfg.get("card_corner_mm", 2.5) / 1000
    for sh in cfg["shells"]:
        src = next((o for o in bpy.data.objects if o.type == "MESH" and o.vlmSettings.vpx_object == sh["part"]
                    and o.vlmSettings.vpx_subpart == ""), None)
        if src is None:
            note(f"WARNING: apron: no object for {sh['part']}")
            continue
        loops, z_vpx = _top_loops(src)
        zt = z_vpx + sh.get("raise_mm", 0) / 1000
        skirt = sh.get("skirt_mm", 6) / 1000
        tmp = []
        def prism(name, poly, z1, z0):
            o = bpy.data.objects.new(name, build_prism(name, poly, z1, z1 - z0, plastic))
            scene.objects.link(o)
            tmp.append(o)
            return o
        if sh.get("straighten"):
            loops[0] = _straighten(loops[0], *[(x * S, -y * S) for x, y in sh["straighten"]])
        if sh.get("right_to"):                            # only the straight side: points within 1 mm of the outermost
            xm = max(x for x, _ in loops[0])
            loops[0] = [(sh["right_to"] * S if x > xm - 0.001 else x, y) for x, y in loops[0]]
        body = prism("AP.tmp.body", loops[0], zt, zt - skirt)
        rects = {}
        cutters = [prism(f"AP.tmp.hole{i}", lp, zt + 0.01, zt - skirt - 0.01) for i, lp in enumerate(loops[1:])]
        for c in sh.get("cards", []):
            x0, y0, x1, y1 = J["cards"][c]["area"]
            (l, tp), (r_, bt) = to_m(x0, y0), to_m(x1, y1)
            rects[c] = (l, bt, r_, tp)
            cutters.append(prism(f"AP.tmp.{c}", [(l + cut, bt), (r_ - cut, bt), (r_, bt + cut), (r_, tp - cut),
                                                 (r_ - cut, tp), (l + cut, tp), (l, tp - cut), (l, bt + cut)], zt + 0.01, zt - rec))
        for k in cutters:
            md = body.modifiers.new("cut", "BOOLEAN")
            md.operation, md.solver, md.object = "DIFFERENCE", "EXACT", k
        md = body.modifiers.new("bevel", "BEVEL")
        md.width, md.segments, md.limit_method, md.angle_limit = sh.get("bevel_mm", 1.2) / 1000, 3, "ANGLE", math.radians(40)
        md.use_clamp_overlap = True
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(body.evaluated_get(dg), depsgraph=dg)
        for o in tmp:
            m0 = o.data
            bpy.data.objects.remove(o)
            bpy.data.meshes.remove(m0)
        me.name = f"AP.{sh['part']}"
        # materials + ArtUV (planar)
        me.materials.clear()
        me.materials.append(plastic)
        if sh.get("print") == "vpx":                      # the VPX part's own image and UVs (affine in x, y)
            import numpy as np
            sm, suv, SM = src.data, src.data.uv_layers[0].data, src.matrix_world
            A, V = [], []
            for f in sm.polygons:
                for li in f.loop_indices:
                    q = SM @ sm.vertices[sm.loops[li].vertex_index].co
                    if q.z > z_vpx - 0.0008 and (SM.to_3x3() @ f.normal).normalized().z > 0.9:
                        A.append((q.x, q.y, 1.0)); V.append(tuple(suv[li].uv))
            K = np.linalg.lstsq(np.array(A), np.array(V), rcond=None)[0]
            uv_print = lambda x, y: tuple(float(v) for v in np.array((x, y, 1.0)) @ K)
            iname = pack_part(sh["part"]).get("image")
            files = [os.path.join(R["pack_dir"], "images", iname + e) for e in (".webp", ".png", ".jpg")]
            img = next((load(p) for p in files if os.path.exists(p)), None)
            if img is None:
                note(f"WARNING: apron: no image for {sh['part']}")
        else:
            ax0, ay0, ax1, ay1 = J["print"]["area"]
            (l, tp), (r_, bt) = to_m(ax0, ay0), to_m(ax1, ay1)
            uv_print = lambda x, y, l=l, r_=r_, bt=bt, tp=tp: ((x - l) / (r_ - l), (y - bt) / (tp - bt))
            img = load(os.path.join(ddir, J["print"]["image"]))
        me.materials.append(mat(f"VLM Apron Print - {sh['part']}", img))
        for c in rects:
            me.materials.append(mat(f"VLM Apron Card - {c}", load(os.path.join(ddir, J["cards"][c]["image"])), card=True))
        while me.uv_layers:
            me.uv_layers.remove(me.uv_layers[0])
        me.uv_layers.new(name="UVMap")
        art = me.uv_layers.new(name="ArtUV").data
        n_card = 0
        for f in me.polygons:
            f.use_smooth = True
            f.material_index = 0
            fn = uv_print
            if f.normal.z > 0.99:
                if f.center.z > zt - 0.0003:
                    f.material_index = 1
                else:
                    for i, (c, (a, b, d, e)) in enumerate(rects.items()):
                        if a <= f.center.x <= d and b <= f.center.y <= e and abs(f.center.z - (zt - rec)) < 0.0003:
                            f.material_index = 2 + i
                            fn = lambda x, y, a=a, b=b, d=d, e=e: ((x - a) / (d - a), (y - b) / (e - b))
                            n_card += 1
            for li in f.loop_indices:
                v = me.vertices[me.loops[li].vertex_index].co
                art[li].uv = fn(v.x, v.y)
        me.uv_layers.active = me.uv_layers["UVMap"]
        o = bpy.data.objects.new(me.name, me)
        parts.objects.link(o)
        o.vlmSettings.vpx_object = ""
        md = o.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
        md.keep_sharp = True
        if rects and n_card < len(rects):
            note(f"WARNING: apron: {o.name}: {n_card} card face(s) for {len(rects)} cards")
        note(f"apron: {o.name} ({len(me.polygons)} faces, top {zt * 1000:.1f} mm, skirt {skirt * 1000:.0f} mm, "
             f"{len(rects)} recessed card(s), {len(loops) - 1} slot(s))")


# Spider-Man's ramp slot, as fractions: (distance from the mouth / length, half width / mouth's half width)
_RAMP_SLOT = [(0, 1), (0.186, 0.949), (0.257, 0.925), (0.588, 0.805), (0.634, 0.786), (0.677, 0.765), (0.716, 0.738),
              (0.754, 0.706), (0.821, 0.625), (0.882, 0.526), (0.913, 0.456), (0.943, 0.357), (0.957, 0.312), (0.968, 0.266),
              (0.979, 0.219), (0.987, 0.171), (0.994, 0.122), (0.997, 0.073), (1, 0.024)]


def setup_shooter_ramp():
    """spec blender.shooter_ramp: the steel ramp out of the shooter lane, shaped like VPW's Spider-Man's
    (pointed slot up the low end, slope, flat landing with folded edges), on the VPX parts' own slope,
    height and landing outline. SR.ShooterRamp, rebuilt every run."""
    for o in [o for o in bpy.data.objects if o.name.startswith("SR.")]:
        me = o.data
        bpy.data.objects.remove(o)
        if me and me.users == 0:
            bpy.data.meshes.remove(me)
    cfg = B.get("shooter_ramp")
    if not cfg:
        return
    rp, lp = pack_part(cfg["ramp"]), pack_part(cfg["landing"])
    steel = next((m for m in bpy.data.materials if m.get("vlm_rule") == "steel"), None)
    if not rp or not lp or steel is None:
        note(f"WARNING: shooter_ramp: {cfg['ramp']} / {cfg['landing']} or the 'steel' material rule not found; no ramp in the bake")
        return
    dps = [d["center"] for d in rp["dragpoints"]]
    xc, w = dps[0]["x"] * S, rp["width_bottom"] / 2 * S
    xl, xr = xc - w, xc + w
    y0, y1 = -dps[0]["y"] * S, -dps[-1]["y"] * S            # low end, crease
    z0, z1 = rp["height_bottom"] * S, rp["height_top"] * S
    def z_at(y):
        return z0 + (z1 - z0) * min(max((y - y0) / (y1 - y0), 0.0), 1.0)
    a, b = (pack_part(n)["dragpoints"] for n in cfg["lane_walls"])
    cx = (max(d["center"]["x"] for d in a) + min(d["center"]["x"] for d in b)) / 2 * S
    hw, ln = cfg["slot_mm"][0] / 2000, cfg["slot_mm"][1] / 1000
    left = [(cx - hw * k, y0 + ln * d) for d, k in _RAMP_SLOT]
    right = [(cx + hw * k, y0 + ln * d) for d, k in reversed(_RAMP_SLOT)]
    slope = [(xl, y1), (xl, y0)] + left + right + [(xr, y0), (xr, y1)]
    # landing: the wall's left side as a smooth curve from the crease to its far point
    pts = sorted(((d["center"]["x"] * S, -d["center"]["y"] * S) for d in lp["dragpoints"]), key=lambda p: (p[1], p[0]))
    far = pts[-1]
    side = [p for p in pts if p[1] > y1 + 0.002 and p != far]
    P = [(xl, y1)] + side + [far]
    curve = []
    for i in range(len(P) - 1):                              # Catmull-Rom through the wall's own points
        q0, q1, q2, q3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(6):
            t = k / 6
            curve.append(tuple(0.5 * (2 * q1[c] + (q2[c] - q0[c]) * t + (2 * q0[c] - 5 * q1[c] + 4 * q2[c] - q3[c]) * t * t
                                      + (3 * q1[c] - q0[c] - 3 * q2[c] + q3[c]) * t ** 3) for c in (0, 1)))
    curve.append(far)
    over = cfg.get("landing_edge")
    if over:                                                 # drawn edge: over the rail beside the landing
        curve = [(xl, y1)] + [(x * S, -y * S) for x, y in over]
        far = curve[-1]
    sheet, gap = cfg.get("sheet_mm", 1.24) / 1000, cfg.get("fold_gap_mm", 1.6) / 1000
    bm = bmesh.new()
    top = [bm.verts.new((x, y, z_at(y))) for x, y in slope]
    bot = [bm.verts.new((x, y, max(z_at(y) - sheet, 0.00005))) for x, y in slope]
    n = len(slope)
    bm.faces.new(top)
    for i in range(n - 1):                                   # sheet edges all round except the crease
        bm.faces.new((top[i], bot[i], bot[i + 1], top[i + 1]))
    n_edge = len(curve) if over else 0                       # vertices along the drawn edge: sheet thickness only, no fold
    lt = [top[0]] + [bm.verts.new((x, y, z1)) for x, y in curve[1:]] + ([] if far[0] >= xr - 0.0005 else [bm.verts.new((xr, far[1], z1))]) + [top[-1]]
    bm.faces.new(lt)
    lb = [bm.verts.new((v.co.x, v.co.y, z1 - sheet if i < n_edge else gap)) for i, v in enumerate(lt)]
    for i in range(len(lt) - 1):                             # folded edges
        bm.faces.new((lt[i], lb[i], lb[i + 1], lt[i + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z for f in bm.faces if abs(f.normal.z) > 0.5) < 0:
        for f in bm.faces:
            f.normal_flip()
    me = bpy.data.meshes.new("SR.ShooterRamp")
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        f.smooth = True
        for l in f.loops:
            l[uvl].uv = (l.vert.co.x * 4, l.vert.co.y * 4)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(steel)
    o = bpy.data.objects.new("SR.ShooterRamp", me)
    col("Parts", col("VLM.Bake")).objects.link(o)
    o.vlmSettings.vpx_object = ""
    md = o.modifiers.new("Bevel", "BEVEL")                    # Spider-Man's metal: 0.127 mm, 30 deg
    md.width, md.segments, md.limit_method, md.angle_limit = 0.000127, 1, "ANGLE", math.radians(30)
    md = o.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
    md.keep_sharp = True
    note(f"shooter ramp: {(y1 - y0) * 1000:.0f} mm slope to {z1 * 1000:.1f} mm, landing {(far[1] - y1) * 1000:.0f} mm, "
         f"slot {hw * 2000:.1f} x {ln * 1000:.0f} mm, {steel.name}")


def setup_light_boxes():
    """spec blender.light_boxes: a box behind a translucent panel, around the bulbs that light it,
    as in a real backbox: matte white inside (light that misses the panel bounces back onto it),
    near black outside (what the player sees over the panel's top edge), with baffles at dividers_x
    (VPX x) so each section keeps its own colour. Open at the panel; rebuilt every run (LB.<panel>)."""
    hidden = col("VPX.Import.Hidden")
    for o in [o for o in bpy.data.objects if o.name.startswith("LB.")]:
        me = o.data
        bpy.data.objects.remove(o)
        if me and me.users == 0:
            bpy.data.meshes.remove(me)
    done = []
    for vname, cfg in (B.get("light_boxes") or {}).items():
        panel = next((o for o in bpy.data.objects if o.type == "MESH" and o.vlmSettings.vpx_object == vname
                      and o.name not in hidden.objects), None)
        if panel is None:
            note(f"WARNING: light_boxes: no object for {vname}")
            continue
        bb = [panel.matrix_world @ mathutils.Vector(c) for c in panel.bound_box]
        x0, x1 = min(v.x for v in bb), max(v.x for v in bb)
        z0, z1 = min(v.z for v in bb), max(v.z for v in bb)
        yf = max(v.y for v in bb)                         # the panel's back face (Blender +y is up-table)
        yb = yf + cfg.get("depth_mm", 40) / 1000
        me = bpy.data.meshes.new(f"LB.{vname}")
        bm = bmesh.new()
        def quad(*ps):
            bm.faces.new([bm.verts.new(p) for p in ps])
        quad((x0, yb, z0), (x1, yb, z0), (x1, yb, z1), (x0, yb, z1))           # back
        quad((x0, yf, z1), (x1, yf, z1), (x1, yb, z1), (x0, yb, z1))           # lid
        quad((x0, yf, z0), (x1, yf, z0), (x1, yb, z0), (x0, yb, z0))           # floor
        for x in [x0, x1] + [vx * S for vx in cfg.get("dividers_x", [])]:      # ends + baffles
            quad((x, yf, z0), (x, yb, z0), (x, yb, z1), (x, yf, z1))
        bm.to_mesh(me)
        bm.free()
        c = mathutils.Vector(((x0 + x1) / 2, (yf + yb) / 2, (z0 + z1) / 2))
        for p in me.polygons:                             # front faces point into the box
            if abs(p.normal.x) < 0.5 and p.normal.dot(c - p.center) < 0:
                p.flip()
        def build(m):
            nt = m.node_tree
            nt.nodes.clear()
            out = nt.nodes.new("ShaderNodeOutputMaterial")
            bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
            bs.inputs["Roughness"].default_value = 0.9
            geo = nt.nodes.new("ShaderNodeNewGeometry")
            mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.name = "Inside/Outside"
            nt.links.new(geo.outputs["Backfacing"], mx.inputs["Factor"])
            nt.links.new(mx.outputs[2], bs.inputs["Base Color"])
            nt.links.new(bs.outputs[0], out.inputs[0])
        m = material("VLM Light Box", build)
        mx = m.node_tree.nodes["Inside/Outside"]
        w, k = cfg.get("inside", 0.8), cfg.get("outside", 0.02)
        mx.inputs[6].default_value = (w, w, w, 1); mx.inputs[7].default_value = (k, k, k, 1)
        me.materials.append(m)
        o = bpy.data.objects.new(f"LB.{vname}", me)
        col(cfg.get("collection", "Parts"), col("VLM.Bake")).objects.link(o)
        o.vlmSettings.vpx_object = ""
        done.append(f"{o.name} ({(yb - yf) * 1000:.0f} mm deep, {len(cfg.get('dividers_x', []))} baffles)")
    if done:
        note("light boxes: " + ", ".join(done))


def _round_edges(o, cfg):
    """Round a box's edges (unwrapped_bake <part>.bevel: {width_m, segments}), except where it
    sits on its base, so the light falls off around the edge instead of jumping between faces.
    Once per mesh (an Update that rebuilds the mesh brings the flag back to unset)."""
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.normal_update()
    edges = [e for e in bm.edges if all(f.normal.z > -0.5 for f in e.link_faces)]
    res = bmesh.ops.bevel(bm, geom=edges, offset=cfg.get("width_m", 0.004), offset_type="OFFSET",
                          segments=cfg.get("segments", 5), profile=0.5, affect="EDGES", clamp_overlap=True)
    for f in res.get("faces", []):
        f.smooth = True
    bm.to_mesh(me)
    bm.free()
    me["vlm_beveled"] = True
    note(f"{o.name}: edges rounded ({cfg.get('width_m', 0.004) * 1000:.1f} mm, {cfg.get('segments', 5)} segments)")


def _identity_transform(o):
    """Unwrapped parts are exported one by one with their own transform, and VLM writes an imported
    primitive's mirror flip as RotX 180, which VPX then applies in a different order: the Scoop
    (VPX RotZ 190.6, Blender Euler (180, 0, -10.6)) came out turned ~21 deg. Put rotation and scale
    into the mesh, keep only the location, and lock the object so Update doesn't re-import it."""
    if o.rotation_euler.to_matrix().is_identity and all(abs(s - 1) < 1e-6 for s in o.scale):
        return
    if o.data.users > 1:
        o.data = o.data.copy()
    loc = o.matrix_world.translation.copy()
    o.data.transform(o.matrix_world.to_3x3().to_4x4())
    o.matrix_world = mathutils.Matrix.Translation(loc)
    lock(o)
    note(f"{o.name}: rotation/scale put into the mesh (exported unrotated), locked against Update")


def setup_toy_glow():
    """spec blender.toy_glow: {object: {translucent, shadow_pass}} - toys lit from a bulb inside them.
    translucent: the VPX material's Translucent input. shadow_pass: shadow rays pass the toy's
    surfaces this much, so light gets past inner walls to the outer skin (0 = off)."""
    for name, cfg in (B.get("toy_glow") or {}).items():
        o = bpy.data.objects.get(name) or next((x for x in bpy.data.objects if x.vlmSettings.vpx_object == name and x.type == "MESH"), None)
        if o is None:
            note(f"WARNING: toy_glow: {name} not found")
            continue
        for sl in o.material_slots:
            m = sl.material
            if not m or not m.use_nodes:
                continue
            nt = m.node_tree
            out = next((nd for nd in nt.nodes if nd.type == "OUTPUT_MATERIAL"), None)
            # re-run: put the original shader back on the output before removing our nodes
            # (removing the ShadowMix alone left the toy with no surface: it rendered black)
            if out is not None and out.inputs["Surface"].is_linked:
                fn = out.inputs["Surface"].links[0].from_node
                if fn.name == "VLM.Glow.ShadowMix" and fn.inputs[1].is_linked:
                    nt.links.new(fn.inputs[1].links[0].from_socket, out.inputs["Surface"])
            for nd in [nd for nd in nt.nodes if nd.name.startswith("VLM.Glow")]:
                nt.nodes.remove(nd)
            g = next((nd for nd in nt.nodes if nd.type == "GROUP" and "Translucent" in nd.inputs), None)
            if g is not None:
                g.inputs["Translucent"].default_value = cfg.get("translucent", 0.0)
                if out is not None and not out.inputs["Surface"].is_linked:   # repair a file hit by the old bug
                    nt.links.new(g.outputs[0], out.inputs["Surface"])
            sp = cfg.get("shadow_pass", 0.0)
            if sp and out is not None and out.inputs["Surface"].is_linked:
                src = out.inputs["Surface"].links[0].from_socket
                lp = nt.nodes.new("ShaderNodeLightPath"); lp.name = "VLM.Glow.LightPath"
                tp = nt.nodes.new("ShaderNodeBsdfTransparent"); tp.name = "VLM.Glow.ShadowPass"
                tp.inputs["Color"].default_value = (sp, sp, sp, 1)
                ms = nt.nodes.new("ShaderNodeMixShader"); ms.name = "VLM.Glow.ShadowMix"
                nt.links.new(lp.outputs["Is Shadow Ray"], ms.inputs[0]); nt.links.new(src, ms.inputs[1])
                nt.links.new(tp.outputs[0], ms.inputs[2]); nt.links.new(ms.outputs[0], out.inputs["Surface"])
        note(f"toy glow: {o.name} translucent {cfg.get('translucent', 0.0)}, shadow pass {cfg.get('shadow_pass', 0.0)}")


def apply_material_tweaks():
    """spec blender.material_tweaks: {material name: {Principled input: value}}, applied to every
    material of that name ('.001' copies and ' - art' copies included), e.g. the library target
    plastic made opaque. Runs after the library parts and material rules have brought them in."""
    tw = B.get("material_tweaks") or {}
    if not tw:
        return
    done = []
    for m in bpy.data.materials:
        base = re.sub(r"( - art)?(\.\d{3})?( - art)?$", "", m.name)
        cfg = tw.get(base)
        if not cfg or not m.use_nodes:
            continue
        for n in m.node_tree.nodes:
            if n.type != "BSDF_PRINCIPLED":
                continue
            for k, v in cfg.items():
                if k in n.inputs and not n.inputs[k].is_linked:
                    n.inputs[k].default_value = v
        done.append(m.name)
    note("material tweaks: " + (", ".join(sorted(done)) or "no material matched"))


def setup_unwrapped(late=False):
    """spec blender.unwrapped_bake: static parts baked in UV space (VLM's 'Unwrapped Bake')
    instead of from the camera, for art that the camera sees too small or at a grazing angle.
    The VPX mapping is kept as ArtUV (the material reads it), UVMap gets a fresh unwrap, and the
    parts go to their own split collection 'Unwrapped' (one baked part each).
    Names starting with FR. (flat rails, rebuilt by setup_flat_rails) are done in the late pass,
    after they exist; a curve is turned into a mesh first. size: [w, h] or auto (_set_bake_size)."""
    cfg = {k: v for k, v in (B.get("unwrapped_bake") or {}).items() if k.startswith("FR.") == late}
    if not cfg:
        return
    bake_root = col("VLM.Bake")
    uc = col("Unwrapped", bake_root)
    parts = bpy.data.collections.get("Parts")
    if parts is not None:
        for k in ("is_opaque", "use_static_rendering", "depth_bias", "refraction_probe", "reflection_probe",
                  "reflection_strength", "refraction_thickness"):
            if hasattr(parts.vlmSettings, k):
                setattr(uc.vlmSettings, k, getattr(parts.vlmSettings, k))
    uc.vlmSettings.bake_mode = "split"
    done = []
    for name, opt in cfg.items():
        opt = opt or {}
        o = next((o for o in bpy.data.objects if o.name == name or (o.type == "MESH" and o.vlmSettings.vpx_object == name
                  and o.vlmSettings.vpx_subpart in ("", "Top"))), None)
        if o is not None and o.type == "CURVE":
            o = _curve_to_mesh(o)
        if o is None or o.type != "MESH":
            note(f"WARNING: unwrapped_bake {name}: no mesh found")
            continue
        me = o.data
        if ART_UV not in me.uv_layers:          # first run (or Update rebuilt the mesh): keep the VPX mapping
            src = me.uv_layers.get("UVMap") or (me.uv_layers[0] if me.uv_layers else None)
            if src is None:
                note(f"WARNING: unwrapped_bake {name}: no UVs to keep")
                continue
            me.uv_layers.active = src
            me.uv_layers.new(name=ART_UV, do_init=True)
        for i, sl in enumerate(o.material_slots):       # every run: setup_materials may have reset them
            # only materials that read the default UVs need the ArtUV copy; others (a clear ramp's
            # procedural glass) stay the live material, so spec changes to them take effect
            if sl.material and not sl.material.name.endswith(" - art") and _reads_default_uv(sl.material):
                am = _art_material(sl.material)
                if sl.link == "OBJECT":
                    sl.material = am
                else:
                    me.materials[i] = am
        _identity_transform(o)
        me = o.data
        if opt.get("bevel") and not me.get("vlm_beveled"):
            _round_edges(o, opt["bevel"])
        def unwrap():
            if opt.get("unwrap") == "smart":    # many-faced curved parts: Blender's smart project
                _smart_unwrap(o)
            else:                                # boxes: one flat island per face, at world size
                _face_unwrap(o)
        unwrap()
        # long bent parts (guide walls, rails): cut into pieces when the unwrap fills little of
        # the texture (cut_mm; default 40 with size auto, else only when given; 0 never cuts).
        # Once per mesh: Update re-imports it.
        cut = opt.get("cut_mm", 40 if opt.get("size", "auto") == "auto" else 0)
        fill = _uv_fill(o)
        if cut and fill < 0.3 and not o.data.get("vlm_cut"):
            nc = _grid_cut(o, cut / 1000)
            unwrap()
            note(f"unwrapped bake {o.name}: UV fill {fill:.0%} -> cut every {cut} mm ({nc} cuts) -> {_uv_fill(o):.0%}")
        me.uv_layers.active = me.uv_layers["UVMap"]
        for uv in me.uv_layers:
            uv.active_render = uv.name == "UVMap"
        st = o.vlmSettings
        st.use_bake = True
        size = _set_bake_size(o, opt)
        if opt.get("collection") != "keep" and o.name not in uc.objects:
            move_to(o, uc)                       # collection: keep leaves it where the material rule put it (ClearRamp, PinkRamp)
        done.append(f"{o.name} {size}")
    note(("unwrapped bake (late): " if late else "unwrapped bake: ") + (", ".join(done) or "none"))


def _band_centerline(pts, n=48):
    """Centre line of a thin band polygon (a VPX guide wall drawn out along its path and back):
    split the outline at its two farthest-apart points and average the two sides by arc length."""
    m = len(pts)
    i, j = max(((a, b) for a in range(m) for b in range(a + 1, m)),
               key=lambda ab: (pts[ab[0]][0] - pts[ab[1]][0]) ** 2 + (pts[ab[0]][1] - pts[ab[1]][1]) ** 2)
    side1 = pts[i:j + 1]
    side2 = (pts[j:] + pts[:i + 1])[::-1]
    def resample(path):
        L = [0.0]
        for a, b in zip(path, path[1:]):
            L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
        out = []
        for k in range(n):
            t = L[-1] * k / (n - 1)
            q = next((q for q in range(1, len(L)) if L[q] >= t), len(L) - 1)
            f = 0.0 if L[q] == L[q - 1] else (t - L[q - 1]) / (L[q] - L[q - 1])
            out.append((path[q - 1][0] + f * (path[q][0] - path[q - 1][0]), path[q - 1][1] + f * (path[q][1] - path[q - 1][1])))
        return out
    a, b = resample(side1), resample(side2)
    return [((p[0] + q[0]) / 2, (p[1] + q[1]) / 2) for p, q in zip(a, b)]


def _band_caps(poly):
    """The two end caps of a thin closed band: short edges with a near-U-turn across their two corners
    (the band doubles back there). Returns (i, j), i < j: the cap vertices the two sides run between.
    Falls back to the two farthest-apart points (fine for a straight band, wrong for a V or a long curve)."""
    m = len(poly)
    per = sum((poly[(k + 1) % m] - poly[k]).length for k in range(m))
    area = abs(sum(poly[k].x * poly[(k + 1) % m].y - poly[(k + 1) % m].x * poly[k].y for k in range(m))) / 2
    width = 2 * area / max(per / 2, 1e-9)                       # mean band width
    def turn(k):                                                 # turning angle at vertex k (0..pi)
        a, b, c = poly[k - 1], poly[k], poly[(k + 1) % m]
        u, v = b - a, c - b
        if u.length == 0 or v.length == 0:
            return 0.0
        return u.angle(v)
    cands = []
    for k in range(m):
        e = (poly[(k + 1) % m] - poly[k]).length
        tot = turn(k) + turn((k + 1) % m)
        if e <= 3 * width and tot > math.radians(140):
            cands.append((k, tot))
    arc = [0.0]
    for k in range(m - 1):
        arc.append(arc[-1] + (poly[k + 1] - poly[k]).length)
    best = None
    for a in range(len(cands)):
        for b in range(a + 1, len(cands)):
            d = abs(arc[cands[b][0]] - arc[cands[a][0]])
            sep = min(d, per - d)
            if best is None or sep > best[0]:
                best = (sep, cands[a][0], cands[b][0])
    if best is None or best[0] < per / 4:
        i, j = max(((a, b) for a in range(m) for b in range(a + 1, m)),
                   key=lambda ab: (poly[ab[0]] - poly[ab[1]]).length)
        return i, j
    return best[1] + 1, best[2]          # caps are edges a->a+1 and b->b+1: one side runs a+1 .. b


def _band_medial(poly, step=0.001):
    """Centre line of a thin closed band (a VPX guide wall's outline, as VLM smooths it): split the
    outline at its two farthest-apart points, walk one side in steps and take the midpoint to the
    nearest point on the other side (follows bends where the two sides differ in length)."""
    m = len(poly)
    i, j = _band_caps(poly)
    s1 = poly[i:j + 1]
    s2 = (poly[j:] + poly[:i + 1])[::-1]
    def nearest(p, path):
        best, bd = None, 1e9
        for a, b in zip(path, path[1:]):
            ab = b - a
            t = 0.0 if ab.length_squared == 0 else max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
            q = a + ab * t
            d = (p - q).length
            if d < bd:
                best, bd = q, d
        return best
    pts = []
    for a, b in zip(s1, s1[1:]):
        n = max(1, int((b - a).length / step))
        for k in range(n):
            p = a + (b - a) * (k / n)
            pts.append((p + nearest(p, s2)) / 2)
    pts.append((s1[-1] + nearest(s1[-1], s2)) / 2)
    sm = [pts[0]] + [(pts[k - 1] + pts[k] * 2 + pts[k + 1]) / 4 for k in range(1, len(pts) - 1)] + [pts[-1]]
    out = [sm[0]]
    for p in sm[1:-1]:
        if (p - out[-1]).length >= 2 * step:
            out.append(p)
    out.append(sm[-1])
    return out


def setup_flat_rails():
    """spec blender.flat_rails: thin metal guide walls drawn as the library flat rail (Guides.blend
    'Flat Rail - Bezier curve': 1/16" sheet, beveled, aluminium with a brushed ball-guide face) along the
    wall's centre line, from its bottom to its top. VPX keeps the wall for collision; its visual leaves the
    bake (finish hides it). Rebuilt every run (FR.<wall>)."""
    cfg = B.get("flat_rails") or {}
    for o in [o for o in bpy.data.objects if o.name.startswith("FR.")]:
        cu = o.data
        bpy.data.objects.remove(o)
        if cu is not None and cu.users == 0:        # a curve, or a mesh when unwrapped_bake converted it
            (bpy.data.meshes if isinstance(cu, bpy.types.Mesh) else bpy.data.curves).remove(cu)
    if not cfg.get("walls"):
        return
    tpl = _library_object(cfg["library"], cfg["part"])
    parts = col("Parts", col("VLM.Bake"))
    hidden = col("VPX.Import.Hidden")
    done = []
    for it in cfg["walls"]:
        it = {"wall": it} if isinstance(it, str) else it
        wall = it["wall"]
        src = next((w for w in bpy.data.objects if w.type == "MESH" and w.vlmSettings.vpx_object == wall
                    and not w.name.startswith(("FR.", "LP.", "LM", "BM"))), None)
        if src is None:
            note(f"WARNING: flat_rails: no mesh for {wall}")
            continue
        me, M = src.data, src.matrix_world
        top = max((p for p in me.polygons if p.normal.z > 0.9), key=lambda p: (M @ p.center).z * 1000 + len(p.vertices), default=None)
        if top is None or len(top.vertices) < 4:
            note(f"WARNING: flat_rails: {wall} has no top face")
            continue
        poly = [(M @ me.vertices[v].co).xy.to_2d() for v in top.vertices]
        zs = [(M @ v.co).z for v in me.vertices]
        z0, z1 = min(zs), max(zs)
        line = _band_medial(poly, it.get("step_mm", cfg.get("step_mm", 1.0)) / 1000)
        if it.get("reverse"):                     # which face is the brushed ball guide (solidify side)
            line.reverse()
        cu = tpl.data.copy()
        cu.name = f"FR.{wall}"
        cu.splines.clear()
        sp = cu.splines.new("POLY")
        sp.points.add(len(line) - 1)
        for p, q in zip(sp.points, line):
            p.co = (q.x, q.y, 0.0, 1.0)
        sp.material_index = tpl.data.splines[0].material_index
        cu.extrude = (z1 - z0) / 2
        o = bpy.data.objects.new(f"FR.{wall}", cu)
        parts.objects.link(o)
        o.location = (0, 0, (z0 + z1) / 2)
        for m in tpl.modifiers:                    # Solidify (1/16", ball-guide face), Bevel
            n = o.modifiers.new(m.name, m.type)
            for k in [p.identifier for p in m.bl_rna.properties if not p.is_readonly]:
                try:
                    setattr(n, k, getattr(m, k))
                except (AttributeError, TypeError):
                    pass
        for mat in cu.materials:
            if mat is not None:
                _relink_images(mat)
        o.vlmSettings.vpx_object = ""
        if src.name not in hidden.objects:         # the VPX visual leaves the bake (collision stays in VPX)
            move_to(src, hidden)
        L = sum((b - a).length for a, b in zip(line, line[1:]))
        done.append(f"{wall} ({len(line)} points, {L * 1000:.0f} mm, {(z1 - z0) * 1000:.1f} mm tall)")
    note("flat rails: " + ", ".join(done))


def _liner_mesh(path, name):
    """A library playfield cutout (a 1/2" plywood block with a hole, Switches/Kickers.blend) reduced to
    its hole walls: the top faces at the playfield surface are dropped (the printed playfield is the top
    there). Returns (mesh, hole outline in mesh space as [(x, y)], cached)."""
    import bmesh
    mname = f"VLM.Liner.{name}"
    me = bpy.data.meshes.get(mname)
    if me is None:
        raw, _ = _raw_library_mesh(path, name)
        me = raw.copy()
        me.name = mname
        me.use_fake_user = True
        bm = bmesh.new()
        bm.from_mesh(me)
        zmax = max(v.co.z for v in bm.verts)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z > 0.9 and all(abs(v.co.z - zmax) < 1e-5 for v in f.verts)],
                         context="FACES")
        bm.to_mesh(me)
        bm.free()
    if "vlm_hole" not in me:
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(me)
        zmax = max(v.co.z for v in bm.verts)
        edges = [e for e in bm.edges if e.is_boundary and all(abs(v.co.z - zmax) < 1e-5 for v in e.verts)]
        # chain the top boundary edges into loops; the hole is the loop enclosing the smallest area
        # (a block whose outer top faces were all dropped still has only the hole's loop)
        adj = {}
        for e in edges:
            a, b = e.verts
            adj.setdefault(a.index, []).append(b.index); adj.setdefault(b.index, []).append(a.index)
        co = {v.index: v.co.xy.copy() for v in bm.verts}
        loops, seen = [], set()
        for start in adj:
            if start in seen:
                continue
            loop, prev, cur = [start], None, start
            seen.add(start)
            while True:
                nxt = [n for n in adj[cur] if n != prev and n not in seen]
                if not nxt:
                    break
                prev, cur = cur, nxt[0]
                seen.add(cur); loop.append(cur)
            if len(loop) >= 3:
                loops.append([(co[i].x, co[i].y) for i in loop])
        bm.free()
        def area(l):
            return abs(sum(l[k][0] * l[(k + 1) % len(l)][1] - l[(k + 1) % len(l)][0] * l[k][1] for k in range(len(l)))) / 2
        hole = min(loops, key=area) if loops else []
        me["vlm_hole"] = [c for p in hole for c in p]
    h = list(me["vlm_hole"])
    return me, [(h[k], h[k + 1]) for k in range(0, len(h), 2)]


_CUTOUT_POLYS = []


def setup_sling_switches():
    """spec blender.sling_switches: the two leaf switches of each slingshot (library 'Switch - Slingshot
    leaf switch'), which the table has no model for: offset_mm either side of the kicker arm along the
    rubber (the line between the sling's two end posts), at the arm's distance behind that line, blade
    along the rubber. Static, in Parts; their playfield holes come from the cutouts group anchored on
    LS.*. Rebuilt every run (LS.<arm>.a / .b)."""
    for o in [o for o in bpy.data.objects if o.name.startswith("LS.")]:
        bpy.data.objects.remove(o)
    cfg = B.get("sling_switches") or {}
    if not cfg.get("slings"):
        return
    me, Mlib = _raw_library_mesh(cfg["library"], cfg["part"])
    _, q, sc = Mlib.decompose()
    parts = col("Parts", col("VLM.Bake"))
    done = []
    for sl in cfg["slings"]:
        arm = bpy.data.objects.get(sl["arm"])
        p1, p2 = (pack_part(n) for n in sl["posts"])
        if arm is None or not p1.get("position") or not p2.get("position"):
            note(f"WARNING: sling_switches: {sl['arm']} or its posts not found")
            continue
        a = mathutils.Vector(vpx_xy(p1["position"])); b = mathutils.Vector(vpx_xy(p2["position"]))
        d = (b - a).normalized()
        c = arm.matrix_world.translation.xy
        foot = a + d * (c - a).dot(d)                     # the arm's foot on the rubber line
        inset = c - foot                                  # from the line to the arm (behind the rubber)
        ang = math.atan2(d.y, d.x)
        for k, sgn in (("a", -1), ("b", 1)):
            xy = foot + inset + d * (sgn * sl.get("offset_mm", cfg.get("offset_mm", 25)) / 1000)
            M = (mathutils.Matrix.Translation((xy.x, xy.y, cfg.get("z_offset_m", 0.0)))
                 @ mathutils.Matrix.Rotation(ang, 4, "Z") @ q.to_matrix().to_4x4()
                 @ mathutils.Matrix.Diagonal((*sc, 1.0)))
            o = bpy.data.objects.new(f"LS.{sl['arm']}.{k}", me)
            parts.objects.link(o)
            o.matrix_world = M
            o.vlmSettings.vpx_object = ""
        done.append(f"{sl['arm']} (rubber {math.degrees(ang):.0f} deg, {inset.length * 1000:.1f} mm behind it)")
    note("sling leaf switches: 2 at each of " + ", ".join(done))


def _slot_outline(o, length, front, back, corner, seg=6, grow=(0.0, 0.0)):
    """Rounded rectangle round a target's origin in table space (metres): `length` along its local x
    (+ grow at the -x / +x end), from -front to +back along its local y."""
    x0, x1, y0, y1 = -length / 2 - grow[0], length / 2 + grow[1], -front, back
    r = min(corner, (x1 - x0) / 2, (y1 - y0) / 2)
    pts = []
    for cx, cy, a0 in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)):
        for k in range(seg + 1):
            a = math.radians(a0 + 90 * k / seg)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    rot = mathutils.Matrix.Rotation(o.matrix_world.to_euler().z, 2)
    c = o.matrix_world.translation.xy
    return [tuple(c + rot @ mathutils.Vector(p)) for p in pts]


def _union_outline(a, b):
    """Outline of the union of two overlapping polygons (table space)."""
    tmp = []
    for i, poly in enumerate((a, b)):
        o = bpy.data.objects.new(f"CO.tmp{i}", build_prism(f"CO.tmp{i}", poly, 0.01, 0.02, None))
        bpy.context.scene.collection.objects.link(o)
        tmp.append(o)
    md = tmp[0].modifiers.new("u", "BOOLEAN")
    md.operation, md.solver, md.object = "UNION", "EXACT", tmp[1]
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp[0].evaluated_get(dg), depsgraph=dg)
    u = bpy.data.objects.new("CO.tmpu", me)
    loops, _ = _top_loops(u)
    bpy.data.objects.remove(u)
    bpy.data.meshes.remove(me)
    for o in tmp:
        m = o.data
        bpy.data.objects.remove(o)
        bpy.data.meshes.remove(m)
    return loops


def _bank_cutouts(cfg, under, back_mat, depth):
    """spec cutouts.banks: one long cutout per bank of targets, walls in the library liner's wood."""
    banks = cfg.get("banks") or {}
    if not banks:
        return
    lib_me, _ = _liner_mesh(cfg.get("library"), cfg.get("bank_liner", "CutOut - Rect"))
    wall_mat = next(m for m in lib_me.materials if m)
    corner = cfg.get("bank_corner_mm", 1.7) / 1000
    done = []
    for name, b in banks.items():
        objs = [bpy.data.objects.get(n) for n in b["targets"]]
        j = bpy.data.objects.get(b["join"]) if b.get("join") else None
        if None in objs or (b.get("join") and j is None):
            note(f"WARNING: cutouts: bank {name}: target(s) not found, no cutout")
            continue
        L, fr, bk = (v / 1000 for v in b["slot_mm"])
        near = min(objs, key=lambda o: (o.matrix_world.translation - j.matrix_world.translation).length) if j else None
        pts = []
        for o in objs:
            grow = (0.0, 0.0)
            if o is near:                                  # reach into the joined target's slot
                ax = mathutils.Matrix.Rotation(o.matrix_world.to_euler().z, 2) @ mathutils.Vector((1, 0))
                e = b.get("overlap_mm", 5) / 1000
                grow = (0.0, e) if ax.dot((j.matrix_world.translation - o.matrix_world.translation).xy) > 0 else (e, 0.0)
            pts += _slot_outline(o, L, fr, bk, corner, grow=grow)
        poly = [tuple(p) for p in _hull([mathutils.Vector(p) for p in pts])]
        if j is not None:
            loops = _union_outline(poly, _slot_outline(j, L, fr, bk, corner))
            if len(loops) != 1:
                note(f"WARNING: cutouts: bank {name}: the joined slot gave {len(loops)} outlines, expected 1")
            poly = loops[0]
        _CUTOUT_POLYS.append(poly)
        me = build_prism(f"CO.bank.{name}", poly, -0.00005, 0.0127, wall_mat, walls_only=True, cap_bottom=False)
        uv = (me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")).data
        run, acc = {}, 0.0                                 # library liner's layout: u = depth, v along the wall
        for i, p in enumerate(poly):
            run[i] = acc
            q = poly[(i + 1) % len(poly)]
            acc += math.hypot(q[0] - p[0], q[1] - p[1])
        n = len(poly)
        for f in me.polygons:
            for li in f.loop_indices:
                v = me.loops[li].vertex_index
                uv[li].uv = (0.607 if v < n else 0.375, run[v % n] * 6.0)
        o = bpy.data.objects.new(f"CO.bank.{name}", me)
        bx = [p[0] for p in poly]; by = [p[1] for p in poly]
        pad = 0.002
        bme = bpy.data.meshes.new(f"CO.bank.{name}.Back")
        bme.from_pydata([(min(bx) - pad, min(by) - pad, -depth), (max(bx) + pad, min(by) - pad, -depth),
                         (max(bx) + pad, max(by) + pad, -depth), (min(bx) - pad, max(by) + pad, -depth)], [], [(0, 1, 2, 3)])
        bme.materials.append(back_mat)
        for x in (o, bpy.data.objects.new(f"CO.bank.{name}.Back", bme)):
            under.objects.link(x)
            x.vlmSettings.vpx_object = ""
        done.append(f"{name} ({len(objs) + bool(j)} targets, {acc * 500:.0f} mm half round)")
    note("bank cutouts: " + ", ".join(done))


def setup_cutouts():
    """spec blender.cutouts: wood-grain library liners in real playfield holes under drop targets, standup
    targets, rollovers, sling arms and kickers (Switches.blend / Kickers.blend 'Cutout - *').
    Each group: liner (library object), library, anchors (regex on object names: the movable MV.* parts,
    or assembly parts), size_mm [w, d] (scale the liner so its hole is w x d; default: library size),
    rot_deg (extra turn), layout_from (the anchor is this library part: place the liner where the library
    file has it relative to that part, e.g. the Williams kicker seat). The liner goes in UnderPF a hair
    below the playfield, with a dark backing 45 mm down (past the deepest switch/arm); the hole outline
    goes into the playfield mask (setup_playfield). Rebuilt every run (CO.<anchor>, CO.<anchor>.Back)."""
    global _CUTOUT_POLYS
    _CUTOUT_POLYS = []
    for o in [o for o in bpy.data.objects if o.name.startswith("CO.")]:
        data = o.data
        bpy.data.objects.remove(o)
        if data is not None and data.users == 0 and data.name.startswith("CO."):
            bpy.data.meshes.remove(data)
    cfg = B.get("cutouts") or {}
    groups = cfg.get("groups") or []
    if not groups:
        return
    under = col("UnderPF", col("VLM.Bake"))
    hidden = col("VPX.Import.Hidden")
    depth = cfg.get("backing_depth_m", 0.045)
    def build_back(m):
        nt = m.node_tree
        bs = nt.nodes.get("Principled BSDF")
        bs.inputs["Base Color"].default_value = (0.01, 0.01, 0.01, 1)
        bs.inputs["Roughness"].default_value = 0.9
    back_mat = material("VLM Cutout Backing", build_back)
    counts = []
    for g in groups:
        lib = g.get("library", cfg.get("library"))
        me, hole = _liner_mesh(lib, g["liner"])
        if not hole:
            note(f"WARNING: cutouts: no hole outline in {g['liner']}")
            continue
        hx = [p[0] for p in hole]; hy = [p[1] for p in hole]
        w0, d0 = max(hx) - min(hx), max(hy) - min(hy)
        cx0, cy0 = (max(hx) + min(hx)) / 2, (max(hy) + min(hy)) / 2
        sx, sy = 1.0, 1.0
        if g.get("size_mm"):
            sx, sy = g["size_mm"][0] / 1000 / w0, g["size_mm"][1] / 1000 / d0
        fit = g.get("fit_anchor")                     # size each hole to its part: max(library, part + margin)
        rx = re.compile(g["anchors"])
        anchors = sorted((o for o in bpy.data.objects if rx.search(o.name) and o.name not in hidden.objects
                          and o.users_collection), key=lambda o: o.name)
        if g.get("layout_from"):
            _, Mref = _raw_library_mesh(lib, g["layout_from"])
            _, Mlin = _raw_library_mesh(lib, g["liner"])
            rel = Mref.inverted() @ Mlin
        n = 0
        for a in anchors:
            if g.get("layout_from"):
                M = a.matrix_world @ rel
                loc, q, _ = M.decompose()
                rot = q.to_euler().z
                cx, cy = 0.0, 0.0                       # library layout: no recentring
            else:
                loc = a.matrix_world.translation.copy()
                rot = a.matrix_world.to_euler().z
                cx, cy = cx0, cy0                       # the hole's centre on the part's origin
            rot += math.radians(g.get("rot_deg", 0.0))
            R2 = mathutils.Matrix.Rotation(rot, 4, "Z")
            shift = mathutils.Matrix.Identity(4)
            if fit and a.type == "MESH":
                asc = a.matrix_world.to_scale()
                ax = [v.co.x * asc.x for v in a.data.vertices]; ay = [v.co.y * asc.y for v in a.data.vertices]
                mw, ml = fit.get("margin_mm", (4.5, 7.0))
                sx = max(w0, max(ax) - min(ax) + mw / 1000) / w0      # the part's extent + margin, in its frame
                sy = max(d0, max(ay) - min(ay) + ml / 1000) / d0
                shift = mathutils.Matrix.Translation(((max(ax) + min(ax)) / 2, (max(ay) + min(ay)) / 2, 0))  # centred on the part
            S4 = mathutils.Matrix.Diagonal((sx, sy, 1.0, 1.0))
            M = (mathutils.Matrix.Translation((loc.x, loc.y, -0.00005)) @ R2 @ shift @ S4
                 @ mathutils.Matrix.Translation((-cx, -cy, 0)))
            o = bpy.data.objects.new(f"CO.{a.name}", me)
            under.objects.link(o)
            o.matrix_world = M
            o.vlmSettings.vpx_object = ""
            poly = [(M @ mathutils.Vector((x, y, 0))).xy.to_tuple() for x, y in hole]
            _CUTOUT_POLYS.append(poly)
            # dark backing under the hole
            pad = 0.002
            bx = [p[0] for p in poly]; by = [p[1] for p in poly]
            bme = bpy.data.meshes.new(f"CO.{a.name}.Back")
            c = mathutils.Vector(((min(bx) + max(bx)) / 2, (min(by) + max(by)) / 2))
            hw = mathutils.Vector((max(bx) - min(bx), max(by) - min(by))) / 2 + mathutils.Vector((pad, pad))
            bme.from_pydata([(c.x - hw.x, c.y - hw.y, -depth), (c.x + hw.x, c.y - hw.y, -depth),
                             (c.x + hw.x, c.y + hw.y, -depth), (c.x - hw.x, c.y + hw.y, -depth)], [], [(0, 1, 2, 3)])
            bme.materials.append(back_mat)
            bo = bpy.data.objects.new(f"CO.{a.name}.Back", bme)
            under.objects.link(bo)
            bo.vlmSettings.vpx_object = ""
            n += 1
        for mat in me.materials:
            if mat is not None:
                _relink_images(mat)
        counts.append(f"{g['liner']} x{n}" + (f" ({g['size_mm'][0]} x {g['size_mm'][1]} mm)" if g.get("size_mm") else
                                              " (fitted to each part)" if fit else f" ({w0 * 1000:.1f} x {d0 * 1000:.1f} mm)"))
    note("playfield cutouts: " + ", ".join(counts))
    _bank_cutouts(cfg, under, back_mat, depth)


def _cutout_mask_image():
    """Playfield-image-sized mask (1 = hole) of the cutouts' hole outlines (_CUTOUT_POLYS), for the
    VLM Playfield material. None when there are none."""
    import numpy as np
    if not _CUTOUT_POLYS:
        return None
    hole = bpy.data.images.load(R["hole_mask"], check_existing=True)
    W, H = hole.size
    t = R["table"]
    m = np.zeros((H, W), np.float32)                 # Blender rows: 0 = bottom of the image = table bottom
    for poly in _CUTOUT_POLYS:
        xs = [p[0] for p in poly]; ys = [p[1] for p in poly]
        def col_of(x): return (x / S - t["left"]) / (t["right"] - t["left"]) * W - 0.5
        def row_of(y): return H - 1 - ((-y / S - t["top"]) / (t["bottom"] - t["top"]) * H - 0.5)
        i0, i1 = max(int(col_of(min(xs))) - 1, 0), min(int(col_of(max(xs))) + 2, W)
        j0, j1 = max(int(row_of(min(ys))) - 1, 0), min(int(row_of(max(ys))) + 2, H)   # Blender rows run bottom-up
        if i1 <= i0 or j1 <= j0:
            continue
        ii, jj = np.meshgrid(np.arange(i0, i1), np.arange(j0, j1))
        px = (t["left"] + (ii + 0.5) / W * (t["right"] - t["left"])) * S
        py = -(t["top"] + (H - 1 - jj + 0.5) / H * (t["bottom"] - t["top"])) * S
        # A pixel is a hole only when the points one pixel away (x and y) are inside too: with linear
        # filtering and the 0.5 threshold the see-through edge then sits ~half a pixel inside the liner's
        # wall. Cut on the outline itself, the stair-stepped edge reached past the wall in places and
        # showed the hollow (dark) plywood block as black specks around the drop-target holes.
        dx = (t["right"] - t["left"]) / W * S; dy = (t["bottom"] - t["top"]) / H * S
        inside = _pip(px, py, poly)
        for ox, oy in ((dx, 0), (-dx, 0), (0, dy), (0, -dy)):
            inside &= _pip(px + ox, py + oy, poly)
        m[j0:j1, i0:i1] = np.maximum(m[j0:j1, i0:i1], inside.astype(np.float32))
    name = "VLM.CutoutMask"
    img = bpy.data.images.get(name)
    if img is None or tuple(img.size) != (W, H):
        if img is not None:
            bpy.data.images.remove(img)
        img = bpy.data.images.new(name, W, H, alpha=False, float_buffer=False, is_data=True)
    px = np.repeat(m[:, :, None], 4, axis=2); px[:, :, 3] = 1.0
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = os.path.join(os.path.dirname(R["hole_mask"]), "pf_cutouts.png")
    img.file_format = "PNG"
    img.save()
    img.colorspace_settings.name = "Non-Color"
    return img


def unhide_parts():
    """spec blender.unhide_parts: parts made visible in the table after the first import. VLM put
    them in VPX.Import.Hidden then (invisible parts go there on first import) and Update never moves
    them back, so they stayed out of the bake. Moved to Parts."""
    names = B.get("unhide_parts") or []
    if not names:
        return
    hidden = col("VPX.Import.Hidden")
    parts = col("Parts", col("VLM.Bake"))
    done = []
    for n in names:
        objs = [o for o in hidden.objects if o.vlmSettings.vpx_object == n and o.type in ("MESH", "CURVE")]
        if not objs and not any(o.vlmSettings.vpx_object == n for o in col("VLM.Bake").all_objects):
            note(f"WARNING: unhide_parts: {n} not found")
        for o in objs:
            move_to(o, parts)
            done.append(o.name)
    if done:
        note("moved back into the bake: " + ", ".join(done))


def setup_wire_guides():
    """spec blender.wire_guides: guide walls drawn in the bake as wire guides (wires on small posts),
    so GI behind them spills onto the lanes as it does on a real table, where guides are thin rails.
    VPX keeps the wall for collision; vlm_finish.py hides its visual. Rebuilt every run (WG.<wall>.*)."""
    for o in [o for o in bpy.data.objects if o.name.startswith("WG.")]:
        data = o.data
        bpy.data.objects.remove(o)
        if data is not None and data.users == 0:
            (bpy.data.curves if isinstance(data, bpy.types.Curve) else bpy.data.meshes).remove(data)
    items = B.get("wire_guides") or []
    if not items:
        return
    parts = col("Parts", col("VLM.Bake"))
    hidden = col("VPX.Import.Hidden")
    steel = bpy.data.materials.get("Metal - Steel with AO dirt") or bpy.data.materials.get("Metal - Steel")
    done = []
    for it in items:
        wall = it["wall"]
        vp = pack_part(wall)
        pts = [(q["center"]["x"], q["center"]["y"]) for q in vp.get("dragpoints", [])]
        if len(pts) < 3:
            note(f"WARNING: wire_guides: {wall} has no outline")
            continue
        line = _band_centerline(pts, it.get("samples", 48))
        xy = [vpx_xy({"x": x, "y": y}) for x, y in line]
        r = it.get("wire_mm", 3.2) / 2000
        for k, h in enumerate(it.get("heights_mm", [10, 22])):
            cu = bpy.data.curves.new(f"WG.{wall}.wire{k}", "CURVE")
            cu.dimensions = "3D"
            cu.bevel_depth = r
            cu.bevel_resolution = 3
            sp = cu.splines.new("POLY")
            sp.points.add(len(xy) - 1)
            for p, (x, y) in zip(sp.points, xy):
                p.co = (x, y, h / 1000, 1)
            if steel:
                cu.materials.append(steel)
            o = bpy.data.objects.new(cu.name, cu)
            parts.objects.link(o)
            o.vlmSettings.vpx_object = ""
        # posts: along the centre line every posts_every_mm, plus both ends
        top = max(it.get("heights_mm", [10, 22])) / 1000 + r
        L = [0.0]
        for a, b in zip(xy, xy[1:]):
            L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
        step = it.get("posts_every_mm", 60) / 1000
        npost = max(2, int(round(L[-1] / step)) + 1)
        me = bpy.data.meshes.new(f"WG.{wall}.posts")
        bm = bmesh.new()
        for k in range(npost):
            t = L[-1] * k / (npost - 1)
            q = next((q for q in range(1, len(L)) if L[q] >= t), len(L) - 1)
            f = 0.0 if L[q] == L[q - 1] else (t - L[q - 1]) / (L[q] - L[q - 1])
            x = xy[q - 1][0] + f * (xy[q][0] - xy[q - 1][0])
            y = xy[q - 1][1] + f * (xy[q][1] - xy[q - 1][1])
            g = bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=it.get("post_mm", 5.0) / 2000,
                                      radius2=it.get("post_mm", 5.0) / 2000, depth=top)
            bmesh.ops.translate(bm, verts=g["verts"], vec=(x, y, top / 2))
        bm.to_mesh(me)
        bm.free()
        if steel:
            me.materials.append(steel)
        o = bpy.data.objects.new(me.name, me)
        parts.objects.link(o)
        o.vlmSettings.vpx_object = ""
        # the wall itself leaves the bake (kept in VPX for collision; finish hides its visual)
        for w in [w for w in bpy.data.objects if w.vlmSettings.vpx_object == wall and w.type == "MESH"]:
            if w.users_collection and w.name not in hidden.objects:
                move_to(w, hidden)
        done.append(f"{wall} ({len(it.get('heights_mm', [10, 22]))} wires, {npost} posts, {L[-1] * 1000:.0f} mm)")
    note("wire guides: " + ", ".join(done))


_HOLES = {}


def _mesh_holes(me, min_d_m=0.0, cell=0.00025):
    """Through-holes of a flat part seen from above: [(centre xy in mesh space, diameter m)], sorted
    by x. Faces facing up or down are rasterized; empty regions not connected to the border are holes."""
    import numpy as np
    key = (me.name, min_d_m)
    if key in _HOLES:
        return _HOLES[key]
    tris = []
    me.calc_loop_triangles()
    co = [v.co for v in me.vertices]
    for t in me.loop_triangles:
        if abs(t.normal.z) > 0.5:
            tris.append([co[i].xy for i in t.vertices])
    xs = [p.x for t in tris for p in t]; ys = [p.y for t in tris for p in t]
    x0, y0 = min(xs) - 2 * cell, min(ys) - 2 * cell
    nx, ny = int((max(xs) - x0) / cell) + 3, int((max(ys) - y0) / cell) + 3
    gx, gy = np.meshgrid(x0 + (np.arange(nx) + 0.5) * cell, y0 + (np.arange(ny) + 0.5) * cell)
    solid = np.zeros(gx.shape, bool)
    for a, b, c in tris:
        i0, i1 = max(int((min(a.x, b.x, c.x) - x0) / cell), 0), min(int((max(a.x, b.x, c.x) - x0) / cell) + 2, nx)
        j0, j1 = max(int((min(a.y, b.y, c.y) - y0) / cell), 0), min(int((max(a.y, b.y, c.y) - y0) / cell) + 2, ny)
        d = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
        if i1 <= i0 or j1 <= j0 or abs(d) < 1e-14:
            continue
        px, py = gx[j0:j1, i0:i1], gy[j0:j1, i0:i1]
        l1 = ((b.y - c.y) * (px - c.x) + (c.x - b.x) * (py - c.y)) / d
        l2 = ((c.y - a.y) * (px - c.x) + (a.x - c.x) * (py - c.y)) / d
        solid[j0:j1, i0:i1] |= (l1 >= -1e-6) & (l2 >= -1e-6) & (1 - l1 - l2 >= -1e-6)
    # empty cells reachable from the border: outside; the rest of the empty cells: holes
    outside = np.zeros_like(solid)
    outside[0, :] = outside[-1, :] = True; outside[:, 0] = outside[:, -1] = True
    outside &= ~solid
    while True:
        grown = outside.copy()
        grown[1:, :] |= outside[:-1, :]; grown[:-1, :] |= outside[1:, :]
        grown[:, 1:] |= outside[:, :-1]; grown[:, :-1] |= outside[:, 1:]
        grown &= ~solid
        if (grown == outside).all():
            break
        outside = grown
    inner = ~solid & ~outside
    seen = np.zeros_like(inner)
    holes = []
    for j, i in zip(*np.nonzero(inner)):
        if seen[j, i]:
            continue
        stack, cells = [(j, i)], []
        seen[j, i] = True
        while stack:
            y, x = stack.pop()
            cells.append((y, x))
            for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= yy < ny and 0 <= xx < nx and inner[yy, xx] and not seen[yy, xx]:
                    seen[yy, xx] = True
                    stack.append((yy, xx))
        dia = 2 * math.sqrt(len(cells) / math.pi) * cell
        if dia >= min_d_m:
            cy = sum(c[0] for c in cells) / len(cells); cx = sum(c[1] for c in cells) / len(cells)
            holes.append((mathutils.Vector((x0 + (cx + 0.5) * cell, y0 + (cy + 0.5) * cell)), dia))
    holes.sort(key=lambda h: h[0].x)
    _HOLES[key] = holes
    return holes


def _world_xy(o, p2):
    return (o.matrix_world @ mathutils.Vector((p2.x, p2.y, 0.0))).xy


def setup_library_parts():
    """spec blender.library_parts: replace table parts (walls/primitives) with a pinball-parts
    library mesh, unscaled. The library footprint is fitted to the VPX part's outline seen from
    above (rotation + mirror, by overlap, as for inserts); its height comes from the VPX part
    (z_top: the part's top, or z_bottom: metres). The VPX visual is left out of the bake.
    align_holes_to {vpx: other vpx}: instead of the outline fit, the part's two largest holes go
    over the other part's (fitted first), keeping its mirror; hole_lights {vpx: [lights]}: those
    lights move (x/y) into the part's bulb holes (>= 10 mm), nearest first."""
    parts = col("Parts", col("VLM.Bake"))
    hidden = col("VPX.Import.Hidden")
    rules = sorted(B.get("library_parts", []), key=lambda r: bool(r.get("align_holes_to")))   # aligned parts last
    for rule in rules:
        lib, pname = rule["library"], rule["part"]
        for vname in rule["replace"]:
            vp = pack_part(vname)
            dps = vp.get("dragpoints", [])
            if not dps:
                note(f"library part {pname}: {vname} has no outline in the pack")
                continue
            me = _baked_library_mesh(lib, pname)
            poly = [vpx_xy(dp["center"]) for dp in dps]
            area = sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))
            if area < 0:
                poly.reverse()
            ang, mirror, lc, hc, cover = _fit_library(me, poly)
            rot = mathutils.Matrix.Rotation(ang, 2) @ mathutils.Matrix(((1, 0), (0, -1 if mirror else 1)))
            name = f"LP.{vname}"
            o = bpy.data.objects.get(name) or bpy.data.objects.new(name, me)
            o.data = me
            if name not in parts.objects:
                move_to(o, parts) if o.users_collection else parts.objects.link(o)
            zmin = min(v.co.z for v in me.vertices); zmax = max(v.co.z for v in me.vertices)
            if "z_top" in rule:
                z = (vp.get("height_top", 0) * S if rule["z_top"] == "vpx_top" else rule["z_top"]) - zmax
            else:
                z = rule.get("z_bottom", 0.0) - zmin
            loc = hc - rot @ lc
            o.location = (loc.x, loc.y, z)
            o.rotation_euler = (0, 0, ang)
            o.scale = (1, -1 if mirror else 1, 1)
            o.vlmSettings.vpx_object = ""
            for t in bpy.data.objects:                        # the VPX visual it replaces: out of the bake
                if t.vlmSettings.vpx_object == vname and t.users_collection and t.name not in hidden.objects:
                    move_to(t, hidden)
            msg = f"library part: {vname} <- {pname}{' (mirrored)' if mirror else ''}, covers {cover:.0%} of the VPX outline"
            ref_name = (rule.get("align_holes_to") or {}).get(vname)
            if ref_name:
                bpy.context.view_layer.update()
                ref = bpy.data.objects.get(f"LP.{ref_name}")
                mine = sorted(_mesh_holes(me, 0.008), key=lambda h: -h[1])[:2]
                theirs = sorted(_mesh_holes(ref.data, 0.008), key=lambda h: -h[1])[:2] if ref else []
                if len(mine) < 2 or len(theirs) < 2:
                    note(f"WARNING: library part {vname}: align_holes_to {ref_name}: need 2 holes on each "
                         f"(found {len(mine)} / {len(theirs)}); kept the outline fit")
                else:
                    mine.sort(key=lambda h: h[0].x); theirs.sort(key=lambda h: h[0].x)    # same library orientation
                    M = mathutils.Matrix(((1, 0), (0, -1 if mirror else 1)))
                    m = [M @ h[0] for h in mine]
                    P = [_world_xy(ref, h[0]) for h in theirs]
                    dm, dP = m[1] - m[0], P[1] - P[0]
                    th = math.atan2(dP.y, dP.x) - math.atan2(dm.y, dm.x)
                    Rt = mathutils.Matrix.Rotation(th, 2)
                    t = (P[0] + P[1]) / 2 - Rt @ ((m[0] + m[1]) / 2)
                    o.location = (t.x, t.y, z)
                    o.rotation_euler = (0, 0, th)
                    bpy.context.view_layer.update()
                    err = max((_world_xy(o, h[0]) - p).length for h, p in zip(mine, P))
                    moved = (t - loc.xy).length
                    msg += (f"; holes aligned to LP.{ref_name} (moved {moved * 1000:.1f} mm, turned "
                            f"{math.degrees((th - ang + math.pi) % (2 * math.pi) - math.pi):+.1f} deg; hole centres within {err * 1000:.1f} mm, "
                            f"pitch {dm.length * 1000:.1f} vs {dP.length * 1000:.1f} mm)")
            lights = (rule.get("hole_lights") or {}).get(vname)
            if lights:
                bpy.context.view_layer.update()
                holes = [_world_xy(o, h[0]) for h in _mesh_holes(me, 0.010)]
                done = []
                for ln in lights:
                    L = next((x for x in bpy.data.objects if x.type == "LIGHT" and x.vlmSettings.vpx_object == ln
                              and not x.vlmSettings.vpx_subpart and x.name not in hidden.objects), None)
                    if L is None or not holes:
                        note(f"WARNING: library part {vname}: hole_lights: no light {ln} or no free bulb hole")
                        continue
                    h = min(holes, key=lambda q: (q - L.location.xy).length)
                    holes.remove(h)
                    d = (h - L.location.xy).length
                    L.location.x, L.location.y = h.x, h.y
                    done.append(f"{ln} {d * 1000:.1f} mm")
                msg += "; lights into its bulb holes: " + ", ".join(done)
            note(msg)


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


def check_gi_bulbs(role_cols):
    """How boxed in each GI bulb is: the share of rays that hit something opaque within reach_mm of its centre
    (spec gi.boxed_in). A bulb sitting inside a wall or a part lights only what is next to it. Report only: some
    sit in a library lane guide's bulb hole on purpose. Clear parts, the bulbs themselves and see-through
    collections are passed through."""
    cfg = B["gi"].get("boxed_in")
    if not cfg:
        return
    reach, n = cfg.get("reach_mm", 16) / 1000.0, cfg.get("rays", 200)
    root = col("VLM.Bake")
    see = {o.name for c in root.children if not c.vlmSettings.is_opaque and c.name != "Playfield" for o in c.all_objects}
    see |= {o.name for o in root.all_objects if "gi bulbs" in o.name.lower() or re.search(r"\b(socket|bulb)\b", o.name, re.I)}
    clear = re.compile(r"glass|clear|bulb", re.I)
    dg = bpy.context.evaluated_depsgraph_get()
    dirs = []
    for i in range(n):                                       # evenly spread (Fibonacci sphere)
        z = 1 - 2 * (i + 0.5) / n
        r, a = math.sqrt(1 - z * z), i * math.pi * (3 - math.sqrt(5))
        dirs.append(mathutils.Vector((r * math.cos(a), r * math.sin(a), z)))
    rows = []
    for lo in sorted((o for o in role_cols["gi"].objects if o.type == "LIGHT"), key=lambda o: o.name):
        c, hits, by = lo.matrix_world.translation, 0, {}
        for d in dirs:
            p, left = c.copy(), reach
            for _ in range(24):
                ok, loc, _nor, fi, ob, _m = bpy.context.scene.ray_cast(dg, p, d, distance=left)
                if not ok:
                    break
                mats = ob.data.materials if hasattr(ob.data, "materials") else []
                mi = ob.data.polygons[fi].material_index if ob.type == "MESH" and 0 <= fi < len(ob.data.polygons) else 0
                mat = ob.material_slots[mi].material if mi < len(ob.material_slots) else (mats[0] if mats else None)
                if ob.name in root.all_objects and not ob.hide_render and ob.name not in see and not (mat and clear.search(mat.name)):
                    hits += 1
                    by[ob.name] = by.get(ob.name, 0) + 1
                    break
                step = (loc - p).length + 2e-5
                p, left = p + d * step, left - step
                if left <= 0:
                    break
        rows.append((hits / n, lo.name, max(by, key=by.get) if by else ""))
    warn = cfg.get("warn", 0.6)
    note(f"GI bulbs, share blocked within {cfg.get('reach_mm', 16)} mm: "
         + ", ".join(f"{name} {s:.0%}" + (f" ({w})" if s >= 0.25 else "") for s, name, w in sorted(rows, reverse=True)))
    boxed = [f"{name} ({s:.0%}, mostly {w})" for s, name, w in sorted(rows, reverse=True) if s >= warn]
    if boxed:
        note(f"WARNING: GI bulbs mostly boxed in: {', '.join(boxed)}")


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


def _offset_poly(poly, d):
    """Counter-clockwise polygon grown outward by d (mitred, mitre capped at 3 d)."""
    n = len(poly)
    out = []
    for i in range(n):
        p0, p1, p2 = mathutils.Vector(poly[i - 1]), mathutils.Vector(poly[i]), mathutils.Vector(poly[(i + 1) % n])
        e1, e2 = (p1 - p0).normalized(), (p2 - p1).normalized()
        n1, n2 = mathutils.Vector((e1.y, -e1.x)), mathutils.Vector((e2.y, -e2.x))
        b = n1 + n2
        if b.length < 1e-9:
            b = n1
        b.normalize()
        k = d / max(b.dot(n1), 1 / 3)
        out.append(tuple(p1 + b * k))
    return out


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
        # rgb inserts: baked white (pure white lights, White Clear plastic), coloured in VPX by GLF (VLM_Sync
        # mode 1). Others: baked in their VPX colour (2700 K tinted top light, nearest library plastic).
        rgb = bool(L.get("rgb"))
        plastic_color = 0xFFFFFF if rgb else L["color"]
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
            cm = library_color_material(plastic_color)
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
            # Light-stopping well (indirect only): walls around the hole, a little wider than the
            # library body, from just under the playfield to below the AREA light, plus a bottom.
            # Without it the under-playfield AREA lights flood everything under the playfield,
            # and that light showed up through the scoop and the kicker holes.
            wcfg = cfg.get("library_well", {"margin_m": 0.0025, "depth_m": 0.032})
            wloc = _offset_poly(local, wcfg["margin_m"])
            wme = build_prism(wname, wloc, -0.0003, wcfg["depth_m"], smat, walls_only=True)
            well = bpy.data.objects.get(wname) or bpy.data.objects.new(wname, wme)
            well.data = wme
            if wname not in under.objects:
                move_to(well, under) if well.users_collection else under.objects.link(well)
            well.location = (cx, cy, 0.0)
            well.rotation_euler = (0, 0, 0)
            well.scale = (1, 1, 1)
            well.vlmSettings.indirect_only = True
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
            me = build_prism(bname, local, -0.00025, cfg["body_depth_m"], insert_plastic_mat(plastic_color))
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
        # rgb inserts: Cycles' 2700 K blackbody peaks at ~1.96 in red, VPX colours can't go above ff, so the
        # white bake gets that factor back (rgb_energy_mult) to match the old 2700 K inserts at full colour
        ek = cfg.get("rgb_energy_mult", 1.0) if rgb else 1.0
        top.data.energy = cfg["top_energy_w"] * ek
        top.data.shadow_soft_size = cfg["top_radius_m"]
        # The 51 mm light sphere sits on the insert; seen through clear plastic (Ramp001) it showed
        # as a bright disk on the ramp. Not visible to transmission rays: same glow, no disk.
        top.visible_transmission = cfg.get("top_visible_transmission", False)
        if rgb:
            light_nodes(top.data, None)
        else:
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
        u.data.energy = cfg["under_energy_w"] * ek
        light_nodes(u.data, None if rgb else cfg["blackbody_k"])
        u.location = (cx, cy, cfg["under_z_m"])
        u.rotation_euler = (0.0, math.pi, 0.0)       # emit upward
        u.vlmSettings.vpx_object = name
        u.vlmSettings.vpx_subpart = "Under"
        u.vlmSettings.is_rgb_led = top.vlmSettings.is_rgb_led
        gain = next((float(v) for r, v in (cfg.get("lightmap_gain") or {}).items() if re.search(r, name)), 1.0)
        for lo in (top, u):
            if gain != 1.0:
                lo["vlm_lightmap_gain"] = gain
            elif "vlm_lightmap_gain" in lo:
                del lo["vlm_lightmap_gain"]
        # Area of influence (PR #45 of the perf-prs VLM build): VLM sizes no AOI for AREA lights, so without this
        # every insert scenario renders full frame and is baked onto every unwrapped part.
        aoi_in = cfg.get("under_aoi_radius_in")
        if aoi_in:
            u["vlm_aoi_radius_in"] = float(aoi_in)
        elif "vlm_aoi_radius_in" in u:
            del u["vlm_aoi_radius_in"]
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
    base = mix.outputs[2]
    if R.get("other_holes_mask") and os.path.exists(R["other_holes_mask"]):
        # transparent art that isn't an insert (drop target slots): solid and dark, not clear
        oth = bpy.data.images.load(R["other_holes_mask"], check_existing=True)
        oth.reload()
        oth.colorspace_settings.name = "Non-Color"
        t_oth = N("ShaderNodeTexImage"); t_oth.image = oth
        om = N("ShaderNodeMath"); om.operation = "MULTIPLY"
        Lk(t_oth.outputs["Color"], om.inputs[0]); Lk(inv.outputs[0], om.inputs[1])   # unprinted part of it
        dark = N("ShaderNodeMix"); dark.data_type = "RGBA"
        Lk(om.outputs[0], dark.inputs["Factor"])
        Lk(base, dark.inputs[6]); dark.inputs[7].default_value = (0.01, 0.01, 0.01, 1)
        base = dark.outputs[2]
    pcfg = B.get("playfield", {})
    if pcfg.get("black_floor_srgb"):
        # no pure black: it bounces no light, and VLM prunes lightmaps whose influence is under its threshold
        fl = srgb_to_linear(pcfg["black_floor_srgb"] / 255)
        mx = N("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "LIGHTEN"
        mx.inputs["Factor"].default_value = 1.0
        Lk(base, mx.inputs[6]); mx.inputs[7].default_value = (fl, fl, fl, 1)
        base = mx.outputs[2]
    Lk(base, p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = pcfg.get("roughness", 0.35)
    # clear coat over the print (spec blender.playfield): reflections of posts, inserts, ramp edges
    p.inputs["Coat Weight"].default_value = pcfg.get("coat_weight", 0.0)
    p.inputs["Coat Roughness"].default_value = pcfg.get("coat_roughness", 0.03)
    p.inputs["Coat IOR"].default_value = pcfg.get("coat_ior", 1.5)
    surf = p.outputs[0]
    cuts = []
    for c in B.get("playfield_cutouts", []):            # real holes (a kicker cup under the playfield shows through)
        vp = pack_part(c["at"])
        if not vp.get("center"):
            note(f"playfield cutout: {c['at']} not found")
            continue
        cuts.append((vpx_xy(vp["center"]), c["radius_m"], c["at"]))
    cmask = _cutout_mask_image()
    if cuts or cmask is not None:
        geo = N("ShaderNodeNewGeometry")
        cut = None
        if cmask is not None:                           # library cutout holes (setup_cutouts)
            t_cut = N("ShaderNodeTexImage"); t_cut.image = cmask; t_cut.interpolation = "Closest"
            gt = N("ShaderNodeMath"); gt.operation = "GREATER_THAN"; gt.inputs[1].default_value = 0.5
            Lk(t_cut.outputs["Color"], gt.inputs[0]); cut = gt.outputs[0]
            note(f"playfield cutouts: {len(_CUTOUT_POLYS)} hole(s) in the playfield mask")
        for (x, y), r, name in cuts:
            d = N("ShaderNodeVectorMath"); d.operation = "DISTANCE"
            Lk(geo.outputs["Position"], d.inputs[0]); d.inputs[1].default_value = (x, y, 0.0)
            lt = N("ShaderNodeMath"); lt.operation = "LESS_THAN"
            Lk(d.outputs["Value"], lt.inputs[0]); lt.inputs[1].default_value = r
            if cut is None:
                cut = lt.outputs[0]
            else:
                mx = N("ShaderNodeMath"); mx.operation = "MAXIMUM"
                Lk(cut, mx.inputs[0]); Lk(lt.outputs[0], mx.inputs[1]); cut = mx.outputs[0]
            note(f"playfield cutout: {r * 2000:.1f} mm hole at {name}")
        tr = N("ShaderNodeBsdfTransparent")
        ms = N("ShaderNodeMixShader")
        Lk(cut, ms.inputs[0]); Lk(surf, ms.inputs[1]); Lk(tr.outputs[0], ms.inputs[2])
        surf = ms.outputs[0]
    Lk(surf, out.inputs[0])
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
    if "diffuse_strength" in wcfg:
        # Split by ray type: reflections (glossy / transmission / camera rays) see the room at
        # `strength`; diffuse light from the room is `diffuse_strength`, so the bulbs do the lighting.
        lp = nt.nodes.new("ShaderNodeLightPath")
        m1 = nt.nodes.new("ShaderNodeMath"); m1.operation = "MAXIMUM"
        m2 = nt.nodes.new("ShaderNodeMath"); m2.operation = "MAXIMUM"
        nt.links.new(lp.outputs["Is Glossy Ray"], m1.inputs[0])
        nt.links.new(lp.outputs["Is Transmission Ray"], m1.inputs[1])
        nt.links.new(m1.outputs[0], m2.inputs[0])
        nt.links.new(lp.outputs["Is Camera Ray"], m2.inputs[1])
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.inputs["To Min"].default_value = wcfg["diffuse_strength"]
        mr.inputs["To Max"].default_value = wcfg["strength"]
        nt.links.new(m2.outputs[0], mr.inputs["Value"])
        nt.links.new(mr.outputs["Result"], bg.inputs["Strength"])
        note(f"world: room {wcfg['strength']} in reflections, {wcfg['diffuse_strength']} as diffuse light")
    path = os.path.expanduser(wcfg.get("hdri", ""))
    if path and os.path.exists(path):
        env = nt.nodes.new("ShaderNodeTexEnvironment")
        env.image = bpy.data.images.load(path, check_existing=True)
        col_out = env.outputs[0]
        sat = wcfg.get("hdri_saturation", 1.0)
        if sat != 1.0:
            # a warm HDRI tints the whole table through the diffuse fill (Beat the Clock desaturates too)
            # toward its luminance (RGB to BW), not HSV: Hue/Saturation 0 greys to the brightest channel,
            # which brightened the room ~6% (look-dev x03)
            bw = nt.nodes.new("ShaderNodeRGBToBW")
            nt.links.new(col_out, bw.inputs[0])
            mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"
            mx.inputs["Factor"].default_value = 1.0 - sat
            nt.links.new(col_out, mx.inputs[6]); nt.links.new(bw.outputs[0], mx.inputs[7])
            col_out = mx.outputs[2]
            note(f"world: HDRI saturation {sat}")
        nt.links.new(col_out, bg.inputs["Color"])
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
    if "transparent_bounces" in r:
        sc.cycles.transparent_max_bounces = r["transparent_bounces"]
    vs = sc.vlmSettings
    vs.export_mode = B.get("export_mode", "hide")
    if "max_lighting" in B:
        # VLM renders every lighting scenario of a render group in ONE Cycles render (a light
        # group pass each, then a denoise + file output per pass in the compositor). Unlimited
        # (0), a 100% bake of 79 scenarios at 2085x4296 needed ~100 GB and ran a 48 GB Mac out
        # of memory. VLM scales this by 4096 / render height.
        vs.max_lighting = B["max_lighting"]
    apply_vlm_options(sc)
    if sc.camera is not None:
        bpy.ops.vlm.fitcamera("EXEC_DEFAULT", inclination=B.get("camera_inclination", 15.0))
        note(f"camera fitted (inclination {B.get('camera_inclination', 15.0)}), render {sc.render.resolution_x}x{sc.render.resolution_y}")


def has_source(mod, text):
    """True if an add-on module's source has this text (for options with no function of their own)."""
    try:
        with open(mod.__file__, encoding="utf-8") as f:
            return text in f.read()
    except (AttributeError, OSError):
        return False


def vlm_features():
    """Which perf-prs features the installed VLM add-on has (by the functions each PR adds)."""
    import sys
    mods = {n.rsplit(".", 1)[-1]: m for n, m in sys.modules.items() if "vpx_lightmapper" in n and m is not None}
    rb, ut = mods.get("vlm_render_baker"), mods.get("vlm_utils")
    return {
        "vlm_reach_skip": hasattr(rb, "light_reaches_targets"),
        "vlm_joined_bake": hasattr(rb, "get_join_blockers"),
        "vlm_crop_bake": hasattr(rb, "get_join_blockers"),
        "vlm_influence_first": "vlm_influence_first" in mods,
        "vlm_area_aoi": hasattr(rb, "AREA_AOI_SCALE"),
        "vlm_aoi_radius_in": hasattr(ut, "get_light_aoi_override"),
        "vlm_cut_threshold": has_source(mods.get("vlm_meshes_baker"), "vlm_cut_threshold"),
    }


def apply_vlm_options(sc):
    """Scene custom properties read by the perf-prs VLM build (spec: blender.vlm_options), set every run.
    An add-on without a feature ignores its property, so the report flags it instead of failing."""
    opts = B.get("vlm_options") or {}
    have = vlm_features()
    for k, v in opts.items():
        sc[k] = v
    on = [k for k, v in opts.items() if v]
    # Lights of these collections render full frame (VLM's AOI formula underestimates their reach); the others keep AOI.
    aoi_off = set(B.get("aoi_off") or [])
    lights_col = bpy.data.collections.get("VLM.Lights")
    n_off = 0
    for c in (lights_col.children if lights_col else []):
        for o in c.all_objects:
            if o.type == "LIGHT":
                o.vlmSettings.enable_aoi = c.name not in aoi_off
                n_off += c.name in aoi_off
    if aoi_off:
        note(f"AOI off (full frame) for {n_off} light(s) in {', '.join(sorted(aoi_off))}")
    note("VLM options: " + ", ".join(f"{k}={v}" for k, v in opts.items()))
    missing = [k for k in on if not have.get(k, False)]
    if B.get("insert", {}).get("under_aoi_radius_in") and not have["vlm_aoi_radius_in"]:
        missing.append("vlm_aoi_radius_in (insert.under_aoi_radius_in)")
    if missing:
        note("WARNING: the installed VLM add-on does not have: " + ", ".join(missing)
             + " (install the perf-prs build from ~/code/vpx_lightmapper)")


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

def invalidate_stale_renders(role_cols):
    """VLM's batch keeps an existing render file and skips it, even when the light behind it
    changed (moved flasher lights kept their old renders). Keep a signature per lighting
    scenario (its lights' place, power, size, colour, light linking) in build/vlm/light_state.json
    and move the renders of changed scenarios to build/vlm/stale_renders, so the next batch
    renders them again. Geometry/material changes are not tracked: clear the folder for those."""
    blend = bpy.data.filepath
    if not blend:
        return
    rdir = os.path.join(os.path.splitext(blend)[0] + " - Bakes", "Renders")
    state_p = os.path.join(os.path.dirname(blend), "light_state.json")
    try:
        old = json.load(open(state_p))
    except Exception:
        old = None
    sig = {}
    for c in role_cols.values():
        for o in c.objects:
            if o.type != "LIGHT":
                continue
            key = f"{c.name}-{o.vlmSettings.vpx_object or o.name}"
            d = o.data
            rc = o.light_linking.receiver_collection
            v = [round(x, 5) for x in o.matrix_world.translation] + [round(d.energy, 5), round(getattr(d, "shadow_soft_size", 0), 5),
                 d.type] + [round(x, 4) for x in d.color] + [rc.name if rc else "", sorted(x.name for x in rc.objects) if rc else []]
            if d.use_nodes and d.node_tree:
                for n in sorted(d.node_tree.nodes, key=lambda n: n.name):
                    if n.type == "BLACKBODY":
                        v.append(["bb", round(n.inputs["Temperature"].default_value, 1)])
                    elif n.type == "EMISSION" and not n.inputs["Color"].is_linked:
                        v.append(["em"] + [round(x, 4) for x in n.inputs["Color"].default_value[:3]])
                    elif n.type == "MIX" and n.data_type == "RGBA":
                        v.append(["mix"] + [round(x, 4) for x in n.inputs[6].default_value[:3]])
            if o.vlmSettings.is_rgb_led:
                v.append("rgb_led")
            if not o.vlmSettings.enable_aoi:
                v.append("aoi_off")     # full frame vs cropped renders differ: re-render when this changes
            sig.setdefault(key, []).append([o.name] + v)
    sig = {k: sorted(v, key=str) for k, v in sig.items()}
    moved = 0
    if old is not None and os.path.isdir(rdir):
        changed = [k for k in sig if k in old and old[k] != sig[k]]
        if changed:
            stale = os.path.join(os.path.dirname(blend), "stale_renders")
            os.makedirs(stale, exist_ok=True)
            for f in os.listdir(rdir):
                if any(f.startswith(k + " - ") for k in changed):
                    os.replace(os.path.join(rdir, f), os.path.join(stale, f))
                    moved += 1
            note(f"lights changed since the last prep: {', '.join(sorted(changed))}; moved {moved} old render(s) to stale_renders")
    json.dump(sig, open(state_p, "w"), indent=0)


def write_report(role_cols):
    bakes = []
    for c in col("VLM.Bake").children:
        if c.vlmSettings.bake_mode == "split":
            bakes += [o.name for o in c.all_objects if not o.hide_render and not o.vlmSettings.indirect_only]
        else:
            bakes.append(c.name)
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
    # VLM's batch saves the .blend between steps. With the preview type "Camera View", each save
    # renders an EEVEE thumbnail from the camera, and on macOS/Metal that draw has hung forever
    # (MTLWorkInFlight::begin_work) after the Meshes step with the big baked meshes loaded. No
    # thumbnail, no hang. (A user preference: kept for this Blender session only unless prefs are saved.)
    pf = bpy.context.preferences.filepaths
    if hasattr(pf, "file_preview_type") and pf.file_preview_type != "NONE":
        pf.file_preview_type = "NONE"
        note("file preview thumbnails turned off (the camera thumbnail hung saves during the bake)")
    open_or_create()
    n = purge_movables()
    if n:
        note(f"removed {n} movable object(s) before Update (rebuilt below)")
    import_or_update()
    cleanup()
    restore_primitive_normals()
    role_cols = sort_and_exclude()
    unhide_parts()
    fix_wire_ramps()
    fix_wall_side_uvs()
    setup_gi(role_cols)
    setup_fixtures(role_cols)
    setup_movables()
    rename_bake_collections()
    setup_materials()
    setup_bake_collections()
    setup_plastic_glow()
    setup_translucent_panels()
    setup_light_boxes()
    setup_apron()
    setup_shooter_ramp()
    setup_toy_glow()
    apply_material_tweaks()
    setup_unwrapped()
    setup_wire_ramps()
    setup_ramp_starts()
    setup_library_parts()
    setup_wire_guides()
    setup_flat_rails()
    setup_unwrapped(late=True)
    setup_assemblies()
    setup_sling_switches()
    setup_cutouts()
    place_fixture_lights(role_cols)
    setup_assemblies(after_lights=True)
    setup_backings()
    setup_light_exclude()
    setup_gi_bulbs(role_cols)
    setup_inserts(role_cols)
    setup_ramp_shells()      # late: needs the library parts, assemblies and movables it must clear
    fix_missing_images()
    audit_images()
    setup_playfield()
    setup_world_render()
    report_new_parts()
    check_primitive_normals()
    check_gi_bulbs(role_cols)
    if B.get("preview", True):
        preview()
    invalidate_stale_renders(role_cols)
    write_report(role_cols)
    bpy.ops.wm.save_mainfile()


main()
