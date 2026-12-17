#!/usr/bin/env python3
"""Keep the Inkscape SVGs in svg/ 100% text: bitmaps live in svg/images/.

    unembed.py            # move every embedded (data: URI) bitmap out to
                          #   svg/images/<svg name>/ and link it instead
    unembed.py --check    # exit 1 if any SVG still embeds a bitmap

Run it after pasting or importing an image in Inkscape with "Embed" picked
(set Preferences > Imported Images to "Link" so that doesn't happen).

Each image is written with its original bytes, so renders don't change. Files
are named <layer>-<label or id>.<ext>; identical images share one file, and an
image whose bytes already exist under svg/images/<svg name>/ reuses that file.
The SVG is edited as text, only the href attribute changes, so the rest of the
file stays exactly as Inkscape wrote it. Any sodipodi:absref (an absolute path
Inkscape adds to linked images) is removed too.
"""

import argparse
import base64
import glob
import hashlib
import os
import re
import sys

from common import SVG_DIR

IMAGE_RE = re.compile(r"<image\b[^>]*>", re.S)
DATA_HREF_RE = re.compile(r'((?:xlink:)?href)="data:image/([a-z+]+);base64,([^"]*)"', re.S)
ABSREF_RE = re.compile(r'\s*sodipodi:absref="[^"]*"')
EXT = {"png": "png", "jpeg": "jpg", "jpg": "jpg", "gif": "gif", "webp": "webp", "svg+xml": "svg"}


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-") or "image"


def layer_labels(svg_text):
    """Map each <image> start offset to the label of the layer it sits in."""
    labels = {}
    stack = []
    for m in re.finditer(r"<g\b[^>]*>|</g>|<image\b", svg_text):
        tag = m.group(0)
        if tag == "</g>":
            if stack:
                stack.pop()
        elif tag.startswith("<g"):
            is_layer = 'inkscape:groupmode="layer"' in tag
            label = re.search(r'inkscape:label="([^"]*)"', tag)
            stack.append(label.group(1) if is_layer and label else None)
            if tag.endswith("/>"):
                stack.pop()
        else:
            layers = [s for s in stack if s]
            labels[m.start()] = layers[-1] if layers else ""
    return labels


def existing_files(folder):
    found = {}
    for path in glob.glob(os.path.join(folder, "*")):
        with open(path, "rb") as f:
            found.setdefault(hashlib.sha256(f.read()).hexdigest(), path)
    return found


def unembed(svg_path):
    with open(svg_path, encoding="utf-8", newline="") as f:
        text = f.read()
    doc = os.path.splitext(os.path.basename(svg_path))[0]
    folder = os.path.join(SVG_DIR, "images", doc)
    by_hash = existing_files(folder) if os.path.isdir(folder) else {}
    layers = layer_labels(text)
    out, pos, moved = [], 0, 0
    for m in IMAGE_RE.finditer(text):
        tag = m.group(0)
        data = DATA_HREF_RE.search(tag)
        if not data:
            continue
        attr, kind, payload = data.groups()
        raw = base64.b64decode(re.sub(r"&#\d+;|[^A-Za-z0-9+/=]", "", payload))
        digest = hashlib.sha256(raw).hexdigest()
        path = by_hash.get(digest)
        if path is None:
            label = re.search(r'inkscape:label="([^"]*)"', tag) or re.search(r'\bid="([^"]*)"', tag)
            stem = "-".join(filter(None, [slug(layers.get(m.start(), "")), slug(label.group(1))]))
            path = os.path.join(folder, f"{stem}.{EXT.get(kind, kind)}")
            n = 2
            while os.path.exists(path):
                path = os.path.join(folder, f"{stem}-{n}.{EXT.get(kind, kind)}")
                n += 1
            os.makedirs(folder, exist_ok=True)
            with open(path, "wb") as f:
                f.write(raw)
            by_hash[digest] = path
        href = os.path.relpath(path, os.path.dirname(svg_path)).replace(os.sep, "/")
        new_tag = tag[: data.start()] + f'{attr}="{href}"' + tag[data.end() :]
        new_tag = ABSREF_RE.sub("", new_tag)
        out.append(text[pos : m.start()] + new_tag)
        pos = m.end()
        moved += 1
    if moved:
        out.append(text[pos:])
        with open(svg_path, "w", encoding="utf-8", newline="") as f:
            f.write("".join(out))
    return moved


def embedded_count(svg_path):
    with open(svg_path, encoding="utf-8") as f:
        return sum(1 for m in IMAGE_RE.finditer(f.read()) if DATA_HREF_RE.search(m.group(0)))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true", help="only report; exit 1 if anything is embedded")
    ap.add_argument("svgs", nargs="*", help="SVG files (default: every svg/*.svg)")
    args = ap.parse_args()
    svgs = args.svgs or sorted(glob.glob(os.path.join(SVG_DIR, "*.svg")))
    bad = 0
    for svg in svgs:
        if args.check:
            n = embedded_count(svg)
            if n:
                print(f"{svg}: {n} embedded image(s); run unembed.py")
                bad += n
        else:
            n = unembed(svg)
            if n:
                print(f"{svg}: {n} image(s) moved to svg/images/")
    if args.check and bad:
        sys.exit(1)


if __name__ == "__main__":
    main()
