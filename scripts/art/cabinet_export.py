#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "lxml",
#   "pillow",
# ]
# ///
"""Export the VR cabinet textures from cabinet.svg to starshollow/images/.

    cabinet_export.py                     # both textures
    cabinet_export.py --only backbox      # or: --only cabinet

cabinet.svg holds one page and one top-level layer per texture, at one SVG
unit per texture pixel. Everything inside the layer is exported as it is shown
or hidden in Inkscape; the "... outlines" layers are guides and never are.
"""

import argparse
import os
import subprocess
import tempfile

from lxml import etree
from PIL import Image

from common import CABINET_SVG, NS, SVG_DIR, TABLE_IMAGES_DIR, XLINK_NS, find_inkscape

# layer label: (image name, page area x0, y0, x1, y1). Moving a page in Inkscape means changing it here.
TEXTURES = {
    "backbox": ("Pincab_Backbox.webp", (0, 0, 2048, 4096)),
    "cabinet": ("Pincab_Cabinet.webp", (2304, 0, 4352, 2048)),
}


def layer_id(tree, label):
    matches = tree.xpath(
        f'/svg:svg/svg:g[@inkscape:groupmode="layer"][@inkscape:label="{label}"]', namespaces=NS
    )
    if len(matches) != 1:
        raise SystemExit(f"expected one top-level layer labeled {label!r}, found {len(matches)}")
    return matches[0].get("id")


def check_links(tree):
    """Inkscape draws a placeholder for a missing linked image and carries on, so look first."""
    for image in tree.iter(f"{{{NS['svg']}}}image"):
        href = image.get(f"{{{XLINK_NS}}}href") or image.get("href") or ""
        if ":" not in href and not os.path.exists(os.path.join(SVG_DIR, href)):
            raise SystemExit(f"linked image not found: {href}")


def export(inkscape, layer, area, output_path):
    x0, y0, x1, y1 = area
    size = (x1 - x0, y1 - y0)
    with tempfile.TemporaryDirectory() as tmp:
        png_path = os.path.join(tmp, "export.png")
        subprocess.run(
            [
                inkscape,
                CABINET_SVG,
                "--actions=select-all:layers;selection-hide;"
                f"select-clear;select-by-id:{layer};selection-unhide",
                "--export-type=png",
                f"--export-filename={png_path}",
                "--export-area=" + ":".join(str(v) for v in area),
                f"--export-width={size[0]}",
                f"--export-height={size[1]}",
                "--export-overwrite",
            ],
            check=True,
            env={"LC_ALL": "C.utf8", "LANG": "C.utf8"},
        )
        art = Image.open(png_path).convert("RGBA")
    if art.size != size:
        raise SystemExit(f"{layer}: Inkscape rendered {art.size}, expected {size}")
    # the parts are opaque: anything left uncovered comes out black
    image = Image.new("RGBA", size, (0, 0, 0, 255))
    image.alpha_composite(art)
    image.convert("RGB").save(output_path, lossless=True)
    print(f"wrote {output_path}")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--only", choices=TEXTURES, help="export just this texture")
    args = parser.parse_args()

    inkscape = find_inkscape()
    if not inkscape:
        raise SystemExit("Inkscape not found")
    tree = etree.parse(CABINET_SVG, parser=etree.XMLParser(huge_tree=True))
    check_links(tree)
    for label in [args.only] if args.only else TEXTURES:
        name, area = TEXTURES[label]
        export(inkscape, layer_id(tree, label), area, os.path.join(TABLE_IMAGES_DIR, name))


if __name__ == "__main__":
    main()
