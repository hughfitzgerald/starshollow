# VLM Prep Guide

How to prepare a Visual Pinball X table for baking with **VPX Light Mapper (VLM)**, bake it, and bring the result back into a VPZ pack folder. It is written so that a person can follow it by hand, and so that an AI agent can carry it out by editing pack JSON files, editing WEBP images and driving Blender through MCP.

- **Generic rules** come first in each phase.
- **Stars Hollow Showdown** (`github.com/hughfitzgerald/starshollow`) is the worked example. Its blocks are marked **▶ Stars Hollow**.
- **Insert standard:** paired point + area lights over real insert meshes (the Beat the Clock method, §4).
- **Two ways to run it.** By hand, editing the table in place (Phases A–E), or as a **derived build** that leaves the source pack alone (§1A). Stars Hollow uses the derived build (`scripts/vlm/`, 30 Nov 2026). Notes marked **[pipeline]** come from building and running it.

> **Source versions checked for this guide (30 Nov 2026)**
> - `vbousquet/vpx_lightmapper` @ `7c3ca5e` (17 Oct 2026). Add-on version **3.0.21**. Its `bl_info` says it supports Blender **4.5–5.2**. **Blender 5.3 is not declared**, so treat 5.3 as untested (§9).
> - **Installed on Stephen's Mac since 1 Dec 2026: the `perf-prs` build**, `~/code/vpx_lightmapper` branch `perf-prs` (symlinked into Blender's add-ons): `7c3ca5e` plus the open PRs #55 (reach skip), #54 (joined unwrapped bakes + bake crop), #45 (per-light AOI radius), #44 (AREA-light AOI) and #46 (influence first). #46 conflicts with #54 and was ported by hand onto #54's bake loop; it is the one piece nobody upstream has run. It also carries our own patches (listed in `VLM_UPSTREAM_ISSUES.md`) and, since `8595bab` (30 Dec 2026), `vlm_cut_threshold` and `vlm_lightmap_gain`. Every option is a scene or light custom property, set by prep (§2.5).
> - `vpinball/vpinball` @ `1a2196c` (30 Nov 2026): `docs/VPZ File Format.md`, `src/utils/JSONSerializer.cpp`, `src/core/AppCommands.cpp`, `src/parts/primitive.cpp`, `src/renderer/Texture.cpp`.
> - `hughfitzgerald/starshollow` @ `5d3190b` (30 Nov 2026).
> - Beat the Clock: `beattheclock_100.blend`, inspected live in Blender 5.3.0.
>
> Code changes. Before you rely on any rule marked **[code]**, re-check it against the current source. **Always re-read the table's current values. Never carry numbers over from an earlier session.**

---

## 0. Units and conventions

| Quantity | Value |
|---|---|
| 1 VPX unit (VPU) | 1.0625/50 inch = **0.53975 mm** (VLM's `global_scale` = 0.00053975 m) |
| Blender scene | `unit_settings.scale_length = 1.0`, so 1 Blender unit = 1 m |
| Pack mesh files | meters, +Y up, player side toward +Z (glTF convention) |
| VPX → Blender | x → x, y → −y, z → z, all × 0.00053975 |
| Ball centre height | 25 VPU ≈ 13.5 mm |

**Never hardcode a Blender size from a guide.** Derive it from geometry or from the unit table above. (Once, a literal `0.5` became a 0.5 m disk light.)

---

## 1. Pipeline overview

```
pack folder (git)                                  Blender (.blend, persistent)
  table/  ──(1) VPinballX -Convert──►  table_src.vpx ──(2) VLM Import / Update──► scene
       ▲                                                                                  │
       │                                                                (3) prep in Blender
       │                                                                (4) Batch: Groups→Render→Meshes→Nestmaps→Export
       │                                                                                  ▼
       └──(6) VPinballX -Convert (replace pack) ◄── "table_src - VLM.vpx" ◄──(5) test in VPX
```

1. **Pack → .vpx.** `VPinballX_BGFX -Convert <pack folder> <table_src.vpx>`. Write the `.vpx` next to the `.blend`, because VLM stores the table path relative to the blend (`//…`).
2. **Import** (first time) or **Update** (every time after) in Blender: *Scene properties → VPX Light Mapper → Import / Update*.
3. **Prep the Blender scene** (§5).
4. **Batch.** VLM writes `<table_src> - VLM.vpx` next to the `.blend` **[code: `vlm_export.py` L168]**.
5. **Test** the baked `.vpx` in VPX.
6. **.vpx → pack:** `VPinballX_BGFX -Convert "<table_src> - VLM.vpx" <pack folder>`. **The target folder must already exist.** `-Convert` treats an existing directory as a folder pack. A path that doesn't exist only works if it ends in `.vpz` **[code: `ClassifyConvertPath`]**. A full save into an existing pack folder deletes pack files it didn't write (stale parts, images, meshes) **[code: `FilesystemSerializer::Finalize`, `replacePack=true`]**. Review the result with `git diff --stat` before committing.

**`-Convert` can read VLM's output.** An earlier worry was that VLM writes a malformed `JPEG` tag. That turns out not to be the case. VLM writes an empty `JPEG` tag followed by the image sub-records. VPX itself writes images the same way (`BeginObject(FID(JPEG))` then `PinBinary::Save`), and `-Convert` loads tables through the same `PinTable::LoadGameFromFilename` that the player uses. So any `.vpx` that VPX plays, `-Convert` can read. Third-party extractors (`vpxtool`, `vpin`) are what fail on it. **[code]**

---

## 1A. Derived build (source pack never edited)

The source pack is the table you keep editing. Each VLM round builds a throwaway copy, applies the prep to it, bakes it, and produces a **separate** baked pack. Nothing goes back into the source. Since 28 Dec 2026 what the bake adds is kept as a layer (`table-vlm/`) that is put on top of the table when playing or building, instead of as a second full pack: see [README.md](README.md). One spec file holds every prep decision, so a re-run needs no new choices.

```
<pack>/ ──derive──► build/vlm/src/<pack> ──Blender prep (rerunnable)──► <name>.blend
                                                                  │ Batch All (manual)
                                                                  ▼
       <pack>-vlm/ (the layer, committed) ◄──finish── "build/vlm/<pack> - VLM"
             │ assemble (on top of <pack>/)
             ▼
       build/vlm/out/<pack>
```

| Step | Who | Checkpoint |
|---|---|---|
| **derive**: copy the pack; apply light overrides, hidden parts and the image composite; trace the insert outlines; write `resolved.json` and a report | script (Python via `uv`) | the report: classification per light, lightmap name lengths, additive flashers |
| **prep**: Import or Update; cleanup; sort lights; build the inserts; playfield, world, camera; preview render | script run inside Blender (MCP or Text Editor) | the report plus `preview.png` |
| **bake**: *Batch All* | you, in the Blender window | the bake itself |
| **finish**: write what the VLM output adds and changes as the layer; hide the baked lights; check lightmap bindings; bind lightmaps to colour | script | the report, then play-test |

**Design rules the build depends on** (all **[pipeline]**):

- **The derive step must fail loudly.**
  - Every light needs a role.
  - Overrides must name fields that exist.
  - If the source changes, the build stops instead of producing a quietly wrong table.
- **Blender gets one JSON file** (`resolved.json`). Blender's Python has no YAML, Pillow or SciPy, so the derive step does all image and parsing work.
- **Hide, don't delete.** Lights created from additive flashers, excluded lights and excluded parts are *moved to `VPX.Import.Hidden`*, not deleted. Update recreates anything deleted, at the scene root.
- **Delete only true VLM output.** When the source is already a baked table, only parts in the `VLM_Visuals` / `VLM_Lightmaps` part groups are VLM output. A table can have its own hand-made `LM_*` parts (Stars Hollow has 33); matching the `LM_` prefix would delete them.
- **Bake and render settings are applied once, on the first import** (§5.1). After that the `.blend` owns them, so raising Render Ratio to 100% for the final bake sticks. *Export mode `hide`* is enforced on every run.
- **Script-driven Blender can't use anything that needs a 3D viewport.** VLM's playfield translucency map calls `render_mask()`, which looks for a `VIEW_3D` area. With the paired method it isn't needed: set *Translucency Map* off. The *Batch* steps may need the viewport too; bakes stay manual.
- **VLM sends its log through Python logging on stdout.** An import prints megabytes of `… unread octets` lines. When you drive Blender over MCP, don't return stdout; read the step's report file.
- **Calling VLM's operators from a script:** `bpy.ops.vlm.new_from_vpx_operator("EXEC_DEFAULT", filepath=…)` (the `.blend` must already be saved), `bpy.ops.vlm.update_operator("EXEC_DEFAULT")` (uses `vlmSettings.table_file`), `bpy.ops.vlm.fitcamera(inclination=15)`.
- **A derived or baked pack in another folder loses whatever the table loads relative to its own location.** Stars Hollow's FlexDMD uses `ProjectFolder = "./StarsHollowDMD/"`, resolved from the pack's parent folder. Without that folder, `FlexDMD.NewImage` returns Nothing and the script stops with "Object required" (first seen at `DmdBuild_Title1`). The derive and assemble steps copy `finish.companion_files` (DMD folder, `.directb2s`, `.ini`) next to the pack.
- **`Me` is a reserved word in VBScript**, in any case, so `Dim … me …` is a compile error. The first version of the room-brightness code used `me` for GetMaterial's *isMetal* argument and broke the baked table. The guide and runtime now use `mt`. The runtime is part of the game script (`30_ZVLM_Baked_Lighting.vbs`), so a fix doesn't need a new bake.
- **A VBScript statement allows at most 24 `_` line continuations.** Generated code that could be long (e.g. one entry per light) must be written as separate statements (`VLM_Add …` lines), not one `Array( _ … )`.

---

## 2. How VLM reads your table (verified rules)

This section is reference. Phases A–E depend on it.

### 2.1 Light classification — `vlm_import.py` L960–961 **[code]**

```
is_gi     = name.casefold().startswith("gi")
is_insert = not is_gi
            and (bulb or image == playfield_image or image == '')
            and (not bulb or halo_height == 0)
            and (surface == '' or surface == '<None>')
```

The importer then takes one of three branches:

| Branch | Condition | What the importer creates |
|---|---|---|
| **Insert** | `is_insert` and *Convert inserts* ticked | A POINT light below the playfield, an `InsertCup` curve (`vpx_subpart='InsertCup'`, indirect only) and a playfield translucency map. Energy = `insert_intensity` (25) × intensity × 0.00053975. |
| **Bulb** | `bulb_light = true` (and not an insert) | A POINT light at **z = `bulb_halo_height` above the playfield**. Energy = `light_intensity` (250) × intensity × 0.00053975 = **0.1349 W per unit of intensity**. |
| **Emitter mesh** | everything else (`bulb_light = false`, not an insert) | An emissive mesh built from the light's drag-point shape, raised by its surface height. |

Consequences:

- A bulb with `bulb_halo_height = 0` and no surface **is an insert**. To keep a real bulb out of the insert branch, it needs `bulb_light: true` **and** a non-zero halo height.
- **Bulb lights ignore `surface`.** The importer has a "FIXME" here and never adds the surface height to bulb lights. A bulb on a wall or sign lands at its halo height above the *playfield*, not above the wall. Fix the Z in Blender and lock *Transform* (§5.4).
- `bulb_light: false` with a surface becomes an **emitter mesh**, not a Light.
- GI is detected **only** by the `gi` name prefix.
- These fields are read but **ignored**: `visible`, `desktop_backdrop` (backglass lights), `fader`, `shadows`, `transmission_scale`, `state`. **Backglass lights get imported as playfield lights** at their (off-table) coordinates.
- `show_bulb_mesh: true` creates the generic `<name>.Bulb` and `<name>.Socket` meshes.

### 2.2 Flashers **[code: L1668–1679]**

- Every flasher with **additive blend** (`add_blend: 1`) creates a POINT light named after the flasher. Its energy is 250 × `alpha` × 0.00053975 / 100. That light lands in `All Lights`, where it becomes its own lightmap scenario unless you delete it.
- A flasher whose name contains `insert` goes to the bake as an overlay. Every other flasher mesh goes to Hidden.

### 2.3 Other import behaviour **[code]**

- Parts with visibility off go to `VPX.Import.Hidden` on **first import**.
- Movables are meant to be detected from the script (any `<name>.RotZ` / `.TransY` / … in it), plus bumper rings, gate wires, spinner plates and targets. **The script detection is broken [code: `vlm_import.py` ~L450, regex `rotx-zz`]: it never matches**, so primitives the script moves (flipper bats, Roth targets, sling arms) land in `Parts`, bake frozen and get hidden. List movables yourself (§4.8). Flippers and plungers are not imported at all.
- **Wire ramps are built at the wrong height [code: `vlm_import.py` ramp branch vs `ramp.cpp` `PrepareHabitrail`].** VLM puts the lower wires on the ramp surface and the upper wires a full `wire_distance_y` above them. VPX lifts the lower wires 3 VPU and the upper wires only `wire_distance_y / 2`. So every 4-wire and 3-wire ramp bakes with its top wires 44 VPU (≈24 mm) too high at the default 88. The pipeline corrects the curve points after each Update (`fix_wire_ramps`, tagged on the curve data so it runs once per regenerated curve). 1-wire ramps are unaffected.
- **Clear ramps can land in the opaque `Parts` collection.** Stars Hollow's `Ramp001` (material `Opacity80`) baked as a dark slab. Give a clear ramp its own non-opaque collection and a clear plastic material: not `Overlay`, see §4.9.
- Walls 2.5–3.5 VPU thick are treated as plastics (when *Convert plastics* is ticked).
- `.bmp` images import as black. Convert them to WEBP or PNG first.
- The first import creates `VLM.Bake` (`Playfield`, `Parts` [Merge, opaque], `Overlay` [Merge, non-opaque], `Movables` [Separate]) and `VLM.Lights` (`All Lights` [Split], plus a `World` collection holding `VPX.Env.L*` lights).
- Scene defaults: Light Size 5, Light Intensity 250, Insert Size 0, Insert Intensity 25, Convert inserts on, Translucency Map on, Export mode **`remove_all`**, Denoise prefilter `ACCURATE`.

### 2.4 Update (re-import) behaviour **[code: `get_update`, `update_object`]**

- Objects are matched to VPX parts by `vlmSettings.vpx_object` (the "VPX" field in the 3D View N panel → VLM).
- With *Mesh* (`import_mesh`) on, the object's data is **replaced** on every Update: light type, size, energy, nodes, everything. With *Transform* (`import_transform`) on, its location is reset.
- If the data type changes (Light ↔ Mesh), the old object is renamed `<name>.Old` and moved to Hidden.
- **Correction to the handoff notes.** When a VPX name maps to more than one object, `get_update()` returns "no update", but the light branch **still calls `update_object()`**. That function replaces the data of the first object that has the matching `vpx_subpart` and *Mesh* on. So **paired insert lights are *not* protected by being a pair.** They are only protected if *Mesh* and *Transform* are off on **both** lights.
- With *Convert inserts* on, any light classified as an insert that has no `InsertCup` gets a new cup on every Update.
- Objects removed from the table are moved to `VPX.Import.Hidden`. New parts are created in `VPX.Import.*` collections **at the scene root**, outside `VLM.Bake` and `VLM.Lights`, so they are **not baked** until you move them.
- **Better protection: give the second light its own `vpx_subpart`** (the pipeline uses `"Under"`). `update_object()` only touches objects with the matching subpart (`""` for a light), so the twin is never a candidate. Grouping and lightmap binding go by `vpx_object` alone, so the subpart changes nothing else. Still lock *Mesh* and *Transform* on the POINT. **[pipeline, code]**
- **Do not use** the *Assign VPX Light Names* operator (Scene → VLM, shown when `VLM.Lights` is the active collection) on a paired-light scene. It sets every light's `vpx_object` to its own object name (`l51u` → `l51u`), which breaks the pairs. It strips only `.NNN` (3+ digit) suffixes, so if you name your twins `l51.001` rather than `l51u` they survive it.

### 2.5 Baking **[code: `vlm_render_baker.py`, `vlm_utils.py`]**

- A **Split** light collection makes one scenario per distinct `vpx_object` set. All lights sharing a `vpx_object` render together as **one** lightmap named `<collection>-<vpx_object>`. That is what makes paired lights work.
- **AOI (area-of-influence cropping)** is computed only for POINT and SPOT lights and for emissive meshes. **AREA lights still return no radius, so every scenario containing an AREA light renders full frame.** That remains the main render-time cost of paired inserts. AOI is also disabled for any light whose Emission *Strength* input is linked.
- **[perf-prs build]** The under-insert AREA disks get an AOI from the light property `vlm_aoi_radius_in` (PR #45; prep sets it from `insert.under_aoi_radius_in`, §2.5). With batch rendering the render area is the union of the batch's scenarios, so the saving is mostly in **which render groups and unwrapped parts** an insert scenario reaches, less in the crop.
- **Batch light-pass rendering** works on Blender 5.x. Scenarios that contain **non-Light emitters** (emissive meshes) still fall back to slower one-at-a-time rendering.
- `is_rgb_led` is read from the **first** object of a scenario. Set it on every light in the group.
- **Occlusion** (*Select Occluded Parts*) needs the Cycles `IndexOB` pass. It raises "Cycles Object Index render pass 'IndexOB' is unavailable in the occlusion scene" if Blender doesn't provide it. Not verified on 5.3 (§9).
- **Batches are cropped to the union of their lights' AOIs, and VLM's AOI formula underestimates bright fixtures. [pipeline]** VLM renders up to *Max Light.* scenarios per Cycles render, cropped to the union of their AOIs. Once the inserts got an AOI, the batch of GI + FL scenarios (38 at 30%) was cropped to playfield rows 524–1277 for the first time, while FL1 still had 0.56 (peak 2.6) and DeanLight1 0.019 (peak 0.2) at the cut: a hard horizontal line across the playfield in VPX. Before, every batch held an insert scenario with no AOI, so all renders were full frame. Older 100% bakes did crop GI/FL-only batches (25–64% render areas), so a fainter line may have been there too. Fix: `blender.aoi_off: [GI, FL]` turns *Enable AOI* off for those lights (full frame); the inserts keep theirs. `light_state.json` records the AOI setting, so prep re-renders a scenario whose setting changed. To find cut lights, scan the renders for light at the crop edge (1 Dec 2026: none of the insert scenarios had any on the playfield).
- **The perf-prs options** are scene custom properties, read at bake time:

  | Property | PR | Default in VLM | Spec (`blender.vlm_options`) | What it does |
  |---|---|---|---|---|
  | `vlm_reach_skip` | #55 | on | on | Skips an under-playfield bulb for parts it can't light through its insert window. |
  | `vlm_joined_bake` | #54 | off | on | Bakes the static unwrapped parts (JessSign, DeanSign) in one bake call per scenario. The log lists the parts that must bake alone (`bakes alone: …`). The movable spinners always bake alone. |
  | `vlm_crop_bake` | #54 | on | on | Crops unwrapped lightmap bakes to the faces the scenario's lights reach. |
  | `vlm_influence_first` | #46 | off | on | One proxy render per batch decides which (unwrapped part, insert scenario) bakes would be black; those are skipped and write no file. Decisions are cached in `Influence First.json` in the Renders folder. |
  | `vlm_area_aoi` | #44 | off | **off** | Automatic AOI for every AREA light. It would size the 0.0785 W disks at ~35 in, most of the table; `vlm_aoi_radius_in` is used instead. |
  | `vlm_cut_threshold` | ours | 0.1 | **0.02** | Longest edge, as a fraction of the render height, before the Meshes step cuts it. Unlit lightmap faces are dropped a whole triangle at a time, so shorter edges leave less unlit area to draw. On the same renders, lightmap area in playfields / triangles: 0.1 → 24.2 / 1.56M, 0.05 → 17.9 / 1.58M, 0.02 → 13.7 / 1.70M (VPW's tables: 28–35). The 30 Dec bake came to 13.0 / 1.61M. Reuses the renders; Meshes, Nestmaps and Export run again. |

  Prep checks which of these the installed add-on actually has and writes a WARNING to `blender-report.md` for any missing one. A skipped (part, scenario) pair produces no `LM_` part; finish only writes `VLM_Add` for `BL_` arrays that exist, so that is safe. **[pipeline]**
- The cache lives in `<blend> - Bakes/`. The **Clear Entire Batch** button (VLM panel) now wipes Groups, Renders, Meshes, Nestmaps, Export and the checkpoint state in one go. **Reset Batch State** clears checkpoints but keeps cached files.

### 2.6 Export **[code: `vlm_export.py`]**

- Baked parts become primitives named `BM_<bake>` / `LM_<lightcollection>_<vpxlight>_<bake>` (dots, spaces and dashes become `_`), in part groups `VLM_Visuals` / `VLM_Lightmaps`. A re-export first removes the old items in those groups.
- Each lightmap primitive gets **`lightmap` (BIFF `LMAP`) = its VPX light**, so VPX fades the lightmap with that light's intensity. No script sync is needed for on/off/fade. **LMAP modulates opacity only, not colour** **[code: `primitive.cpp` ~L945]**.
- **Anything in `VLM.Bake` counts as baked, including indirect-only objects**, and gets hidden or removed on export (`baked_vpx_objects` = every `vpx_object` under `VLM.Bake`). A part that must stay a live VPX part (e.g. a movable you don't bake) has to be moved **out** of `VLM.Bake` (to Hidden). Marking it *Indirect* is not enough. **[code]**
- Baked lights are **kept**. The exporter forces `bulb_light: true` and `show_bulb_mesh: false`, moves baked flashers to height −2800, and **now preserves `transmission_scale`** (older builds set it to 0).
- Baked parts get `disable_lighting_top = 1` and `disable_lighting_below = 1`, so they ignore VPX's room light (§E.3).
- The script gets arrays `BP_<part>`, `BL_<lightmap>`, `BG_Bakemap`, `BG_Lightmap` and `BG_All` between `' VLM  Arrays - Start` and `' VLM  Arrays - End` (two spaces when there's no export prefix). Those lines are replaced on re-export, or appended at the end of the script the first time.
- **The 31-character limit.** VPX names are limited to 31 UTF-16 units (`MAXNAMEBUFFER 32`) and get truncated on load. VLM truncates script references to 31 characters too. Two names that share their first 31 characters collide.

---

## 3. Phase A — Table prep in the pack folder

Each step says which file and field to change. The field names are the official pack serializer's (`JSONSerializer.cpp`), **not** `vpxtool`'s.

### A.0 Before you start

1. Commit or stash the pack. Work on a branch (e.g. `vlm-prep`).
2. List every `parts/*.json` with `"$type": "light"` and every `"$type": "flasher"` with `"add_blend": 1`. For each light, record `bulb_light`, `bulb_halo_height`, `surface`, `image`, `intensity`, `visible`, `part_group`, and work out its **branch** using §2.1. Compare `image` against `table.json` → `image`.
3. Grep the script sources for every light, flasher and primitive name you plan to rename, delete or hide.

### A.1 Light fields in the pack format

| UI name | Pack JSON key | BIFF | Notes |
|---|---|---|---|
| Bulb (render mode "Halo") | `bulb_light` | BULT | bool |
| Halo height | `bulb_halo_height` | BHHI | VPU above `surface` (in VPX); above the playfield (in VLM) |
| Show bulb mesh | `show_bulb_mesh` | SHBM | |
| Visible | `visible` | VSBL | Render mode "Hidden" = `false` |
| Fader | `fader` | FADE | 0 none / 1 linear / 2 incandescent |
| Fade speeds | `fade_speed_up`, `fade_speed_down` | FASP / FASD | |
| Intensity | `intensity` | BWTH | |
| Colours | `color`, `color2` | COLR / COL2 | integer `0xBBGGRR`-style OLE colour (`16777215` = white) |
| Surface | `surface` | SURF | |
| Image | `image` | IMG1 | |
| Falloff | `radius` | RADI | |
| Falloff power | `falloff_power` | FAPO | |
| Raytraced ball shadows | `shadows` | SHDW | |
| Reflection on ball | `show_reflection_on_ball` | SHRB | |
| Transmission | `transmission_scale` | TRMS | |
| Bulb mesh radius | `mesh_radius` | BMSC | |
| Backglass | `desktop_backdrop` | BGLS | ignored by VLM |
| Lightmap (primitive/flasher) | `lightmap` | LMAP | |

Render mode in the UI is not stored as a field. **Halo** = `visible` + `bulb_light`. **Classic** = `visible` + not `bulb_light`. **Hidden** = not `visible`.

### A.2 Light rules by role

**GI**
- Name starts with `gi`.
- **[pipeline]** A GI halo near 0 puts the Blender light *on* the playfield. The first Stars Hollow bake (halo 1 VPU) showed hot spots on the playfield and hot spots under nearby plastics that looked like "lights in the scoop". Peak values in the cached renders were ~60–90× the surroundings for `gi026` and `gi010`. Use a real bulb height (28 VPU ≈ 15 mm), and a bulb-sized radius (5.4 mm, as Beat the Clock uses; VLM's default is 2.7 mm). Flasher and bumper bulbs get 6 mm for the same reason.
- `bulb_light: true`, `show_bulb_mesh: false` (real bulb meshes get placed in Blender).
- `bulb_halo_height`: the height of the bulb's light centre above the playfield. VPX uses it for ball shadows. Real GI bulbs sit roughly 5–15 mm up (Beat the Clock puts its GI lights at 5.4 mm ≈ 10 VPU; the handoff's choice was ≈28 VPU, just above the ball centre). Pick one value and use it for all GI.
- `shadows` on and `show_reflection_on_ball: true` if you want ball shadows and reflections.
- `fader`: none or incandescent. This is a style choice.

**Inserts (paired standard, §4)**
- The importer's insert branch is **not** used. Make inserts import as plain **bulb POINT lights sitting just above the insert**:
  - `bulb_light: true`
  - `bulb_halo_height` ≈ **5** (2.7 mm). Beat the Clock's top POINT light sits at +2.5 mm.
  - `surface: ""`
  - `show_bulb_mesh: false`
- `fader: 1` (linear) or `0`, as the game logic expects.
- `intensity` only sets the VPX-side ratio. The bake energy is set by hand in Blender (§5.5).
- Also untick **Convert inserts** in the VLM import options (§5.1), so that no light anywhere gets a cup or a translucency map.

**Flupper domes** (`p_FLbase<n>` base, `p_FL<n>_` additive "lit dome", `f_FL<n>_` flare flasher, `FL<n>` light)
- `p_FL<n>_` works like the on/off insert primitives: baked, it freezes the dome lit. Exclude it from the bake and hide it in the baked table; the `FL<n>` lightmaps light the dome. The flare flasher can stay live, as a stylistic bloom. The script can keep driving the hidden primitive.

**Flashers, bumper lamps and other real fixtures**
- `bulb_light: true` and a **non-zero** `bulb_halo_height` at the real bulb height.
- If the script changes their colour at runtime, mark them RGB in Blender (§5.5) and colour their lightmaps from the script (§E.4).

**Lights on a wall, sign or ramp** (`surface` set)
- Either **exclude** them from the bake and leave them live (the simplest option), or bake them and fix their Z in Blender (§2.1).

**Backglass lights** (`desktop_backdrop`, or lights positioned off the playfield)
- Always exclude them from the bake (§5.3).

**Every light**
- One light per real bulb. Delete stacked duplicates after checking the script.

**Names**
- For every lightmap you'll get, `LM_` + light collection + `_` + light + `_` + bake name must be ≤ 31 characters.
- In **Merge** bake collections the bake name is the collection name (`Parts`, `Playfield`). In **Separate** collections (`Movables`) it is the object name, e.g. `s_Bumper1.Ring` becomes `s_Bumper1_Ring`.
- Use short light-collection names (`GI`, `L`, `FL`, as Beat the Clock does) and short light names. Rename long ones and update the script.

### A.3 Additive flashers

For every flasher with `add_blend: 1`, decide whether it represents a real lamp you want baked.

- **No** (flares, blooms, fake lightmaps, DMD, backglass): delete its auto-created POINT light in Blender after import (§5.3). There is no need to change it in VPX.
- **Yes:** prefer a real `light` part, and still delete the flasher's auto light so that the lamp is not baked twice.

**Flupper domes with GLF [pipeline].**
- Flupper's `InitFlasher` sets the lit dome `p_FLn_` and the flare `f_FLn_` visible at start, so `visible: false` in the pack is not enough. `finish.script_hide_parts` hides them in script after init. Left on, `p_FLn_` drew a Flupper dome over the baked library dome and `f_FL5_`'s glow card landed on the scoop.
- GLF drives the FL lights as RGB LEDs (and colours every part with `_FLn_` in its name). Mark FL1–5 `rgb: true`: in mode 0 a pure blue or yellow came out as full white.
- The VPX light sits at the dome base (FL3: 32 mm below its hanging bulb), where it shines out under the dome. `blender.fixture.light_at_object` moves each FL light to the centre of its library bulb.

**Old renders are reused [pipeline].** VLM's batch skips any render whose file already exists in `<blend> - Bakes/Renders`, even if the light behind it changed (this is why a "full" bake can take 20 minutes, and why moved flasher lights kept their old look). Prep keeps a signature per lighting scenario in `build/vlm/light_state.json` and moves the renders of changed scenarios to `build/vlm/stale_renders`. Geometry, material and world changes are not tracked: move the whole `Renders` folder aside for those (into a dated subfolder of `stale_renders`, so nothing is lost). The World scenario's renders depend on `world.*`, and a moved part changes shadows in every scenario.

### A.4 Remove legacy insert and lightmap tricks

- **On/off insert primitive pairs** (`p<n>` / `p<n>off`, `Insert_*on*` / `*off*` textures) get baked frozen in whatever state they were in. Set `visible: false` on them **and** remove them from any script array that drives them, or delete them.
- **Hand-made lightmap flashers or primitives** (anything with a `lightmap` pointing at a light you're about to bake) would add on top of VLM's lightmap. Delete them (or set `visible: false`) once the VLM bake replaces them.
- **Pre-baked shadow objects** (`BallShadow*`, `RtxBallShadow*`, `FlipperLSh` / `FlipperRSh`, playfield shadow flashers): exclude them from the bake (§5.3). The table no longer has script-driven ambient ball shadows (removed Dec 7: VPX's raytraced ball shadows replace them: the GI lights shadow their lightmaps, and `vlm_finish.py` adds an invisible `RoomLight` that shadows the base bake; see spec `finish.room_shadow_light`. The table's own room light, Table → Light, casts no ball shadow).

### A.5 Playfield image prep

1. **Find the insert hole mask.** In a table that cuts inserts out of the playfield image, the playfield image's **alpha channel is the hole mask** (alpha 0 where the insert shows through). Check it by sampling the playfield image's alpha at each insert light's centre: pixel = (`center.x` / table width × image width, `center.y` / table height × image height).
2. **Flatten the insert-outline layer into the playfield image.** If outlines live in a separate part (a flat ramp, flasher or primitive) whose image is aligned to the playfield, alpha-composite it onto the playfield image:
   - Use **Porter-Duff "over"**, outline over playfield, at the same resolution.
   - Keep the playfield's alpha wherever the outline is fully transparent, so the holes stay holes. Where the outline is opaque the result is opaque, because the outline is printed on the wood around the hole.
   - Save it under the playfield image's file name, keeping the same format (WEBP) and the same `images/<name>.json` sidecar (`width`/`height` unchanged).
   - Then set the outline part's `visible: false` (or delete it) so it isn't baked as a separate layer.
   - If the outline image isn't the same size as the playfield image, or isn't world-aligned, stop: the composite needs a UV mapping step first.
3. Convert any `.bmp` image to WEBP or PNG, and update the references.
   - **[pipeline]** The "outline" layer may carry the **insert decals** (text and graphics *inside* the holes), not only the outlines. Stars Hollow's does: after the composite, 11 insert centres are opaque. So keep the **pre-composite alpha as the hole mask** (save it separately). It is the only clean outline of the holes, and the playfield material needs both the hole mask and the print alpha (§4.5).
4. **Insert print colour.** The opaque print around and over an insert serves both the lit and unlit states. A light warm off-white (≈ `#E8E2D6`–`#EFE9DE`) works for neutral inserts. **Unverified:** whether the bake tints transmitted light by the print colour.

### A.6 Script prep

- Make sure the script has a room-brightness routine ready (§E.3) and a place for the VLM arrays.
- If the script is generated (concatenated from sources), plan where the VLM arrays will live in the **source** tree, because whatever VLM writes into the pack's `script.vbs` gets overwritten by the next build.

### ▶ Stars Hollow — Phase A

**State found at `5d3190b`:** 104 lights, 48 flashers, 318 primitives. `table.json` → `image: "playfield"` (1804×4096 WEBP, RGBA). The playfield primitive `playfield_mesh` is solid at the inserts; it has only 5 holes (scoop, kickers). `tonemapper: 0` (Reinhard).

| Group | Lights | Current fields | VLM branch today | Prep |
|---|---|---|---|---|
| `GI_Layer` GI | `gi006`–`gi027`, `gi050` (**23**) | bulb, halo **1**, intensity **1.0**, colour **`#64b4ff`** (blue), falloff 100, fader 1, visible, transmission 0.1667 | GI, POINT at 0.5 mm, **0.135 W** each | Set `bulb_halo_height` to your chosen GI height (same for all). The `color` 6599935 = `0x64B4FF` is OLE `0xBBGGRR`, so RGB(255, 180, 100), a warm amber, not blue; it matches the 2700 K bake. |
| `Insert_Lights` | `l1`, `l7`–`l9`, `l11`–`l18`, `l21`–`l28`, `l31`–`l34`, `l51`–`l72` (**46**) | bulb, halo **−1**, image `playfield`, intensity 4–10, fader 0, visible | **bulb** → POINT 0.5 mm *below* the playfield | Set `bulb_halo_height: 5`. Keep `bulb_light: true`. |
| `Flashers` | `FL1`–`FL5` | bulb, halo 58/70, intensity 30 | bulb ✓ | Nothing in prep. |
| `Flashers` | `bg_flash_lower_left`, `bg_flash_lower_right`, `bg_flash_upper_left`, `bg_flash_upper_right`, `bg_logo` | bulb, halo 58, visible false, backglass (e.g. `bg_logo` at y = −300) | bulb → **imported onto the playfield** | Exclude in Blender (§5.3). |
| `Bumpers` | `bumperbiglight1/5`, `bumpersmalllight1/5` | bulb, halo 46/56, intensity 10/50 | bulb ✓ | **Rename** (A.2 names): `bumpersmalllight1` + `_s_Bumper1_Ring` is too long. Suggested: `bbl1/5`, `bsl1/5`. Update `scripts/src/vpx/23_ZFLB_Flupper_Bumpers.vbs` lines 88–89 (`Eval("bumpersmalllight" & nr)`, `Eval("bumperbiglight" & nr)`). Colours change in script → RGB (§5.5, §E.4). |
| `GI_Layer` backwall | `Light001`–`Light012` | bulb, halo 0, surface `WallLightSurfaceHigh` (130 VPU) / `Low` (109 VPU), coloured, fader 2 | bulb → POINT **at the playfield** (surface ignored) | ~~Leave live and exclude from the bake (first pass).~~ **Baked since 3 Dec 2026** (§4.7, *Coloured bulbs and the backwall*): derive folds the surface into the halo (`surface_lights_to_halo`), the hand lightmaps `LM_Light001_backwall`…`012` are hidden after the bake. |
| Sign lights | `DeanLight1`–`4`, `JessLight1`–`4` | bulb, halo 8, surface `DeanSign` / `JessSign` (115 VPU) | bulb → POINT at 8 VPU (wrong Z) | Exclude (first pass). Their lit overlays `DeanBulbNLit` / `JessBulbNLit` are script-driven (`GlfBulbPrims`). |
| `SSLight` | 1 | bulb, halo 28, surface `Wall010` (58 VPU), visible false | bulb → POINT at 28 VPU (wrong Z) | **Baked since 3 Dec 2026**, renamed `SSLight` (`LM_FL_SSLight_MV_RoROrbHi` was 32 chars), Z from the surface fold: 46.4 mm, on the Wall027 plastic. |

**Additive flashers** that will create Blender lights (delete those lights after import, §5.3):
- `f_FL1_`–`f_FL5_` (duplicates of `FL1`–`FL5`)
- `bumperhighlight1/5` (alpha 10000, so ≈ 13.5 W each)
- `Flasherbloom4`
- the 33 hand lightmaps `LM_Light001_backwall`…`LM_Light012_backwall` and `LM_gi006_plastics`…`LM_gi050_plastics`

**Hand lightmaps.** The 21 `LM_gi*_plastics` flashers duplicate what the GI bake will produce. Set them to `visible: false` in the baked pack (§E.2). Keep the 12 `LM_Light*_backwall` as long as the backwall lights stay live.

**Legacy insert primitives.**
- `Insert_Primitives` holds 92 parts: `p<n>` / `p<n>off` for every insert.
- `scripts/src/vpx/07_ZANI_Misc_Animations.vbs` L122 lists `p1`…`p72` in `GlfInsertPrims`. Remove those 46 entries, keeping `JessBulb*Lit` / `DeanBulb*Lit`, and check what consumes the array.
- Then set `visible: false` on all 92 parts (or delete them).
- Exclude them in Blender as well.

**Outline layer.**
- `PlayfieldInsertOutline` is a **ramp** (flat, `height_top/bottom` 0.3, 952 VPU wide = the table width), image `playfield-insert-overlay` (1804×4096 WEBP, the same size as `playfield`), material `Playfield Outlines`, `depth_bias` 100.
- Composite `images/playfield-insert-overlay.webp` **over** `images/playfield.webp` (A.5 step 2) and write the result back to `images/playfield.webp`.
- Then set `PlayfieldInsertOutline` → `visible: false`.
- Checked: the playfield's alpha is 0 at all 46 insert centres, and outline pixels sit around them, so the hole mask survives the composite.

**Other exclusions:** `BallShadow0`–`4`, `FlipperLSh`, `FlipperRSh`, `PFShadowsGION`, `bumpershadow1/5`, `PinCab_*`, `VR_*`, `DMD*`, `InstructionCard`, `debug_*`, `debugKickAim`.

**Script.**
- `script.vbs` in the pack is **untracked** and **generated** by `scripts/Gruntfile.js` (`concat:vpx` → `../table/script.vbs`) from `scripts/src/vpx/**`, `src/game/**` and `src/glf/**`.
- **[pipeline]** What the bake needs is in the game script, and does nothing without the baked layer: `30_ZVLM_Baked_Lighting.vbs` (room brightness that captures base colours lazily, plus the colour sync of §E.4), the `SetRoomBrightness LightLevel` call in `02_ZOPT_User_Options.vbs`, `VLM_Update` in `FrameTimer_Timer` (`03_ZTIM_Timers.vbs`), and the hooks of §4.8.
- **[pipeline]** The `p<n>` insert primitives stay in `GlfInsertPrims` (07_ZANI L122). That array is **index-paired** with `GlfInsertLights`, so removing entries would misalign the two. Updating hidden primitives does no harm.

---

## 4. The paired insert method (from Beat the Clock)

This is what `beattheclock_100.blend` actually contains. Build the same structure for each insert.

### 4.1 Collections

| Collection | Settings | Contents |
|---|---|---|
| `VLM.Bake/Playfield` | Merge, **non-opaque** | `Playfield` (solid mesh, custom material) |
| `VLM.Bake/UnderPF` | Merge, **non-opaque**, **Depth Bias 500** | 72 real insert meshes (+3 extras) |
| `VLM.Bake/Parts` | Merge, opaque | everything else static |
| `VLM.Bake/Movables` | Separate | moving parts |
| `VLM.Bake/Layer1` | Merge, non-opaque, Depth Bias −1000 | plastics (Extrude Plastic GN) |
| `VLM.Lights/Room` | Solid, World = `Room` | base bake |
| `VLM.Lights/GI` | Split | 17 POINT lights, 0.2 W, 2700 K |
| `VLM.Lights/L` | Split | 145 lights = 72 pairs + 1 |
| `VLM.Lights/FL` | Split | 4 flasher POINT lights, 1 W |
| `Setup/Bake Targets` | excluded | 77 flat bake-target meshes |
| `Setup/Layer Separators` | excluded | holdout masks (`Playfield.Mask`, `Plastics.*.Mask`) |

Render settings: Cycles, GPU, Film **Transparent** + **Transparent Glass**, roughness threshold 1.0, 32 bounces (12 transmission).

### 4.2 The playfield

- `Playfield` is a **solid** mesh. It is not cut at the inserts.
- Its material (Surface render method **Blended**) takes a black/white **hole mask image** (`hole_insert_mask3.png`, inverted) and:
  - drives **Transmission Weight** through a Float Curve ((0,0), (0.49,0.24), (1,1));
  - mixes the base colour between the playfield art and a wood mask, so the playfield goes clear over the inserts.
- `Playfield.Mask` is a copy of the playfield 0.1 mm below it. Its material is a **holdout for camera rays only** (Light Path → Mix(Transparent, Holdout)). It is set as the playfield's **Bake Mask**. The result: the playfield bake has alpha where the inserts show through, and the `UnderPF` layer shows through it in VPX.
- `Playfield Light Stopper` is an open-top box (5 faces) from 0 down to −63.5 mm under the whole playfield, playfield material, **Indirect only**. It stops light leaking around under the playfield.

### 4.3 Each insert body (`UnderPF`)

- **Source:** the pinball-parts library, `~/Documents/pinball-parts-main/Inserts/Inserts.blend` (e.g. `Insert - Circle - Starbust 1"`, `Insert - Circle - Clear - 1"`, arrows, rectangles…). The same file has template lights `Light - Insert` and `Light - Insert Area`, plus `BT Insert - …` bake targets.
- **Placement:** at the VPX insert centre; origin z = −0.25 mm; top surface at 0 (the playfield top).
- **Material slots, top to bottom:**
  - `Insert - Plastic <Colour>`, 0 to −6 mm: glass + glossy, colour from a shared colour node group.
  - `Insert - Wood`, −3 to −9.5 mm: invisible to camera.
  - `Insert - Light Dispersion`, a plane at −12.7 mm: invisible to camera.
  - `Insert - Light Stopper`, −19 to −25.4 mm: transparent to camera.
- **Bake To:** a simplified flat target (`Insert-NN-BT`, 41 faces, 2.5 mm thick), **parented** to the insert body and kept in the excluded `Setup/Bake Targets` collection. VLM renders the detailed body and projects it onto the light target mesh.

### 4.4 The two lights per insert

Both lights are **parented to the insert body**, both have **`vpx_object = "lNN"`**, and both live in the Split collection `L`.

| | `lNN` (top) | `lNNu` (under) |
|---|---|---|
| Type | POINT | AREA, shape **Disk** |
| Size | radius (`shadow_soft_size`) 0.0254 m | size **0.0254 m** (1″) |
| World Z | **+2.5 mm** (above the insert) | **−24 mm** (under the insert body) |
| Orientation | — | rotated 180° about Y, so it emits **upward** |
| Energy | **0.01 W** | **0.0785 W** |
| Colour | the insert's colour, via a node group (`Insert - Colors`: White, Red, Green, Blue, Amber, Yellow) mixed with Blackbody 2700 K | white, Blackbody 2700 K |
| Light data | shared per colour (`Insert Light 2700k Red`, …) | one shared datablock (`Insert Area Light 2700k`, 69 users) |
| Mesh / Transform import | on (in Beat the Clock) | **off** |

Recommendation: turn Mesh **and** Transform import **off on both** lights (§2.4). Beat the Clock leaves them on for the POINT, which only works as long as nobody runs Update with that light classified a different way.

The AREA light under the clear plastic produces the lit body of the insert. The coloured POINT on top adds the glow spilling onto the playfield and ball. Both bake into one lightmap per VPX light.

**Making one insert brighter. [pipeline]** Raising its energy hardly works: Cycles' indirect clamp (10) already caps what is seen through the plastic (l7: 3× the energy gave 1.16× the brightness; unclamped it would be 3×). `insert.lightmap_gain` (`{'^l[7-9]$': 2.0}`) sets `vlm_lightmap_gain` on both of the insert's lights, and the add-on multiplies their lightmaps when it copies the renders to the nestmaps. No re-render: Meshes, Nestmaps and Export are enough.

**Render cost:** every insert scenario renders full frame, because AREA lights have no AOI (§2.5). Beat the Clock accepted this at render height 4096 with 72 inserts.

### 4.5 Variant: traced insert bodies (used for Stars Hollow) **[pipeline]**

Matching 46 inserts to library parts by hand is the slowest part of the paired method. The pipeline builds them from the playfield image instead:

- **Outline.** Take the playfield image's alpha *before* any overlay is composited. Label the transparent regions, take the region under each insert light's centre, fill holes, blur by σ = 1 px and trace the 0.5 contour (sub-pixel), then simplify it (tolerance 0.35 px). Converted to VPU this gives the exact hole shape: concave arrows, tilted rectangles, everything.
- **Checks:** each insert has exactly one region; no two lights share a region; no region is implausibly large (>1% of the image).
- **Body** `INS.<light>`, in `UnderPF`: the outline extruded 6 mm, top at −0.25 mm, clear acrylic (transmission 1, IOR 1.49, roughness 0.35, tinted by the light's VPX colour).
- **Well** `INS.<light>.Well`, in `UnderPF`, **Indirect only**: the outline's walls from −3 mm to −29 mm plus a bottom, white diffuse. This replaces Beat the Clock's whole-playfield light-stopper box, which would also shut out under-playfield parts such as subways.
- **Lights:**
  - The imported POINT (from `bulb_halo_height` 5) becomes the top light: 0.01 W, radius 0.0254 m, at +2.5 mm, colour = Blackbody 2700 K × the VPX colour. *Mesh* and *Transform* are locked.
  - `<light>.Under` is the AREA disk: 0.0254 m, 0.0785 W, white 2700 K, at −24 mm, rotated π about Y, with `vpx_subpart = "Under"`.
- **Playfield material** `VLM Playfield`, which replaces the imported one (its non-`VPX.` name keeps Update off it):
  - hole = the hole-mask PNG (pre-composite alpha);
  - print = alpha of the composited image;
  - Transmission Weight = clamp(0.35·hole + hole·(1−print));
  - Base Color = mix(image, white, hole·(1−print));
  - surface render method Blended.

  Clear insert areas pass light; decals printed over an insert stay printed but are slightly translucent.
- **`Playfield.Mask`**: a copy of the playfield mesh 0.1 mm lower, with the camera-ray holdout material, in an excluded `VLM Setup` collection, set as the playfield's *Bake Mask*. The `Playfield` collection is non-opaque; `UnderPF` is non-opaque with depth bias 500.

The result on Stars Hollow's first preview render: the inserts glow through the playfield with their decals on top.

The traced variant is now the fallback. Stars Hollow uses §4.6; set `insert_library: null` in the spec to go back.

### 4.6 Library insert bodies, with holes sized to fit (current Stars Hollow method) **[pipeline]**

This uses the pinball-parts library's insert meshes (`Inserts/Inserts.blend`) **unscaled**. The playfield holes are resized to fit the library parts, not the other way round.

**Beat the Clock's holes are not exact.** Measured against its inserts, each hole is about 1–2 mm smaller than the insert's plastic top, so the playfield art overlaps the rim. The pipeline uses a 1.5 mm margin: hole = library top − 1.5 mm on each axis.

**Library top sizes.** Apply the mirror modifiers before measuring; the raw mesh is half the part.

| Library part | Top (mm) | Stars Hollow inserts |
|---|---|---|
| Insert - Arrow Large | 65.84 × 46.92 | l51, l52 (hooked arrows) |
| Insert - Arrow 2" | 50.86 × 25.03 | l31–l34, l53–l55, l59–l61 |
| Insert - Rect - Starbust- 3/4x 1 1/2" | 37.65 × 18.49 | l21–l28 |
| Insert - Square 1" | 25.4 × 25.4 | l11–l18 |
| Insert - Circle 3/4" High poly | 19.04 | l1, l7–l9, l56–l58, l62–l65, l72 |
| Insert - Circle 5/8" High poly | 15.87 | l66–l71 |

**Step 1: resize the holes in the source art.** Run `scripts/vlm/resize_insert_holes.py`; nothing changes without `--write`.
- It traces each hole from the pack's playfield alpha (centre, long and short side, angle).
- It finds the SVG elements centred on that hole in the mask, target and insert-text layers, using `inkscape --query-all`.
- It scales each element about the hole centre along the hole's own axes. Round shapes are scaled uniformly, and so is text.
- It edits only the `transform` attribute in the raw SVG text, which keeps the git diff small. Rewriting the file through lxml changed every line.
- It writes `build/vlm/insert-holes-report.md`.

Then re-export the images with `scripts/art/playfield_export.py` (`npm run svg-to-playfield`). Inkscape px equal playfield image px; the SVG's "mm" is not a real mm (about 0.929 mm).

**Step 2: check the primitives.** The table's insert primitives (`p<n>` / `p<n>off`) must still cover a hole that grew. Where a hole grew, the primitive's `size` is scaled uniformly by the growth factor. Where a hole shrank, the primitive is left alone. Stars Hollow:

| Inserts | Scale |
|---|---|
| l51, l52 | 1.163 |
| squares | 1.055 |
| l66–l71 | 1.2 |
| pointed arrows | 1.1 |

This only matters for the unbaked table, because the VLM build hides these primitives.

**Step 3: place the parts in Blender.** This is `setup_inserts` with `insert_library` set in the spec.
- Each library part is appended once and its modifiers applied. Its top frame is stored on the mesh: z, centre, long axis, tip end, L, W.
- Each insert gets an object that shares that mesh, unscaled. It is rotated so the part's tip points the same way as the hole's narrow end; symmetric shapes take the smallest rotation. The plastic top sits at −0.25 mm.
- The colour material is the library material nearest the light's VPX colour (White Clear, Red, Green, Blue, Amber, Yellow), linked per object.
- **Bake target.** The library mesh is a full 3D insert, and its lightmap would bake onto every face. Instead, each insert's `bake_to` points at a flat target `INS.<light>.BT` (the hole polygon, 0.5 mm thick) in the excluded `VLM Setup` collection.
- The paired lights are unchanged from §4.5. The AREA disk is min(25.4 mm, 0.8 × the hole's short side), so small inserts don't leak.
- The prep report lists any insert whose hole and library top differ by more than 4 mm.

**Blender 5.x gotchas:**
- Running *Update* from a timer or MCP needs a `temp_override(window, screen, area=VIEW_3D, region)`. Without it, the mode_set poll fails and the update is CANCELLED.
- Appending from `Inserts.blend` can dirty that file if it is open; don't save it.

**Stars Hollow result:**
- 126 SVG elements changed across 46 inserts.
- Most holes are within 0.3 mm of the target. l32, l53 and l54 are about 0.6 mm off.
- **l31 is the exception:** its arrow tip is clipped by Rory's hair art (46.7 mm vs 49.4 mm). Move the insert, trim the art, or accept the overlap.
- **Fit fix:** l51 and l52 were first rotated about 45° and pushed out of their holes. A hooked arrow's bounding box fits it two ways round, so the rotation must come from silhouette overlap instead: try every 1° rotation, plus a mirrored copy, and keep the best. l51 needed the mirrored part. Check fit by how much of the hole the part covers (about 100% expected); overlap ratios (IoU) of 0.85 are normal here because each hole is 1.5 mm smaller than its part.

### 4.7 Replacing other table parts with library parts **[pipeline]**

The rest of the visible static hardware now comes from the pinball-parts library, unscaled wherever possible. The prep step does this from the spec. `scripts/vlm/README.md` lists every rule and its spec section. The four mechanisms:

| Mechanism | Spec section | Used for | How it places parts |
|---|---|---|---|
| Material rules | `materials` | plastics, steel, rubbers, scoop, ramps | Match by object name or by the original VPX material name. The name is remembered on the object, because the first run replaces it. |
| Outline fitting | `library_parts` | lane guides | Fit the library footprint to a VPX wall outline seen from above, as for inserts. Height from the VPX part. |
| Assemblies | `assemblies` | bumpers, flashers, gate brackets, GI bulbs | A group of parts placed at an anchor taken from the table, keeping the library's own layout between them. |
| Special cases | `wire_ramps`, `ramp_starts` | wire ramps, ramp entry flaps | Dedicated code; see below. |

**Assembly anchors:**

| Anchor | Taken from | Used for |
|---|---|---|
| `vpx_center` | part centre and orientation | bumpers |
| `object_base` | the Flupper dome's local −Y as up, ears on local Z | flashers |
| `object` | VLM's gate bracket, whose origin is the axle | gate brackets |
| `light` | the light's position | GI bulbs, coloured bulbs |

Per-anchor options:
- `part_materials` and `palette`: the library bumper and flasher colours are outputs of a colour node group, so a colour is chosen by reconnecting to the named output.
- `scale`: used only for OrbitGate's bracket, which has a 35 mm wire.
- `material` (per anchor, per part, or for the whole assembly): `slot:` picks the library slot by material-name prefix (default: the first slot); `color: light` tints it with the anchor light's VPX colour.

**Library parts that stack** (`library_parts`):
- `align_holes_to: {vpx: other vpx}`: the part's two largest holes are put over the other part's, instead of fitting its own outline. Holes are found from the mesh seen from above (empty regions not connected to the outside).
- `hole_lights: {vpx: [lights]}`: those lights move (x/y) into the part's bulb holes (≥ 10 mm), nearest first, before the assemblies place their bulbs. Once the source pack's lights sit in the holes (Stars Hollow's gi017–gi020 since 3 Dec 2026), it only checks (0.0 mm in the report).
- Stars Hollow's inlanes: fitted separately, the metal guides (Wall5/7) sat 4–6 mm off the plastic guides (Wall228/12), the right one also turned 1°, and the gi017–gi020 bulbs stood 9–12 mm beside the holes, on the guide. Now the metal holes are within 0.8 mm of the plastic ones (their library pitches differ: 39.0 vs 40.6 mm), and the lights are in the plastic guide's holes.

**Coloured bulbs and the backwall** (3 Dec 2026):
- The backwall (`Backwall`, a 2.2 mm wall, side image `backwall`: purple print at ~84% alpha with the four character names) has three bulbs behind each name, `Light001`–`012`, 7 mm behind it at 70 / 59 mm. The skill-shot bulb `SSLight` stands on the Wall027 plastic.
- **Bulbs:** `Bulb.R555.Sleeved`, the glass dome on the light (−6.5 mm offset), its sleeve tinted the light's VPX colour (assemblies `skill shot bulb`, upright, and `backwall bulbs`, lying down facing the panel: `rot_xyz_deg: [90, 0, 0]`). Upright, a backwall bulb's metal base shaded the panel below it, so each name had bright spots under it. The light is a white 2700 K POINT of 3 mm radius inside the sleeve (`fixture.bulb_lights`), so the colour comes from the sleeve, as on a real coloured incandescent bulb. The sleeve's shadow rays pass in its colour (the library *Glass Transparency* group).
- **Not RGB:** the colour is in the bake; VLM_Sync mode 0 makes the lightmaps follow only the brightness of GLF's colour. GLF only ever sets these lights to their own colour or `000000`. If a show ever recolours them, make them `rgb: true` with clear `Bulb.R555` bulbs instead.
- **Light box** (`light_boxes`): a 44 mm box behind the backwall, matte white inside and near black outside, with baffles at the art's three green divider lines. Without it the bulbs lit the open space behind the backwall (the cabinet is 88 mm back): moving them back from the panel only made it dimmer. With it, each section glows evenly in its own colour.
- **Backwall material** (`translucent_panels`): a frosted printed sheet. `plastic_key` takes the art's flat purple background (92% of the image) as the plastic itself, clear frosted acrylic in that colour at roughness 0.7; only the names and lines are ink. As ink, the whole panel was a flat purple diffuser. Ink (image colour, cover = image alpha × distance from the key) mixes a rough tinted transmission with a Translucent BSDF; unprinted plastic is clear at roughness 0.35. Shadow rays pass in the print colour ×0.8, so the bulbs light the sheet from behind (Translucent takes direct light from behind, which refraction can't). The top edge is clear frosted. It moves to `Overlay`, so VPX draws the baked bulbs behind it through it.
- **Energy:** `fixture.energy_mult` 0.6 for the backwall (≈ 0.8 W; 0.4 W looked dim behind the panel), 0.3 for the skill shot (≈ 0.4 W, a GI bulb). From look-dev only (`build/vlm/lookdev/bulbtest/`).

**Hiding what was replaced:**
- **In the bake:** each replaced VPX visual is moved to `VPX.Import.Hidden`.
- **In the baked table:** the finish step sets it `visible: false` (`hide_after_bake_parts`), so its collision stays.
- **Gates:** they keep their live wire, so they get `show_bracket: false` instead (`part_overrides_after_bake`).

**Lessons from Stars Hollow** (each one cost a re-bake):
- **Material rules must skip parts with real art.** The first steel rule took the apron, the plunger cover and the ramp helpers; `allow_images` restricts it to untextured parts and the generic `metal3` texture. Restoring those parts meant deleting them so VLM *Update* re-imported them, then re-sorting them into their bake collections.
- **Keep reference objects' meshes off `VPX.*` names.** VLM *Update* rewrote a same-named mesh and stripped its materials, which left eight plastics and two ramps plain white. Prep now renames each reference mesh to `VLM.Ref.<rule>` and keeps its materials with a fake user.
- **Turn off VLM's import Bevel modifier on plastics.** It runs before *Extrude Plastic*, merges the faces of the 1.6 mm slab, and loses the print layer. The plastic also ended up 6.4 mm thick, poking through Ramp009.
- **Put plastic tops at the VPX `height_top`.** VPX draws plastics as a top face only, and ramps clear them by under a millimetre. Ramp009's floor dips below Wall009's VPX top, so Wall009 also needs a −0.8 mm offset now that the ramp is opaque.
- **Remove wire-ramp points only a few millimetres apart.** Dragpoints placed that close to make a sharp corner turn into spikes once smoothed and run through the library wire geometry. Prep drops any point closer than 3 mm to the previous one.
- **Raise single-wire loops to the wires they continue.** Ramp010 sat 1.6 mm below Ramp003's lower wires, leaving a visible step.
- **Place ramp start flaps on top of the ramp lip,** pitched up the ramp and moved forward until they're clear of the inserts in front.
- **Expect broken texture paths in library files.** Some point to the library author's own disk (`Speckles.002` → a Twilight Zone folder). Relink by file name first, then by image name.
- **Library objects have their own transforms.** Parts sit at different spots in their library files, some rotated or scaled (`Kicker - Williams - Seat` 0.5, its switch and stopper 0.0005, cap screws 0.7). A template appended once and then moved around to evaluate it loses that, so prep records it on the template (`vlm_lib_matrix`) and evaluates each part where it sits in the library, with the lattices its modifiers use. Before this was fixed every template read as identity: the bumper cap screws sat on the playfield instead of on the caps, and the gate bracket offset (−7.3 mm under the axle) was tuned against it, so gate brackets now set `keep_height: false`. Parts placed `offset_from` another part keep their library position relative to where that part was placed (its rotation and scale included).
- **Expect Blender crashes when appending.** Appending many objects from `Flashers.blend` in one call crashed Blender 5.3 inside `BKE_blendfile_append`. Append one or two at a time.
- **Only the inserts are clear.** The hole mask once took every transparent pixel of the playfield art, including the drop-target slots: the playfield went see-through there and dropped targets showed underneath. Derive now keeps only the regions under insert lights (`pf_hole_mask.png`) and writes the rest to `pf_other_holes.png`, which the playfield material makes dark and solid.
- **Library inserts still need wells.** The library insert path dropped the traced-insert wells, and the under-playfield AREA lights then lit everything below the playfield: the light came up through the scoop. Prep builds an indirect-only well per insert again (`insert.library_well`: 2.5 mm outside the hole, 32 mm deep, with a bottom).
- **Insert POINT lights and clear plastic.** The top light is a 51 mm sphere; clear plastic over an insert (Ramp001) showed the sphere as a bright disk. Turning off the light's *Transmission* ray visibility removes it and leaves the glow on the playfield unchanged (tested: turning off *Glossy* does not help).
- **Camera renders only texture what the camera sees.** A spinner flap turned over showed its front texture mirrored (or nothing). Spinner movables use VLM's *Unwrapped Bake* (`use_bake`, a Cycles bake per lighting scenario into a smart-project unwrap in `UVMap`); transferred art lives on `ArtUV` with a material copy that reads it.
- **Cap the lighting scenarios per render (*Max Light.*).** VLM renders all of a render group's scenarios in one Cycles render (a light-group pass each), then denoises and writes each pass in the compositor. With *Max Light.* at 0 (no limit) a 100% bake rendered all 79 at 2085 × 4296: about 1.3 GB per pass, ~100 GB in all, and a 48 GB M3 Max ran out of memory in render group 2. At 10% it never showed. The spec sets `max_lighting: 12` on every run (VLM scales it by 4096 / render height: 11 per render here). More renders per group, but bounded memory.
- **Turn off the file preview on macOS.** With File Preview Type set to Camera View, VLM's save between batch steps hung forever: the EEVEE thumbnail draw waits on Metal (`MTLWorkInFlight::begin_work`). Set File Preview Type to None; prep does this for the session.

- **Find a stray glow from the bake renders, not by guessing.** The scoop glow survived four fixes aimed at the wrong light. `<blend> - Bakes/Renders/<scenario> - Group <n>.exr` holds one render per light per render group: project the part's bounding box with the bake camera (`world_to_camera_view`), then rank every scenario by its mean and peak in that box. For the scoop that gave gi010 (peak 3.7) ahead of gi026 (0.67, already linked away). VLM renders a group with only that group's objects visible to the camera, so a patch hidden under a plastic in a normal render can still be lit in the bake and show through the plastic's clear parts in VPX. To reproduce one, turn off camera visibility on every other bake object. Light linking (`blender.light_exclude`) does work in VLM's renders: gi026 on the scoop went from 8.1 to 0.54.
- **Printed plastics need translucency to glow over GI.** The library `Plastic - Print` shader (`Decal` group) is clear refraction at roughness 0 plus a print that only reflects light from above, and the plastic's own bottom face blocks shadow rays. A bulb under a plastic lit the playfield through it but never the print: the sling plastics baked nearly black over gi016/gi021. The camera also sees the back of the plastic's clear outer shell, so editing only the print branch changed nothing. `blender.plastic_glow` adds a Translucent BSDF in the print colour to the group output (printed areas only, 0.35) and lets shadow rays through at 0.5: the print glows over its bulb, and the playfield under a plastic gets a soft shadow instead of a black one.
- **The scoop glow that survived everything was a hole, not a light.** The library scoop (`drop hole 4`) is open at the bottom between y 729 and 779, in front of ScoopFloor, and nothing sits under it (on a real table, the VUK mechanism does). Looking into the scoop, the camera saw through it into the void under the playfield. VLM bakes nothing there and drops those faces, so VPX drew whatever lies under the table, lit live, as a bright, blurry patch. How to tell: no light's bake render is bright at the spot, playfield reflections off changes nothing, and a camera ray through the spot hits the scoop's thin shell and then nothing. `blender.backings` puts a dark plane, baked into Parts, under such openings (`BK.scoop` at −48 mm).
- **The second scoop glow was the playfield.** After gi010, the always-on light at the scoop came from gi026's pool on the playfield, under Wall009 and seen through the FL5 dome. Excluding the Scoop from gi026 couldn't touch it. gi026 is now at 0.5× (`gi.energy_mult`).
- **Flashers: 1.5×, and softened colour.** At 3× they washed the whole table in their colour. `finish.sync_desaturate` moves an RGB light's lightmap colour toward white (VLM_Sync mode 1 + s; FL: 0.5), since a coloured dome over a white bulb throws less saturated light than it shows.
- **Prep steps that splice shader nodes must survive a re-run.** `setup_toy_glow` removed its own `VLM.Glow.*` nodes on the next run, which also cut the toy's shader from the material output: Luke's Diner rendered solid black after the second prep. It now relinks the original shader before removing its nodes (and repairs an unlinked output). Check a look-dev render after every prep (§5.10).
- **Flasher bulbs are recessed.** In `Flashers.blend` the R89 bulb's origin is the dome's base and the bulb runs −16.4 to +17.0 mm along its axis: half of it sits in the socket under the plastic, and the light is a 0.75 W, 2700 K, 2.54 mm POINT 8.7 mm up that axis, hidden from the camera. Ours were lifted 12 mm (the bulb filled the dome) with the light at the bulb mesh's centre (15.9 mm). Now the bulb sits as in the library and `light_at_object` `at: origin, offset_m: 0.0087` puts the light on its axis, which also works for FL3/FL4 hanging on the back wall. Our flashers stay at 2.83 W (tuned for play), about 4× the library's.
- **Flat rails instead of VLM wall blocks** (`flat_rails`, 3 Dec 2026, trial on Wall022/025/007). The centre line of a VPX guide wall comes from the VLM wall mesh's top face (already smoothed). Two things the wire-guide attempt got wrong: split the outline at its **end caps** (a short edge with a near-U-turn across its two corners), not at the two farthest-apart points (that cut V-shaped Wall025 at its tip and shortened the long curved Wall007 by a fifth); and pair each point on one side with the **nearest point** on the other, not by arc length (the inside of a bend is shorter). The library rail's solidified face carries the brushed *Ball Guide* material; `reverse: true` per wall flips it.
- **Playfield cutouts** (`cutouts`). The library liners are 2" plywood blocks with a hole, made to sit flush with the board: their top faces are dropped (the printed playfield is the top) and the hole outline (the top boundary loop left) is rasterized into `pf_cutouts.png`. Blender image rows run bottom-up: a first version had its row bounds reversed and cut nothing. Anchors are the `MV.*` movables (their pivot and Z rotation), so the holes follow the library parts; `layout_from` places a liner as the library file has it relative to another part (the kicker liner from the Williams seat). Drop targets were first cut to the art's slots (24 x 10.7 mm), which left a black outline between the yellow frame and the wood; the drop-target rects in `playfield.svg`'s masks layer now have no stroke and rounded corners, and the liner is 24.4 x 11.25 mm, so the yellow meets the wood. That still left black specks: derive fills the art's drop-target slots dark, the slots (24.1 x 10.9 mm) were within a pixel (0.28 mm) of the hole, and the mask, cut on the hole outline itself, stepped past the liner's wall in places and showed the hollow plywood block. Two fixes: the slot rects in the SVG are 1.6 units smaller each way (rx 1), so the hole edge always lies on yellow, and a mask pixel is a hole only when the points one pixel away are inside too, which keeps the see-through edge just inside the liner wall for every cutout. The mask is at the art's resolution, so a rotated hole edge shows small stair steps very close up. The 28.6 mm kicker circle became the library's 38 mm round liner. Rollovers: the library *RollOver 2* hole (5.5 x 37 mm) is for a 30 mm wire; the table's wires are longer, so `fit_anchor` stretches the hole to the wire mesh's own bounding box (not its origin, which sits off-centre) plus `margin_mm` [4.5, 7]. Sling arms: Switches.blend sets the oval along the arm's travel, so `rot_deg: 90`; the two leaf switches each sling arm closes get the library's 15.5 mm round cutout (`sling_switches`).
- **Round sign edges.** The Jess/Dean signs are boxes with bulbs 5 mm over the top: a bright top and a dark front with a hard edge between them. `unwrapped_bake.<part>.bevel` rounds every edge except the base (4 mm, 6 segments) before the face unwrap.

The moving parts are §4.8.

### 4.8 Movables **[pipeline]**

Every moving part is listed in the spec (`blender.movables.parts`), because VLM's own detection doesn't work (§2.3). Stars Hollow has 58: 3 flipper bats, 5 diverter blades, 4 gate wires, 2 spinner plates, 11 rollovers, 2 bumper rings, 14 standup targets, 8 drop targets, 3 sling arms and 6 stretched sling-rubber states.

**How a movable is baked [code: `vlm_meshes_baker.py`, `vlm_export.py`].**
- In a **split** collection each object is its own bake: `BM_<object>` plus one `LM_<collection>_<light>_<object>` per light, grouped in a `BP_<object>` script array.
- The object is its own pivot. The baked mesh is stored relative to the object's transform, and the exporter writes the object's location as the primitive's position and its rotation as `RotX/Y/Z` = (deg x, deg y, −deg z), or as `ObjRotX/Y/Z` when *Use Obj Pos* is ticked. `VSIZ` is the object scale.
- *Static Rendering* on the collection makes the exporter write `STRE` (static pre-render) on opaque parts, which can't move. Turn it off on `Movables`.
- What gets hidden in VPX is decided by `vpx_object` (the whole part), except bumpers: `RIVS` (ring) is hidden only if a baked object has that bumper's `vpx_object` **and** `vpx_subpart = "Ring"`.

**Making the script line trivial.** The pipeline copies each source visual into an `MV.<name>` object whose rotation is the VPX rest value, with the mesh re-expressed around it (`setup_movables`). Then the script copies the VPX value unchanged:

| Motion | Pivot | Script on every `BP_` part | VPX reference |
|---|---|---|---|
| flipper | bat primitive's position, Z = −start angle | `RotZ = <flipper>.CurrentAngle` | flipper drawn with `RotateZ(angle)` |
| gate | axle, Z = −rotation, *Use Obj Pos* | `RotX = -CurrentAngle` (one-way), `+CurrentAngle` (two-way) | `gate.cpp`: `RotateX(twoWay ? a : -a) * RotateZ(rotation)` |
| spinner | axle, Z = −rotation, *Use Obj Pos* | `RotX = -CurrentAngle` | `spinner.cpp`: `RotateX(-a) * RotateZ(rotation)` |
| trigger | trigger centre, Z = −rotation | `TransZ = CurrentAnimOffset` (0 at rest, negative going down) | `trigger.cpp` |
| ring | bumper centre, Z = −orientation | `TransZ = CurrentRingOffset × k` | `bumper.cpp` (VPX drops the ring `ring_drop_offset + height_scale/2` = 87 VPU here; `travel_vpu: 24` scales that to a real ring's travel) |
| transy | primitive position, Z = −(RotZ + ObjRotZ) | `TransY` copied from the hidden primitive every frame | `primitive.cpp`: translation is applied before the rotations, so the baked part needs the same Z rotation and no X/Y rotation |
| droptarget | primitive position, Z = −RotZ | `TransZ`, `RotX`, `RotY` copied from the hidden `pDT` primitive every frame (Roth `DTAnim`) | as transy |
| visible | anywhere (centre of the part) | the script's `<rubber>.Visible = v` becomes `VLM_SetVis BP_…, v` | the hidden VPX rubber must stay hidden |

Why the copies: VLM's own primitive objects carry a mesh flip in their rotation (e.g. Euler (0, 180°, θ) or (180°, 0, θ)), which the exporter writes as `RotX`/`RotY` = 180. With that, `RotZ = CurrentAngle` turns the wrong way (`LFLogo` would need `RotZ = 62 − angle`). Using the gate's *ObjRotZ* for the yaw matters too: a primitive applies `RotZ` before `RotX`, the gate applies its swing before its yaw.

**Script hooks (`vlm_finish.py`).** Flippers, gates, spinners, triggers and bumpers raise `<name>_Animate` while they move, even when invisible. The finish step writes `VLM_Mv_<part>` subs and writes the `_Animate` sub that calls it, or sets the `VLM_On_<name>` hook which the game script's own `_Animate` calls (flippers). Primitives the script moves itself (Roth's `DoSTAnim`, the sling timers) are polled from `VLM_Update` in `FrameTimer`, which runs after `DoSTAnim`.

**Hide from others** is on for flippers, gate wires, spinner plates and the stretched rubbers: their rest-pose shadows would otherwise be baked into the static parts.

**Library swaps.** A movable can name a library part (`library:` → `movables.libraries`).
- `fit`: the part is placed to match the table's current part: 4 Z rotations (and a mirror, for right-hand parts, if `mirror: true`), chosen by mean nearest-point distance between the two meshes; X/Y centres matched and Z by `z: top|bottom|center`, or `translate: none` to keep the library origin on the pivot (flippers: origin = axle); `scale: source` stretches it to the current part's size (spinner plates). Stars Hollow's fits are all within 3.7 mm.
- `art`: the current part's art moved onto the library part's faces of one material slot. On each side of the thin axis, the current part's flat art face (|normal| > 0.98, so rods and bevels don't count) gives an affine (plane coords → UV) map; `map: stretch` stretches that art rectangle over the library face (spinner plates: the VPX plate's axle rod is part of its mesh), `map: metric` keeps it at real size (bell drop targets). Those faces get the current part's VPX material.
- `materials`: swap a library material slot (thin standups: *Target - Plastic Red* → *Target - Plastic White*).
- Gate wires use *Gate Wire - W* stood up with `rot_deg: [90, 0, 0]` and scaled uniformly by gate length / 115 VPU (the 62 mm wire that matches *Gate Bracket - 1*). Bumper rings use *Bumper Ring*, which fits the library bumper base and cap (ring top 36 mm, cap from 33 mm).

**Spinner backs (`back_split`).** A flap bakes at rest, so its back faces up-table, away from nearly every light, and showed dark every time the flap turned over. Prep moves the back faces of its plastic and art (not the metal) to a second movable `<name>B`, turned 180° about the axle so they bake facing the player. Finish sets that part's `prim_rot1_x` (RotX) to 180 in the pack and drives it with `RotX = 180 + (-CurrentAngle)` in the same `_Animate` sub. This works because the library flap is centred on its axle.

**Blades (`blade: true`).** A VPX flipper with no visual primitive (the diverters) gives VLM nothing to import. Prep builds a stadium-shaped blade instead: from the pivot to `flipper_radius_max`, `thickness_vpu` thick (spec `movables.blade`, 4.5 VPU as the metal wall guides, never thinner than the flipper's own radii), `height` VPU tall on the flipper's `surface`, at its start angle. The blade remembers the flipper's VPX material (`metal0.8.metal3`, `ombra`), so the ordinary material rules give it steel or the pink ramp plastic. The pink rule's `collection: Parts` doesn't apply to movables. Finish hides the VPX flippers (`hide_after_bake_parts`).

**Left live:** the plunger (VLM imports no plungers).

### 4.9 Clear ramps **[pipeline]**

Worked out on `Ramp001` over 14 Dec 2026 (look-dev renders in `build/vlm/lookdev/haze/` and `lookdev/gnarly/`). Spec: the `clear ramp` rule in `blender.materials`, `blender.bake_collections.ClearRamp`, `finish.render_probes` and the `^BM_ClearRamp$` part override.

**Its own see-through collection.** In `Overlay`, the ramp's glass refracted the playfield under it and baked it in: an opaque picture of the playfield that covered the ball in VPX. In its own `ClearRamp` collection (named `Ramp` until 20 Dec 2026) (non-opaque, live rendering) it becomes its own `BM_ClearRamp`, which can carry a refraction probe and a depth bias without touching the plastics.

**Draw order: give the ramp a large negative depth bias. This was the main problem.** `BM_Playfield` is drawn in the see-through pass with *Hide parts behind* on (§E.4a). Wherever VPX sorted it after the ramp, it painted over it: the ramp vanished in places, worst at its top end by the wire ramps, and no amount of bake brightness, tint or refraction setting helped. Depth bias −500 on `BM_ClearRamp` fixed it (the part wanted on top gets the most negative bias; Gnarlybot's ramps use −15). Check draw order before tuning materials.

**Layer separator (bake mask).** VLM renders a part's bake mask with it, camera-visible, while everything else is indirect only. `Ramp001.Separator` is the ramp's faces, each moved 0.3 mm to the side away from the camera and enlarged 4%, with a holdout for every ray except shadow rays (`VLM Glass Separator`): light that went through the glass ends there as alpha, and the playfield keeps the ramp's shadow. Ramp alone, it bakes at median opacity ~0.03–0.06.
- `Playfield.Mask`'s camera-ray-only holdout caught nothing behind glass, and neither did a transmission-ray-only holdout in the first tests. VLM's own `Layer Separator` (in Warlok: holdout on transmission rays, gated by `VLM.BakeInfo`) is worth retesting now that the test setup is fixed (below).
- A separator built by inflating the mesh along its normals failed on half the faces: the VPX ramp's normals are inconsistent (81 of 216 faces). Pick each face's side from the camera instead.

**Make the edges catch light (after the Gnarlybot ramps).** A clear ramp reads by its edges. The base bake only sees the room, and Stars Hollow's room is dim (0.3 diffuse, desaturated): a plain clear ramp bakes as a dark grey film that disappears wherever no lightmap reaches.
- `modifiers`: Weld (0.05 mm; VPX ramps have loose vertices), consistent normals, Bevel limited to 30° edges (1.5 mm, 3 segments), smooth shading. Without rounded edges the edge material has nothing to catch.
- `edge_glass`: a bevel-normal edge mask (`VLM Clean Edges`, radius 8 mm) picks the edges; they get Glass + 4% white Diffuse + 12% mirror Glossy, and the flat areas keep `Plastic - Clear` (speckles 0.3, scratch 0.1). Gnarlybot's values.
- The bevels only reach an unwrapped bake with the add-on fix in `VLM_UPSTREAM_ISSUES.md` #20 (26 Dec 2026).
- **Brighter or dimmer without a bake:** `finish.materials` *VLM.ClearRamp* `brightness` (0 to 2) scales the room-lit part of the ramp; run `vlm-finish`.
- **Tried and dropped (26 Dec 2026, commit `727c5514`):** the pinball-preservation-toolkit's glass + lit body, alpha-blended at 25% opacity with VPX's refraction. In game the outline vanished, the ramp read as a dull film, and the refraction broke up the playfield text and the wire ramps behind it. Test renders had flattered it: judge ramp looks in VPX.
- `haze`: 6% (75% Translucent, 25% Diffuse) on the flat areas gives the body some presence. Plain diffuse haze read as a smoky, darker sheet with the GI on; translucent haze glows from the GI below but stays dark where only the room lights it. 15% haze alone (no edge work) was still invisible between lightmaps.
- Not yet needed, if the ramp still reads too dark: a larger white-diffuse share on the edges (30% made the whole outline read under room light alone, at opacity 0.27 instead of 0.15). Avoid emission for this: VLM renders every lighting scenario with it, so it would add up in every lightmap.
- Refraction tint and `global_emission_scale` changed little; the probe changed little either way.

**Look-dev pitfalls.** Exclude `VLM.Result` and `VPX.Import.Hidden` from test renders: the previous bake's `BM.Ramp` sits exactly on the ramp and showed through the glass, which made every separator look broken for an afternoon. Render the ramp as VLM does (ramp and separator camera-visible, everything else camera-invisible) over a background render, and judge it under **room light only**, which is what the base bake sees; the lightmaps add the rest. VLM's nestmaps store see-through parts with colour already multiplied by alpha, so a semi-transparent texel's colour never exceeds its alpha: that is normal, not a loss.

**After a change to the ramp:** a material change invalidates every `Group` render (the others see the ramp in reflections and shadows); a shape change invalidates the object masks too. Delete those and `batch_manifest.json` before *Batch All*; the per-object (split) renders can stay at a small cost in accuracy.

---

## 5. Phase B — Blender import and scene prep

### 5.1 First import

1. Open a new, empty Blender file (delete the default cube, light and camera). Save it next to the `.vpx` **before** importing; the cache path depends on it.
2. *Scene properties → VPX Light Mapper → Import options:*
   - **Convert inserts: off** (paired method)
   - Convert plastics: on
   - Light Size 5, Light Intensity 250
3. Click **Import** and choose the `.vpx`.
4. Check: *Render → Device* = GPU, and *Preferences → System → Cycles* = **Metal**.
5. **Starting settings, set once after the first import** (Stephen's defaults):
   - *Scene → VLM*: PF Render Height **4096**, Render Ratio **10%** for the first bake (100% for the final one), Texture size **8192**;
   - *Render*: max samples **512** for both viewport and render;
   - hide `VPX.Import.Hidden` in the viewport (eye icon).

   The pipeline applies these on the first import only (`initial_settings` in the spec).

**Normals. [pipeline]** On Blender 4.1+ the importer drops VPX's normals, so every imported primitive bakes faceted (`VLM_UPSTREAM_ISSUES.md` #21). Prep's `restore_primitive_normals()` puts them back from the pack's meshes after every Update, matched by position and nearest face normal so hard edges stay hard. `check_primitive_normals()` reports any that a later step lost. `Scoop` is always listed as skipped: its mesh comes from the parts library.

### 5.2 Organise collections

- Rename the light collections short: `All Lights` → split into `GI`, `L`, `FL` (each **Split**).
- Move every GI light (`gi*`) to `GI`, every insert light to `L`, and every flasher / bumper lamp to `FL`.
- Move `World` lights out and delete `VPX.Env.L*` if you light the room with an HDRI (§5.6).
- Create the `UnderPF` bake collection (Merge, non-opaque, Depth Bias 500).

### 5.3 Exclude from the bake

Move these objects to `VPX.Import.Hidden` (or delete them, for lights):

- Backglass lights.
- Lights auto-created from additive flashers you don't want baked (§A.3).
- Legacy insert primitives.
- The outline layer (if it's still present).
- Shadow objects (`BallShadow*`, `FlipperLSh/RSh`, shadow flashers).
- VR / cabinet / DMD objects and their lights.
- Collision-only geometry (`zCol_*` materials).
- Debug parts.
- Lights you're leaving live.
- Delete any stray `InsertCup` and `<light>.Bulb` / `<light>.Socket` meshes. **Delete them; don't just hide them.**

### 5.4 Fix lights that sit on surfaces

For any **bulb** light with a `surface` that you do bake:
1. Set Z = (surface top height + `bulb_halo_height`) × 0.00053975 m.
2. Untick *Transform* in the N panel → VLM.

### 5.5 Lights

**GI**
- Energy from import = 0.1349 × intensity W. Beat the Clock uses 0.2 W.
- **[pipeline]** `gi.energy_mult` scales single GI lights (regex on the name). Stars Hollow's sling and inlane GI (gi015–gi022) is at 0.45×: next to the bright pink art it made flat, saturated pools. GI radius 11 mm: at 5.4 mm the posts threw hard, spiky shadows across the lower playfield. The bonus lane guides' GI (gi006–gi009) is at 0.3× so the lit bonus inserts stand out (30 Dec 2026).
- **[pipeline] A GI light's sphere can show as a white disc.** The 22 mm sphere is hidden from the camera, but not from glossy or transmission rays, so it showed through the clear ramp and mirrored in the playfield at gi058. Adding a bulb mesh doesn't cover it, and hiding it from transmission leaves the reflection. `gi.radius_by_light` makes single lights bulb-sized (gi058: 4.5 mm), which reads as a lit bulb. The lane guides show the same discs and were left alone.
- **[pipeline] Boxed-in bulbs.** `gi.boxed_in` reports the share of each GI light's rays blocked within 16 mm (`blender-report.md`) and warns from 60%. It never moves a light. It found the right sling rubber running through gi015 (83%); the light moved in the pack to (686, 1537), now 21%, like its left twin gi022. gi011 (60%) sits inside the Mansion on purpose.
- Add a Blackbody node (2700 K) for colour, with base colour white. **Or bake GI white and colour it in VPX** (Stars Hollow since 2 Dec 2026, below).
- **[pipeline] White-baked GI.** `gi.white_bake` gives each GI light a plain white emission and *RGB Led*; finish binds it with VLM_Sync mode 1, so the lightmaps take GLF's GI colour and GI colour can change without a re-bake. **VPX multiplies a lightmap by its `Color` bytes / 255 as linear values, with no sRGB decode** **[code: `utils/color.h` `convertColor`, `primitive.cpp` ~L1021]**. So a colour byte string means something cooler than its sRGB reading: GLF's `GIColor2700k` = `ffa957` (the sRGB of 2700 K) tints like a **~4000 K** light. Cycles' Blackbody output has luminance 1 (measured); normalised to max channel 1 it gives the VPX bytes for a temperature: 2700 K `ff6a19`, 3000 K `ff7a27`, 3200 K `ff8331`, 3500 K `ff9242`, 4000 K `ffa760`. Prep divides the bake energy by the luminance of the play colour read the VPX way (`gi.play_color_const`, resolved from `scripts/src` by derive; `ffa957`: ×1.406), so in play the GI is as bright as `energy_w` of luminance-1 light, the brightness Combo C was tuned at. Look-dev shows white GI in the play colour (`gi_color` / `gi_kelvin` preview other play colours at the same luminance). This also applies to unbaked VPX lights: `ffa957` on a VPX light is ~4000 K there too.
- Real bulbs: append `Bulb.R555` from `pinball-parts-main/Bulbs/Bulbs.blend` (real scale ≈10×10×23 mm) and place linked duplicates at each GI light in `Parts`. Origin and rotation alignment are **unverified**; check one first.
- Untick *Mesh* on any GI light you hand-edit.

**Inserts**, for each insert light `lNN`:
1. Append the matching insert body from `Inserts/Inserts.blend` into `UnderPF`, at the light's XY, top at z = 0. Pick the shape and size from the VPX insert (the old `p<n>` primitive's mesh, or the playfield hole).
2. Assign the plastic colour material and a bake target (append `BT Insert …`), and set the body's **Bake To** to the target. Parent the target to the body.
3. Turn `lNN` into the top light: POINT, radius 0.0254 m, **0.01 W**, insert colour + 2700 K, at z = +2.5 mm. Parent it to the body. Untick *Mesh* and *Transform*.
4. Duplicate it (Shift-D) → `lNN.001`. Change it to **AREA Disk**, size 0.0254 m, **0.0785 W**, white 2700 K, rotated 180° about Y, at z = −24 mm. Confirm its VLM *VPX* field is still `lNN`.
5. Paired lights carry no `InsertCup`. Make sure none exists.

**Flashers and bumper lamps**
- Keep their import energy, or tune it.
- For lights recoloured from the script, tick **RGB Led** on **every** light of that VPX light, so it bakes white.
- Don't group lights with different falloff curves into one lightmap.

### 5.6 World, units and view

- **World:** neutral HDRI (`bank_vault_4k.hdr`), Background strength **0.4** to start; this is a guide value, not a convention. Check the world hasn't been swapped (that was the "washed-out viewport" issue). Beat the Clock's `Room` world holds several HDRIs (`bank_vault_4k`, `aircraft_workshop_01_4k`, `canada_montreal_thea-3K`, plus VPX's env image) with Background strengths of 0.3–1.0.
- **Desaturate the HDRI [pipeline].** `bank_vault_4k` averages (0.76, 0.69, 0.55); once the room was the main fill of the upper playfield (0.30 diffuse) it cast the playfield brown and the apron beige. `world.hdri_saturation: 0` mixes the HDRI toward its luminance (RGB to BW). Not Hue/Saturation: at saturation 0 that greys to the brightest channel and brightened the room ~6%. Beat the Clock desaturates its HDRIs too.
- **Split the room by ray type [pipeline].** At 0.4 for every ray the HDRI fill-lit the whole table evenly: the upper playfield looked studio-lit, GI pools barely showed and nothing cast much shadow (compare a real table, e.g. Dracula, where nearly everything visible comes from a bulb). `world.diffuse_strength` sets what diffuse rays see (Stars Hollow: 0.06 at first, **0.30 since 2 Dec 2026**: at 0.06 everything above the slings went dark and muddy, because the upper playfield has few GI bulbs and depended on the room for fill; look-dev renders, §5.10, picked 0.30, while 0.45 started to look like daylight); glossy, transmission and camera rays still see `world.strength` (0.4), so chrome, clear ramps and the playfield coat keep their reflections. Light Path → max(glossy, transmission, camera) → Map Range → Background Strength.
- **Playfield coat [pipeline].** `blender.playfield`: roughness 0.5 under a clear coat (weight 1, roughness 0.05, IOR 1.5). The matte 0.35 playfield reflected nothing.
- **Judge previews in AgX [pipeline].** *Standard* clips early, so energies tuned through it come out too high. The baked pack's `tonemapper` comes from `finish.table_overrides`: currently **0 (Reinhard)**. AgX (1) was tried because Reinhard clipped the saturated pink GI pools, but 0 and 1 looked the same in VPX (§10). The VPW guides credit AgX with red-insert hot spots: check that no VPX setting overrides the table's tonemapper before ruling it out.
- Stars Hollow's HDRI: `~/Documents/pinball_tables/starshollow/vlm/bank_vault_4k.exr`. Beat the Clock's `.hdr` path (`~/HDRI/…`) doesn't exist on this Mac.
- **Camera:** VLM's *Fit Camera* defaults to an inclination of 15°. The pipeline calls it on every run.
- **Units:** `scale_length` must be 1.0.
- **View transform:** VLM caches renders as EXR. The view transform affects viewport previews, not the cached renders (as far as checked: renders are written to `.exr`). The pipeline sets *Color Management → View* once, on the first import (`initial_settings.view_transform`, Stars Hollow: **Standard**), and never again, so a change made in the `.blend` sticks.

### 5.7 Playfield (paired method)

1. Replace the imported playfield material with one named **without** a `VPX.` prefix, so Update leaves it alone. Build it like §4.2: hole mask → Transmission Weight (Float Curve) and a base-colour mix; Surface render method Blended.
2. Set the `Playfield` bake collection to **non-opaque**.
3. Duplicate the playfield as `Playfield.Mask`, 0.1 mm below it, with a camera-only holdout material. Put it in an excluded collection and set it as the playfield's **Bake Mask**.
4. Add an **Indirect only** light-stopper box under the playfield.
5. Render: Film Transparent + Transparent Glass, roughness threshold 1.0, transparent bounces 16 (VPW: 16–32; 8 vs 32 made no difference on Stars Hollow, 16 is headroom; 16 vs 32 checked again on 30 Dec 2026 with the 2 mm ramp shells: no visible difference).
6. **No pure black in the playfield art [pipeline].** Black bounces no light, and VLM prunes lightmaps whose influence is under its threshold. `playfield.black_floor_srgb: 17` (#111111, the VPW minimum) lifts the material's base colour with a Lighten mix.

### 5.8 Materials

- **Metals:** link from `pinball-parts-main/Shared/Materials.blend` (`Metal - Steel`, `Metal - Chromium`, `Metal - Aluminium Polished`, …). Blender material names are `VPX.Mat.<vpxmaterial>[.<image>]`; names can contain dots.
- **Bumper caps:** `VPX.Mat` node group input 14 (translucency) ≈ 0.4.

### 5.8a Materials from Beat the Clock and the earlier Stars Hollow `.blend` **[pipeline]**

What Beat the Clock (and Stephen's earlier `vlm-again` Stars Hollow `.blend`) use, compared with VLM's imported `VPX.Mat.*`:

| Part | Material | Notes |
|---|---|---|
| Plastics (walls) | `Plastic - Print` | `Decal` group: printed image, *Transmission Max* 0.8, UV from an `Attribute`. Modifiers: **Plastic - Extrude** (*Thickness*, *Enlarge Amount*, *Z Offset*), **Plastic - Apply Decal - NoExp**, **Bevel - NoExp**, **WeightedNormal** |
| Clear ramps | `Plastic - Clear` | group with speckles/scratches and table coordinates; its own non-opaque `ClearRamp` collection, with a layer separator, edge glass and rounded edges (§4.9). The same material is in `pinball-parts/Shared/Materials.blend` (scratches 0.2 there) |
| Wireforms, scoop, metal parts | `Metal - Steel with AO dirt` | anisotropic glossy, iron n/k via *Thin Film Interference*, dirt and dust groups (`pinball-parts/Shared/Materials.blend`) |
| Screws, posts, rubbers | `Screw - Zinc/Nylon with NM`, `Plastic - Peg …`, `Rubber - White/Black` (noise bump) | not yet carried over for Stars Hollow |
| Bulbs | `Bulb - Glass` (volume scatter), `Bulb - Filament Off` | with the real bulb meshes |
| Inserts | glass + transparent (shadow/diffuse rays) + anisotropic glossy; colour from a shared colour group; **sunburst from the library meshes' faceted geometry** (Pointiness-driven) | plus camera-invisible *Light Dispersion*, *Wood* and *Light Stopper* layers |
| Render | Filmic, Medium High Contrast; 512 samples; 32 bounces (4 diffuse, 12 glossy, 12 transmission); caustics on; no clamping | Stars Hollow uses Standard; indirect clamp 10 |

The pipeline appends these once (`blender.materials` in the spec), then reassigns them every run. Assignment is by object name, or by VPX material (`metal`, `metal0.2`, `metal0.8`, `metalshiny`). Material names that don't start with `VPX.` survive Update.

**Blender 5.x API change:** geometry-nodes modifier inputs are no longer ID properties (`mod["Input_4"]` raises "doesn't support IDProperties"). Use `mod.properties.inputs.Input_4.value` (also `.type` and `.attribute_name`).

**Traced inserts get their sunburst from the material.** The traced body has no facets, so the insert material bumps the underside (downward-facing faces only) with a radial pattern, `|sin(24·atan2(y, x))|` in object coordinates. Lit from below, that refracts into a starburst. The plastic is 88% transmissive, so unlit inserts read as pale plastic instead of black. The AREA disk is capped at 80% of the insert's smaller dimension; a 25 mm disk under a 12 mm insert leaked light under the playfield.

### 5.9 Occlusion

1. Click *Select Occluded Parts*, review the selection, then click *Indirect*.
2. If it fails with the `IndexOB` error, enable *View Layer → Passes → Object Index* and retry. If it still fails, skip this step (the gain was small: +8 objects).

### 5.10 Look-dev renders instead of test bakes **[pipeline]**

Tune lighting with full-table Cycles renders, not bakes: a bake plus a VPX check takes about an hour, a render 15–20 s. The bake is a sum of the same light contributions, so balance carries over; absolute brightness in VPX (tonemapper, `global_emission_scale`) still needs a check after the real bake.

`scripts/vlm/vlm_lookdev.py`, run inside Blender with the prepped `.blend` open:

```python
import runpy
ns = runpy.run_path("/Users/stephenjones/code/starshollow/scripts/vlm/vlm_lookdev.py")
ns["render_set"]()                                     # current settings, all scenes
ns["render_set"](variant={"world_diffuse": 0.3, "gi_mult": 1.3}, scenes=["gi_inserts"], tag="try1")
ns["register"]()   # Render Properties > VLM Look-Dev: full set / draft buttons (until Blender restarts)
```

- **View:** orthographic, straight down, framing the cabinet. The VR cabinet primitives (`PinCab_*`, kept in `VPX.Import.Hidden`) are linked in for the render; a copy of `PinCab_Cabinet` has its lid over the top of the playfield removed (on a real machine the backbox sits there). Backbox, backglass and room are left out.
- **Room:** lights the table as in the bake, but the render is transparent and composited over near-black, so the HDRI never shows as background.
- **Scenes:** `room` (lights off), `gi`, `gi_inserts` (every third insert, a stand-in for mid-game; pass `inserts=[...]` to choose), `gi_inserts_fl`, `all`.
- **Variant knobs** (temporary; everything is restored after the render): `world_diffuse`, `world_strength`, `gi_mult`, `gi_mult_re` (`{regex: x}`), `gi_kelvin`, `insert_mult`, `flasher_mult`, `plastic_translucency`.
- **Output:** `build/vlm/lookdev/<tag>/<scene>.png`. 128 spp at 2000 px tall, denoised: 15–21 s per scene, ~90 s per set. 32 spp draft: ~5 s.
- Nothing in the scene or the bake setup changes, and it refuses to run while a render or bake is running.
- **Comparing light levels without rendering:** each scenario has its own render, so add up the last bake's EXRs instead (world × room level + each light × its colour bytes / 255), per render group, then tone map. That shows what the bake shows, from the bake camera, which a look-dev render from another angle doesn't (inserts look different at a slant). Used for the bonus lanes on 30 Dec 2026; use the pack's `tonemapper` (AgX), not Reinhard as that round did.
- **Own test scripts:** loop over `list(collection.all_objects)` when setting `hide_render`. Looping over `all_objects` directly skips most of the objects, so "off" lights stay on.
- Once a variant wins, put its values into `spec.yaml`, run derive → prep, and clear renders as §A.3 says (a world change needs a full re-render).

**2 Dec 2026 round** (top-down, GI + inserts): room fill was the only knob that fixed the dark upper playfield; raising GI or sling GI brightened only the lower half; 3500K vs 2700K was subtle; plastic translucency 0.6 barely showed from above. The pick ("Combo C"): `diffuse_strength` 0.30, GI 0.39 W at 3200K, slings 0.45×. The red/blue backboard flashers (`bbl`/`bsl`) still flood the top corners, and the slings may be slightly hot.

**2 Dec 2026, second round** (after the VPW guides): HDRI desaturated (`x02_room_desat`: the upper playfield lost its brown cast); transparent bounces 8 vs 32 identical (`x01_*`); GI baked white and previewed in its play colour, `ffa957` (~4000 K) vs 3200 K vs 2700 K (`x04_gi_colour_compare.png`) at matched brightness (luma 75.1–75.3, Combo C 74.4). The difference is a mild warmth shift; the in-game colour is now a script constant, not a bake setting.

### ▶ Stars Hollow — Phase B

- **Light collections:**
  - `GI`: `gi006`–`gi027`, `gi050`, `gi053`–`gi058`.
  - `L`: the 46 insert lights.
  - `FL`: `FL1`–`FL5`, `bbl1/5`, `bsl1/5`.
- **Delete these lights:** `f_FL1_`–`f_FL5_`, `bumperhighlight1/5`, `Flasherbloom4`, all 33 `LM_*` flasher lights, `bg_flash_*`, `bg_logo`.
- **Hidden:** the parts listed in Phase A. (`Light001`–`012`, `SSLight` and the sign lights were hidden in the first pass; all are baked in `FL` now.)
- `bsl1/5` and `bbl1/5` → **RGB Led** on.
- **Plastics:** keep the custom `Plastic - Print.001` (HASHED) material and the `Extrude Plastic` Geometry Nodes modifier. `Wall30` / `Wall31` look more translucent than `Wall009` / `Wall010`. They are ≈35% thicker (0.0046 vs 0.0034 m) and closer to a GI bulb. Unresolved (§9).
- **Metal-like materials** to swap: `Metal`, `Metal0.2`, `Metal0.8`, `MetalShiny`, maybe `bumpermetal`. **Not** `Peg`, `Plastic Cobalt Blue`, `zCol_*`, `bumperscrew*`.
- **Bumper caps:** primitives `bumpertop1/5`, materials `bumpertopmat1/5`.
- **Playfield hole mask:** the **alpha channel of the flattened `playfield.webp`**. Use *Image Texture → Alpha* → Invert → Float Curve → Transmission Weight. No separate mask image is needed.

---

## 6. Phase C — Bake

1. Save the `.blend`.
2. *Batch All* settings:
   - **Export mode: `Hide`**, not the default `Remove All`. Remove modes delete baked parts and their images from the table, and therefore from the pack.
   - Render height: start low (e.g. 1024) for a check pass. 4096 = 16× the pixels of 1024.
   - Texture size 4096 or 8192.
   - Denoise prefilter: try `FAST`.
3. Run *Batch All*. Watch the system console.
4. Inspect with *Load Renders* on `VLM.Result` objects in Rendered view.
5. **When the bake changes:**
   - Lighting changed → clear `Renders`.
   - Objects moved, added or removed → clear `Object Masks`.
   - Scenario list changed → empty `VLM.Result`.
   - Or use **Clear Entire Batch**.

**Timing reference:** a 25% bake on an M3 Max took ~24–33 min, mostly render. Paired inserts render full frame (§2.5).

**Full bake, 30 Dec 2026:** 6 h 44 min after *Clear Entire Batch* (render 6 h 26 min, meshes 5 min, nestmaps 10 min, export 1 min).

**Where the time went (1 Dec 2026, stock 3.0.21).** Preview bake (87 scenarios, 730×1504): camera groups 3 min, unwrapped bakes ~11 min (4 parts × 87 scenarios, ~2.7 s fixed cost per bake call), meshes 2 min, nest 5 min. 100% bake (79 scenarios, 2 spinners unwrapped): render 2 h 28 min, of which ~60 min camera passes (30–60 s per pass of 11 scenarios) and **~80 min in five 15–17 min stalls** (one pass in group 2, the single `L-l9` render of group 9, SpinL `FL-bbl5` / `L-l24`, SpinR `FL-bbl5`). The same bakes took seconds at preview size, so the stalls are not render cost. Unexplained so far: check for macOS sleep / App Nap (`caffeinate -dims`), Metal kernel recompiles (Preferences → System → Cycles kernel optimization) and swap, and `sample Blender 10` during one.

---

## 7. Phase D — Test in VPX

Open `<table_src> - VLM.vpx` in the VPX BGFX build, then check:

- Every `LM_*` part has a non-empty `lightmap`. An empty value means the lightmap is never driven.
- Inserts, GI and flashers fade with the game.
- No double glow, and no frozen legacy inserts.
- Ball shadows and reflections come from the kept lights.
- Room brightness (§E.3).

---

## 8. Phase E — Back into the pack, then finish

### E.0 Convert

```
VPinballX_BGFX -Convert "<table_src> - VLM.vpx" <pack folder>
git diff --stat
```

Expect:
- new `parts/BM_*`, `parts/LM_*` and `meshes/*.glb` files;
- `images/VLM.Nestmap*`;
- `materials/VLM.Bake.*`;
- baked parts with visibility off;
- baked lights with `bulb_light: true` and `show_bulb_mesh: false`;
- a changed `script.vbs`.

### E.1 Script arrays

Copy the block between `' VLM  Arrays - Start` and `' VLM  Arrays - End` from the converted `script.vbs` into the script's **source** (for a generated script). Rebuild the script.

### E.2 Lights after baking

On every baked light:
- `visible: false`: the lightmap now provides the glow; VPX's own halo would stack on top.
- Keep `show_reflection_on_ball` and `shadows` as wanted.

Also set `visible: false` on (or delete) any hand lightmaps and flashers that the bake replaced.

### E.3 Room brightness

Baked parts ignore VPX's room light, so day/night has to modulate the bake materials. The routine below dims the bake materials' base colour (`VLM.Lightmap` is unused). Call `SaveMtlColors` from `Table1_Init`, **not at global scope**; `GetMaterial` fails there with E_FAIL.

```vbscript
Dim RoomMtls: RoomMtls = Array("VLM.Bake.Solid", "VLM.Bake.Active")  ' plus any material finish.materials adds
Dim RoomBase(1)

Sub SaveMtlColors()
    Dim i, wl, ro, gil, th, ed, ea, op, base, gl, cc, mt, oa, el, ef, fr, sc
    For i = 0 To UBound(RoomMtls)
        GetMaterial RoomMtls(i), wl, ro, gil, th, ed, ea, op, base, gl, cc, mt, oa, el, ef, fr, sc
        RoomBase(i) = base
    Next
End Sub

Sub SetRoomBrightness(lvl) ' lvl 0..1
    Dim i, wl, ro, gil, th, ed, ea, op, base, gl, cc, mt, oa, el, ef, fr, sc, r, g, b
    For i = 0 To UBound(RoomMtls)
        GetMaterial RoomMtls(i), wl, ro, gil, th, ed, ea, op, base, gl, cc, mt, oa, el, ef, fr, sc
        r = Int((RoomBase(i) And &HFF) * lvl)
        g = Int(((RoomBase(i) \ &H100) And &HFF) * lvl)
        b = Int(((RoomBase(i) \ &H10000) And &HFF) * lvl)
        UpdateMaterial RoomMtls(i), wl, ro, gil, th, ed, ea, op, RGB(r, g, b), gl, cc, mt, oa, el, ef, fr, sc
    Next
End Sub
```

The `GetMaterial` / `UpdateMaterial` signatures are from `docs/Script API Reference.md`. Choose a minimum level so the table doesn't go fully black at night.

### E.4 Colour-driven lights (GLF) and RGB lightmaps

LMAP drives opacity from the light's **intensity/state** only.

- **For RGB fixtures:** for lights recoloured by the script, set the **colour of their lightmap primitives** whenever the light's colour changes, e.g. `For Each x in BL_FL_bsl1: x.Color = c: Next`. The array name comes from the generated arrays. A primitive's `Color` tints it and is premultiplied for additive blending; a colour of 0 skips rendering **[code: `primitive.cpp` ~L954, L1051]**.
- **GLF tables need this for every baked light, not just RGB fixtures.** GLF pins `State = 1` and drives lights by **writing `Color`** (black = off, darker = dimmer). Stars Hollow's `UpdateGlfInserts` (07_ZANI) also toggles `State` off at black, which gives on/off through LMAP, but dimming and colour changes would be lost. **[pipeline]**
- **The fix in the pipeline:** `30_ZVLM_Baked_Lighting.vbs` keeps a `VLM_Sync` list (`VLM_Add light, BL_<col>_<light>, mode`). `VLM_Update` runs from `FrameTimer` and, when a light's colour changes, sets every lightmap primitive's `Color`:
  - mode 0: grey level = the brightest channel, which keeps the baked colour;
  - mode 1: the light's colour, for lights baked white ("RGB Led").

  `vlm_finish.py` writes the `VLM_Add` lines after VLM's arrays, in the layer's `vlm.vbs`.

  GLF colours lightmaps too: it lists every primitive with `_<light>_` in its name and writes the light's raw colour to them on each `Glf_SetLight`. When a show or mode ended on the colour a light already had, that replaced the corrected colour (mode 0, desaturated flashers) and `VLM_Update` saw no change. `VLM_ReleaseFromGlf` takes VLM's lightmaps out of GLF's lists on the first frame (27 Dec 2026).

  **Not yet tested in-game.**

### E.4a Render probes after import

VLM's baked parts get no render probes. The playfield's reflection probe sits on `playfield_mesh`, which the bake hides, so the baked table had **no playfield reflections** until `finish.part_overrides_regex_after_bake` put *Playfield Reflections* (strength 0.29, as on `playfield_mesh`; roughness 0) on `BM_Playfield` and turned `reflection_enabled` on for the baked flipper bats (`BM_`/`LM_` `MV_*Flip*`). **Unverified:** that the probe works on `BM_Playfield`, which is non-opaque with *Hide parts behind* off. The clear ramp is `BM_ClearRamp` (§4.9): `finish.render_probes` adds a *Ramp Refraction* probe (roughness 0) and finish sets it on `BM_ClearRamp` with thickness 4 and depth bias −500. In play the probe made little visible difference (14 Dec 2026); it can go if frame rate matters.

### E.5 Tone mapping

`table.json` → `tonemapper`. The current master enum is `0` Reinhard, `1` AgX, `2` Filmic, `3` Neutral. **"AgX Punchy" is not in the master source**, so find out which value your build's "AgX Punchy" writes (set it in the UI, save, read `table.json`). Light Emission Scale isn't exposed in this build's UI; use the tone mapper and room brightness instead.

### E.6 Next iteration

With the derived build: change the source table, then run derive → prep → Batch All → finish again. Prep runs Update against the same `.blend`. The by-hand route is below.

1. Convert the **baked** pack to `.vpx` again.
2. Run **Update** (never a fresh Import) in the same `.blend`. Update will:
   - create the pack's `BM_*` / `LM_*` primitives as **new objects in `VPX.Import.*` collections at the scene root**. **Delete them** every time. They are outside `VLM.Bake`, so they won't bake, but they clutter the scene;
   - recreate a stray `VPX.Import.Lights`. Merge genuine new lights into `VLM.Lights` and delete the rest;
   - leave your hand-built lights alone, **as long as** *Mesh* and *Transform* are off on them.
3. On export, VLM deletes the old `VLM_Visuals` / `VLM_Lightmaps` parts and replaces the arrays.

### ▶ Stars Hollow — Phase E (derived build)

`npm run vlm-finish` (from `scripts/`) does the following:

1. Compares VLM's export (`build/vlm/table - VLM`) with the pack VLM imported (`build/vlm/src/table`): the baked parts, meshes, lightmaps and materials, and the parts it hid.
2. Sets `visible: false` on every light with role gi / insert / fixture and on the `finish.hide_after_bake_parts`, and applies the rest of the spec's `finish` section.
3. Warns about any `LM_` part without a `lightmap` binding.
4. Writes `vlm.vbs`: VLM's arrays, one `VLM_Add` line per baked light, and the movables code (§4.8).
5. Writes all of it to `table-vlm/`, which is committed (Git LFS).

`table/` stays untouched. `npm run vlm-play` puts the layer on top of it in `build/vlm/out/table/` and launches it; `npm run build-vlm` packages it.

---

## 9. Open items and verification status

| Item | Status |
|---|---|
| Blender 5.3 with VLM 3.0.21 | Add-on declares 4.5–5.2. Watch the console for compositor, denoise and `IndexOB` errors. |
| perf-prs build (§2.5) | Installed 1 Dec 2026, not yet baked. Compare the first preview bake's renders and lightmaps against the stock 3.0.21 bake, especially insert glow on ramps and plastics (`under_aoi_radius_in` 12 is an estimate) and the signs (joined bake). |
| AREA-light AOI | **Not supported** in current VLM. Possible patch for `get_light_influence_radius`: for `AREA`, radius ≈ `max(size/2, sqrt(0.0254·power/threshold))`. Not applied. |
| Occlusion `IndexOB` on 5.3 | Unverified. |
| Bulb `surface` height ignored by the importer | Verified in code. Fix Z in Blender. |
| Paired lights clobbered on Update | Verified in code. Lock Mesh and Transform on both. |
| `-Convert` reads VLM output | Verified in code (same loader as play). Run once to confirm. |
| Script colour for RGB lightmaps | Unverified. |
| Insert print tinting transmitted light | Unverified. |
| `Bulb.R555` origin and rotation | Unverified. |
| Beat the Clock's VPX-side light fields | Not inspected (its `.vpx` isn't in the folder). §4 is from the `.blend` only. |
| Plastics opacity (`Wall30/31`) | Open: material vs. thickness. |
| Clear ramp (§4.9) | Depth bias −500 verified in VPX (14 Dec 2026). Bake with rounded edges + edge glass + 6% haze: in play with the bias, check the dark stretches and the ball under the ramp. VLM's own transmission-ray `Layer Separator` not retested. |
| Library two-material plastics (`Plastic with decal`) | Tested 14 Dec 2026: clear bodies and edges better, prints washed out. Warlok's decal settings (*Transmission Max* 1.0, *Transmission Gamma* 0, *Scatter Power* 1000) not yet tried. `plastic_glow` only finds `Plastic - Print` materials. |
| AgX Punchy enum value | Read from a saved `table.json`. |
| VR (a later target) | Not yet addressed. VPW: flat toolkit inserts look flat in VR (cups/trays, or Space Station's two-layer insert with a non-opaque top in `layer0`); camera-baked (POV-dependent) glossy reflections and the clear ramp break off-axis; render-probe roughness must be 0; static rendering on semi-transparent parts makes lights swim; normal maps on additive parts break `UpdateMaterial`. |
| Moving parts | Baked (§4.8). Script code written by the finish step; **not yet play-tested**. The plunger stays live; the diverters are baked blades (not yet baked). |
| Custom plastics from the earlier Stars Hollow `.blend` | Not carried into the pipeline's `.blend` yet. |
| GI bulb meshes | Off until the origin of `Bulb.R555` is checked. |
| VPX version used | 10.9.0 Beta, rev. 7048 (macOS BGFX). `-Convert` both ways works there. |

---

## 10. Retracted claims (don't rediscover)

- "Insert print must be translucent." Wrong: the print stays opaque; light comes through the hole and the insert body.
- "`show_bulb_mesh` affects intensity." Wrong: it is geometry only.
- "`vlm_import.py` gives a 70× spread." Wrong: energy = 250 (or 25) × intensity × 0.00053975, exactly.
- "World strength 1.0 is the author's setting." Wrong: it is Blender's default.
- "AREA inserts are unconventional." Wrong: Beat the Clock uses them.
- "Collection names cause the 31-character problem." Partly: the whole `LM_<col>_<light>_<bake>` string counts. Long light names and Separate-mode object names are the usual culprits.
- "Halving GI fixes brightness." Wrong: it made the table too dark.
- "Paired insert lights are protected from Update because they share a `vpx_object`." Wrong; see §2.4.
- "The exporter sets baked lights' transmission to 0." That was true of older builds; the current one preserves it.
- "VLM's exported `JPEG` tag is malformed." Wrong: it matches VPX's own writer.
- "LMAP is enough to drive the lightmaps." Not on a GLF table: GLF drives lights by colour (§E.4).
- "Marking a part Indirect keeps it live in VPX." Wrong: anything in `VLM.Bake` is treated as baked on export (§2.6).
- "The tonemapper (AgX vs Reinhard) is why the bake looked less vibrant than the older one." Wrong: tonemapper 0 and 1 looked almost the same in VPX. Low room fill (`diffuse_strength` 0.06) and dim sling GI were the cause (§5.10).
- "Wire guides on posts let more GI through than walls." Tried and dropped (1 Dec 2026): guides built from the walls' outlines looked crude and didn't follow the walls' profiles. The walls stay.
- "Stars Hollow's insert overlay is just outlines." Wrong: it also carries the insert decals (§A.5).
