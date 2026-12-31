# VPX Light Mapper: issues found (for upstream PRs)

A running list of problems in `vbousquet/vpx_lightmapper` found while baking Stars Hollow. Each entry gives what goes wrong, the code involved, how the pipeline here works around it, and the likely fix.

Checked against `vpx_lightmapper` @ `7c3ca5e` (add-on 3.0.21) and `vpinball` @ `1a2196c`. Status: **workaround** = handled in `scripts/vlm/`; **open** = noted, not handled.

| # | Area | Issue | Status |
|---|---|---|---|
| 1 | Import: wire ramps | Wires at the wrong heights | workaround |
| 2 | Import: walls | Side-image texture coordinates start at the wrong drag point | workaround (straight walls only) |
| 3 | Import: transparency | Material lookup in `is_active()` isn't case-folded, so transparent ramps and primitives land in the opaque collection | workaround (per object) |
| 4 | Import: lights | Bulb lights ignore `surface` height | open (lights excluded) |
| 5 | Import: lights | Backglass lights imported onto the playfield | workaround |
| 6 | Import: update | Locked or split lights still have their data replaced on Update | workaround |
| 7 | Import: inserts | Translucency map needs a 3D viewport | workaround |
| 8 | Render: AOI | Area lights get no area-of-influence cropping | open |
| 9 | Render: RGB | `is_rgb_led` is read from the first light of a scenario only | workaround |
| 10 | Export: RGB | `sync_color` is computed but never used | open |
| 11 | Export: baked set | Indirect-only objects count as baked and get hidden | documented |
| 12 | Tools | *Assign VPX Light Names* breaks lights that share a VPX light | documented |
| 13 | Logging | Import floods stdout | open |
| 14 | Import: movables | Script regex that finds moving parts is broken, so nothing is detected | workaround |
| 15 | Export: movables | The *Movables* collection is created with *Static Rendering* on | workaround |

---

## 1. Wire ramps: wires at the wrong heights

- **Symptom.** On 4-wire and 3-wire ramps the top wires sit a full `wire_distance_y` above the bottom wires, twice as high as in VPX. The bottom wires lie on the ramp surface. On Stars Hollow (`RADY` 88) the top wires were 44 VPU (≈24 mm) too high on `Ramp003`, `Ramp004` and `Ramp007`.
- **Code.**
  - VLM: `vlm_import.py`, ramp branch (`item_type == 12`), `pos = [[(-x/2, 0), (x/2, 0), (-x/2, RADY), (x/2, RADY)], …]` then `z = p[2] + w[1] + …`.
  - VPX: `ramp.cpp` `Ramp::PrepareHabitrail()`: lower wires `z += 3.0f`, upper wires `z += m_wireDistanceY * 0.5f` (types 1, 3, 4); type 2 lower wires `+3`; type 5 (1-wire) unchanged.
- **Fix.** Use `(…, 3)` for the lower wires and `(…, RADY * 0.5)` for the upper wires.
- **Workaround.** `fix_wire_ramps()` in `vlm_blender_prep.py` moves the curve points after each Update.

## 2. Walls: side-image texture coordinates start at the wrong drag point

- **Symptom.** A wall whose side image wraps once around its outline shows the wrong slice of the image on a face. `DeanSign` (4 drag points, 110 × 25 VPU) showed the 0–0.093 slice (the short end) on its long front face, where VPX shows 0.093–0.5.
- **Code.**
  - VLM: `vlm_import.py`, wall branch: the side `u` is rebuilt with `calc_u` from `uv_pt1` / `uv_pt2`, which are guessed from the converted curve mesh.
  - VPX: `DragPointCurve::GetTextureCoords()`: with auto texture coordinates, `u` is 0 at drag point 0 and grows with perimeter length in drag point order. `Surface::GenerateMesh()` reverses the coordinates when it normalises the winding.
- **Fix.** Compute `u` straight from the drag points and render vertices the way `GetTextureCoords` does, instead of recovering it from the mesh.
- **Workaround.** `fix_wall_side_uvs()` recomputes `u` for walls whose drag points are all straight and auto-textured (4 walls on Stars Hollow). Curved walls keep VLM's mapping: the recomputation disagreed with VLM's on several of them, and neither was checked against VPX.

## 3. Transparency check: material names aren't case-folded

- **Symptom.** Transparent ramps and primitives with no image (Stars Hollow's `Ramp001` with `Opacity80`, `Ramp009` with `ombra`, both `is_opacity_active`) are put in `Parts` (opaque), so they bake as dark slabs.
- **Code.** `vlm_import.py` `is_active()` looks up `materials[mat_name]`, but the `materials` dict is keyed by `name.casefold()` (L410). Walls pass a case-folded name (L600); ramps (L1220), primitives (L1445) and others pass the raw name. The lookup then misses and falls back to `image not in opaque_images`, and `''` is in `opaque_images` (L458). So "no image" always means opaque.
- **Fix.** `mat = materials.get(mat_name.casefold())` in `is_active()`, or case-fold at every call site.
- **Workaround.** The spec's `materials` rules move the named objects to `Overlay` and give them clear plastic materials.

## 4. Bulb lights ignore `surface`

- **Symptom.** A bulb light on a wall, sign or ramp is placed at `bulb_halo_height` above the *playfield*, not above its surface. Insert-path lights and emitter meshes are corrected through `shifted_objects`; bulb lights aren't added to it.
- **Code.** `vlm_import.py` light branch: `surface = '' # FIXME we should use HGHT if available`; the `elif bulb:` branch never appends to `shifted_objects`.
- **Fix.** `shifted_objects.append((obj, surface))` in the bulb branch, so `surface_offsets` applies.
- **Workaround.** None yet; the Stars Hollow lights on surfaces are left live (excluded from the bake).

## 5. Backglass lights imported onto the playfield

- **Symptom.** Lights with `BGLS` (desktop backdrop) are read (`is_backglass`) but imported as playfield lights at their off-table coordinates.
- **Fix.** Skip them, or put them in Hidden, when `is_backglass` is set.
- **Workaround.** `light_roles: exclude` in the spec.

## 6. Update replaces data on lights it says it won't update

- **Symptom.** When a VPX light maps to more than one Blender object, `get_update()` returns 0 (no update), but the light branch still calls `update_object()`. That replaces the data of the first object with a matching `vpx_subpart` and *Mesh* on, so a hand-made AREA twin can be turned back into a POINT.
- **Code.** `vlm_import.py` light branch: `update_mode` is logged but doesn't stop the update; `update_object()` renames and replaces the first match.
- **Fix.** Return early (as other part types do via `needs_update`) when `update_mode == 0`.
- **Workaround.** The twin gets `vpx_subpart = "Under"`; *Mesh* and *Transform* are locked on both.

## 7. Playfield translucency map needs a 3D viewport

- **Symptom.** With *Translucency Map* on, import calls `vlm_utils.render_mask()`, which looks up a `VIEW_3D` area. Driving import from a script, the command line or MCP fails or misbehaves.
- **Fix.** Render the mask offscreen without needing a screen area, or skip it with a warning when no viewport is available.
- **Workaround.** `use_pf_translucency_map = False` (not needed for paired inserts).

## 8. Area lights get no area-of-influence cropping

- **Symptom.** `get_light_influence_radius()` handles POINT, SPOT, MESH and CURVE, but returns `(None, None)` for AREA, so every scenario with an AREA light renders full frame.
- **Fix.** For AREA: centre at the light, radius ≈ `max(size/2, sqrt(0.0254 · power / threshold))`.
- **Workaround.** None (accepted render cost).

## 9. `is_rgb_led` read from the first light only

- **Symptom.** `vlm_utils.is_rgb_led(objects)` checks `objects[0].vlmSettings.is_rgb_led` only, so in a scenario with several lights the flag depends on object order.
- **Workaround.** The prep step sets it on every light of the VPX light.

## 10. RGB sync colour computed but not exported

- **Symptom.** `get_vpx_sync_light()` computes `sync_color` but the exporter never uses it. VPX's `LMAP` only follows intensity, so RGB lightmaps need script code.
- **Workaround.** `30_ZVLM_Baked_Lighting.vbs` (`VLM_Sync` / `VLM_Update`) tints lightmaps from the light colour.

## 11. Indirect-only objects count as baked

- **Symptom.** `baked_vpx_objects` is every `vpx_object` under `VLM.Bake`, including *Indirect* ones, so the exporter hides them in the table. A part meant to stay live (a movable that isn't baked) can't be kept in the bake scene for its light and shadow contribution.
- **Suggestion.** Exclude `indirect_only` objects from `baked_vpx_objects`, or make it an option.

## 12. *Assign VPX Light Names* breaks shared lights

- **Symptom.** The operator sets every light's `vpx_object` to its own object name, which splits lights meant to share one VPX light (e.g. `l51` and `l51u`). It only strips `.NNN` suffixes.
- **Suggestion.** Leave objects that already have a `vpx_object` alone, or keep a set `vpx_subpart` as a "keep" marker.

## 13. Import floods stdout

- **Symptom.** An import writes megabytes of `… unread octets` lines (unknown BIFF tags) through logging to stdout, which swamps anything driving Blender from a script.
- **Suggestion.** Log unknown tags once per tag name, or only at debug level.

## 14. Movable detection regex is broken

- **Symptom.** No part is ever put in `VPX.Import.Movable` because the script mentions it. Parts the script moves (`LFLogo.RotZ`, `psw11.TransY`, `Sling1.TransY`) import as static parts in `Parts`, bake frozen, and are hidden in the exported table, so the flipper bats, standup targets and sling arm stop moving. Stars Hollow's first bake shipped like that.
- **Code.** `vlm_import.py` (~L450): `re.compile(r'([a-zA-Z][[a-zA-Z0-9_]+)\.(rotx-zz|rotandtra0-9|transx-z|objrotx-z|size_x-z)')`. The character classes have lost their brackets (`rotx-zz` only matches the literal text "rotx-zz"), and the name class has a stray `[`.
- **Fix.** `r'([a-zA-Z][a-zA-Z0-9_]*)\.(rot[x-z]|rotandtra[0-9]|trans[x-z]|objrot[x-z]|size_[x-z])\b'`.
- **Workaround.** The spec lists every movable (`blender.movables`); `setup_movables()` builds them in *Movables*.

## 15. *Movables* is created with *Static Rendering* on

- **Symptom.** The importer creates *Movables* as split and opaque, and `use_static_rendering` defaults to on. The exporter writes `STRE` (static pre-render) on every opaque non-lightmap part of a collection with that flag, so baked movables would be pre-rendered and could not move.
- **Code.** `__init__.py` `use_static_rendering` default; `vlm_import.py` (~L1987) Movables setup; `vlm_export.py` `STRE`.
- **Fix.** Turn *Static Rendering* off when creating *Movables*.
- **Workaround.** `setup_movables()` turns it off.


## 16. *Meshes* fails on curves when *VLM.Result* is hidden in the viewport

- **Symptom.** The batch stops in *Meshes* with `'Curve' object has no attribute 'validate'` at the first curve part (a rubber, a wire ramp, a flat rail) and returns CANCELLED. Stars Hollow, 15 Dec 2026: after a 3-hour render, at `FR.Wall022`.
- **Code.** `vlm_meshes_baker.py`: the step clears `exclude` on *VLM.Result* (~L98) but not its viewport eye. Each part is copied into *VLM.Result* and curves go through `bpy.ops.object.convert(target='MESH')` (~L239), which skips objects that aren't visible ("No editable objects to convert"), so the copy stays a curve and `dup.data.validate()` (~L241) raises.
- **Fix.** Also set `lc.hide_viewport = False` there, or convert with `bpy.data.meshes.new_from_object` instead of the operator.
- **Workaround.** `sort_and_exclude()` in prep turns the eye back on. If it happens mid-batch: turn on the eye of *VLM.Result* and run *Batch All* again; finished renders are reused.

## 17. Saving a nestmap page builds a ~10 GB Python list

- **Symptom.** Stars Hollow, 15 Dec 2026: Batch All hung in *Nestmaps* at "Nestmap 3: reading color target 1/1" and macOS ran out of application memory (Blender at 298 GB). Nestmaps 0-2, the same 8192x8192 size, had just squeezed through.
- **Code.** `vlm_nest.py` `render_nestmap` (~L898 colour, ~L958 normal maps): `pack_image.pixels = [v for v in image_data]` turns the GPU read-back (8192 x 8192 x 4 = 268M values) into a list of Python floats, about 10 GB per page, before Blender copies it.
- **Fix.** `pack_image.pixels.foreach_set(np.frombuffer(image_data, dtype=np.float32))`: no list, about 2 GB peak. Patched in the perf-prs build (`_set_pixels_from_gpu_buffer`, falls back to the list if the buffer can't be viewed).
- **Recovery.** Nothing is lost: the .blend is saved at the nesting checkpoint after each page, so reopen it and run *Batch All*; it resumes at the next nestmap.

## 18. Render reuses group renders after the groups change members

- **Symptom.** Stars Hollow, 15 Dec 2026: parts that changed render group came out with no texture (upper left flipper, backwall, several wire ramps) or with another part's pixels (Luke's Diner). Moving 22 targets and three rails to unwrapped bake had regrouped the camera parts (group 8: 18 -> 11 objects), and *Render* skipped groups 0-6 as "already rendered and cached" with the previous night's files.
- **Code.** `vlm_render_baker.py` skips any `<scenario> - Group <i>.exr` that exists; nothing ties the file to the group's members. `vlm_group_baker.compute_render_groups` reassigns `render_group` freely.
- **Fix.** Patched in the perf-prs build: `_invalidate_regrouped_renders` keeps `Object Masks/Group Members.json` and moves the renders of every group whose members changed to `Stale Renders/<time>/`.
- **Recovery used.** Moved all 1012 group renders to `build/vlm/stale_renders/groups-2026-12-14/`; Render re-renders only the camera groups, the unwrapped bakes stay cached.

## 19. GPU memory is never released during a batch on macOS (Metal)

- **Symptom.** Meshes grew 5-7 GB per lighting scenario while building lightmaps (to 239 GB) and none of it came back in Nestmaps.
- **Code.** `vlm_meshes_baker.build_influence_map` loads each group render (2083x4369 float) and uploads it with `gpu.texture.from_image`; the image is removed but Metal frees GPU resources only at the end of a drawn frame, and the batch operator draws none. `offscreen3` was never freed at all. Nestmap rendering has the same pattern.
- **Fix.** Patched in the perf-prs build: `image.gpu_free()` before removing, `offscreen3.free()`, and `vlm_utils.release_gpu_memory()` (one `wm.redraw_timer` DRAW_WIN_SWAP, ~16 ms) after each lighting scenario and each nestmap page. `vlm_utils._process_memory_mb` now uses psutil (installed in Blender's `scripts/modules`), so every MEMORY line in the session log has `process_ram`.

## 20. Unwrapped bakes ignore modifiers

- **Symptom.** Stars Hollow, 26 Dec 2026: the clear and pink ramps' bevels were in the exported meshes but not in their baked textures (same for the shaped rails and the left spinner's cut-out). No error.
- **Code.** `vlm_render_baker.py`, `use_bake` parts: `context.temp_override(active_object=dup, selected_objects=[dup])` around `bpy.ops.object.modifier_apply`. That operator acts on the context's `object`, which the override leaves alone, so it returns `{'CANCELLED'}` (no exception, nothing logged), or applies the modifier to whatever object is active. The loop also walks `dup.modifiers` while removing from it.
- **Fix.** Add `object=dup, selected_editable_objects=[dup]`, loop over `list(dup.modifiers)`, and log anything that doesn't return `{'FINISHED'}`. Patched in the perf-prs build.

## 21. Imported primitives lose VPX's normals (faceted shading)

- **Symptom.** Every mesh primitive imported on Blender 5.x is flat-shaded: 0% smooth faces, no custom normals. Screws, nuts, posts, the gazebo and the mug baked with visible facets.
- **Code.** `vlm_import.py`: `mesh.use_auto_smooth` and `normals_split_custom_set_from_vertices(normals)` run only `if bpy.app.version < (4, 1, 0)`, and `from_pydata()` leaves faces flat. The bmesh merge / dissolve after it would drop custom normals anyway.
- **Fix.** Set the normals on 4.1+ too, after the merge.
- **Workaround.** `restore_primitive_normals()` in prep puts them back from the pack's meshes after every Update.
