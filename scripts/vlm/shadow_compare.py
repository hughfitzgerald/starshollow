"""Side-by-side: Blender truth (ball in the room-only render) vs the VPX shadow model applied
to the empty render, for given RoomLight params. Usage:
python3 shadow_compare.py <dir> x y height light_radius out.png [spot ...]"""
import sys, json, os
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shadow_fit as F

d = sys.argv[1]; lx, ly, h, lr = map(float, sys.argv[2:6]); out = sys.argv[6]; names = sys.argv[7:]
sm = json.load(open(os.path.join(d, "summary.json")))
spots = [s for s in sm["spots"] if not names or s["name"] in names]
tm = lambda a: (np.clip(a / 0.25, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)
W = 280
sheet = Image.new("RGB", (4 * W, len(spots) * W))
for i, s in enumerate(spots):
    e = np.load(os.path.join(d, f"{s['name']}_empty.npy"))[..., :3]
    b = np.load(os.path.join(d, f"{s['name']}_ball.npy"))[..., :3]
    n = e.shape[0]; c = (np.arange(n) + 0.5) / sm["px_per_vpu"] - sm["crop"] / 2
    X, Y = np.meshgrid(c, c)
    P = np.stack([X + s["x"], Y + s["y"], np.zeros_like(X)], -1)
    sh = F.vpx_shadow(P, np.array([s["x"], s["y"], F.BALL_R]), np.array([lx, ly, h]), lr)
    pred = e * sh[..., None]
    ball = np.hypot(X, Y) < F.BALL_R
    pred[ball] = b[ball]                      # paste the rendered ball itself
    lum = lambda im: im @ np.array([0.2126, 0.7152, 0.0722])
    truth_ratio = np.clip(lum(b) / np.maximum(lum(e), 1e-6), 0, 1); truth_ratio[ball] = 0.5
    shv = sh.copy(); shv[ball] = 0.5
    tiles = [("Blender: ball in room light", tm(b)), ("VPX model on empty render", tm(pred)),
             ("Blender shadow (ratio)", (truth_ratio[..., None].repeat(3, -1) * 255).astype(np.uint8)),
             ("VPX shadow multiplier", (shv[..., None].repeat(3, -1) * 255).astype(np.uint8))]
    for j, (lab, a) in enumerate(tiles):
        im = Image.fromarray(a).resize((W, W))
        ImageDraw.Draw(im).text((4, 4), f"{s['name']}: {lab}", fill=(255, 255, 0))
        sheet.paste(im, (j * W, i * W))
sheet.save(out)
print(out)
