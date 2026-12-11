#!/usr/bin/env python3
"""Set the VPX 10.9 'Light Radius' (light_radius) on every light in the pack.

VPX 10.9 added a per-light radius of the light-emitting surface. It sets the
size of the light's reflection on the ball and the softness of its raytraced
ball shadows (see vpinball docs/Upgrading Table 10.9.0.md, "Light radius").
Lights saved without it follow 0.45 x the bulb mesh size, which is 9 for every
light here (mesh_radius 20). Writing it explicitly stops it changing silently
if a mesh size changes.

Inserts get the radius of their hole in playfield.svg (the "masks" layer):
half the diameter for round inserts, the radius of a disc of the same area for
the others. Each insert light is matched to the nearest hole. Re-run this after
moving or resizing inserts.

Needs: pip install svgelements
Usage: python3 scripts/set_light_radius.py [--dry-run]
"""
import argparse
import glob
import json
import math
import os
import re
import xml.etree.ElementTree as ET

from svgelements import SVG, Path

HERE = os.path.dirname(os.path.abspath(__file__))
SVG_PATH = os.path.join(HERE, "playfield.svg")
PARTS = os.path.join(HERE, "..", "starshollow", "parts")
TABLE_JSON = os.path.join(HERE, "..", "starshollow", "table.json")

INKSCAPE_LABEL = "{http://www.inkscape.org/namespaces/inkscape}label"
MAX_MATCH_DIST = 25.0  # VPU between a light and its hole's bounding-box centre

# Lights that are not inserts, by name (exact) or layer.
GI_RADIUS = 9.0          # ~10 mm wedge bulb (#555 / #47): the 0.45 x mesh default, made explicit
FLASHER_RADIUS = 25.0    # playfield flasher domes: the whole dome glows
BUMPER_CAP_RADIUS = 20.0 # the lit bumper cap
DEFAULT_RADIUS = 9.0     # everything else (signs, backglass lights, bumper base lights)

PLAYFIELD_FLASHERS = {"FL1", "FL2", "FL3", "FL4", "FL5"}
BUMPER_CAP_LIGHTS = {"bumpersmalllight1", "bumpersmalllight5"}


def svg_layer_ids(path, label):
    root = ET.parse(path).getroot()
    layer = next(e for e in root.iter() if e.get(INKSCAPE_LABEL) == label and e.tag.endswith("}g"))
    return [c.get("id") for c in layer]


def polygon_area(pts):
    a = 0.0
    for p, q in zip(pts, pts[1:] + pts[:1]):
        a += p.x * q.y - q.x * p.y
    return abs(a) / 2


def insert_holes():
    table = json.load(open(TABLE_JSON))
    svg = SVG.parse(SVG_PATH, reify=True, ppi=25.4)  # user units = mm
    scale = (table["right"] - table["left"]) / svg.width  # VPU per SVG mm
    holes = []
    for eid in svg_layer_ids(SVG_PATH, "masks"):
        el = svg.get_element_by_id(eid)
        if el is None:
            continue
        x0, y0, x1, y1 = el.bbox()
        w = (x1 - x0) * scale
        if el.__class__.__name__ in ("Circle", "Ellipse"):
            r = w / 2
        else:
            path = Path(el)
            path.approximate_arcs_with_cubics()
            area = 0.0
            for sub in path.as_subpaths():
                pts = []
                for seg in Path(sub):
                    if seg.__class__.__name__ == "Move":
                        continue
                    pts += [seg.point(k / 60) for k in range(60)]
                area += polygon_area(pts)
            r = math.sqrt(area / math.pi) * scale
        holes.append(dict(id=eid, x=(x0 + x1) / 2 * scale, y=(y0 + y1) / 2 * scale, r=r))
    return holes


def radius_for(name, light, holes):
    layer = light.get("named_layer")
    if layer == "Insert_Lights":
        x, y = light["center"]["x"], light["center"]["y"]
        hole = min(holes, key=lambda h: (h["x"] - x) ** 2 + (h["y"] - y) ** 2)
        dist = math.hypot(hole["x"] - x, hole["y"] - y)
        if dist > MAX_MATCH_DIST:
            raise SystemExit(f"{name}: nearest insert hole {hole['id']} is {dist:.1f} VPU away")
        return round(hole["r"] * 2) / 2, hole["id"]
    if layer == "GI_Layer":
        return GI_RADIUS, "GI"
    if name in PLAYFIELD_FLASHERS:
        return FLASHER_RADIUS, "flasher dome"
    if name in BUMPER_CAP_LIGHTS:
        return BUMPER_CAP_RADIUS, "bumper cap"
    return DEFAULT_RADIUS, "default"


def set_light_radius(raw, value):
    """Add or update the top-level "light_radius" line, keeping the file's formatting."""
    line = f'  "light_radius": {value!r},\n'
    if re.search(r'^  "light_radius": .*\n', raw, re.M):
        return re.sub(r'^  "light_radius": .*\n', line, raw, count=1, flags=re.M)
    m = re.search(r'^  "radius": .*\n', raw, re.M)
    if not m:
        raise ValueError("no top-level radius line")
    return raw[: m.start()] + line + raw[m.start():]  # VPX writes it just before "radius"


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()
    holes = insert_holes()
    changed = 0
    for f in sorted(glob.glob(os.path.join(PARTS, "*.json"))):
        with open(f, encoding="utf-8", newline="") as fh:
            raw = fh.read()
        light = json.loads(raw)
        if light.get("$type") != "light":
            continue
        name = os.path.splitext(os.path.basename(f))[0]
        value, why = radius_for(name, light, holes)
        print(f"{name:24s} {value:5.1f}  {why}")
        new = set_light_radius(raw, float(value))
        json.loads(new)  # still valid JSON
        if new != raw:
            changed += 1
            if not args.dry_run:
                with open(f, "w", encoding="utf-8", newline="") as fh:
                    fh.write(new)
    print(f"{changed} light(s) {'would change' if args.dry_run else 'changed'}")


if __name__ == "__main__":
    main()
