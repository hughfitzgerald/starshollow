#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "lxml",
#   "numpy",
#   "pyyaml",
#   "pillow",
#   "scipy",
#   "scikit-image",
# ]
# ///
"""
Resize the insert holes in scripts/art/svg/playfield.svg to standard library insert sizes.

    uv run scripts/vlm/resize_insert_holes.py            # dry run: writes build/vlm/insert-holes-report.md
    uv run scripts/vlm/resize_insert_holes.py --write    # edits scripts/art/svg/playfield.svg in place (git tracked)

For every insert in spec.yaml `insert_holes.groups`:
  - measure its current hole from starshollow/images/playfield.webp (alpha), same
    tracing as vlm_derive.py: centre, orientation, long/short size;
  - find the SVG elements that belong to it with Inkscape's --query-all bounding
    boxes: the hole shape (masks layer), the outline art (targets layer) and the
    insert's text/graphics (insert text and insert stars layers) centred on the hole;
  - scale all of them about the hole centre, along the hole's own axes, so the hole
    becomes library top size - margin. One affine transform per element, prepended
    to its own transform, so nothing else about the element changes.

Afterwards re-export the images with `uv run scripts/art/playfield_export.py`
and re-run the VLM pipeline. Review in Inkscape before committing.
"""

import argparse
import csv
import json
import math
import subprocess
import sys
from pathlib import Path

import numpy as np
import yaml
from lxml import etree
from PIL import Image
from scipy import ndimage
from scipy.spatial import ConvexHull
from skimage import measure

ROOT = Path(__file__).resolve().parents[2]
SVG = ROOT / "scripts" / "art" / "svg" / "playfield.svg"
SPEC = Path(__file__).resolve().parent / "spec.yaml"
INKSCAPE = "/Applications/Inkscape.app/Contents/MacOS/inkscape"
NS = {"svg": "http://www.w3.org/2000/svg", "inkscape": "http://www.inkscape.org/namespaces/inkscape"}
LABEL = "{http://www.inkscape.org/namespaces/inkscape}label"
GROUPMODE = "{http://www.inkscape.org/namespaces/inkscape}groupmode"
VPU_MM = 0.0254 * 1.0625 / 50 * 1000     # real mm per VPX unit
DECAL_LAYERS = ("insert stars", "insert text")
ART_LAYERS = ("masks", "targets", *DECAL_LAYERS)


def die(msg):
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


# ------------------------------------------------------------------ geometry

def parse_transform(s):
    M = np.eye(3)
    if not s:
        return M
    import re
    for name, args in re.findall(r"(\w+)\s*\(([^)]*)\)", s):
        a = [float(x) for x in re.split(r"[ ,]+", args.strip()) if x]
        if name == "matrix":
            m = np.array([[a[0], a[2], a[4]], [a[1], a[3], a[5]], [0, 0, 1]])
        elif name == "translate":
            m = np.array([[1, 0, a[0]], [0, 1, a[1] if len(a) > 1 else 0], [0, 0, 1]])
        elif name == "scale":
            m = np.array([[a[0], 0, 0], [0, a[1] if len(a) > 1 else a[0], 0], [0, 0, 1]])
        elif name == "rotate":
            r = math.radians(a[0]); c, s_ = math.cos(r), math.sin(r)
            m = np.array([[c, -s_, 0], [s_, c, 0], [0, 0, 1]])
            if len(a) == 3:
                m = np.array([[1, 0, a[1]], [0, 1, a[2]], [0, 0, 1]]) @ m @ np.array([[1, 0, -a[1]], [0, 1, -a[2]], [0, 0, 1]])
        elif name == "skewX":
            m = np.array([[1, math.tan(math.radians(a[0])), 0], [0, 1, 0], [0, 0, 1]])
        elif name == "skewY":
            m = np.array([[1, 0, 0], [math.tan(math.radians(a[0])), 1, 0], [0, 0, 1]])
        else:
            die(f"unsupported transform {name}")
        M = M @ m
    return M


def fmt_matrix(M):
    return "matrix({:.9g},{:.9g},{:.9g},{:.9g},{:.9g},{:.9g})".format(M[0, 0], M[1, 0], M[0, 1], M[1, 1], M[0, 2], M[1, 2])


def parent_ctm(e):
    """User-unit CTM of e's parent (root viewBox → user units)."""
    M = np.eye(3)
    for a in reversed(list(e.iterancestors())):
        M = M @ parse_transform(a.get("transform"))
    return M


def min_rect(pts):
    hull = pts[ConvexHull(pts).vertices]
    best = None
    for i in range(len(hull)):
        e = hull[(i + 1) % len(hull)] - hull[i]
        a = math.atan2(e[1], e[0])
        c, s = math.cos(-a), math.sin(-a)
        rot = hull @ np.array([[c, -s], [s, c]]).T
        w, h = np.ptp(rot[:, 0]), np.ptp(rot[:, 1])
        if best is None or w * h < best[0]:
            ctr_rot = np.array([(rot[:, 0].min() + rot[:, 0].max()) / 2, (rot[:, 1].min() + rot[:, 1].max()) / 2])
            c2, s2 = math.cos(a), math.sin(a)
            ctr = np.array([[c2, -s2], [s2, c2]]) @ ctr_rot
            best = (w * h, w, h, a, ctr)
    _, w, h, a, ctr = best
    if w < h:                                   # angle = direction of the long side
        w, h, a = h, w, a + math.pi / 2
    return w, h, a, ctr


# ------------------------------------------------------------------ holes from the playfield image

def trace_holes(pack, table, lights):
    side = json.load(open(pack / "images" / f"{table['image']}.json"))
    img = next(p for p in (pack / "images").glob(f"{table['image']}.*") if p.suffix != ".json")
    A = np.array(Image.open(img).convert("RGBA").getchannel("A"))
    H, W = A.shape
    tw, th = table["right"] - table["left"], table["bottom"] - table["top"]
    lab, _ = ndimage.label(A < 128)
    holes = {}
    for name, c in lights.items():
        px, py = int((c["x"] - table["left"]) / tw * W), int((c["y"] - table["top"]) / th * H)
        r = lab[py, px]
        if r == 0:
            die(f"{name}: no hole at its centre in {img.name}")
        mask = ndimage.binary_fill_holes(lab == r)
        cs = measure.find_contours(ndimage.gaussian_filter(np.pad(mask, 2).astype(float), 1.0), 0.5)
        cs.sort(key=len, reverse=True)
        pts = np.array([(col - 2 + 0.5, row - 2 + 0.5) for row, col in cs[0]])   # image px (x right, y down)
        w, h, a, ctr = min_rect(pts)
        holes[name] = {"center_px": ctr, "angle": a, "long_px": w, "short_px": h,
                       "mm_per_px": tw / W * VPU_MM, "size_mm": (w * tw / W * VPU_MM, h * tw / W * VPU_MM)}
    return holes, (W, H)


# ------------------------------------------------------------------ main

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", action="store_true")
    a = ap.parse_args()

    spec = yaml.safe_load(SPEC.read_text())
    cfg = spec["insert_holes"]
    pack = ROOT / spec["pack"]
    table = json.load(open(pack / "table.json"))
    lights = {}
    for p in (pack / "parts").glob("*.json"):
        d = json.load(open(p))
        if d.get("$type") == "light":
            lights[d.get("name", p.stem)] = d["center"]
    wanted = {n: g for g in cfg["groups"] for n in g["inserts"]}
    missing = [n for n in wanted if n not in lights]
    if missing:
        die("unknown insert lights: " + ", ".join(missing))
    holes, (W, H) = trace_holes(pack, table, {n: lights[n] for n in wanted})

    tree = etree.parse(str(SVG), etree.XMLParser(huge_tree=True))
    root = tree.getroot()
    vb = [float(x) for x in root.get("viewBox").split()]
    k = W / vb[2]                               # page px per user unit (export is 1 px per image px)
    if abs(H / vb[3] - k) / k > 0.01:
        die("SVG page and playfield image aspect ratios differ")

    q = subprocess.run([INKSCAPE, "--query-all", str(SVG)], capture_output=True, text=True,
                       env={"LC_ALL": "C.utf8", "LANG": "C.utf8"})
    if q.returncode != 0:
        die("inkscape --query-all failed")
    bbox = {r[0]: [float(v) for v in r[1:5]] for r in csv.reader(q.stdout.splitlines()) if len(r) == 5}
    byid = {e.get("id"): e for e in root.iter() if isinstance(e.tag, str) and e.get("id")}

    def layer_of(e):
        names = [x.get(LABEL) for x in e.iterancestors() if x.get(GROUPMODE) == "layer"]
        return names[-1] if names else None     # top-level layer

    claimed = {}
    plan = []
    for name, g in wanted.items():
        h = holes[name]
        cx, cy = h["center_px"]
        size = max(h["long_px"], h["short_px"])
        els = []
        for i, (x, y, bw, bh) in bbox.items():
            e = byid.get(i)
            if e is None or e.get(GROUPMODE) == "layer" or etree.QName(e).localname in ("tspan", "svg", "defs"):
                continue
            lay = layer_of(e)
            if lay not in ART_LAYERS:
                continue
            ex, ey = x + bw / 2, y + bh / 2
            lo, hi = (0.5, 2.2) if lay not in DECAL_LAYERS else (0.15, 2.5)   # insert decals can surround a small insert
            if abs(ex - cx) < max(6, 0.2 * size) and abs(ey - cy) < max(6, 0.2 * size) and lo * size < max(bw, bh) < hi * size:
                # skip elements nested inside another matched element (transform the outer one only)
                els.append(e)
        ids = {e.get("id") for e in els}
        els = [e for e in els if not any(p.get("id") in ids for p in e.iterancestors())]
        for e in els:
            if e.get("id") in claimed:
                die(f"element {e.get('id')} matches both {claimed[e.get('id')]} and {name}")
            claimed[e.get("id")] = name
        if not any(layer_of(e) == "masks" for e in els):
            die(f"{name}: no hole shape found in the masks layer")
        margin = cfg.get("margin_mm", 1.5)
        tl, ts = g["top_mm"][0] - margin, g["top_mm"][1] - margin
        cl, cs_ = h["size_mm"]
        round_shape = abs(g["top_mm"][0] - g["top_mm"][1]) < 0.01
        sl, ss = (tl / cl, ts / cs_) if not round_shape else ((tl / cl + ts / cs_) / 2,) * 2
        plan.append((name, g["library"], (cl, cs_), (tl, ts), (sl, ss), els))

    # report
    lines = ["# Insert holes resize plan", "",
             f"Margin: hole = library top - {cfg.get('margin_mm', 1.5)} mm. Sizes in real mm (long × short).", "",
             "| insert | library part | hole now | new hole | scale | elements (layer: id) |", "|---|---|---|---|---|---|"]
    for name, lib, cur, new, sc, els in plan:
        lines.append(f"| {name} | {lib} | {cur[0]:.1f} × {cur[1]:.1f} | {new[0]:.1f} × {new[1]:.1f} | {sc[0]:.3f} × {sc[1]:.3f} | "
                     + ", ".join(f"{layer_of(e)}: {e.get('id')}" + (f" ({e.get(LABEL)})" if e.get(LABEL) else "") for e in els) + " |")
    rep = ROOT / "build" / "vlm" / "insert-holes-report.md"
    rep.parent.mkdir(parents=True, exist_ok=True)
    rep.write_text("\n".join(lines) + "\n")
    print(f"report: {rep.relative_to(ROOT)}")

    if not a.write:
        print("dry run (pass --write to edit playfield.svg)")
        return

    new_tf = {}
    K = np.diag([k, k, 1.0])
    Kinv = np.linalg.inv(K)
    for name, lib, cur, new, (sl, ss), els in plan:
        h = holes[name]
        cx, cy = h["center_px"]; ang = h["angle"]
        c, s = math.cos(ang), math.sin(ang)
        Rm = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
        T = np.array([[1, 0, cx], [0, 1, cy], [0, 0, 1]])
        A_px = T @ Rm @ np.diag([sl, ss, 1]) @ Rm.T @ np.linalg.inv(T)
        su = min(sl, ss)                                   # text: uniform, so letters aren't squashed
        A_txt = Kinv @ (T @ np.diag([su, su, 1]) @ np.linalg.inv(T)) @ K
        A_user = Kinv @ A_px @ K
        for e in els:
            A = A_txt if etree.QName(e).localname == "text" else A_user
            P = parent_ctm(e)
            local = np.linalg.inv(P) @ A @ P
            new_tf[e.get("id")] = fmt_matrix(local @ parse_transform(e.get("transform")))
    # Patch the raw text (only the transform attribute of each element), so the rest of
    # Inkscape's file - formatting, attribute order - is untouched and the git diff stays small.
    import re
    raw = SVG.read_text(encoding="utf-8")
    for eid, tf in new_tf.items():
        hits = [m.start() for m in re.finditer(r'\bid="' + re.escape(eid) + '"', raw)]
        if len(hits) != 1:
            die(f"id {eid}: found {len(hits)} times in the raw SVG")
        start = raw.rfind("<", 0, hits[0])
        end = raw.find(">", hits[0])
        tag = raw[start:end]
        m = re.search(r'(\s)transform="[^"]*"', tag)
        if m:
            tag = tag[:m.start()] + f'{m.group(1)}transform="{tf}"' + tag[m.end():]
        else:
            nm = re.match(r"<[\w:]+", tag)
            indent = re.search(r"\n(\s+)\S", tag)
            sep = "\n" + indent.group(1) if indent else " "
            tag = tag[:nm.end()] + f'{sep}transform="{tf}"' + tag[nm.end():]
        raw = raw[:start] + tag + raw[end:]
    SVG.write_text(raw, encoding="utf-8")
    print(f"edited {SVG.relative_to(ROOT)}: {sum(len(p[5]) for p in plan)} elements in {len(plan)} inserts")


if __name__ == "__main__":
    main()
