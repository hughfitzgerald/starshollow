# art/

Inkscape sources for the table's printed art, and the scripts that turn them
into the images in `starshollow/images/`.

```
svg/                  Inkscape documents (plain text, no embedded bitmaps)
  playfield.svg       playfield, plastics, apron, plunger cover, inserts, GI glow blobs
  backwall.svg        backwall art + light glow blobs
  cabinet.svg         VR cabinet + backbox textures, with an outline and a fill shape per part
  teamdean.svg / teamjess.svg / drop_target_beveled.svg
  images/<svg name>/  bitmaps the SVGs link to (relative xlink:href)
common.py             shared paths, namespaces, Inkscape lookup
playfield_export.py   playfield.svg -> playfield / insert overlay / plastics / apron / instruction card / plunger cover webps,
                      and build/art/ (print + cards for the VLM bake's modelled apron)
cabinet_export.py     cabinet.svg -> Pincab_Backbox.webp, Pincab_Cabinet.webp
apron_guides.py       apron edge, card cutouts and safe areas -> locked "apron guides" layer in playfield.svg
plastics_to_svg.py    VPX plastics -> outline + fill layers in playfield.svg
gi_lightmaps_render.py  GI glow blobs -> build/lightmaps/LM_giNNN.png (then ../gi_lighting.py lightmaps)
backwall_lightmaps.py   backwall glow blobs -> build/lightmaps -> backwall flashers
set_light_radius.py   insert hole sizes in playfield.svg -> light_radius on the table's lights
unembed.py            move embedded bitmaps out to svg/images/; --check for CI / pre-commit
```

npm scripts (run from `scripts/`): `svg-to-playfield`, `svg-to-cabinet`, `apron-guides`, `plastics-to-svg`,
`gi-lightmaps-init`, `gi-lightmaps-render`, `backwall-lightmaps`,
`svg-unembed`, `svg-check`.

## Keeping the SVGs text-only

In Inkscape, set **Preferences > Imported Images > Image import type** to
**Link** (and keep "relative" paths), so new images are linked rather than
embedded. Put new bitmaps in `svg/images/<svg name>/` before importing them.
If one slips in embedded anyway, `npm run svg-unembed` moves it out and
`npm run svg-check` fails while anything is still embedded.

Scripts that render a modified copy of an SVG from a temp folder must call
`common.absolutize_image_hrefs()` on the copy, or its linked images won't load.

## VR cabinet (cabinet.svg)

One page per texture, 1 SVG unit = 1 texture pixel. `npm run svg-to-cabinet` (or
`uv run art/cabinet_export.py --only backbox`) exports the top-level layers "backbox"
and "cabinet", with whatever is shown or hidden inside them. Bottom to top:

- "... original" (locked): the VPW example texture the art started from.
- "... fills": one shape per part of the mesh, with no fill yet. Pick one in Layers and
  Objects and give it a color or gradient. The shapes run 8 px past the part's edge as
  bleed, but never into a neighboring part.
- "... art": empty, for drawings. Duplicate a fill shape to clip art to a part.
- "backbox hardware" (locked): the speakers and DMD window cut out of the original, so
  they stay on top of new speaker panel art. "speaker panel art area" is the blue printed part.

"backbox outlines" and "cabinet outlines" (locked, never exported) hold the exact part
edges, taken from the UVs of `PinCab_Backbox.glb` and `PinCab_Cabinet.glb`, and labels
with the way each part is turned. Left and right are the player's. The speaker panel and
the cabinet sides lie rotated in the texture. The three coin reject buttons share one image.

## Bare wood (playfield.svg, layer "bare wood")

Unprinted maple around the cutouts and in the shooter lane, above "table
decals": a "wood grain" group (filled with the `maple_grain` pattern, so the
grain runs up the board in every shape) over a "keylines" group (the same
shapes in black with a 1-unit stroke, half of it showing). Move or resize a
shape in both groups.

- Ring width: 2 units (2.15 mm), as on the drop targets' old yellow frames;
  real playfields measure 1.6-2.3 mm. Each bank of standups has one strip round
  its one long cutout (`cutouts.banks` in `scripts/vlm/spec.yaml`). The J-E-S-S /
  D-E-A-N strips run over the letters' frames: no ink on bare wood.
- The wood is solid, with no holes drawn in it (as on Beat the Clock). The real
  holes are cut by the VLM bake (`cutouts` in `scripts/vlm/spec.yaml`), so a
  part moved there needs its wood moved here.
- Insert holes ("masks", all but its "drop target" shapes) are cut through the wood at export, so an insert that
  reaches into it still shows its light. The insert outlines, stars and text stop at the
  wood.

The overlay (`playfield-insert-overlay.webp`) is laid over the finished
playfield, so the export knocks out of it whatever should be on top: bare wood
(all of it) and "table decals" (outlines and "insert stars"; "insert text" prints over the art).

Wood texture: *Natural-Maple* from the
Blender Pinball Parts library (`pinball-parts-main/Shared/textures`,
CC BY-SA 4.0), cropped and brightened; the library's cutout liners use it too.

## Apron (playfield.svg, layers "apron" and "apron guides")

Draw in "apron". The locked "apron guides" layer over it is never exported; hide it with its eye icon to see the art bare.

- Red, "cut off": past the apron's edge, or in the band round a card (2.5 units) that the export blanks for the bake's
  card recesses. A card's own corners are cut too.
- Amber, "rounded edge": on the apron, but on the baked shell's bevel.
- Dashed green, "safe areas": left triangle, logo, right triangle. Keep art inside them.

The art on the cards is not cut by the band: each card is its own image, the size of its rect.

`npm run svg-to-playfield -- --apron-only` exports just the apron images. Every export prints a warning when something
drawn on the apron (cards aside) reaches the red.
Everything on the apron is shapes and text; the generic Williams art it started from is hidden ("original apron masked").
Colors: #5a2380 panels and #cd23be stripes, on the plunger cover too, and #d8b4ff text. The bake shows ink as bare
black plastic when its brightest channel is below about #62 (`_apron_nodes`), so #3a1846 came out nearly black.
The side rail covers the apron's first 4 units on the left: the left card and triangle start at x 10, for the same
6 units of visible margin as on the right. The black band between triangles and cards is 10.4 units (11 mm; VPW's
Spider-Man has 12).
The guides come from `pApron`, the "instruction card" and "price card" rects and `blender.apron` in
`scripts/vlm/spec.yaml`: run `npm run apron-guides` after changing any of them.

VPX's own apron (not the bake's) shows the art about 9 units nearer the player than it lies in the SVG, because of
the mesh's UVs. The guides use whichever edge is stricter.

## Plunger cover (playfield.svg, layer "plunger cover")

Shown where the cover (`Primitive4`) sits on the table. Its sublayers:

- "plunger cover graphics": the only one to edit. What runs past the cover's edge is
  cut off, and where nothing is drawn the cover is black. Keep the art between x 438 and 473:
  the apron covers what is left of that and the side rail what is right of it.
- "bevel and cutout (added by export)": locked preview of the bevel, slot rim and
  screw (`plunger-cover-shading.png`). The export lays the same bitmap over the graphics.
- "original PlungerCover art": hidden and locked, the texture the graphics were traced from.

The export turns the graphics half a turn onto the texture, adds the bevel, the slot
and screw cutouts and the side faces, and writes `PlungerCover.webp` (1024 px; the
original was 512). `npm run svg-to-playfield -- --plunger-cover-only` exports just
this image. The VLM bake's modelled cover uses the same image, so it follows at the
next prep and bake. If `Primitive4` is moved or resized on the table, its matrix in
`playfield_export.py` and on the layer's two images has to be worked out again.

## Plastics over the orbit rails

The orbit plastics (Wall39, Wall34, Wall33; inner guides Wall027, Wall010) end
flush with the orbit side of the metal guides under them, as VPW's Spider-Man's
do: the outline runs 1 VPU inside the VPX guide's face, about 0.1 mm short of the
baked rail's (Spider-Man's median: 0.2 mm short). Wall39 has shallow notches at
the two orbit gates. After changing an outline in VPX run `npm run plastics-to-svg`;
it rebuilds the fills but not the "vpx plastic halftone" sublayer, whose shapes
must be given the same `d` as the fills.
