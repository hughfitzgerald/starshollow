# VLM pipeline

The table is kept once, in `table/`. The VLM bake (baked lighting) adds a layer on top of it, `table-vlm/`, which is committed too:

```
table/        the table: edit this (npm run edit). Playable as it is: npm run play, npm run build-dev
table-vlm/    what the bake adds: baked meshes, lightmaps, a few materials, and
                overrides.json   fields changed on the table's own parts (mostly visible: false)
                vlm.vbs          appended to the game script: VLM's arrays, light sync, moving parts
      │
      └─ vlm_assemble.py puts it on top of table/ ──► build/vlm/out/table (generated, not committed)
                                                      npm run vlm-play, npm run build-vlm
```

**Changes to the table or the script need no bake.** Every `vlm-play` and `build-vlm` assembles again from the current `table/` and `scripts/src`: physics, new parts, sounds, the VR cabinet and script changes are in both versions. Only what the bake draws needs a new bake. Assembling lists the baked parts that changed since (`WARNING: changed since the bake`) and those that were deleted. It doesn't notice changes of a light's colour or intensity, or in `spec.yaml`.

`npm run vlm-edit` opens the generated copy: useful to look at, but changes saved there are lost.

`table-vlm/`'s meshes and lightmaps are in **Git LFS**. Install it once per computer (`git lfs install`), then `git lfs pull` if the files are missing. The non-VLM table doesn't need it.

## Baking

Every decision lives in [`spec.yaml`](spec.yaml). Working files go to `build/vlm/`, which git ignores.

```
table/ ──1 derive──► build/vlm/src/table
                           │ 2 prep (in Blender)
                           ▼
            build/vlm/starshollow_vlm.blend ──3 Batch All (you)──► "build/vlm/table - VLM"
                                                                          │ 4 finish
                                                                          ▼
                                                                    table-vlm/  (commit it)
```

| Step | Run | Checkpoint |
|---|---|---|
| 1. derive | `npm run vlm-derive` (from `scripts/`) | Read `build/vlm/derive-report.md`. |
| 2. prep | In Blender (or via the Blender MCP): `import runpy; runpy.run_path("<repo>/scripts/vlm/vlm_blender_prep.py", init_globals={"RESOLVED": "<repo>/build/vlm/resolved.json"})` | Read `build/vlm/blender-report.md` and look at `build/vlm/preview.png` (all lights on). |
| 3. bake | Open `build/vlm/starshollow_vlm.blend` and click VLM → **Batch All** | Inspect the result with *Load Renders*. |
| 4. finish | `npm run vlm-finish`, then `npm run vlm-play` | Read `build/vlm/finish-report.md`, play-test, commit `table-vlm/`. |

Everything stays a table pack, with no `.vpx` files or VPX conversions: it needs the perf-prs VLM build, which reads and writes packs.

**Finish settings only** (the `finish` section of `spec.yaml`: reflections, clear ramp brightness, tone mapper...): change them and run step 4 again, no bake. It uses the last derive and export in `build/vlm/`, so don't run derive again unless you go on to prep and export: finish stops if the two don't match.

**Script hooks.** The game script has what the layer needs, in `scripts/src/vpx/30_ZVLM_Baked_Lighting.vbs`; without the layer it does nothing. Two rules when changing the script, which finish checks: show and hide a part that has a baked version with `VLM_SetVisible part, 1` instead of `part.Visible = 1`, and if a baked moving part's object has an `_Animate` sub in the script, call its hook there (see `LeftFlipper_Animate`).

**Names.** VPX limits part names to 31 characters, and a baked part is named `LM_<collection>_<light>_<bake>`. VLM shortens longer ones by itself (`LM_FL_SomeVeryLongLightN_a1b2`), so lights can have any name VPX accepts.

**Re-running.** Every step can be run again. After you change the table, run 1 → 2 → 3 → 4 again. Step 2 runs VLM *Update* against the same `.blend`, and only rebuilds what it owns:
- light collections;
- `INS.*` insert parts and their `INS.*.BT` bake targets;
- `<light>.Under` lights;
- the `VLM Playfield` material and `Playfield.Mask`;
- the `VLM Room` world;
- library parts it placed: `LP.*`, `AS.*`, `RampStart.*` (and the `VLM.Lib.*` / `VLM.LibMesh.*` / `VLM.LibRaw.*` templates, kept with a fake user);
- the movables `MV.*` (deleted before Update, rebuilt after it).

Hand edits to anything else in the `.blend` survive.

**What each step changes.**

- **derive**, in the copy only:
  - lights on a wall or plastic (`surface_lights_to_halo`: the backwall bulbs, `SSLight`) get the surface's height folded into their halo, so VLM imports them at their real height;
  - insert lights set to halo 5 (they import as a point light above the insert, not through VLM's insert path);
  - `p<n>` / `p<n>off` and `PlayfieldInsertOutline` hidden;
  - the outline overlay flattened into `playfield.webp`;
- **prep:**
  - lights sorted into `GI` / `L` / `FL` (Split);
  - excluded lights, flasher-made lights and VR/cabinet/shadow/debug parts moved to Hidden;
  - **movables** (`movables`): 58 moving parts as `MV.*` objects in the split `Movables` collection, around a pivot whose rotation is the VPX rest value, so a script line can copy the VPX object's motion onto the baked parts. Their source visuals go to Hidden. Library parts, each fitted to the part it replaces (best rotation/mirror by shape distance, `fit`): flippers (*Flipper Williams 3"*), gate wires (*Gate Wire - W*), spinner plates (*Spinner Stern - Flap*, sized to the old plate, with the Talk Fast / Life's Short art moved onto it), bumper rings (*Bumper Ring*), standup targets (*Target Rect Thin* red, *Target Thin* white), sling arms (*PlasticTipSlingArm*) and drop targets (*Drop Target - Beveled*; `pDT3`–`8` keep the bell art, `art: map: metric`). Rollovers and the stretched sling rubbers keep the table's meshes; the five diverters are blades built by prep (below). Fast movers and the rubber states are *Hide from others*, so the static bake has no frozen shadow of them. *Static Rendering* is off on `Movables`;
  - for each of the 46 inserts: the matching pinball-parts library insert (`insert_library` in the spec), unscaled and rotated into its hole, with a flat `INS.<light>.BT` bake target; a POINT 2.5 mm above and an AREA disk 24 mm below, both bound to the same VPX light. The 38 `rgb` inserts (all but the standups, `light_roles`) are baked white (pure white lights, *White Clear* plastic) and coloured in VPX by GLF; the standups l11–l18 keep red / green plastic and a 2700 K light tinted with their VPX colour. Look-dev shows every insert in its PSC colour (`scripts/src/psc/hardware.yaml`, via `resolved.json`): after a colour change re-run derive only, then look-dev; the bake doesn't change. VPX reads colour bytes as linear, so a PSC colour looks paler than the same hex in sRGB (orange `fc7703` reads gold). Set `insert_library: null` to fall back to bodies traced from the hole;
  - **materials** (`materials` in the spec), by object name or by VPX material:
    - plastics: the earlier `.blend`'s *Plastic - Print* (decal) material and modifiers; the top is put at the VPX plastic height (`align_top`), and VLM's own bevel modifier is turned off (it broke the extrude and the print);
    - steel for untextured / `metal3` metal parts (`allow_images` keeps parts with real art, like the apron and plunger cover);
    - library *Rubber - White / Black*, the scoop's *drop hole 4*, clear Ramp001, and Ramp009 + the ombra diverter pieces in opaque glossy plastic tinted pink (`color`);
    - the clear ramp (Ramp001, see VLM-PREP-GUIDE §4.9): its own non-opaque `ClearRamp` collection (`bake_collections`: refraction probe, depth bias −500); a layer separator as its bake mask (`layer_separator`); rounded edges (`modifiers`: Weld, Bevel, smooth shading); edge glass on the edges (`edge_glass`) and a light haze on the flat areas (`haze`). `see_through` (the first try, a Transparent BSDF mix) is off;
    - a material rule remembers each object's original VPX material names, so it still matches after a run has replaced them;
  - **wire ramps** (`wire_ramps`): curves smoothed (VPX smooth flags -> auto/vector handles, resolution 24, points closer than 3 mm dropped) and given the library *Wire Ramps* geometry nodes (5/32" chrome); single-wire loops (Ramp006/010) are set to the height of the wires they continue;
  - **ramp starts** (`ramp_starts`): library *Ramp Start - 1* at the bottom of Ramp001/Ramp009, on top of the ramp lip, clear of the inserts in front; the VPX ramp helpers are hidden;
  - **library parts** (`library_parts`): a library mesh fitted, unscaled, to a VPX wall's outline (rotation + mirror by overlap): inlane metal guides (Wall5/7), plastic guides under them (Wall228/12), top lane guides (on the invisible collision boxes plastic1/2/5, Wall020; the old Primitive15/16/17/047 visuals are hidden). The metal guides' bulb holes are put over the plastic guides' (`align_holes_to`), and gi017–gi020 move into those holes (`hole_lights`);
  - **flat rails** (`flat_rails`, trial: Wall022, Wall025, Wall007): the library *Flat Rail* (1/16" aluminium, beveled, brushed ball-guide face) along the wall's centre line instead of VLM's solid 2-6 mm block; VPX keeps the wall for collision, finish hides its visual;
  - **backwall** (`translucent_panels`): frosted purple acrylic (the art's background colour, `plastic_key`) with the names and lines as back-lit ink, in `Overlay`; a white-lined light box behind it with baffles between the four characters (`light_boxes`);
  - **playfield cutouts** (`cutouts`): real holes in the baked playfield (transparent in the `VLM Playfield` material through a mask, `pf_cutouts.png`; alpha through `Playfield.Mask`), each lined with the library's wood-grain cutout (Switches/Kickers.blend, top faces dropped) in `UnderPF` over a dark backing 45 mm down: the 8 drop targets (24.4 x 11.25 mm, sized so the yellow art frame meets the wood with no black between), the 14 standup targets (the J-E-S-S, D-E-A-N and star banks share one long cutout each, `cutouts.banks`, walls `CO.bank.*`; the star bank's is L-shaped, with TRamp1 across its end), the 11 wire rollovers (*RollOver 2* stretched to each wire's own extent plus a margin, `fit_anchor`: 50.4 mm in the inlanes, 57.2 mm in the orbit/top lanes), the 3 sling arms (oval, long axis along the kick, `rot_deg: 90`), the 6 sling leaf switches (round) and Luke's diner kicker (round, placed as Kickers.blend has it relative to the Williams seat). **Sling leaf switches** (`sling_switches`): two library *Switch - Slingshot leaf switch* parts per sling arm, 25 mm either side of the arm, just behind the rubber (the side away from the posts' outer edge), 1.5 mm low so they stay under the plastic; named `LS.<arm>.a/b`. The upper sling's posts are only 51 mm apart, so its switches are 19 mm out (`offset_mm` per sling), clear of the star posts and the arm, with their round cutouts clear of the arm's oval; the table's own leaf-switch slabs there (Wall016, Wall019) are out of the bake (`exclude_objects`) and hidden in the baked table (`hide_after_bake_parts`), collision unchanged. The old circle option (`playfield_cutouts`) still works;
  - **wood round the cutouts** is printed art: the "bare wood" layer of `playfield.svg` (see `scripts/art/README.md`), 2.15 mm of maple round each hole and in the shooter lane. `ShooterFloor`, the black sheet over the lane, is invisible in the pack and out of the bake;
  - **shooter ramp** (`shooter_ramp`): `SR.ShooterRamp`, one sheet of the library's polished steel shaped like VPW's Spider-Man's: a pointed slot up the middle of the low end with the lane's wood showing through, the slope, and a flat landing with folded-down edges. The landing reaches over the orbit rail beside it (`landing_edge`), so that rail doesn't show at the end of the ramp. Slope, height and landing outline come from `Ramp008` / `Wall011`, which keep the collision and are hidden after the bake. It reflects the dark room, so it can read as nearly black: intended;
  - **painted wood** (`materials`, *painted wood*): the side and back rails and the shooter lane divider in *Wood - Painted Black 1* (Guides.blend), box-mapped so the grain runs along the rail (`uv_box`);
  - **apron** (`apron`, after VPW's Spider-Man): `pApron` and the plunger cover `Primitive4` rebuilt as moulded black plastic shells (`AP.*`) from their own outlines (`straighten` runs the apron's right edge past the drain wall Wall001, whose top showed, and `right_to` its right side over Wall78), with rounded edges and grain; the two cards sit in 3.3 mm recesses with their own images, the rest of the print is ink on the plastic. The images come from `playfield.svg`'s apron layer via `npm run svg-to-playfield` (`build/art/`): run it once in a fresh clone before prep. The VPX parts keep the collision and are hidden after the bake;
  - **assemblies** (`assemblies`): groups of library parts at an anchor from the table, keeping their library layout (parts can go to another bake collection with `collection:`, a group can be turned with `rot_deg:`): the Williams kicker cup and switch at Luke's diner kicker (`UnderPF`, turned so it kicks out at −110°; the stopper is left out, the pocket wall is behind the cup), bumpers (base, *Clear 3"* cap in the palette's Red / Yellow, socket + bulb, cap screws), flashers (dome + R89 bulb in the script's colours, palette; FL3/FL4 on the back wall; bulb recessed and light 8.7 mm up its axis as in Flashers.blend, 0.75 W), coloured bulbs (`Bulb.R555.Sleeved`, sleeve in the light's VPX colour, white 2700 K light inside (the 8 Jess / Dean sign bulbs: the light itself in its play colour, pure red / green at 0.15 W, as VPW's Spider-Man colours its bulbs' lights; `fixture.bulb_lights` `tint: play`): the skill shot upright, the 12 backwall bulbs lying down facing the panel, the 8 Jess (red) / Dean (green) sign bulbs upright and recessed into the sign tops, replacing the VPX JessBulbN / DeanBulbN (+Lit) primitives, which are hidden after the bake; `after_lights: true` places that group after `light_at_object` has moved its lights onto the signs), gate brackets (OrbitGate's shortened to 60%), a #555 bulb on every GI light;
  - missing images re-linked from the parts library (by file name, then by image name), and a check that no part has lost its VPX art (`parts missing their VPX art` in the report);
  - wire-ramp heights and polygonal wall side UVs corrected (see `VLM_UPSTREAM_ISSUES.md`);
  - playfield made clear over the inserts only (`pf_hole_mask.png`), with a camera holdout mask, so the `UnderPF` layer shows through in VPX. Other transparent art (the 8 drop-target slots, `pf_other_holes.png`) is solid and dark: clear slots showed the dropped targets underneath;
  - a light-stopping well (indirect only) around each library insert, down past its AREA light: without it the under-playfield light came out of the scoop and kicker holes;
  - insert top POINT lights not visible to transmission rays: through the clear ramp the 51 mm light sphere showed as a bright disk;
  - **material tweaks** (`material_tweaks`): Principled inputs set on library materials by name; the target and drop-target plastics are made opaque (Transmission 0.6 -> 0), as VPW tables do (Spider-Man: opaque printed plastic). Glass-like, a GI bulb 15 mm behind a standup showed through it as a blown-out pink-white face;
  - **clear ramp as VPW bakes it** (Spider-Man, 15 Dec 2026): `Ramp001` is a UV bake (`unwrapped_bake`, `collection: keep` so it stays in `ClearRamp` (the `Ramp` collection before 20 Dec 2026), no cuts) and its layer separator is a holdout for transmission rays only (`layer_separator.holdout: transmission`): in a UV bake the ray leaving the glass is a transmission ray, so what the glass would show behind it is baked black (a bake's alpha is only the surface's own), and finish draws `BM_ClearRamp` additively (`add_blend`), so black adds nothing and the edges and glints read; no refraction probe. It has its own VPX material, *VLM.ClearRamp* (`finish.materials`): its `brightness` makes the ramp's room-lit outline brighter or dimmer with `vlm-finish` alone. Test renders: `build/vlm/debug/`. Unwrapped parts keep their own material unless it reads the default UVs;
  - **ramp shells** (`ramp_shells`, 15 Dec 2026, after VPW's Spider-Man ramps): the plastic ramps Ramp001 (clear) and Ramp009 (pink) rebuilt as vacuum-formed plastic, the VPW way (a modelled ramp for the visuals, the VPX ramp kept for collision). The shell is swept along the VPX ramp's rows, so the inside (the ball path) is unchanged, with 2 mm walls and floor outward, rounded floor corners (6 / 4 mm, inside the channel, clear of the ball), a 5 mm out-turned flange on each wall top and closed ends. Where the added plastic would hit a neighbour (posts, guides, plastics, gate brackets, diverters, the mug) it gives way there, easing back along the ramp: a flange hit takes that flange off, a wall or floor hit thins that wall / floor down to 0.5 mm. The VPX ramps' visible walls are tall enough (Ramp001 62 VPU, Ramp009 70 VPU, raised 16 Dec 2026, with the ramp gates, the Jess / Dean signs and their bulbs) for the flange to run the whole length; with `full_flange` the report warns if any flange still gives way, and it lists each gate bracket's gap above the shell. A part that reaches into the channel (the lane plastics Wall009 / Wall010 through the walls, the left spinner's axle ends) is cropped 0.3 mm short of the ramp instead, and the buildings Gilmore Mansion and Luke's Diner always are (the Gazebo was moved clear of the ramp on the table instead) (`clip`): Boolean modifier `VLM.ClipRamp.<ramp>` against `VLM.RampCutter.<ramp>` (the ramp's outline with the channel filled, in `VLM Setup`), moved above any `NoExp` modifier: VLM's Meshes step stops applying modifiers at the first one named `NoExp` (the plastics' decal and bevel), so a crop after it was rendered but left out of the exported mesh. Diverter blades, gate wires and gate brackets are never cropped (`no_crop`). On the inside of a tight bend (Ramp001 before the wire ramp) the flange's outer edge would fold over itself; it is untangled and rounded instead. Runs late in prep (after the library parts, assemblies and movables it must clear exist), rebuilt every run from the VPX rows kept on the object, then the clear ramp's layer separator and unwrap are redone. Both ramps get a 0.6 mm angle bevel and face-area weighted normals (`modifiers`), as Spider-Man's parts. The report lists what each ramp gave way to. Test renders: `build/vlm/scratch/ramp_shell/`;
  - **unwrapped bakes** (`unwrapped_bake`, VLM's *Unwrapped Bake*: Cycles bakes into a `UVMap` unwrap instead of a camera render): the spinner flaps (so their back gets real texture), the 14 standup and 8 drop targets, the signs, the scoop, the flat rails FR.OrbitWall (Wall007 and Wall37 merged on 16 Dec 2026) and FR.Wall012 (the orbit's lower leg). Whatever the materials read from `UVMap` (VPX art, library UVs like the drop-target bullseye or the rail's brushed direction) moves to `ArtUV` first, with `- art` material copies that read it. `size: auto` picks a square texture with the camera's texel density at the part's place (`unwrapped_density` scales it); a part whose unwrap fills under 30% (a long bent guide) is cut every 40 mm first (`cut_mm`). The sizes are in the report;
  - world (HDRI desaturated toward its luminance, `world.hdri_saturation`), render settings (16 transparent bounces), camera fit, and VLM export mode `hide`;
  - GI baked **white** (`gi.white_bake`, VLM *RGB Led*) and coloured in VPX from GLF's colour; bake energy ÷ the luminance of the play colour (`gi.play_color_const`, read from `scripts/src` by derive) so GI is as bright as tuned. Look-dev previews it in that colour;
  - VPX's normals put back on imported primitives, which VLM's importer drops (faceted shading otherwise);
  - per-light exceptions: `gi.energy_mult`, `gi.radius_by_light`, and `insert.lightmap_gain` (brightens single inserts past Cycles' clamp; needs the add-on's `vlm_lightmap_gain`). `gi.boxed_in` reports how blocked each GI bulb is;
  - the playfield's darkest colour lifted to #111111 (`playfield.black_floor_srgb`): pure black bounces no light;
  - the speed options of the **perf-prs VLM build** (`blender.vlm_options`, scene properties) and an area of influence on each insert's AREA disk (`insert.under_aoi_radius_in`, 12 in), with AOI off for the GI and FL lights (`aoi_off`: VLM underestimates their reach, and a cropped batch left a line across the playfield). The report warns if the installed add-on lacks any of them. See VLM-PREP-GUIDE §2.5;
  - on the **first import only**: PF render height 4096 at 10% render ratio, texture size 8192, 512 render and viewport samples (`initial_settings` in the spec). Raise Render Ratio to 100% in the `.blend` for the final bake; later runs leave it alone;
  - `VPX.Import.Hidden` hidden in the viewport;
  - the file-preview thumbnail turned off for the session: on macOS/Metal the EEVEE camera thumbnail hung VLM's mid-batch save.
- **finish:**
  - what VLM's export changed (parts hidden, bakes added) and derive's own changes written as the layer;
  - baked lights, the `LM_gi*_plastics` and `LM_Light0*_backwall` hand lightmaps and every VPX visual replaced by a library part set to `visible: false` (`hide_after_bake_parts`); collision is unchanged;
  - field overrides (`part_overrides_after_bake`, and `part_overrides_regex_after_bake` by regex): `show_bracket: false` on gates whose bracket is now baked; the *Playfield Reflections* probe on `BM_Playfield` (it was on the hidden `playfield_mesh`, so the baked table had no playfield reflections); reflections on for the baked flipper bats;
  - every `LM_` part checked for a `lightmap` binding;
  - **pink ramp as a UV bake** (20 Dec 2026): `Ramp009` is in its own `PinkRamp` collection (`bake_collections.PinkRamp: {like: Parts}`, opaque and static like Parts) and an `unwrapped_bake` with `collection: keep`, so it bakes as `BM_PinkRamp`. In the Parts camera bake VLM dropped the shell faces turned away from the cabinet camera, so its walls were see-through from one side off that view. `bake_collection_renames` renames a collection kept in the `.blend` (`Ramp` -> `ClearRamp`, so the clear ramp is `BM_ClearRamp`);
  - render probes added to the pack (`render_probes`): *Ramp Refraction*, set on `BM_ClearRamp` with its depth bias (`part_overrides_regex_after_bake`);
  - one `VLM_Add` line written per light, so its lightmaps follow GLF's colour changes. GLF drives lights by colour, and VLM's native binding only follows intensity;
  - movables code: a `VLM_Mv_*` sub per moving part, called from the VPX object's `_Animate` event (through the `VLM_On_…` hooks in the game script's `LeftFlipper_Animate` / `RightFlipper_Animate`), a per-frame `VLM_MvPollSub` that copies `TransY` from the hidden target and sling-arm primitives, and every `RSling1.Visible = …` (etc.) rewritten as `VLM_SetVis BP_MV_RubR1, …`. The stretched rubbers start hidden.

**Diverters:** `LeftOrbitDiverter`, `RightOrbitDiverter`, `SkillshotDiverter`, `RampDiverter` and `RampDiverter2` are VPX flippers, which VLM doesn't import, so there is no mesh to copy. Prep builds each as a movable `blade` (`MV.Div*`) from the flipper's own pivot, length, height and surface, with the flipper's VPX material: the orbit and skillshot ones become steel like the metal wall guides, the ramp ones pink like the ramp. Finish drives them like the flipper bats (`RotZ = CurrentAngle` from `<diverter>_Animate`) and hides the VPX flippers (collision unchanged). The two orbit blades are not *Hide from others*: they bake a shadow in their closed position (the rest pose), which stays put while they are open. **Not yet baked or play-tested.**

**Movables, what's left live:** the plunger (VLM imports no plungers). The bumper skirts (`bumperdisk*`) don't move and stay in the static bake. The table has no leaf switches.

**Before the first bake with movables:** VLM's movable detection is broken (see `VLM_UPSTREAM_ISSUES.md` #14), so the bake before this step froze the flipper bats, the standup and drop targets, the right sling arm and the sling rubbers into the static `Parts` bake and hid the live ones. Use **Clear Entire Batch** before the next *Batch All*.

**Other open items:**
- Insert l31's arrow tip is clipped by Rory's hair art (hole 46.7 mm vs 49.4 mm).

## Insert holes (one-off, source art)

The playfield holes in `scripts/art/svg/playfield.svg` are sized to the library inserts: hole = library top − 1.5 mm (Beat the Clock's holes are 1–2 mm smaller than its inserts). If you add or move an insert:

1. Add it to `insert_holes` in `spec.yaml` with its library part and top size.
2. `uv run scripts/vlm/resize_insert_holes.py`. It reports what it would change; add `--write` to patch only the `transform` attributes in the SVG. The report goes to `build/vlm/insert-holes-report.md`.
3. Re-export with `scripts/art/playfield_export.py` (`npm run svg-to-playfield`).
4. If a hole grew, scale that insert's `p<n>` / `p<n>off` primitive `size` uniformly so it still covers the hole.

## Cutting an opening in a pack mesh (one-off, source art)

`cut_glb_box.py` cuts a box out of a pack `.glb` (triangles inside dropped, crossing ones clipped; existing vertices keep their bytes, new ones are appended). Reports only unless given `--write`. Used on 3 Dec 2026 to open Luke's Diner's ground floor along the ball's path from the kicker to the left orbit: the storefront under the *Williams Hardware* sign (between Wall025's tip and Wall022), then the south and west walls. Run in this order on the original mesh:

```
uv run scripts/vlm/cut_glb_box.py table/meshes/LukesDiner.glb \
    --normal 0.69 -0.73 --u -50.6 -2.3 --d 243 256 --z -1e9 26.2 --write
# then the south and west ground-floor walls the ball passes (between Wall022 and Wall025; the
# south-west corner post goes too, it stood in the exit to the left orbit):
uv run scripts/vlm/cut_glb_box.py table/meshes/LukesDiner.glb \
    --normal 0 -1 --u 72 136.5 --d 214.5 221 --z -1e9 26.2 --write
uv run scripts/vlm/cut_glb_box.py table/meshes/LukesDiner.glb \
    --normal -1 0 --u 212.5 226 --d -77.5 -72 --z -1e9 26.2 --write
```

The box is in table millimetres (Blender axes): `--normal` is the storefront's outward direction, `u` runs along it (here between its two corner posts), `d` is the depth band of the storefront wall (the porch roof starts at 257), `z` below the frieze (26.2).

The older one-off files in this folder (`vlm_prep.py`, `vlm_rig.py`, `vlm_vpx_prep.py`, `fix_gi_flasher_insert_properties.py`, `vlm-guide-v2.md`) aren't used by the pipeline.
