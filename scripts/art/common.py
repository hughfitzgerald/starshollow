"""Paths, namespaces and helpers shared by the scripts in scripts/art/.

Every path is worked out from this file's location, so the scripts behave the
same whatever directory they're run from.
"""

import os
import shutil

ART_DIR = os.path.dirname(os.path.abspath(__file__))
SCRIPTS_DIR = os.path.dirname(ART_DIR)
REPO_ROOT = os.path.dirname(SCRIPTS_DIR)

SVG_DIR = os.path.join(ART_DIR, "svg")
PLAYFIELD_SVG = os.path.join(SVG_DIR, "playfield.svg")
BACKWALL_SVG = os.path.join(SVG_DIR, "backwall.svg")
CABINET_SVG = os.path.join(SVG_DIR, "cabinet.svg")

TABLE_DIR = os.path.join(REPO_ROOT, "starshollow")
TABLE_IMAGES_DIR = os.path.join(TABLE_DIR, "images")

# Intermediate lightmap renders (gitignored via build/); the cropped webps
# that the table uses are written to TABLE_IMAGES_DIR.
LIGHTMAPS_DIR = os.path.join(REPO_ROOT, "build", "lightmaps")

SVG_NS = "http://www.w3.org/2000/svg"
INK_NS = "http://www.inkscape.org/namespaces/inkscape"
XLINK_NS = "http://www.w3.org/1999/xlink"
NS = {"svg": SVG_NS, "inkscape": INK_NS}

# The apron layer of playfield.svg, in SVG units: the square that becomes ApronStarsHollow.webp, and how far round
# each card the export blanks the print for the VLM bake (the recess's rounded rim is 1.1, the bitmap's gray 0.5)
APRON_ART_X = -7.7104774
APRON_ART_Y = 841
APRON_ART_SIZE = 446.35031
APRON_CARD_CLEARANCE = 2.5

INKSCAPE_APP = "/Applications/Inkscape.app/Contents/MacOS/inkscape"


def find_inkscape(override=None):
    """The Inkscape binary: --inkscape if given, else the macOS app, else PATH."""
    if override:
        return override
    if os.path.exists(INKSCAPE_APP):
        return INKSCAPE_APP
    return shutil.which("inkscape")


def absolutize_image_hrefs(tree, base_dir):
    """Point every linked <image> at an absolute path, in place.

    The SVGs link their bitmaps relative to the SVG file (svg/images/...).
    A modified copy written to a temp folder for rendering would lose them,
    so call this on the copy before writing it anywhere else.
    """
    for image in tree.getroot().iter(f"{{{SVG_NS}}}image"):
        for attr in (f"{{{XLINK_NS}}}href", "href"):
            href = image.get(attr)
            if href and not href.startswith(("data:", "#", "/", "file:", "http:", "https:")):
                image.set(attr, os.path.normpath(os.path.join(base_dir, href)))
