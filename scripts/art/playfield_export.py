#!/usr/bin/env python3
# /// script
# requires-python = ">=3.14"
# dependencies = [
#   "lxml",
#   "pillow",
# ]
# ///

import argparse
import copy
import json
import os
import shutil
import struct
import subprocess
import tempfile

from lxml import etree
from PIL import Image, ImageChops

from common import (
    APRON_ART_SIZE,
    APRON_ART_X,
    APRON_ART_Y,
    APRON_CARD_CLEARANCE,
    NS,
    PLAYFIELD_SVG,
    REPO_ROOT,
    SVG_DIR,
    TABLE_IMAGES_DIR,
    absolutize_image_hrefs,
    find_inkscape,
)

filename = PLAYFIELD_SVG
output_path = os.path.join(TABLE_IMAGES_DIR, "playfield.webp")
insert_overlay_output_path = os.path.join(TABLE_IMAGES_DIR, "playfield-insert-overlay.webp")
plastics_output_path = os.path.join(TABLE_IMAGES_DIR, "plastics.webp")
apron_output_path = os.path.join(TABLE_IMAGES_DIR, "ApronStarsHollow.webp")
instruction_card_output_path = os.path.join(TABLE_IMAGES_DIR, "InstructionCardStarsHollow.webp")
plunger_cover_output_path = os.path.join(TABLE_IMAGES_DIR, "PlungerCover.webp")
# For the modelled apron of the VLM bake (spec.yaml blender.apron), not the pack: git-ignored, like build/lightmaps
APRON_DECALS_DIR = os.path.join(REPO_ROOT, "build", "art")

parser = etree.XMLParser(huge_tree=True)
tree = etree.parse(filename, parser=parser)


def layer_id(tree, label):
    xpath = f'//svg:g[@inkscape:groupmode="layer"][@inkscape:label="{label}"]'
    matches = tree.xpath(xpath, namespaces=NS)
    if not matches:
        raise ValueError(f"no layer labeled {label!r}")
    return matches[0].get("id")


def show_only_actions(*labels):
    ids = ",".join(layer_id(tree, label) for label in labels)
    return (
        f"select-all:layers;selection-hide;"
        f"select-clear;select-by-id:{ids};selection-unhide"
    )


def inkscape(*args):
    binary = find_inkscape()
    if not binary:
        raise SystemExit("Inkscape not found")
    subprocess.run(
        [
            binary,
            *args,
        ],
        check=True,
        env={"LC_ALL": "C.utf8", "LANG": "C.utf8"},
    )


def export(actions, output_path, grain_aging=False):
    """Render the page to a PNG with Inkscape, then save it as a lossless WebP."""
    with tempfile.TemporaryDirectory() as tmp:
        png_path = os.path.join(tmp, "export.png")
        inkscape(
            filename,
            f"--actions={actions}",
            "--export-type=png",
            f"--export-filename={png_path}",
            "--export-area-page",
            "--export-overwrite",
        )
        if grain_aging:
            apply_grain_aging(png_path)
        Image.open(png_path).save(output_path, lossless=True)


def render_layer(label):
    """Render one layer over the whole page to an RGBA image."""
    with tempfile.TemporaryDirectory() as tmp:
        png_path = os.path.join(tmp, "layer.png")
        inkscape(
            filename,
            f"--actions={show_only_actions(label)}",
            "--export-type=png",
            f"--export-filename={png_path}",
            "--export-area-page",
            "--export-overwrite",
        )
        image = Image.open(png_path).convert("RGBA")
        image.load()
        return image


def knock_out(image, *covers):
    """Erase image wherever the covers are opaque."""
    alpha = image.getchannel("A")
    for cover in covers:
        alpha = ImageChops.multiply(alpha, ImageChops.invert(cover.getchannel("A")))
    image.putalpha(alpha)
    return image


def export_insert_overlay(output_path):
    """Insert outlines, stars and text, in print order.

    The overlay is laid over the finished playfield, so what should cover it has to be knocked out of it:
    bare wood carries no ink at all, and the table decals are printed over the outlines and stars (not over the text).
    The wood is the uncut one, so no outline is left on an insert where it reaches into the wood.
    """
    wood = render_layer("bare wood")
    overlay = render_layer("masks")
    overlay.alpha_composite(render_layer("insert stars"))
    knock_out(overlay, wood, render_layer("table decals"))
    overlay.alpha_composite(knock_out(render_layer("insert text"), wood))
    overlay.save(output_path, lossless=True)


def png_size(path):
    """Pixel dimensions straight out of the PNG IHDR chunk."""
    with open(path, "rb") as f:
        header = f.read(24)
    if header[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{path} is not a PNG")
    return struct.unpack(">II", header[16:24])


# Print grain (fine noise, multiplied over the art) + warm aged-clearcoat tint.
# baseFrequency is in user units, and the wrapper below uses one user unit per
# exported pixel, so the grain stays the same size no matter the export scale.
GRAIN_AGING_SVG = """<svg xmlns="http://www.w3.org/2000/svg"
     xmlns:xlink="http://www.w3.org/1999/xlink"
     width="{w}" height="{h}" viewBox="0 0 {w} {h}">
  <defs>
    <filter id="photoGrainAging" x="-5%" y="-5%" width="110%" height="110%">
      <feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves="3" seed="7" stitchTiles="stitch" result="noise"/>
      <feColorMatrix in="noise" type="matrix"
        values="0 0 0 0 0
                0 0 0 0 0
                0 0 0 0 0
                0.33 0.33 0.33 0 0" result="noiseAlpha"/>
      <feComponentTransfer in="noiseAlpha" result="grainAlpha">
        <feFuncA type="linear" slope="0.28" intercept="0"/>
      </feComponentTransfer>
      <feComposite in="grainAlpha" in2="SourceGraphic" operator="in" result="grainOnShape"/>
      <feBlend in="SourceGraphic" in2="grainOnShape" mode="multiply" result="grained"/>
      <feColorMatrix in="grained" type="matrix"
        values="1.08 0 0 0 0.04
                0 0.99 0 0 0.015
                0 0 0.82 0 -0.015
                0 0 0 1 0"/>
    </filter>
  </defs>
  <image xlink:href="{href}" x="0" y="0" width="{w}" height="{h}"
         image-rendering="optimizeQuality" filter="url(#photoGrainAging)"/>
</svg>
"""


def apply_grain_aging(png_path):
    """Re-render an exported PNG through the grain + aging filter, in place."""
    width, height = png_size(png_path)
    with tempfile.TemporaryDirectory() as tmp:
        source = os.path.join(tmp, "source.png")
        shutil.copyfile(png_path, source)
        wrapper = os.path.join(tmp, "grain.svg")
        with open(wrapper, "w") as f:
            f.write(GRAIN_AGING_SVG.format(w=width, h=height, href=source))
        inkscape(
            wrapper,
            "--export-type=png",
            f"--export-filename={png_path}",
            "--export-area-page",
            f"--export-width={width}",
            f"--export-height={height}",
            "--export-overwrite",
        )


# The apron layer holds (hidden) ApronGenericWilliams.webp (1024x1024), the
# original art, as an <image> turned 90 degrees counter-clockwise onto the page, over the square
# APRON_ART_X, APRON_ART_Y, APRON_ART_SIZE (common.py). Exporting that square
# and turning it back clockwise reproduces the texture layout VPX expects.
APRON_PIXELS = 1024
PX_PER_MM = 96 / 25.4  # --export-area takes px at 96 dpi, not document mm


def export_area(actions, area, width, height, svg=filename):
    """Render a page area (x0, y0, x1, y1 in document mm) to an RGBA image."""
    with tempfile.TemporaryDirectory() as tmp:
        raw = os.path.join(tmp, "area.png")
        inkscape(
            svg,
            *([f"--actions={actions}"] if actions else []),
            "--export-type=png",
            f"--export-filename={raw}",
            "--export-area=" + ":".join(str(v * PX_PER_MM) for v in area),
            f"--export-width={width}",
            f"--export-height={height}",
            "--export-overwrite",
        )
        image = Image.open(raw).convert("RGBA")
        image.load()
        return image


def export_apron(output_path):
    area = (APRON_ART_X, APRON_ART_Y, APRON_ART_X + APRON_ART_SIZE, APRON_ART_Y + APRON_ART_SIZE)
    art = export_area(
        show_only_actions("apron"), area, APRON_PIXELS, APRON_PIXELS
    ).transpose(Image.Transpose.ROTATE_270)
    image = Image.new("RGBA", art.size, (0, 0, 0, 255))
    image.alpha_composite(art)
    image.convert("RGB").save(output_path, lossless=True)


# The left apron card (HOW TO PLAY) is outlined by a hidden rect in the apron
# layer labeled "instruction card". The standalone card image is that same
# area of the apron layer rendered at a higher resolution, so every bit of
# card text drawn on the apron lands in both images with no second copy to
# keep in sync. Unlike the apron texture, the card is upright (not rotated),
# and its gray (the same as the "... paper" shapes in the apron layer) runs
# full-bleed under their cut corners.
INSTRUCTION_CARD_LABEL = "instruction card"
PRICE_CARD_LABEL = "price card"  # the right card (FOR AMUSEMENT ONLY)
APRON_BLACK_LABEL = "black apron"
INSTRUCTION_CARD_PIXELS_WIDE = 2048
INSTRUCTION_CARD_GRAY = (159, 159, 159, 255)  # #9f9f9f


def card_area(label):
    xpath = (
        f'//svg:g[@inkscape:groupmode="layer"][@inkscape:label="apron"]'
        f'//svg:rect[@inkscape:label="{label}"]'
    )
    matches = tree.xpath(xpath, namespaces=NS)
    if len(matches) != 1:
        raise ValueError(
            f"expected one rect labeled {label!r} in the apron "
            f"layer, found {len(matches)}"
        )
    rect = matches[0]
    for element in [rect, *rect.iterancestors()]:
        if element.get("transform"):
            raise ValueError(
                f"{label!r} rect (or a parent) has a transform; "
                "apply it (Object > Transform, or ungroup) so x/y/width/height "
                "are page coordinates"
            )
    x, y = float(rect.get("x")), float(rect.get("y"))
    w, h = float(rect.get("width")), float(rect.get("height"))
    return (x, y, x + w, y + h)


def render_card(label):
    """A card as plain text on its gray, without the cut corners."""
    area = card_area(label)
    width = INSTRUCTION_CARD_PIXELS_WIDE
    height = round(width * (area[3] - area[1]) / (area[2] - area[0]))
    black = tree.xpath(f'//svg:path[@inkscape:label="{APRON_BLACK_LABEL}"]/@id', namespaces=NS)
    actions = show_only_actions("apron")
    if black:  # or it shows in the card's cut corners
        actions += f";select-clear;select-by-id:{','.join(black)};selection-hide"
    text = export_area(actions, area, width, height)
    card = Image.new("RGBA", text.size, INSTRUCTION_CARD_GRAY)
    card.alpha_composite(text)
    return card.convert("RGB")


def export_instruction_card(output_path):
    render_card(INSTRUCTION_CARD_LABEL).save(output_path, lossless=True)


# The VLM bake models the apron (black plastic shell, cards in recesses) the way
# VPW's Spider-Man does, and needs its print upright and sharper than the 1024 px
# VPX texture: apron_print.png (the apron layer over black, cards blanked: they
# are separate images), one image per card, and apron.json with where they go
# (SVG units, y down).
APRON_PRINT_PIXELS_WIDE = 4096
APRON_PRINT_TOP = 840  # SVG y; the apron's side arms start at about 867


def export_apron_decals():
    os.makedirs(APRON_DECALS_DIR, exist_ok=True)
    root = tree.getroot()
    page_w, page_h = (float(v) for v in root.get("viewBox").split()[2:])
    area = (0, APRON_PRINT_TOP, page_w, page_h)
    scale = APRON_PRINT_PIXELS_WIDE / page_w
    size = (APRON_PRINT_PIXELS_WIDE, round((page_h - APRON_PRINT_TOP) * scale))
    image = Image.new("RGBA", size, (0, 0, 0, 255))
    image.alpha_composite(export_area(show_only_actions("apron"), area, *size))
    cards = {}
    for label, name in (
        (INSTRUCTION_CARD_LABEL, "apron_instruction_card.png"),
        (PRICE_CARD_LABEL, "apron_price_card.png"),
    ):
        x0, y0, x1, y1 = card_area(label)
        pad = APRON_CARD_CLEARANCE  # shown red in the SVG's "apron guides" layer
        box = [(x0 - pad), (y0 - pad - APRON_PRINT_TOP), (x1 + pad), (y1 + pad - APRON_PRINT_TOP)]
        box = [round(v * scale) for v in box]
        image.paste((0, 0, 0, 255), (max(box[0], 0), max(box[1], 0), min(box[2], size[0]), min(box[3], size[1])))
        render_card(label).save(os.path.join(APRON_DECALS_DIR, name))
        cards[label] = {"image": name, "area": [x0, y0, x1, y1]}
    image.convert("RGB").save(os.path.join(APRON_DECALS_DIR, "apron_print.png"))
    with open(os.path.join(APRON_DECALS_DIR, "apron.json"), "w") as f:
        json.dump({"page": [page_w, page_h], "print": {"image": "apron_print.png", "area": area}, "cards": cards}, f, indent=2)


def warn_about_cut_off_apron_art():
    """Say so if anything drawn on the apron, cards aside, reaches into the red of the "apron guides" layer."""
    with tempfile.TemporaryDirectory() as tmp:
        svg = os.path.join(tmp, "cut-off.svg")
        only_layer_svg("cut off", svg)
        area = (APRON_ART_X, APRON_PRINT_TOP, APRON_ART_X + APRON_ART_SIZE, float(tree.getroot().get("viewBox").split()[3]))
        size = [round((area[2] - area[0]) * 4), round((area[3] - area[1]) * 4)]
        red = export_area(None, area, *size, svg=svg).getchannel("A").point(lambda a: 255 if a > 90 else 0)
    art = export_area(show_only_actions("apron"), area, *size)
    r, g, b, alpha = art.split()
    ink = ImageChops.lighter(ImageChops.lighter(r, g), b).point(lambda v: 255 if v > 40 else 0)
    ink = ImageChops.multiply(ink, alpha.point(lambda a: 255 if a > 128 else 0))
    for label in (INSTRUCTION_CARD_LABEL, PRICE_CARD_LABEL):  # separate images in the bake
        x0, y0, x1, y1 = card_area(label)
        ink.paste(0, tuple(round(v * 4) for v in (x0 - area[0], y0 - area[1], x1 - area[0], y1 - area[1])))
    found = ImageChops.multiply(ink, red).getbbox()
    if found:
        x0, y0, x1, y1 = (v / 4 for v in found)
        print(
            f"WARNING: apron art is cut off between x {area[0] + x0:.1f} and {area[0] + x1:.1f}, "
            f"y {area[1] + y0:.1f} and {area[1] + y1:.1f}: see the red in the \"apron guides\" layer"
        )


# The plunger cover (VPX part Primitive4). Only the "plunger cover graphics" sublayer is art; everything else on the
# texture is added here from two bitmaps in svg/images/playfield/, laid out like the texture:
#   plunger-cover-shading.png   bevel highlights, slot rim and screw, composited over the graphics
#   plunger-cover-original.png  the original texture, for what the graphics don't cover (side faces, margins)
# The matrix takes texture pixels (on a 512 px texture, y down) to SVG units. It is Primitive4's top face: mesh UVs
# against its position on the table, which turn the art half a turn. The images in the layer use the same matrix, so if
# the part is moved or resized on the table, both need the new one.
PLUNGER_COVER_GRAPHICS_LABEL = "plunger cover graphics"
PLUNGER_COVER_SHADING = os.path.join(SVG_DIR, "images", "playfield", "plunger-cover-shading.png")
PLUNGER_COVER_ORIGINAL = os.path.join(SVG_DIR, "images", "playfield", "plunger-cover-original.png")
PLUNGER_COVER_MATRIX = (-0.24592377, 0.00075440075, 482.00254, -0.00065442007, -0.21339648, 1077.7052)
PLUNGER_COVER_AREA = (425, 970, 479, 1078)  # SVG units, a little more than the cover
PLUNGER_COVER_PIXELS = 1024  # also in starshollow/images/PlungerCover.json
# Texture columns (512 px) of the top face and of the underside, which is the top face flipped: x + 200.3, 499.4 - y
PLUNGER_COVER_TOP = (0, 221.25)
PLUNGER_COVER_UNDERSIDE = (221.25, 421.5)
PLUNGER_COVER_UNDERSIDE_FLIP = (200.3, 499.4)


def only_layer_svg(label, path):
    """Write a copy of the SVG holding just this layer (shown), wherever it is nested."""
    root = copy.deepcopy(tree.getroot())
    layer = root.xpath(f'//svg:g[@inkscape:groupmode="layer"][@inkscape:label="{label}"]', namespaces=NS)[0]
    keep = {layer, *layer.iterancestors()}
    for element in [layer, *layer.iterancestors()]:
        if element is not root:
            style = [p for p in (element.get("style") or "").split(";") if p and not p.strip().startswith("display")]
            element.set("style", ";".join([*style, "display:inline"]))
    for parent in layer.iterancestors():
        for child in list(parent):
            if child not in keep and etree.QName(child).localname not in ("defs", "namedview"):
                parent.remove(child)
    svg = etree.ElementTree(root)
    absolutize_image_hrefs(svg, SVG_DIR)
    svg.write(path, encoding="utf-8", xml_declaration=True)


def export_plunger_cover(output_path):
    layer_id(tree, PLUNGER_COVER_GRAPHICS_LABEL)  # a clear error if it was renamed
    size = PLUNGER_COVER_PIXELS
    oversample = 2
    x0, y0, x1, y1 = PLUNGER_COVER_AREA
    scale = 16  # render px per SVG unit, about the oversampled texture's density
    with tempfile.TemporaryDirectory() as tmp:
        svg = os.path.join(tmp, "plunger-cover.svg")
        only_layer_svg(PLUNGER_COVER_GRAPHICS_LABEL, svg)
        art = export_area(None, PLUNGER_COVER_AREA, (x1 - x0) * scale, (y1 - y0) * scale, svg=svg)
    page = Image.new("RGBA", art.size, (0, 0, 0, 255))  # bare black plastic where nothing is drawn
    page.alpha_composite(art)

    # Table view -> texture
    a, b, c, d, e, f = PLUNGER_COVER_MATRIX
    k = scale * 512 / (size * oversample)
    face = page.convert("RGB").transform(
        (size * oversample, size * oversample),
        Image.Transform.AFFINE,
        (a * k, b * k, (c - x0) * scale, d * k, e * k, (f - y0) * scale),
        Image.Resampling.BICUBIC,
    )
    face = face.resize((size, size), Image.Resampling.BOX).convert("RGBA")
    face.alpha_composite(Image.open(PLUNGER_COVER_SHADING).convert("RGBA").resize((size, size), Image.Resampling.LANCZOS))

    px = size / 512
    dx, dy = PLUNGER_COVER_UNDERSIDE_FLIP
    underside = face.transform(face.size, Image.Transform.AFFINE, (1, 0, -dx * px, 0, -1, dy * px), Image.Resampling.BICUBIC)

    original = Image.open(PLUNGER_COVER_ORIGINAL).convert("RGBA").resize((size, size), Image.Resampling.BICUBIC)
    result = original.convert("RGB")
    for image, columns in ((face, PLUNGER_COVER_TOP), (underside, PLUNGER_COVER_UNDERSIDE)):
        left, right = (round(v * px) for v in columns)
        result.paste(image.convert("RGB").crop((left, 0, right, size)), (left, 0))
    result.putalpha(original.getchannel("A"))
    result.save(output_path, lossless=True)


parser_cli = argparse.ArgumentParser()
parser_cli.add_argument(
    "--no-mask",
    action="store_true",
    help="export playfield.webp without clipping targets to the masks layer",
)
parser_cli.add_argument(
    "--plunger-cover-only",
    action="store_true",
    help="only export PlungerCover.webp",
)
parser_cli.add_argument(
    "--apron-only",
    action="store_true",
    help="only export the apron: ApronStarsHollow.webp, the instruction card and build/art/",
)
args = parser_cli.parse_args()


def export_apron_images():
    export_apron(apron_output_path)
    export_instruction_card(instruction_card_output_path)
    export_apron_decals()
    warn_about_cut_off_apron_art()


if args.plunger_cover_only:
    export_plunger_cover(plunger_cover_output_path)
    raise SystemExit

if args.apron_only:
    export_apron_images()
    raise SystemExit

masks_id = layer_id(tree, "masks")
targets_id = layer_id(tree, "targets")
bare_wood_id = layer_id(tree, "bare wood")
# Drop-target slots are cutouts, not inserts: solid wood in this image, so they don't cut anything
drop_target_ids = ",".join(
    tree.xpath(f'//svg:g[@id="{masks_id}"]/*[@inkscape:label="drop target"]/@id', namespaces=NS)
)

masking_actions = (
    f"select-clear;select-by-id:{drop_target_ids};delete-selection;"
    f"select-clear;select-by-id:{masks_id};duplicate;"
    f"select-clear;select-by-id:{masks_id};object-to-path;"
    f"select-clear;select-by-selector:#{masks_id} > *;path-union;"
    f"object-set-attribute:inkscape:label,masks;object-set-attribute:id,masks_path;"
    f"select-clear;select-by-id:masks_path,{targets_id},{bare_wood_id};object-set-inverse-clip"
)

# The masks cut the insert holes through "bare wood" too, so an insert that reaches into it still shows its light.
# The cutouts themselves stay solid wood here: the real holes are cut in the VLM bake.
playfield_actions = show_only_actions("bare wood", "table decals", "targets")
if not args.no_mask:
    playfield_actions = f"{masking_actions};{playfield_actions}"

export(playfield_actions, output_path, grain_aging=True)

export_insert_overlay(insert_overlay_output_path)

export(
    show_only_actions("plastics"),
    plastics_output_path,
)

export_apron_images()

export_plunger_cover(plunger_cover_output_path)
