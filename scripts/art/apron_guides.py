#!/usr/bin/env python3
# /// script
# requires-python = ">=3.13"
# dependencies = [
#   "lxml",
#   "pyyaml",
#   "shapely",
# ]
# ///
"""Redraw the "apron guides" layer of playfield.svg: what of the apron art survives, and what gets cut off.

  * "cut off" (red): past the apron's edge, or in the band round a card that playfield_export.py blanks for the
    VLM bake's card recesses (and the cards' own cut corners).
  * "rounded edge" (amber): on the apron, but on the baked shell's bevel, so it bends away.
  * "safe areas" (dashed green): left triangle, logo, right triangle, each SAFE_MARGIN inside all of that.

The edge comes from pApron's mesh, and is the stricter of the two ways the art gets onto it: the VLM bake prints it
where it lies in the SVG, while VPX's own apron takes it through the mesh UVs, which put it about 9 units nearer the
player. The cards come from the "instruction card" and "price card" rects, bevel and cut corners from scripts/vlm/spec.yaml.

Run it (`npm run apron-guides`) after moving a card rect, or changing pApron or the spec's apron. The layer is
locked, never exported, and replaced wholesale; the rest of the file is left byte for byte untouched.
"""

import json
import math
import os
import re
import struct

import yaml
from lxml import etree
from shapely import unary_union
from shapely.geometry import LineString, Polygon, box

from common import APRON_ART_SIZE, APRON_ART_X, APRON_ART_Y, APRON_CARD_CLEARANCE, NS, PLAYFIELD_SVG, SCRIPTS_DIR, TABLE_DIR

LAYER_ID = "layer_apron_guides"
CARDS = ("instruction card", "price card")
SAFE_MARGIN = 1  # SVG units
OUTSIDE = 12  # how far past the apron's edge the red goes
VPU_M = 0.53975e-3  # metres in a VPX unit; pack meshes are in metres


def load_json(*path):
    with open(os.path.join(TABLE_DIR, *path)) as f:
        return json.load(f)


def read_mesh(path):
    """Positions, UVs and triangles of a one-primitive .glb."""
    with open(path, "rb") as f:
        data = f.read()
    length = struct.unpack_from("<I", data, 12)[0]
    gltf, blob = json.loads(data[20 : 20 + length]), data[28 + length :]
    primitive = gltf["meshes"][0]["primitives"][0]

    def accessor(index):
        a = gltf["accessors"][index]
        view = gltf["bufferViews"][a["bufferView"]]
        fmt = "<" + {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]] * {5126: "f", 5123: "H", 5125: "I"}[a["componentType"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        return list(struct.iter_unpack(fmt, blob[start : start + a["count"] * struct.calcsize(fmt)]))

    indices = [i for (i,) in accessor(primitive["indices"])]
    attributes = primitive["attributes"]
    return accessor(attributes["POSITION"]), accessor(attributes["TEXCOORD_0"]), list(zip(*[iter(indices)] * 3))


def straighten(shape, a, b):
    """As _straighten in vlm_blender_prep.py: a straight edge between the outline points nearest a and b."""
    loop = list(shape.exterior.coords)[:-1]
    i, j = sorted(min(range(len(loop)), key=lambda k: math.dist(loop[k], p)) for p in (a, b))
    inner, outer = loop[i : j + 1], loop[j:] + loop[: i + 1]
    return Polygon(outer if LineString(inner).length < LineString(outer).length else inner)


def apron_outlines(page_w, page_h):
    """The apron's top in SVG units: where it lies on the table, and where its UVs take the art from."""
    part, table = load_json("parts", "pApron.json"), load_json("table.json")
    turned = {k: v for k, v in part.items() if re.match(r"prim_(rot|trans)", k) and v}
    if turned != {"prim_rot1_x": 90.0}:
        raise SystemExit(f"pApron is no longer just turned 90 degrees about x: {turned}")
    size, pos = part["size"], part["position"]
    points, uvs, faces = read_mesh(os.path.join(TABLE_DIR, part["mesh"]))
    to_x, to_y = page_w / (table["right"] - table["left"]), page_h / (table["bottom"] - table["top"])
    on_table = [
        ((x * size["x"] / VPU_M + pos["x"] - table["left"]) * to_x, (-y * size["y"] / VPU_M + pos["y"] - table["top"]) * to_y)
        for x, y, _ in points
    ]
    # playfield_export.py turns the art a quarter clockwise onto the texture; the .glb's v is flipped
    in_art = [(APRON_ART_X + (1 - v) * APRON_ART_SIZE, APRON_ART_Y + (1 - u) * APRON_ART_SIZE) for u, v in uvs]
    height = [z * size["z"] / VPU_M for _, _, z in points]
    top = [f for f in faces if all(height[i] > max(height) - 1.5 for i in f)]
    table_top, art_top = (unary_union([Polygon([p[i] for i in f]).buffer(1e-3) for f in top]) for p in (on_table, in_art))
    if edge := apron_shell().get("straighten"):  # the baked shell only
        table_top = straighten(table_top, *[((x - table["left"]) * to_x, (y - table["top"]) * to_y) for x, y in edge])
    return [table_top.simplify(0.05), art_top.simplify(0.05)]


def card_rects(root):
    rects = {}
    for label in CARDS:
        rect = root.xpath(f'//svg:g[@inkscape:label="apron"]//svg:rect[@inkscape:label="{label}"]', namespaces=NS)[0]
        x, y, w, h = (float(rect.get(k)) for k in ("x", "y", "width", "height"))
        rects[label] = box(x, y, x + w, y + h)
    return rects


def cut_corners(rect, c):
    x0, y0, x1, y1 = rect.bounds
    return Polygon([(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)])


def path_d(shape):
    polygons = [g for g in getattr(shape, "geoms", [shape]) if g.geom_type == "Polygon"]
    rings = [r for p in polygons for r in (p.exterior, *p.interiors)]
    return " ".join("M " + " L ".join(f"{x:.3f},{y:.3f}" for x, y in r.coords[:-1]) + " Z" for r in rings)


def apron_spec():
    with open(os.path.join(SCRIPTS_DIR, "vlm", "spec.yaml")) as f:
        return yaml.safe_load(f)["blender"]["apron"]


def apron_shell():
    return next(s for s in apron_spec()["shells"] if s["part"] == "pApron")


def build_layer(root):
    page_w, page_h = (float(v) for v in root.get("viewBox").split()[2:])
    spec = apron_spec()
    mm = page_w / ((load_json("table.json")["right"] - load_json("table.json")["left"]) * VPU_M * 1000)
    bevel = apron_shell()["bevel_mm"] * mm
    on_table, in_art = apron_outlines(page_w, page_h)
    apron = on_table.intersection(in_art)
    flat = apron.buffer(-bevel)

    cards = card_rects(root)
    blanked = {k: r.buffer(APRON_CARD_CLEARANCE, join_style="mitre") for k, r in cards.items()}
    bands = unary_union([blanked[k].difference(cut_corners(r, spec["card_corner_mm"] * mm)) for k, r in cards.items()])
    cut = unary_union([apron.buffer(OUTSIDE).difference(apron), bands])

    safe = flat.buffer(-SAFE_MARGIN).difference(unary_union([b.buffer(SAFE_MARGIN, join_style="mitre") for b in blanked.values()]))
    left, right = (blanked[k].bounds for k in CARDS)
    middle = (left[2] + right[0]) / 2
    areas = {
        "safe: left triangle": safe.intersection(box(-50, 0, middle, left[1] - SAFE_MARGIN)),
        "safe: logo": safe.intersection(box(left[2], 0, right[0], min(left[3], right[3]) - SAFE_MARGIN)),
        "safe: right triangle": safe.intersection(box(middle, 0, page_w, right[1] - SAFE_MARGIN)),
    }
    if any(a.geom_type != "Polygon" for a in areas.values()):
        raise SystemExit("a safe area is empty or in pieces: check the card rects")

    def path(label, shape, style):
        return f'<path\n       inkscape:label="{label}"\n       style="{style}"\n       d="{path_d(shape)}" />'

    def layer(suffix, label, content):
        return (
            f'<g\n     inkscape:groupmode="layer"\n     id="{LAYER_ID}_{suffix}"\n     inkscape:label="{label}"\n'
            f'     style="display:inline">{content}</g>'
        )

    green = "fill:none;stroke:#00ff66;stroke-width:0.5;stroke-dasharray:2.5,1.25;stroke-opacity:1"
    return (
        f'<g\n   inkscape:groupmode="layer"\n   id="{LAYER_ID}"\n   inkscape:label="apron guides"\n'
        '   sodipodi:insensitive="true"\n   style="display:inline">'
        + layer("cut", "cut off", path("cut off", cut, "fill:#ff0033;fill-opacity:0.45;fill-rule:evenodd;stroke:none"))
        + layer("bevel", "rounded edge", path("rounded edge", apron.difference(flat), "fill:#ffaa00;fill-opacity:0.6;fill-rule:evenodd;stroke:none"))
        + layer("safe", "safe areas", "".join(path(k, a, green) for k, a in areas.items()))
        + "</g>"
    ), areas


def main():
    with open(PLAYFIELD_SVG, encoding="utf-8", newline="") as f:
        text = f.read()
    root = etree.fromstring(text.encode(), etree.XMLParser(huge_tree=True))
    layer, areas = build_layer(root)

    old = text.find(f'id="{LAYER_ID}"')
    if old >= 0:
        start, depth = text.rindex("<g", 0, old), 0
        for tag in re.finditer(r"<g\b[^>]*?(/?)>|</g>", text[start:]):
            depth += -1 if tag[0] == "</g>" else (0 if tag[1] else 1)
            if depth == 0:
                break
        end = start + tag.end()
    else:
        start = end = text.rindex("</svg>")
    text = text[:start] + layer + text[end:]
    etree.fromstring(text.encode(), etree.XMLParser(huge_tree=True))
    with open(PLAYFIELD_SVG, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    for label, area in areas.items():
        x0, y0, x1, y1 = area.bounds
        print(f"{label}: x {x0:.1f} to {x1:.1f}, y {y0:.1f} to {y1:.1f}")


if __name__ == "__main__":
    main()
