# VLM pipeline

This folder builds a VLM-baked version of the table without touching `starshollow/`. Every decision lives in [`spec.yaml`](spec.yaml). Everything generated goes to `build/vlm/`, which git ignores.

```
starshollow/ ──1 derive──► build/vlm/src/starshollow ──► starshollow_vlm.vpx
                                                             │ 2 prep (in Blender)
                                                             ▼
                              build/vlm/starshollow_vlm.blend ──3 Batch All (you)──► "starshollow_vlm - VLM.vpx"
                                                                                         │ 4 finish
                                                                                         ▼
                                                                       build/vlm/out/starshollow  (playable)
```

| Step | Run | Checkpoint |
|---|---|---|
| 1. derive | `npm run vlm-derive` (from `scripts/`) | Read `build/vlm/derive-report.md`. Problems make the step exit with status 2. |
| 2. prep | In Blender (or via the Blender MCP): `import runpy; runpy.run_path("<repo>/scripts/vlm/vlm_blender_prep.py", init_globals={"RESOLVED": "<repo>/build/vlm/resolved.json"})` | Read `build/vlm/blender-report.md` and look at `build/vlm/preview.png` (all lights on). |
| 3. bake | Open `build/vlm/starshollow_vlm.blend` and click VLM → **Batch All** | Inspect the result with *Load Renders*. |
| 4. finish | `npm run vlm-finish` (or `npm run vlm-play` to launch it) | Read `build/vlm/finish-report.md`, then play-test. |

**Re-running.** Every step can be run again. After you change the table, run 1 → 2 → 3 → 4 again. Step 2 runs VLM *Update* against the same `.blend`, and only rebuilds what it owns:
- light collections;
- `INS.*` insert parts and their `INS.*.BT` bake targets;
- `<light>.Under` lights;
- the `VLM Playfield` material and `Playfield.Mask`;
- the `VLM Room` world.

Hand edits to anything else in the `.blend` survive.

**What each step changes.**

- **derive**, in the copy only:
  - bumper lights renamed (31-character limit);
  - insert lights set to halo 5 (they import as a point light above the insert, not through VLM's insert path);
  - `p<n>` / `p<n>off` and `PlayfieldInsertOutline` hidden;
  - the outline overlay flattened into `playfield.webp`;
  - script patched: bumper `Eval`s, `SetRoomBrightness` enabled, `VLM_Update` added to `FrameTimer`;
  - `vlm_runtime.vbs` appended.
- **prep:**
  - lights sorted into `GI` / `L` / `FL` (Split);
  - excluded lights, flasher-made lights, VR/cabinet/shadow/debug parts and movables moved to Hidden. Movables stay live VPX parts for now (`bake_movables: false`);
  - for each of the 46 inserts: the matching pinball-parts library insert (`insert_library` in the spec), unscaled and rotated into its hole, with a flat `INS.<light>.BT` bake target; a coloured POINT 2.5 mm above and a white AREA disk 24 mm below, both bound to the same VPX light. Set `insert_library: null` to fall back to bodies traced from the hole;
  - plastics, clear ramps and steel get materials appended from the reference `.blend` files (`materials` in the spec);
  - wire-ramp heights and polygonal wall side UVs corrected (see `VLM_UPSTREAM_ISSUES.md`);
  - playfield made clear over the inserts, with a camera holdout mask, so the `UnderPF` layer shows through in VPX;
  - world, render settings, camera fit, and VLM export mode `hide`;
  - on the **first import only**: PF render height 4096 at 10% render ratio, texture size 8192, 512 render and viewport samples (`initial_settings` in the spec). Raise Render Ratio to 100% in the `.blend` for the final bake; later runs leave it alone;
  - `VPX.Import.Hidden` hidden in the viewport.
- **finish:**
  - baked lights and the `LM_gi*_plastics` hand lightmaps set to `visible: false`;
  - every `LM_` part checked for a `lightmap` binding;
  - one `VLM_Add` line written per light, so its lightmaps follow GLF's colour changes. GLF drives lights by colour, and VLM's native binding only follows intensity.

**Not handled yet:**
- Movables (spinners, bumper rings, targets) aren't baked.
- GI bulb meshes are off (`gi_bulb_mesh.enabled`) until `Bulb.R555`'s origin is checked.
- Insert l31's arrow tip is clipped by Rory's hair art (hole 46.7 mm vs 49.4 mm).

## Insert holes (one-off, source art)

The playfield holes in `scripts/playfield.svg` are sized to the library inserts: hole = library top − 1.5 mm (Beat the Clock's holes are 1–2 mm smaller than its inserts). If you add or move an insert:

1. Add it to `insert_holes` in `spec.yaml` with its library part and top size.
2. `uv run scripts/vlm/resize_insert_holes.py`. It reports what it would change; add `--write` to patch only the `transform` attributes in the SVG. The report goes to `build/vlm/insert-holes-report.md`.
3. Re-export with `svg-to-playfield.py`.
4. If a hole grew, scale that insert's `p<n>` / `p<n>off` primitive `size` uniformly so it still covers the hole.

The older one-off files in this folder (`vlm_prep.py`, `vlm_rig.py`, `vlm_vpx_prep.py`, `fix_gi_flasher_insert_properties.py`, `vlm-guide-v2.md`) aren't used by the pipeline.
