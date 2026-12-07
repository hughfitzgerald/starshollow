"""
Ball-shadow test renders for the VPX room light (D79 follow-up).

Renders the room-only light scene (the lighting baked into the BM_ base meshes) with and
without a ball at a few spots, from straight above, and writes the shadow ratio
(with ball / without ball) so the VPX RoomLight's position, height and radius can be fitted
to it. Nothing in the bake setup is changed: everything is restored afterwards.

Run inside Blender with starshollow_vlm.blend open:
    import runpy; ns = runpy.run_path(".../scripts/vlm/vlm_shadow_test.py")
    ns["render_balls"]()                       # default spots -> build/vlm/shadowtest/
    ns["render_balls"](spots=[(476, 1100)], tag="one")
    ns["render_balls"](scene="gi", tag="gi")   # any vlm_lookdev SCENES key
"""
import json
import os
import runpy
import time

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
LD = runpy.run_path(os.path.join(HERE, "vlm_lookdev.py"))

S = 0.0005397499771788716          # m per VPU (VLM active_scale)
BALL_R = 25.0                      # VPU
CROP = 280.0                       # VPU square around each ball
PX_PER_VPU = 2

# (name, x, y) in VPX coordinates
SPOTS = [
    ("flippers", 476, 1880),
    ("left_inlane", 175, 1650),
    ("right_inlane", 775, 1650),
    ("center", 476, 1150),
    ("upper_left", 250, 600),
    ("upper_right", 700, 500),
]


def vpx_to_bl(x, y, z=0.0):
    return (x * S, -y * S, z * S)


def make_ball(coll):
    me = bpy.data.meshes.new("ShadowTest.BallMesh")
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=24, radius=BALL_R * S)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(me)
    bm.free()
    mat = bpy.data.materials.new("ShadowTest.Chrome")
    mat.use_nodes = True
    p = mat.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (0.8, 0.8, 0.8, 1)
    p.inputs["Metallic"].default_value = 1.0
    p.inputs["Roughness"].default_value = 0.08
    me.materials.append(mat)
    o = bpy.data.objects.new("ShadowTest.Ball", me)
    coll.objects.link(o)
    return o, me, mat


def read_exr(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    return px.reshape(h, w, 4)[::-1]      # top row first


def write_png(path, arr):
    h, w = arr.shape[:2]
    img = bpy.data.images.new("ShadowTest.Out", w, h, alpha=True)
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = arr[..., None] if arr.ndim == 2 else arr[..., :3]
    img.pixels.foreach_set(rgba[::-1].ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def render_balls(spots=None, tag="room", samples=256, out_dir=None, scene="room"):
    if bpy.app.is_job_running("RENDER"):
        raise RuntimeError("a render or bake is running")
    spots = spots or SPOTS
    spots = [s if len(s) == 3 else (f"s{i}", *s) for i, s in enumerate(spots)]
    out_dir = out_dir or os.path.join(LD["repo_root"](), "build", "vlm", "shadowtest", tag)
    os.makedirs(out_dir, exist_ok=True)
    st = LD["Stash"]()
    made = None
    ball = None
    summary = {"scale": S, "ball_r": BALL_R, "crop": CROP, "px_per_vpu": PX_PER_VPU, "spots": []}
    try:
        made = LD["setup_view"](st, 100, samples, cabinet=False)
        cab, cam, cam_data = made
        LD["set_scene"](st, LD["SCENES"][scene], set())
        sc = bpy.context.scene
        r = sc.render
        n = int(CROP * PX_PER_VPU)
        st.set(r, "resolution_x", n)
        st.set(r, "resolution_y", n)
        st.set(r, "film_transparent", True)
        st.set(r.image_settings, "file_format", "OPEN_EXR")
        st.set(r.image_settings, "color_depth", "32")
        st.set(r.image_settings, "color_mode", "RGBA")
        st.set(sc.view_settings, "view_transform", sc.view_settings.view_transform)
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = CROP * S
        ball, bme, bmat = make_ball(cab)
        for name, x, y in spots:
            cam.location = (*vpx_to_bl(x, y)[:2], 3.0)
            ball.location = vpx_to_bl(x, y, BALL_R)
            res = {}
            for with_ball in (False, True):
                ball.hide_render = not with_ball
                p = os.path.join(out_dir, f"{name}_{'ball' if with_ball else 'empty'}.exr")
                r.filepath = p
                t = time.time()
                bpy.ops.render.render(write_still=True)
                res[with_ball] = read_exr(p)
                summary.setdefault("seconds", []).append(round(time.time() - t, 1))
            a, b = res[False], res[True]
            lum = lambda im: im[..., 0] * 0.2126 + im[..., 1] * 0.7152 + im[..., 2] * 0.0722
            ratio = np.clip(lum(b) / np.maximum(lum(a), 1e-5), 0, 1.5)
            np.save(os.path.join(out_dir, f"{name}_ratio.npy"), ratio.astype(np.float32))
            write_png(os.path.join(out_dir, f"{name}_ratio.png"), np.clip(ratio, 0, 1))
            summary["spots"].append({"name": name, "x": x, "y": y,
                                     "min_ratio": float(ratio.min()),
                                     "mean_lum_empty": float(lum(a).mean())})
    finally:
        if ball:
            bpy.data.objects.remove(ball)
            bpy.data.meshes.remove(bme)
            bpy.data.materials.remove(bmat)
        st.restore()
        if made:
            LD["teardown_view"](*made)
    with open(os.path.join(out_dir, "summary.json"), "w") as f:
        json.dump(summary, f, indent=1)
    return summary
