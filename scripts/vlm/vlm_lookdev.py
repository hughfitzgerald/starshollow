"""
Look-dev renders of the VLM bake scene: full-table Cycles renders for judging lighting
without running a bake.

Renders a standard set of light scenes (room only, GI, GI + inserts, GI + inserts + flashers,
all on) from a top-down camera that frames the cabinet (side rails, lockbar, blades), with
the room HDRI lighting the table but not visible as background. A variant can tweak
lighting knobs for the duration of the render; everything is restored afterwards, so the
bake setup is never changed.

Run inside Blender with starshollow_vlm.blend open:
    import runpy; ns = runpy.run_path(".../scripts/vlm/vlm_lookdev.py")
    ns["render_set"]()                          # current settings, all scenes
    ns["render_set"](variant={"world_diffuse": 0.15}, scenes=["gi_inserts"], tag="test")
    ns["register"]()                            # adds Render Properties > VLM Look-Dev button

Knobs (all optional, applied temporarily):
    world_diffuse   room light as diffuse light (spec world.diffuse_strength)
    world_strength  room seen in reflections (spec world.strength)
    gi_mult         x energy of every GI bulb
    gi_mult_re      {regex: x} extra GI energy factor per bulb name (e.g. slings)
    gi_kelvin       GI colour temperature (spec gi.blackbody_k; with white-baked GI: the VPX colour of that
                    temperature, as gi_color)
    gi_color        GI colour as the game would set it, "RRGGBB" (white-baked GI only). Previews the bake
                    re-prepped with that play colour (energy rescaled to the same luminance), so
                    compare colours, not brightness. Without it, white-baked GI shows its play colour.
    insert_mult     x energy of insert lights (L)
    flasher_mult    x energy of flashers / sign lights (FL)
    plastic_translucency   plastic glow amount (spec plastic_glow.translucency)
    insert_colors   {insert light: "RRGGBB"}: preview colours instead of the PSC defaults (e.g. a show colour)

Inserts are shown as the game lights them: rgb inserts (baked white) in their PSC colour from
scripts/src/psc/hardware.yaml, read from build/vlm/resolved.json, so after editing hardware.yaml
re-run derive only (no prep, no bake). Inserts baked in colour (the standups) are scaled by the
brightest channel of their PSC colour, as VLM_Sync mode 0 does in VPX.
"""
import json
import os
import re
import time

import bmesh
import bpy
import numpy as np

CABINET = ["PinCab_Cabinet", "PinCab_Rails", "PinCab_Metals", "PinCab_Blades", "PinCab_Bottom",
           "PinCab_Coindoor", "PinCab_Buttons", "PinCab_Shooter", "PinCab_Housing"]
BACKGROUND = (0.004, 0.004, 0.005)         # flat near-black behind the cabinet (linear)

# a representative mid-game insert pattern: every third insert
def default_inserts():
    names = sorted((o.name for o in bpy.data.collections["L"].objects
                    if o.type == "LIGHT" and not o.name.endswith(".Under")),
                   key=lambda n: int(re.sub(r"\D", "", n) or 0))
    return names[::3]

# FL holds the flashers, the sign bulbs and the backwall bulbs; these are representative subsets
BACKWALL_SOME = ["Light001", "Light003", "Light005", "Light008", "Light010", "Light012"]
FLASHERS_SOME = ["FL1", "FL3", "FL5"]
SIGN_BULBS = [f"{p}Light{i}" for p in ("Jess", "Dean") for i in range(1, 5)]

# per light collection: True (all), False (none), "some" (the insert pattern) or a list of names
SCENES = {
    "room":          {"GI": False, "L": False, "FL": False},
    "gi":            {"GI": True,  "L": False, "FL": False},
    "gi_inserts":    {"GI": True,  "L": "some", "FL": False},
    "gi_backwall":   {"GI": True,  "L": False, "FL": BACKWALL_SOME},
    "gi_flashers":   {"GI": True,  "L": False, "FL": FLASHERS_SOME},
    "gi_signs":      {"GI": True,  "L": False, "FL": SIGN_BULBS},
    "gi_inserts_fl": {"GI": True,  "L": "some", "FL": True},
    "all":           {"GI": True,  "L": True,  "FL": True},
}

# view="player": perspective from the player's eye above the lockbar, roughly a VPX cabinet/desktop
# view (side walls, rails, lockbar and apron in frame); (camera location, look-at point, lens mm)
PLAYER_VIEW = ((0.2575, -1.55, 1.20), (0.2575, -0.60, 0.0), 31)


class Stash:
    """setattr with undo."""
    def __init__(self):
        self.items = []

    def set(self, obj, attr, val):
        old = getattr(obj, attr)
        if hasattr(old, "__len__") and not isinstance(old, str):
            old = tuple(old)
        self.items.append((obj, attr, old))
        setattr(obj, attr, val)

    def restore(self):
        for obj, attr, old in reversed(self.items):
            try:
                setattr(obj, attr, old)
            except ReferenceError:
                pass
        self.items.clear()


def repo_root():
    return os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(bpy.data.filepath))))


def lights(cname):
    return [o for o in bpy.data.collections[cname].all_objects if o.type == "LIGHT"]


def light_base(o):
    # each light's own (and its .Under twin's) energy as set by prep
    return o.data.energy


# Cycles Blackbody, normalised to max channel 1 = the VPX Color bytes that reproduce it (VPX reads a
# primitive's Color bytes / 255 as linear). Measured in Blender 5.3, 2 Dec 2026.
KELVIN_VPX = {2700: "ff6a19", 3000: "ff7a27", 3200: "ff8331", 3500: "ff9242", 4000: "ffa760", 6500: "fff1fd"}


def _hex_rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def _lum(c):
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def kelvin_vpx(k):
    ks = sorted(KELVIN_VPX)
    k = min(max(k, ks[0]), ks[-1])
    lo = max(x for x in ks if x <= k); hi = min(x for x in ks if x >= k)
    a, b = _hex_rgb(KELVIN_VPX[lo]), _hex_rgb(KELVIN_VPX[hi])
    t = 0 if hi == lo else (k - lo) / (hi - lo)
    return "%02x%02x%02x" % tuple(round(255 * (x + (y - x) * t)) for x, y in zip(a, b))


def apply_play_colors(st, v):
    """Insert lights as VPX will show them: lightmap x Color bytes / 255 (read as linear) for rgb inserts
    (mode 1), x the brightest channel for inserts baked in colour (mode 0). Colours: PSC defaults
    (resolved.json play_color), overridden per light by variant insert_colors."""
    p = os.path.join(repo_root(), "build", "vlm", "resolved.json")
    if not os.path.exists(p):
        return
    with open(p) as f:
        info = json.load(f)["lights"]
    over = {k: x.lstrip("#") for k, x in (v.get("insert_colors") or {}).items()}
    for o in lights("L"):
        base = o.vlmSettings.vpx_object or o.name.removesuffix(".Under")
        L = info.get(base)
        hexc = over.get(base) or (L or {}).get("play_color")
        if not L or not hexc:
            continue
        c = _hex_rgb(hexc)
        if L.get("rgb"):
            em = next((n for n in o.data.node_tree.nodes if n.type == "EMISSION"), None) if o.data.node_tree else None
            if em is not None and not em.inputs["Color"].is_linked:
                st.set(em.inputs["Color"], "default_value", (*c, 1.0))
        else:
            st.set(o.data, "energy", o.data.energy * max(c))


def apply_variant(st, v):
    sc = bpy.context.scene
    w = sc.world
    if w and w.use_nodes:
        mr = next((n for n in w.node_tree.nodes if n.type == "MAP_RANGE"), None)
        if mr:
            if "world_diffuse" in v:
                st.set(mr.inputs["To Min"], "default_value", v["world_diffuse"])
            if "world_strength" in v:
                st.set(mr.inputs["To Max"], "default_value", v["world_strength"])
    gi_re = [(re.compile(k), x) for k, x in (v.get("gi_mult_re") or {}).items()]
    for o in lights("GI"):
        k = v.get("gi_mult", 1.0)
        for rx, x in gi_re:
            if rx.search(o.name):
                k *= x
        play = o.data.get("vlm_play_tint")
        em = next((n for n in o.data.node_tree.nodes if n.type == "EMISSION"), None) if o.data.node_tree else None
        if play is not None and em is not None:
            # white bake: show it as the game colours it (VPX: lightmap x Color bytes / 255)
            c = tuple(play)
            want = v.get("gi_color") or (kelvin_vpx(v["gi_kelvin"]) if "gi_kelvin" in v else None)
            if want:
                c = _hex_rgb(want.lstrip("#"))
                k *= _lum(play) / _lum(c)          # as if re-prepped with this play colour
            st.set(em.inputs["Color"], "default_value", (*c, 1.0))
        if k != 1.0:
            st.set(o.data, "energy", o.data.energy * k)
        if play is None and "gi_kelvin" in v and o.data.node_tree:
            for n in o.data.node_tree.nodes:
                if n.type == "BLACKBODY":
                    st.set(n.inputs["Temperature"], "default_value", v["gi_kelvin"])
    for cname, key in (("L", "insert_mult"), ("FL", "flasher_mult")):
        if key in v:
            for o in lights(cname):
                st.set(o.data, "energy", o.data.energy * v[key])
    if "plastic_translucency" in v:
        for ng in bpy.data.node_groups:
            n = ng.nodes.get("VLM.Glow.Amount")
            if n:
                st.set(n.inputs[1], "default_value", v["plastic_translucency"])


def setup_view(st, height_px, samples, cabinet=True, view="top"):
    sc = bpy.context.scene
    vl = bpy.context.view_layer
    for lc in vl.layer_collection.children:
        st.set(lc, "exclude", lc.name not in ("VLM.Bake", "VLM.Lights"))
    cab = bpy.data.collections.new("Lookdev.Cabinet")
    sc.collection.children.link(cab)
    if cabinet:
        for n in CABINET:
            o = bpy.data.objects.get(n)
            if not o:
                continue
            if n == "PinCab_Cabinet":
                o = trimmed_cabinet(o)
            cab.objects.link(o)
            st.set(o, "hide_render", False)
            tint_as_in_vpx(st, o, n)
    cam_data = bpy.data.cameras.new("Lookdev.Cam")
    cam = bpy.data.objects.new("Lookdev.Cam", cam_data)
    cab.objects.link(cam)
    # frame the cabinet top (rails, lockbar) from straight above
    x0, x1, y0, y1 = (-0.03, 0.545, -1.255, 0.105) if cabinet else (-0.01, 0.524, -1.177, 0.01)
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = max(x1 - x0, y1 - y0)
    cam_data.clip_end = 20
    cam.location = ((x0 + x1) / 2, (y0 + y1) / 2, 3.0)
    cam.rotation_euler = (0, 0, 0)
    st.set(sc, "camera", cam)
    r = sc.render
    aspect = (x1 - x0) / (y1 - y0)
    if view == "player":
        import mathutils
        loc, tgt, lens = PLAYER_VIEW
        loc, tgt = mathutils.Vector(loc), mathutils.Vector(tgt)
        cam_data.type = "PERSP"
        cam_data.lens = lens
        cam_data.sensor_fit = "VERTICAL"
        cam_data.clip_start = 0.01
        cam.location = loc
        cam.rotation_euler = (tgt - loc).normalized().to_track_quat("-Z", "Y").to_euler()
        aspect = 2 / 3
    st.set(r, "resolution_x", int(height_px * aspect))
    st.set(r, "resolution_y", height_px)
    st.set(r, "resolution_percentage", 100)
    st.set(r, "use_border", False)
    st.set(r, "film_transparent", True)
    st.set(sc.cycles, "film_transparent_glass", False)
    st.set(sc.cycles, "samples", samples)
    st.set(sc.cycles, "use_denoising", True)
    st.set(r.image_settings, "file_format", "PNG")
    st.set(r.image_settings, "color_mode", "RGBA")
    st.set(r, "filepath", r.filepath)
    return cab, cam, cam_data


def tint_as_in_vpx(st, o, part):
    """VPX multiplies a primitive's material by the part's own colour (the purple rails and lockbar), which VLM's
    importer ignores. Colour bytes / 255 are linear, as in the material. The coloured copy goes in teardown_view."""
    p = os.path.join(repo_root(), "starshollow", "parts", f"{part}.json")
    if not os.path.exists(p):
        return
    with open(p) as f:
        c = json.load(f).get("color", 0xFFFFFF)
    if c == 0xFFFFFF:
        return
    rgb = [(c >> shift & 255) / 255 for shift in (0, 8, 16)]
    for slot in o.material_slots:
        if slot.material is None or not slot.material.use_nodes:
            continue
        m = slot.material.copy()
        m.name = f"Lookdev.Tint.{part}"
        for n in m.node_tree.nodes:
            i = n.inputs.get("Base - Color") if n.type == "GROUP" else None
            if i:
                i.default_value = (*(a * b for a, b in zip(i.default_value, rgb)), 1.0)
        st.set(slot, "link", "OBJECT")
        st.set(slot, "material", m)


def trimmed_cabinet(src):
    """Copy of the cabinet without the lid over the top of the playfield (where the backbox
    sits on a real machine), so the top-down camera sees the whole playfield."""
    me = src.data.copy()
    me.name = "Lookdev.CabinetMesh"
    bm = bmesh.new()
    bm.from_mesh(me)
    mw = src.matrix_world
    kill = [f for f in bm.faces
            if (lambda c: 0.0 < c.x < 0.515 and c.z > 0.1)(mw @ f.calc_center_median())]
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("Lookdev.Cabinet", me)
    o.matrix_world = mw
    return o


def teardown_view(cab, cam, cam_data):
    for o in list(cab.objects):
        if o.name.startswith("Lookdev.Cabinet"):
            me = o.data
            bpy.data.objects.remove(o)
            bpy.data.meshes.remove(me)
    bpy.data.objects.remove(cam)
    bpy.data.cameras.remove(cam_data)
    bpy.data.collections.remove(cab)      # cabinet objects stay in VPX.Import.Hidden
    for m in [m for m in bpy.data.materials if m.name.startswith("Lookdev.Tint.")]:
        bpy.data.materials.remove(m)


def set_scene(st, spec, inserts):
    for cname in ("GI", "L", "FL"):
        on = spec[cname]
        for o in lights(cname):
            base = o.name.removesuffix(".Under")
            vis = (on is True or (on == "some" and base in inserts)
                   or (isinstance(on, (list, tuple, set)) and base in on))
            st.set(o, "hide_render", not vis)


def flatten(path):
    """Composite the transparent render over the flat background colour."""
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    a = px[:, 3:4]
    px[:, :3] = px[:, :3] * a + np.array(BACKGROUND, dtype=np.float32) * (1 - a)
    px[:, 3] = 1
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def render_set(variant=None, scenes=None, tag="current", height_px=2000, samples=128,
               inserts=None, cabinet=True, out_dir=None, view="top"):
    if bpy.app.is_job_running("RENDER"):
        raise RuntimeError("a render or bake is running")
    variant = variant or {}
    scenes = scenes or list(SCENES)
    inserts = set(inserts or default_inserts())
    out_dir = out_dir or os.path.join(repo_root(), "build", "vlm", "lookdev", tag)
    os.makedirs(out_dir, exist_ok=True)
    st = Stash()
    made = None
    times = {}
    try:
        made = setup_view(st, height_px, samples, cabinet, view)
        apply_variant(st, variant)
        apply_play_colors(st, variant)
        sc = bpy.context.scene
        for name in scenes:
            inner = Stash()
            try:
                set_scene(inner, SCENES[name], inserts)
                path = os.path.join(out_dir, f"{name}.png")
                sc.render.filepath = path
                t = time.time()
                bpy.ops.render.render(write_still=True)
                flatten(path)
                times[name] = round(time.time() - t, 1)
            finally:
                inner.restore()
    finally:
        st.restore()
        if made:
            teardown_view(*made)
    return {"out_dir": out_dir, "seconds": times}


# ---- one-click button ------------------------------------------------------------------

class VLM_OT_render_lookdev(bpy.types.Operator):
    bl_idname = "vlm.render_lookdev"
    bl_label = "Render Look-Dev Set"
    bl_description = "Top-down renders: room, GI, GI+inserts, GI+inserts+flashers, all on"

    draft: bpy.props.BoolProperty(name="Draft", default=False)

    def execute(self, context):
        tag = time.strftime("%Y%m%d-%H%M%S")
        res = render_set(tag=tag, samples=32 if self.draft else 128,
                         height_px=1200 if self.draft else 2000)
        self.report({"INFO"}, f"look-dev set written to {res['out_dir']}")
        return {"FINISHED"}


class VLM_PT_lookdev(bpy.types.Panel):
    bl_label = "VLM Look-Dev"
    bl_space_type = "PROPERTIES"
    bl_region_type = "WINDOW"
    bl_context = "render"

    def draw(self, context):
        col = self.layout.column(align=True)
        col.operator("vlm.render_lookdev", text="Render Look-Dev Set").draft = False
        col.operator("vlm.render_lookdev", text="Draft (fast)").draft = True


def register():
    for c in (VLM_OT_render_lookdev, VLM_PT_lookdev):
        try:
            bpy.utils.unregister_class(getattr(bpy.types, c.__name__))
        except (AttributeError, RuntimeError):
            pass
        bpy.utils.register_class(c)
