"""Fit the VPX RoomLight (x, y, height, light radius) to the Blender room-only ball shadows
rendered by vlm_shadow_test.py. Uses VPX's own raytraced ball shadow formula
(shaders/bgfx/ball_shadows.sh). Usage: python3 shadow_fit.py <shadowtest dir> [spot ...]"""
import json, sys, os
import numpy as np

BALL_R = 25.0

def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / np.maximum(e1 - e0, 1e-6), 0, 1)
    return t * t * (3 - 2 * t)

def vpx_shadow(P, B, L, light_r, ball_r=BALL_R):
    """P: (...,3) shaded points, B: ball centre (3,), L: light pos (3,). Returns multiplier."""
    light_dir = P - L
    dist2 = (light_dir ** 2).sum(-1)
    lbr = B - L
    t = (light_dir @ lbr) / dist2
    dist = lbr - t[..., None] * light_dir
    d2 = np.sqrt((dist ** 2).sum(-1))
    smooth = light_r - light_r * t
    inside = np.clip((lbr[0] ** 2 + lbr[1] ** 2) / ball_r ** 2, 0, 1)
    f = 1.0 + inside * (-1.0 + 0.1 + 0.9 * smoothstep(ball_r - smooth, ball_r + smooth, d2))
    return np.where((t > 0) & (t < 1), f, 1.0)

def load(d, names=None):
    sm = json.load(open(os.path.join(d, "summary.json")))
    data = []
    for s in sm["spots"]:
        if names and s["name"] not in names:
            continue
        e = np.load(os.path.join(d, f"{s['name']}_empty.npy"))
        b = np.load(os.path.join(d, f"{s['name']}_ball.npy"))
        lum = lambda im: im[..., :3] @ np.array([0.2126, 0.7152, 0.0722])
        le, lb = lum(e), lum(b)
        n = e.shape[0]
        half = sm["crop"] / 2
        c = (np.arange(n) + 0.5) / sm["px_per_vpu"] - half
        X, Y = np.meshgrid(c, c)
        r = np.hypot(X, Y)
        ratio = lb / np.maximum(le, 1e-6)
        m = (le > 0.015) & (r > 30) & (r < 130) & (e[..., 3] > 0.99) & (ratio < 1.15)
        sub = 2   # every 2nd pixel is plenty
        m[::sub, :] &= True
        mm = np.zeros_like(m); mm[::sub, ::sub] = m[::sub, ::sub]
        P = np.stack([X[mm] + s["x"], Y[mm] + s["y"], np.zeros(mm.sum())], -1)
        data.append(dict(name=s["name"], x=s["x"], y=s["y"], P=P, truth=np.clip(ratio[mm], 0, 1)))
    return data

def loss(params, data):
    lx, ly, h, lr = params
    if h < 60 or lr < 0:
        return 1e9
    L = np.array([lx, ly, h])
    tot = 0
    for d in data:
        pred = vpx_shadow(d["P"], np.array([d["x"], d["y"], BALL_R]), L, lr)
        tot += np.mean((pred - d["truth"]) ** 2)
    return tot / len(data)

def nelder_mead(f, x0, step, iters=600):
    n = len(x0)
    pts = [np.array(x0, float)] + [np.array(x0, float) + np.eye(n)[i] * step[i] for i in range(n)]
    vals = [f(p) for p in pts]
    for _ in range(iters):
        o = np.argsort(vals); pts = [pts[i] for i in o]; vals = [vals[i] for i in o]
        c = np.mean(pts[:-1], 0)
        xr = c + (c - pts[-1]); fr = f(xr)
        if fr < vals[0]:
            xe = c + 2 * (c - pts[-1]); fe = f(xe)
            pts[-1], vals[-1] = (xe, fe) if fe < fr else (xr, fr)
        elif fr < vals[-2]:
            pts[-1], vals[-1] = xr, fr
        else:
            xc = c + 0.5 * (pts[-1] - c); fc = f(xc)
            if fc < vals[-1]:
                pts[-1], vals[-1] = xc, fc
            else:
                pts = [pts[0]] + [pts[0] + 0.5 * (p - pts[0]) for p in pts[1:]]
                vals = [vals[0]] + [f(p) for p in pts[1:]]
    i = int(np.argmin(vals)); return pts[i], vals[i]

if __name__ == "__main__":
    d = sys.argv[1]
    data = load(d, sys.argv[2:] or None)
    f = lambda p: loss(p, data)
    print("no shadow loss", np.mean([np.mean((1 - x["truth"]) ** 2) for x in data]))
    rng = np.random.default_rng(1)
    best = []
    for _ in range(3000):
        p = [rng.uniform(-1500, 2500), rng.uniform(-1000, 5000), rng.uniform(100, 6000), rng.uniform(0, 1500)]
        best.append((f(p), p))
    best.sort(key=lambda t: t[0])
    results = []
    for v, p in best[:8]:
        x, fx = nelder_mead(f, p, [100, 100, 200, 50])
        results.append((fx, x))
    results.sort(key=lambda t: t[0])
    for fx, x in results[:5]:
        print("loss %.5f  x %.0f  y %.0f  h %.0f  radius %.0f" % (fx, *x))
    json.dump({"loss": results[0][0], "x": results[0][1][0], "y": results[0][1][1],
               "height": results[0][1][2], "light_radius": results[0][1][3]},
              open(os.path.join(d, "fit.json"), "w"), indent=1)
