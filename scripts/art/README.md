# art/

Inkscape sources for the table's printed art, and the scripts that turn them
into the images in `starshollow/images/`.

```
svg/                  Inkscape documents (plain text, no embedded bitmaps)
  playfield.svg       playfield, plastics, apron, inserts, GI glow blobs
  backwall.svg        backwall art + light glow blobs
  teamdean.svg / teamjess.svg / drop_target_beveled.svg
  images/<svg name>/  bitmaps the SVGs link to (relative xlink:href)
common.py             shared paths, namespaces, Inkscape lookup
playfield_export.py   playfield.svg -> playfield / insert overlay / plastics / apron / instruction card webps
plastics_to_svg.py    VPX plastics -> outline + fill layers in playfield.svg
gi_lightmaps_render.py  GI glow blobs -> build/lightmaps/LM_giNNN.png (then ../gi_lighting.py lightmaps)
backwall_lightmaps.py   backwall glow blobs -> build/lightmaps -> backwall flashers
set_light_radius.py   insert hole sizes in playfield.svg -> light_radius on the table's lights
unembed.py            move embedded bitmaps out to svg/images/; --check for CI / pre-commit
```

npm scripts (run from `scripts/`): `svg-to-playfield`, `plastics-to-svg`,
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
