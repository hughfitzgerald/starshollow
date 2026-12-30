# Stars Hollow Showdown — Roadmap

## How this file works

- **IDs:** T = todo, B = bug, I = idea, D = done, R = rejected (O = observation, retired Dec 11). IDs never get reused; a moved item keeps its number and notes where it came from (e.g. "B2 → D"). Moved stubs are collected in one line at the top or bottom of their old list.
- **Priority key and check history:** at the bottom of the file.
- **Inbox:** anything new goes here first, in Stephen's words. Triage moves each item into a list.
- **Checks:** every status from a code check says which commit it was checked at, e.g. "verified @ acda9b4".
- **Corrections from Stephen win.** They're marked "(per Stephen)", and a later code check doesn't overwrite them; it just flags a disagreement.
- **Commands:** "Idea: …", "Check T1, B2", "Correction: …", "Triage" (Inbox + the Google Doc), "Re-check verify items".

## Inbox

*(empty)*

---

## 1. Prioritized TODO list

### P0 — next up (per Stephen)
- **T48** **Find an artist to help with the art** (Inbox, Dec 11: highest priority, per Stephen). Not a code item.
- **T52** **Start a new game during the match** (Inbox, Dec 11, P0 per Stephen). Not possible @ e848a13f: the match holds `game_ending` for 4 s (`match.vbs` line 4), so the game is still running and GLF's `Glf_StartGame` refuses (`glf.vbs` line 20893); a start press then only tries to add a player. basement's `check_start_button` also turns the start light off past ball 1. Needs an early end of the match/post-game on `s_start_active` that then starts the game.
- **T53** **Coin during the game over screen shows insert coins / press start** (Inbox, Dec 11, P0 per Stephen), without changing when attract takes over (the `mus_sad` → attract hand-off stays the same length). Today a coin does nothing visible @ e848a13f: `post_game` (priority 105) holds the `game_over` slide for up to 10 s or until `mus_sad` ends (`post-game.vbs`), and attract's `credits_added` → `show_insert_coins` (`attract.vbs` line 47) plays its slide at priority 10, underneath. Fix: a `credits_added` slide in `post_game` that shows `insert_coins` for a few seconds, leaving the timer alone. Most games flash the credit count/"press start" briefly over game over, as described.
- **T8** (now with T17; raised from P2, Dec 11) **Post-ball callouts**: "No more talking…" and "I can't talk to you when you're like this…" (no clips yet @ 5a6f6b4), and Sookie's "math" line during the EOB tally (the tally itself is done). **Decide first** (per Stephen, Dec 11, they may conflict): do these play right when you drain, or at the start of the EOB tally? Both at once would talk over each other.
- **T57** (was I27) **Multiballs keep progress within a game** (Inbox, Dec 12 "high priority"). Jess/Dean MB starts fresh every time: both ramp shots and the sign lights reset on `multiball_jdmb_started` (`jd-multiball.vbs`, `.Shots("jess")` / `("dean")`). Logan MB also restarts its bash count at mode start (`logan_bash` counter, `ll-multiball.vbs`); only the qualify stage is kept (D9) @ 8512806b.
- **T58** (was I28) **20-second restart for Jess/Dean MB** (Inbox, Dec 26): after it ends unfinished, shoot Luke's within 20 s to restart it, once only (a restarted multiball can't be restarted). Builds on T57. Not started @ 8512806b. Luke's, not the scoop as first noted on Dec 12 (per Stephen, Dec 26).
- **T59** **20-second restart for Logan MB** (Inbox, Dec 26): shoot the Logan ball within 20 s to restart, once only. The Logan drop target must stay down until the restart expires; today basement raises it on `captive_return_done` (`basement.vbs` line 97) @ 8512806b.
- **T60** (was I24) **Outlane save and/or special** (Inbox, Nov 24 and Dec 26). Light an outlane for a save or a special, with rules for lighting it and for rotating the lit side (flipper lane change is the natural trigger; slings would shuffle it nonstop), and its own callout. Today both outlanes only post `outlane_drain` and score (`base.vbs` lines 43–44); nothing drives the outlane inserts @ 8512806b.
- **T64** (raised from P3, Dec 26, per Stephen) **Bulb (and socket?) for the GI under the clear ramp** (Inbox, Dec 25). Probably `gi058`: it and `gi053`–`gi057` aren't in the VLM `gi bulbs` list (`scripts/vlm/spec.yaml` line 792), so they light the table with no bulb showing. Adding `gi058` there gives it the same #555 bulb as the others @ 8512806b; whether it needs a visible socket is a look-dev call.

### P1 — fix it or make it true
- **T55** **"Shoot again" on the DMD for an extra ball** (Inbox, Dec 12), "PLAYER 1 SHOOT AGAIN" in a multiplayer game. Nothing shows it @ 30da1160: `extraball.vbs` only lights the `eb_shoot_again` light (line 103), and the only EB widgets are `extra_ball_lit` / `extra_ball` (`display_config.vbs` line 386). Needs a slide on the new ball when the ball is an extra ball, with the player number when there is more than one player.
- **T54** **Restart other DMD animations each time they come up** (Inbox, Dec 11, P1 per Stephen), as D64 did for mystery: the Luke & Lorelai layer (`display_scenes.vbs` line 277, slide `display_config.vbs` line 296) and the attract logo (`title1`, `display_scenes.vbs` line 213) build their actions once, and only the mystery slides set `.OnShow` (`display_config.vbs` line 323) @ e848a13f. Give each an `.OnShow` sub that resets positions and re-adds its actions.
- **T14** (raised from P3, Dec 11) **Kim's Antiques**: callouts for Lane, plus Mrs. Kim lines when you run into her (per Stephen).
- **T31** (was I1, and the rest of T26) **Wizard mode** (per Stephen, Dec 11). Emily vs. Trix, or some kind of Luke/Lorelai mode; completing all modes starts a **6-ball multiball**. The hardware allows it: the trough holds 5 balls (`_configuration.vbs` line 6) and LoganBall is the 6th (in gBOT since D71), so the wizard must end by getting LoganBall home the way Logan MB does. Begun @ 243deadd: a `wizard` mode shell that turns off the GI, kills the flippers and enables the magnet, but nothing starts it yet (`check_start_wizard` is commented out, `base.vbs` line 38) @ 8512806b (`WizardShotScore` in `_scores.vbs` line 204 is a placeholder). Minor: the apron rules card already promises "Complete all modes for 6-ball multiball"; building this makes it true.
- **T11** (raised from P2, Dec 11) **More mystery awards**: video mode, hold bonus X. Done: extra ball, add-a-ball, Jess/Dean MB, advance Logan, bonus X, scores, with conditions on the random pick @ a317590 (`mystery.vbs` line 99; verify, part of T32). Dropped: Grandparents' hurry-up, quick 2-ball, Super Jets (per Stephen). See also I30 (tiers by game state). **New ideas** (Inbox, Dec 7): *Lite J-E-S-S* if you have JESS letters ≥ DEAN, *Lite D-E-A-N* if DEAN ≥ JESS, *Lite Lock* if all of JESS or all of DEAN is lit. Today the lock lights only when all eight are lit (`jess_and_dean_targets_lit_complete` → `lock_qualified`, `base.vbs` line 125; banks `jess_targets` `jd_target_11`–`14`, `dean_targets` `15`–`18`, line 967) @ a8e8041. Each fits as a `NewMysteryAward` with a condition on the `shot_jd_target_*` states (`_scores.vbs` line 225); "Lite Lock" can post `lock_qualified`.
- **T66** **Credits and licensing** (per Stephen, Dec 27: "an important project"). Needed before a public release. First pass is in `CREDITS.md`: table scripts, VPW, GLF and most models are listed. Its "Still to find out" list is what's left: authors for the diner (ShareAlike), gazebo and orange mug, the pinball-parts library's license, Dark Chaos permission, DMD art, backglass and font sources, thanks to playtesters, and a license for Stephen's own art.
- **T24** (raised from P3, Dec 11) **Blink the pending initial and its selection rectangle** (Nov 27). Both still static @ 5a6f6b4 (`display_scenes.vbs` `Letter Border` frame and `DmdTick_Initials`). Alternative (Inbox, Dec 10): leave the letter steady and blink a blank/underline bar beneath it instead, as some 90s game did.

### P2 — finish the core rules
- **T29** **Mode timeout when the ball is cradled** (Inbox, Dec 4: "see how long SpongeBob lets you cradle before timing out"). Timed minigames already lose clock while you cradle (their timers only pause in the scoop or the hurry-up, D38/D42), so this matters for the untimed parts: both multiballs, Logan qualify and the hurry-up's Luke's shot. Nothing watches for "no switch hit in N seconds" @ 5a6f6b4. Measure SpongeBob's limit first.
- **T25** **Place "real" ramp entry/exit switches** (Nov 27). Unchanged @ 5a6f6b4: each ramp has `s_enter_*_ramp` (roll sounds), `s_*_ramp_gate` (`ramp_sfx`) and `s_complete_*_ramp` (all scoring). Decide which is the real exit on each ramp.
- **T9** **Status report**. The apron says "FLIPPERS CHANGE LANES OR HOLD BUTTON FOR STATUS REPORT" on both sides, so players will try it; nothing is built @ 5a6f6b4. Suggestion: hold one flipper ~2 s (both flippers are intro skip, `minigame.vbs` line 84). The apron half (Inbox, Dec 19: lane-change info) is done, D114; the report itself is what's left. REPORT SLIDES: status report (title slide), replay at ..., list jackpot values (one per slide), 3x bonus / [current total bonus value (or do we not calculate until end?)], list various rules from rules card (shoot scoop for minigames, loop right ramp 4x / lites extra ball), how much to unlock various things (PARIS LEVEL 2 / 3 RAMPS TO ADVANCE), credits/ball, then every high score/grand champion slide from attract
- **T32** **Playtest pass on the "verify" pile** (new, Dec 4). Still only code-checked: B14 and D38, D40–D42, D44–D46, D48–D50, D52–D61, D63–D67, D70, D82, D85, D102 and D104. One session that ticks them off (or files bugs) clears a lot of this file. B3, B4, B6, B7, B8, B18, B22, B23 and B25 are verified (per Stephen, Dec 11); B15 and B27–B32 (per Stephen, Dec 12); B26, D76, D106, D107 and D108 (per Stephen, Dec 26); D112 (per Stephen, Dec 29).
- **T56** **Callouts for no credits, tilt warning and tilt** (Inbox, Dec 12). GLF already posts `not_enough_credits`, `tilt_warning` and `tilt`, but none has a sound: the tilt ones are commented-out stubs in `basement.vbs` (lines 312–319), and `not_enough_credits` only brings up attract's insert-coins slide @ 8512806b. No clips picked yet.
- **T62** **Random picks: which should drop "force all" / "force different"** (Inbox, Dec 20). Audited @ 8512806b. GLF defaults both to True, so leaving one out doesn't turn it off, and a two-way pick with both on strictly alternates. **To change:** FD Punch roaming jackpot (`fd-punch.vbs` line 83) needs `ForceAll = False`; FD Punch's left and right redirect picks (lines 458–465) need both False. **Stays as is** (per Stephen, Dec 26): Town Meeting topic (`town-meeting.vbs` line 309) and intro callout (line 134), and "Stars"/"Hollow" (`hurryup.vbs` line 135), which alternate; Dance Marathon's shots (`dance-marathon.vbs` line 308) and the lit bell (`luke-breaks-the-bells.vbs` line 70) which are force all. Also fine: callouts, music, minigame choice, mystery, skill shot, Miss Kim.
- **T67** **Special GI effect in multiball modes** (Inbox, Dec 29), as in this video: https://www.instagram.com/reel/DeD85j4qeSP/?hvrq=anBtbjZ3Y2l3Z3ox. Neither `jd-multiball.vbs` nor `ll-multiball.vbs` touches the GI today @ 1676e006.
- **T72** **Picture slides for Luke's and the Mansion** (Inbox, Dec 29; P2 per Stephen): big text on the left, Luke's logo on the right; for the Mansion the picture is undecided (Emily?). Today both are text-only widgets (D109, D110). The secret skill shot's text + `.Image` + `.ImageText` slide layout (D111) is the format to reuse @ 1676e006.
- **T73** **VLM, next bake: smooth shading on imported parts** (Inbox, Dec 27). VLM's importer drops VPX's normals on Blender 4.1+, so imported primitives bake with flat, faceted shading. Confirmed in the .blend (0% smooth faces, no custom normals): 41 listed parts and a few dozen more, mostly 8 mm screws, nuts and posts; the Gazebo and the yellow mug are the biggest. Fix: a prep step after `import_or_update()` that puts the pack's normals back, matching by position and nearest face normal so hard edges stay hard; later bmesh steps drop them again. Needs the camera group renders redone (about 1 h 20 min on Dec 24), not the unwrapped parts. Also add it to `VLM_UPSTREAM_ISSUES.md`. Not started @ 1676e006.
- **T74** **VLM, next bake: finer lightmap mesh cutting, for VR speed** (Inbox, Dec 27). `opt_cut_threshold` 0.1 → 0.02 in the add-on's `vlm_meshes_baker.py`, so more unlit area is dropped. Reuses the renders; Meshes, Nestmaps and Export run again. Measure frame rate first, and watch memory. No override in `scripts/vlm` @ 1676e006.
- **T75** **VLM, next bake: transparent bounces 16 vs 32** (Inbox, Dec 27). Render a look-dev close-up through the clear ramp at both; raise `blender.render.transparent_bounces` (`scripts/vlm/spec.yaml` line 109, 16 @ 1676e006) only if they differ. The 16 was tested before the ramps became 2 mm shells.
- **T76** **VLM, next bake: boxed-in GI bulb check** (Inbox, Dec 27). Prep casts about 200 rays from each `gi*` light and reports the share blocked within 16 mm in `blender-report.md`. Report only, never move bulbs (`gi017`–`gi020` sit in library bulb holes on purpose). Not started @ 1676e006.

### P3 — content and polish
- **T20** **List the interactions that should get light shows, big and small** (Nov 25). Shows exist for spinners, JESS/DEAN letters, bumpers 1 and 5, scoop eject, mystery, Dance Marathon intro, EOB sweep, attract, and now the jackpot sweep on big moments including the Mansion (D101) @ 77a623e4. Easier to judge now that the VLM lighting is in (D60).
- **T13** **Town Meeting: more topics** *(bold)*. Done: deer, cart/kiosk, coffee IV, punctuality. Not done: Taylor's wig, greenhouse, sores-and-boils alley, gnome banishing, Kirk leaving his mom's, "I'm a-gin it", Kirk under the sheet, and from the doc's longer list, releasing a pack of wolves and the town selectman.
- **T15** **Arrow insert in front of the captive ball** so it's clearer when it's lit.
- **T19** (was R1) **Attract extras** (per Stephen): a champion for each mode, "SAY NO TO DRUGS", maybe a second title slide or animation.
- **T6** **Unused sounds: find a place for them or remove them** (per Stephen, most may never be used). List in section 6.
- **T65** **Braces on the wire ramps** (Inbox, Dec 26), so they look more realistic. The wire ramps are `Ramp003`, `Ramp004` and `Ramp007`, with `Ramp006`/`Ramp010` as end loops. The bake gives them the library's chrome wires (`scripts/vlm/spec.yaml` line 513, `setup_wire_ramps` in `vlm_blender_prep.py` line 1143) but nothing adds cross braces or brackets @ e0387a95. Needs a rebake.
- **T63** (was I23) **TV Guide ads as posters on the VR room wall** (Inbox, Dec 24): the weird old ads from https://www.instagram.com/p/DeEsFYYAcWr/?img_index=5. No poster images in the repo @ 8512806b.
- **T68** **Textured powder coat for the lockbar and side rails** (Inbox, Dec 29), in Stephen's brighter purple instead of satin. Today `PinCab_Rails` uses the `Powder Coat Satin` material with a dark purple part colour (`#30004E`) @ 1676e006.
- **T69** **VR cabinet colours** (Inbox, Dec 29): flipper buttons, start button, fire button, plunger, etc. Today `PinCab_Buttons` is one part in `Colour_Red`, and the plunger housing (`PinCab_Shooter`) is `MetalShiny` @ 1676e006, so different colours per button may need that mesh split.
- **T70** **Luke's windows light up when the drop target is down** (Inbox, Dec 29), like the big house in Elvira's (latest VPX table: https://vpuniverse.com/files/file/33940-elviras-house-of-horrors-le-stern-2019-vr-tfc-mod-vpmu/). Nothing does this @ 1676e006: `drop_target_drop1_down` only scores (`base.vbs` line 66), and I found no light for the windows. Needs a new light, a show that goes off when the target resets, and a rebake.
- **T71** **More secret skill shot callouts and slides**: Miss Patty, Taylor, Michel (Inbox, Dec 29). Follows D111; each needs a clip, a picture in `StarsHollowDMD/`, a slide and a third-or-later entry in the `secret_skillshot_callout` random pick (`base.vbs` line 415). None of the three has a clip for this yet @ 1676e006.

*Moved out of this list (IDs kept): T1 → D38 · T2 → D33 · T3 → D34 · T4 → D82 · T7 → D39 · T10 → D55 · T12 → D77 · T16 → D35 · T17 → merged into T8 · T18 → D43 · T21 → D58 · T22 → D73 · T23 → D56 · T26 → D57 (rest is T31) · T27 → D65 · T28 → D70 · T30 → D66 · T33 → D71 · T34 → D76 · T35 → D96 · T36 → D102 · T37 → D81 · T38 → D75 · T39 → D74 · T40 → D72 · T41 → D78 · T42 → D97 · T43 → D98 · T44 → D80 · T45 → D105 · T46 → D86 · T47 → D99 · T61 → D108 · T50 → D109 · T51 → D110 · T5 → D111 · T49 → D112.*

---

## 2. Bugs

### Open bugs

*Only bugs that don't have a fix yet. Bugs fixed in code but not yet played are in the next table, and closed ones are below that.*

| ID | P | Bug | Status in code |
|---|---|---|---|
| B33 | P2 | Last game's player count is set too early: it should change with the last scores, after the game is over (Inbox, Dec 12) | **Open, confirmed @ 8512806b.** GLF sets `last_game_players` as each player is added (`Glf_AddPlayer`, `glf.vbs` line 20822) but `player1_score`–`player4_score` only in `Glf_EndGame` (line 21171). All are saved between sessions, so quitting mid-game leaves the new count with the old scores. Fix in the GLF fork: set it in `Glf_EndGame`. |
| B20 | P2 | Ball and yellow cup are invisible behind the clear scoop (Inbox, Dec 5) | **Open @ dcd3524.** VLM render issue: likely the clear scoop's material or depth/render order hides what's behind it. |

### Fixed in code, needs a playtest (T32)

| ID | P | Bug | Status in code |
|---|---|---|---|
| B14 | **P1** | Ball reaches the scoop before skillshots ends without hitting the skillshot trigger: should end skillshots, then check mystery and minigame (Nov 27) | **Fixed, verify @ 1b31ff9.** New handler `balldevice_scoop_ball_entered{current_player.ss1_started == 0}` → `stop_skillshots`, `check_mystery`, `unlight_scoop_minigame` (`skillshots.vbs` line 37). Check that the ball's first minigame is still picked and that mystery or the mode starts normally off that scoop. |

### Closed

- **B9** Sound priority: can one sound on a bus cut off another? **Mostly done.** `mus`/`sfx`/`voc` buses exist, `voc` plays one sound at a time, and GLF ranks sounds by mode priority.
- **B5** Mystery in Jess/Dean ejected the ball immediately. **Explained, not a bug now**: Jess/Dean MB released the scoop before mystery heard it; mystery now outranks it and is collected in the MBs (D87).
- **B10** Scoop sometimes ejects at the Dance Marathon intro on ball 2 *(bold)*. **Fixed.** `scoop_hold` lives in basement.
- **B11** Kim's Antiques doesn't award any shots *(bold)*. **Fixed.** Unlit shots score `KimsAntiquesShotScore`.
- **B25** → moved to D93 (Side Rails option inverted; fixed, default Hidden)
- **Verified fixed in play (per Stephen, Dec 11):**
  - **B3** Mode insert lights flashing wrongly when Logan or Jess/Dean is lit or running *(bold)* (fix @ 1b31ff9)
  - **B4** Mystery during a mode trapped the ball forever
  - **B6** Logan qualified but not started (captive ball not home before the drop target reset); see D88
  - **B7** Ramp diverter open during a minigame with lock unlit
  - **B8** Mode ending by drain resumed base music instead of EOB music
  - **B18** VLM outline of the old inlane guides (D81 bake)
  - **B22** Skill shot DMD slide below character slides (fix @ 1b31ff9)
  - **B23** FD Punch orbit diverters in the VLM build (D81 bake)
- **Verified fixed in play (per Stephen, Dec 12):**
  - **B15** Stale timer value in the corner when a mode starts (fix @ 1b31ff9)
  - **B27** Secret skill shot scored before its slide (fix @ 30da1160)
  - **B28** Skill shots kept running after a wrong bonus lane (fix @ 30da1160)
  - **B29** Friday Night Dinner jackpot slide text too wide (fix @ 2ad96bbf)
  - **B30** Dance Marathon captive ball paired with the right orbit switch instead of the sequence (fix @ 834d4d53)
  - **B31** Logan recaptured as a ball drained: a ball went missing and the ball never ended (fix @ 85bcd15c)
  - **B32** Player 1's ball 2 save didn't work though the light flashed (fix @ c6eb9603, GLF ball save timer name)
- **Verified fixed in play (per Stephen, Dec 26):**
  - **B26** Mystery Jess/Dean MB: the scoop ejected the ball before the multiball's ball save started (fix @ 6ad9deb9, e3f81909, de29c1f6)
- Moved to Implemented: **B1** → D46 · **B2** → D41 · **B12** → D45 · **B13** → D52 · **B16** → D54 · **B17** → D62 · **B24** → D69 · **B21** → D83 · **B19** → D84

---

## 3. Ideas not yet implemented (no commitment)

**Modes and features**
- **I2** Video modes: egg hunt, driving the Jeep and dodging deer, Lorelai running from fiancés
- **I3** Egg-hunt mode (find hidden shots, then a final shot)
- **I6** Character toys that light up and move with progress: Lane's drum and sticks, Sookie's spoon and bowl, Luke's sign flipping to "Kirk's". The code has a comment saying you still like the idea.
- **I22** (was R10) A light above the captive ball for some Logan feature (per Stephen). A Logan multiball insert has already been added among the mode inserts (per Stephen).
- **I25** **Mansion shot light show** (Inbox, Nov 25): a small localized flash of inserts/GI or a sweep outward from the Mansion, maybe a little bulb in the chimney. The shot (`s_HiddenUpperRightKicker_active`, `base.vbs` line 68) only scores and plays a callout; there's no show @ 5a6f6b4, and I found no chimney light in the parts. Part of T20. More from the Inbox (Dec 5): a short, instant light show, or pulse the GI inside the Mansion three times. The jackpot sweep now plays on the Mansion shot (D101) @ b42f4afc; a Mansion-specific show is still open. DMD image: D109 (picture version: T72).
- **I29** **Mini-wizard: "A Christopher Interruption"** (Inbox, Nov 27). Final wizard is Luke (see T31), but every so often (e.g. after 3 and/or 5 modes, or 2 modes + 2 characters) shooting Luke's starts an interruption: the whole playfield stops scoring until you shoot the right ramp (or similar), maybe as a two-ball multiball. Annoying on purpose; it happens a few times before the final wizard mode. Nothing like it @ cbbea75.
- **I30** **Mystery award tiers by how the game is going** (Inbox, Nov 27), e.g. on ball 3 below X points or with no modes started, weight the good awards up. Today weights are fixed (`_scores.vbs` lines 227–234 @ 5a6f6b4). Since conditions are already applied on the random pick (`mystery.vbs` line 99), a tier can be a second entry for the same award with a game-state condition and a higher weight @ cbbea75.
- **I33** **Diverters that rise out of the playfield** (Inbox, Dec 7): to look more realistic, the diverter walls could pop up from and drop into the floor instead of swinging. Not sure about the ramp diverter (per Stephen). Today the five diverters are swinging blades, baked as movables in D81 (@ 9fff6b4, c2d65bc), so this would mean new parts, animation and a rebake.
- **I34** **UnclePaulie/Redbone equirectangular ball images** (Inbox, Dec 10): EXR ball images with matching scratches, embedded in Laser Cue and Barracora (recent VPU updates), with script code and F12 options to switch ball and scratches on the fly. P3. Today the table uses one `ball_HDR` (`table.json` line 83, spherical mapping off) with no in-game switch @ 54b5f02c; this would add a ball/scratch table option in `02_ZOPT_User_Options.vbs`.

**Callouts and DMD**
- **I9** Logan: hospital-bed image, "Hit bumpers to bash Logan" DMD, "You slow down, you die, Ace", "I'd beat the crap out of myself"
- **I10** Paris making a face at mopey Rory (DMD), "Complain to God, not to me", forest-animals quote
- **I11** Dean lines: "Why, you wanna dance?" (Richard), the psychologist line, Rory/Lorelai "Dean?"/"Rory" role-play
- **I13** Kirk "pink ribbon", "Kirk, sit down…"; Lane drummer and music-taste lines
- **I14** More Rory and Lorelai talking *about* Dean, Jess and Logan
- **I15** Loose quotes list, no clips yet: Zoltan Kamenei, Cat Kirk, "That's your cross to bear", "I'm in escarow", "Jess, are you a gigolo?", Trix "You are bad", Logan "I guess I'm going", "Do you love me?" "Do I what?!", and the drain line "People keep taking my stuff". Tom's "suit guy" line is in (D111); the rest are in (D103, per Stephen, Dec 11).
- **I32** New quotes from the doc (Nov 29), no clips yet @ 59e6939: Emily "In the safe there's an envelope labeled body shopping cash", "1 1 1 1, panic room", "You weren't invited" (second episode); Kirk "It's lucky for me I'm a real loud cryer" (A Year in the Life, part 1). The only Emily clip today is `voc_emily_spasareexploding`.
- **I16** Cannonball line ("broke through the floor…")

**SFX**
- **I18** Scoop eject, spinner, "something started" and "something achieved" SFX (`sfx_victory` exists but isn't used). The doc links a list of foley ideas: https://share.gemini.google/kgm5XGKJwErt

*Moved out of this list (IDs kept): I1 → T31 · I4 → R11 · I5 → D47 · I7 → D44 · I8 → D36 · I12 → T49 → D112 · I17 → D37 and R12 · I19 → T38 → D75 · I20 → T5 → D111 · I21 (was R9) → T39 → D74 · I23 → T63 · I24 → T60 · I26 → T50 → D109 · I27 → T57 · I28 → T58 · I31 → D59 · I35 → D101.*

---

## 4. Ideas you've implemented

**Modes**
- **D1** All six minigames exist and rotate: Dance Marathon, Town Meeting, Friday Night Dinner, Kim's Antiques, Luke Breaks the Bells, Founder's Day Punch
- **D2** Kim's Antiques uses the "only Miss Kim is solid" idea: avoid her, and the other shots score (reworked, see D44)
- **D3** Friday Night Dinner: shoot the orbits, with a hidden-kicker jackpot
- **D4** Town Meeting: flashing shots, then a trip to Luke's for coffee, plus a timer and deer and cart/kiosk sub-topics
- **D5** Luke Breaks the Bells: one lit bell at a time, chimes cut off on a hit, a breaking SFX, Luke's how-to intro, "Oh thank God"
- **D6** Dance Marathon: big light-show intro (`psc_dance_intro`), GI off, rotating shots
- **D7** Jess vs. Dean: To The Death: a ramp each, four hits on one ramp wins, jackpot then super jackpot
- **D8** Lock Away Logan: bumpers bash him, then return him to the captive spot to win; Rory's insult list plays on captive-ball hits
- **D9** Logan progress saved between balls as stages 0–3, without saving `logan_qualify_complete`, exactly as your note planned
- **D10** JESS/DEAN targets persist across balls and score a bank bonus when completed; all eight light the lock
- **D11** Hurry-up counts up and is collected at Luke's
- **D12** Skip intros with both flippers
- **D33** (was T2) Intro-skip reminder / trimming long intros: not pursuing further, closed (per Stephen)
- **D36** (was I8) Orbit catch into the bonus lanes / left-orbit rubber: something similar is already done (per Stephen)

**Table and presentation**
- **D13** Signs above each ramp with four lights each (`JessSign`/`DeanSign`, red and green)
- **D14** Grandparents' house named "Gilmore Mansion"
- **D15** Flasher warning before scoop ejects (`play_scoop_eject_show` on FL5)
- **D16** Shot themes: Luke's drop target says "We're closed", the diner door sound, Mansion callouts, stars "Stars"/"Hollow", slings "COPPER! BOOM!", drain "Oy with the poodles", "Coffee coffee coffee" on launch
- **D17** EOB tally of coffee cups, Luke's meals, Grandparents visits and fast-talking quips
- **D18** Attract carousel: last scores with credits or FREE PLAY, title, insert coins, grand champion, high scores, replay, game over (a Gilmore-styled image). Slides are built live, so new high scores show up.
- **D19** Initials: "We've got magic to do" music, "I've been calling him Truman!" on the award slide, and the music keeps going
- **D20** Sound buses with priorities
- **D32** (was R1) Most of the Twilight Zone–style attract details (per Stephen); the rest is T19
- **D34** (was T3) Inserting a coin shows the insert-coins slide: `credits_added` → `show_insert_coins` (`attract.vbs` line 47) @ 7147986; verify on the table
- **D38** (was T1) Mode timers pause while the scoop holds the ball: every mode timer (`dinner_mode`, `tm_mode`, `tm_lukes`, `kims_antiques_mode`, `move_miss_kim`, `lbtb_mode`, `shuffle_bells`, `fd_punch_mode`, `dm_mode`, `dm_shot`) pauses on `balldevice_scoop_ball_entered` and starts on `scoop_eject_show_complete` @ 1d433ea. **Verify:** the `start` also fires on the mode's own intro eject and on any scoop eject after the timer has finished (e.g. during `*_post_mode`). Check on the table that a finished timer doesn't start again.
- **D39** (was T7) Mystery slides outrank mode slides: mystery mode moved from priority 580 to 1200 (above both multiballs), and its slides are set to priority 1200 (`mystery.vbs` lines 6 and 90) @ 1d433ea
- **D40** Quick scoop re-shots now count as new entries: `EjectTimeout` dropped from 2000 to 300 ms (`_configuration.vbs` line 439) @ 1d433ea. **Verify** that a ball falling back out of a weak eject isn't counted as a new entry.
- **D41** (was B2) Hurry-up no longer overwrites mode panels: it has its own `hurryup` slide, updated every tick, and the mode moved from priority 240 to 1100, so it shows above both multiballs (`hurryup.vbs` lines 57–70, `display_config.vbs` line 236) @ 658829a. **Verify** on the table that the mode panel comes back when the hurry-up ends or is collected.
- **D42** Mode timers pause during the hurry-up count: every timer in D38 pauses on `start_hurryup_timer` and starts again on `hurryup_is_over` @ 658829a. **Verify** the same edge as D38: a mode whose timer has already finished shouldn't start it again when `hurryup_is_over` fires.
- **D43** (was T18) Jess/Dean MB start slide rewritten to "SHOOT RAMPS TO SCORE", which also removes the TEAM LOGAN typo (`jd-multiball.vbs` line 37) @ 65d18aa
- **D44** (was I7) Kim's Antiques rework @ c7aac63: Miss Kim roams the six shots every 5 s, with the next shot flashing for 1 s first, and hitting her ends the mode. The right ramp is a jackpot (10X) while the Dean sign chases; collecting it unlights it, and any other safe shot scores 2X and relights it. Playfield scoring is 3X for the mode, and the survival award rose to 20X. Base mode now resets `scoring_multiplier` at every ball start.**Verify** the 3X on the table.
- **D45** (was B12) Mystery Jess/Dean MB can't start during a minigame: the `jd` award's condition now also requires `dance_marathon`, `town_meeting`, `dinner`, `kims_antiques`, `lbtb` and `fd_punch` to be inactive (`_scores.vbs` line 211) @ 1d1a3dc. Add-a-Ball is unchanged, and the lock path was already safe (`jd-multiball-qualify.vbs` line 17). **Verify** on the table that a mystery during a minigame never gives Jess/Dean MB.
- **D46** (was B1) The Lock Away Logan insert (`llmb_minigame`, l22) is cleared on `mode_base_stopping` when it's lit (`minigame.vbs` line 123) @ 8f7c7cc. **Verify** on the table that it's dark on the next ball.
- **D47** (was I5) Character rewards for Kirk and Paris @ 251f88b, 9cca884: Kirk = super bumpers (`SuperBumperScore` 0.3 vs 0.1, and `LoganSuperBumperScore` 3X in Logan MB); Paris = 2X playfield (`ParisPlayfieldX`). Completion slides say so. Kim's Antiques puts the multiplier back to 2X, not 1X, when Paris is done. Kirk's reward lasts the game (the character shots persist), but Paris's 2X only lasts the rest of that ball, since base resets `scoring_multiplier` at ball start (`base.vbs` line 190). That's the intent (per Stephen, Dec 7). They were awarded on the spot; now collected at Luke's (D75).
- **D48** Ball no longer sticks inside Luke's Diner: new solid wall `Wall029` @ 760af6a. **Verify.**
- **D49** Drain subway kick lowered from 90 to 85, so the ball drops into `s_CaptiveRampKicker` instead of flying over it and stalling short of the upper kicker (`14_ZKIC_Kickers.vbs` line 123) @ 86a40a1. The temporary subway tracker is gone again @ d93c1ae. **Verify.**
- **D50** Logan qualify no longer goes solid without a ball in the captive ramp kicker @ 974bd15. Only `logan_qualify_complete` sets hit3, and captive hits only advance it to hit2 (`ll-multiball-qualify.vbs` line 36). **Verify.**
- **D51** Stripped embedded cover art from .ogg files that a newer stb_vorbis choked on, using ffmpeg (per Stephen, Nov 26). The sound files are gitignored (`mus_`/`voc_`/`sfx_*.ogg`, `.gitignore` line 73), so the fix isn't in the repo: anyone with older copies needs the stripped files too. ffprobe finds no art left in the 108 local `.ogg` files @ d44067d.
- **D52** (was B13) Hurry-up now also stops on `bonus_start`, so its slide no longer covers the EOB bonus (`hurryup.vbs` line 15) @ 9bb18fb. **Verify.**
- **D53** Timed-mode points deferred to the end-of-ball bonus, Indiana Jones style: Dance Marathon, Town Meeting, LBTB, Kim's Antiques, Dinner and FD Punch record their points in `mode_*_score`, and the bonus pays them as counted lines. A tilt loses them. Multiballs, hurry-up, skill shots and Kim's 3× playfield points still score live. One switch, `DeferModeScoring` in `_scores.vbs`, turns it off (`ModeScoreEvent`, `eob-bonus.vbs` `EobBonusTimedModes`) @ 9bb18fb. **Verify:** tilt in Dinner, drain mid-mode, full DM/Kim's timer then drain, multiplayer, flipper skip.
- **D54** (was B16) Dinner jackpot now adds to `mode_dinner_score` and `mode_display_score` (`dinner.vbs` line 22 and VariablePlayer) @ 9bb18fb. **Verify:** jackpot shows in the Dinner bonus line.
- **D35** (was T16) Gameplay music separated from attract/EOB music; the loudness scripts live outside the repo (per Stephen)
- **D55** (was T10) Flippers change the selected mode while the ball is in the plunger lane: basement tracks `plunger_has_ball` on `s_Trigger1`, and either flipper posts `select_minigame` (`base.vbs`) @ 82f7cfe; the minigame is now picked as soon as the minigame mode starts instead of after skillshots (13ed260). The secret skill shot only posts `release_scoop_hold` (`skillshots.vbs` line 34), so neither mystery nor a mode starts off it. **Verify.**
- **D56** (was T23) Start button (DOF 102) lights on each `high_score_enter_initials` and goes off on `text_input_high_score_complete` (`high-score.vbs`) @ c453c3f. **Verify** it isn't turned back on by basement's `check_start_button` with credits left.
- **D57** (was T26) Rules card ("HOW TO PLAY") is on the left apron card and in the table's rules (`InstructionCardStarsHollow.webp`, generated from the "instruction card" rect by `svg-to-playfield.py`) @ 727c219, 2f734c9, 8fc7ebe. Two lines are not yet true: T31.
- **D58** (was T21) Mansion shot easier to hit: `s_HiddenUpperRightKicker` moved and a guide wall (`Wall030`) added @ 3a5b211, tweaked again @ 4d80325. **Verify** the eject angle and force.
- **D59** (was I31) Orbits only count a full orbit: sequence shots `left_orbit_sequence`/`right_orbit_sequence` need the orbit switch then its gate (`OrbitGate`/`OrbitGate2`) within 2 s (`base.vbs`) @ 11e58c4, 8878f37, and modes use them @ 45ae1fd. Uses the existing gates instead of new rollovers. **Verify.**
- **D60** VLM (baked lighting) build pipeline: Blender prep/finish scripts, lighting scenes including sign bulbs, and the baked script rebuilt from the game script (e.g. bcb3bd8 … 43f5488, bd908dd). All lights are script-controlled there (per Stephen), hence T30 and D62.
- **D61** Lock balls were counted twice (JD qualify and basement both posted `ball_locked`), which armed the subway claim for a ball that wasn't there and swallowed a later drain. JD qualify now posts `jd_ball_locked`, and `num_balls_locked` is recounted from the lock devices (`jd-multiball-qualify.vbs`, `_configuration.vbs`) @ 02ab15c. **Verify.**
- **D62** (was B17) Lights that changed colour and stayed that way (e.g. the bonus lanes) are fixed: colours are no longer baked into the inserts in the VLM build; the script sets every colour (per Stephen, Dec 5).
- **D63** (Inbox, Dec 5) Kim's Antiques jackpot no longer looks like Miss Kim: the right-ramp arrow `l55` now flashes green while the jackpot is lit (`kims_jackpot_shows_start/stop`, `kims-antiques.vbs` lines 324–343), Miss Kim's red shows moved above it (priority 3), and all Kim's shot flashes share `SyncMs` 400 @ 1ad8256. The green is a hard-coded `00ff00`, not a constant; the unused `LighterJackpotColor` (`ff1493`) was the other option. **Verify.**
- **D64** (Inbox, Dec 5) A repeated mystery award now replays its DMD shuffle: new `.OnShow` hook on DMD entries (`28_ZFBC_FlexDMD_Bcp_Controller.vbs`, `FlexDmd_Started`), and the mystery slides build once and restart their actions in `DmdStart_Mystery` (`display_scenes.vbs`) @ 38094b0 (PR #29). **Verify.**
- **D65** (was T27) "Start Mode" light at the scoop: `l59` flashes in `ModeLitColor` when a mode is lit (2265a49, 9386c8d) and now goes off as soon as the ball enters the scoop (`mystery.vbs` line 14) @ 91057ac. **Verify** it relights if the ball leaves without starting a mode, and that it goes off on a scoop entry during skill shots (B14's new path @ 1b31ff9).
- **D66** (was T30) Light colours for the VLM build: every default in `hardware.yaml`, feature colours as constants in `_configuration.vbs`, and `JackpotColor` is now the outlanes' deep fuchsia `ff0040` @ 556e66f. Only hex left in `modes/`: Kim's green (D63).
- **D68** Luke's → Mansion combo in every mode: a `lukes_mansion` sequence shot (Luke's then Mansion within 2 s, `base.vbs` lines 149–152) flashes `l61` in `JackpotColor` and scores `LukesMansionHitScore` (4X) @ 171c590. The 2 s window and lighting it in every mode are intended (per Stephen, Dec 6); bigger FD Punch and Dinner versions are D77. **Verify.**
- **D69** (was B24) FD Punch right orbit redirect angle: the Mansion kicker now kicks at 160 instead of 134 (`14_ZKIC_Kickers.vbs` line 58). It's a correction needed after the kicker was moved in a recent commit. It applies in every mode, and the other Mansion ejects look fine, maybe better (per Stephen, Dec 6). Committed @ dcd3524. **Verify.**
- **D70** (was T28) Skill shot light given the same treatment as the Jess/Dean lights: a nice baked bulb in the VLM build (per Stephen, Dec 6). Baked in D81. **Verify.**
- **D67** Flashing lights stay in phase: GLF updated to support MPF-style `SyncMs` and drift-free show steps (`glf.vbs` @ c8848b1 of the fork), and the scoop mode/mystery lights, shoot-again, Logan hit1, skill shot and every Speed 2 `flash_color_with_fade` show use it @ caec265, 819f5f0, daa3812. **Verify.**
- **D71** (was T33, from O15) LoganBall is in gBOT: `Table1_Init` appends it after GLF fills the five trough balls (`04_ZINI`) @ 614c04b, so the gBOT loops (roll and drop sounds, flipper nudge and cradle fix, drop-target pop) cover it. `tnob` stays 5 (GLF counts the trough against it). Its ball shadow is no longer script-driven: see D79. **Verify** LoganBall's roll sounds in Logan MB.
- **D72** (was T40) Light colour clean-up @ 614c04b: `MultiballColor` renamed `DeanRampColor`; Kim's jackpot arrow uses it instead of `00ff00`; `jd_mb_shoot_again` and `ll_mb_shoot_again` use `ShootAgainColor`; in Jess/Dean MB `dean` is `DeanRampColor` and `jess` is `JackpotColor` (per Stephen). No hex left in `modes/`.
- **D73** (was T22) High score credits: `HighScoreCredits` (`_configuration.vbs`) listens for GLF's `high_score_award_display` and adds 2 credits for GRAND CHAMPION (position 1), 1 for HIGH SCORE 1–4, with a knock per credit; nothing on free play @ 614c04b. **Verify.**
- **D74** (was T39) The top sling (`s_TopSlingShot`, in the bumper area) counts as a bumper @ 614c04b: it posts `bumper_score` (super bumpers once Kirk's reward is collected), `bumper_count_increment` (coffee bonus) and `any_bumper_hit` (Kirk), flashes FL3 (the old bumper 3 flasher; new `play_top_sling_show`) and plays `sfx_bumper3` (`base.vbs`); in Logan MB it posts `logan_bumper_hit` (`ll-multiball.vbs`). It scored nothing before. Its DOF pulse is D78. **Verify.**
- **D75** (was T38, I19) Character rewards are collected at Luke's @ 614c04b: completing a character sets `<name>_reward_ready`; Luke's arrow `l60` flashes in that character's colour (`SookieColor`/`KirkColor`/`LaneColor`/`ParisColor`, `_configuration.vbs`, from the backwall lights in `hardware.yaml`); the next Luke's shot collects one reward (`<name>_reward_collected`, in Sookie, Kirk, Lane, Paris order if several are ready) and shows a `<name>_reward` slide. Kirk's super bumpers now key on `kirk_super_bumpers`, Paris's 2X on `paris_2x_active` (Kim's Antiques too). Uncollected rewards carry to the next ball. The completion slides now say "SHOOT LUKE'S". Modes that light `l60` themselves hide the reward light while they run. Sookie/Lane rewards: D82. **Verify.**
- **D76** (was T34) Luke's `l60` flashes in `JackpotColor` while the hurry-up counts (`hurryup.vbs` ShowPlayer, `start_hurryup_timer` → `hurryup_is_over`) @ 614c04b. Verified (per Stephen, Dec 26).
- **D77** (was T12) FD Punch and Dinner jackpots @ 614c04b: in FD Punch, Luke's → Mansion scores `FdPunchSuperJackpotScore` (25X) and a roaming jackpot (`FdPunchRoamingJackpotScore`, 15X) sits on one of the four shots in `JackpotColor`, moving every `FdPunchRoamSeconds` (4) or when collected; in Dinner, Luke's → Mansion adds `DinnerSuperJackpotScore` (40X) on top of the Mansion jackpot. Base skips its 4X combo in both modes. After Luke's, both modes flash `l61` fast for the super jackpot. The score values and roam time are first guesses: tune in `_scores.vbs` / `fd-punch.vbs`. The roaming jackpot never worked as built, since two of its four spots were the orbit sequences, which the redirects make impossible; reworked in D80. **Verify.**
- **D78** (was T41) DOF for the top sling: `play_top_sling_show` pulses **E110** (`base.vbs` DOFPlayer, like E108/E109 for the bumpers), and the repo's DOF config maps E110 to toy 26 "5 Flasher Right" as `Blue fd120`, the toy FL3's show pulses (E128) already use (per Stephen, Dec 7). Still to do: add E110 in the DOF Config Tool (T42) and check a possible FL2/FL3 toy swap (T43). **Verify.**
- **D79** Ambient ball shadow code removed (per Stephen, Dec 7, after the Guns N' Roses VLM update did the same): `18_ZSHA_Ambient_Ball_Shadows.vbs`, its `BSUpdate` call in `FrameTimer`, `lob`, and the `BallShadow0`–`5` parts and meshes are gone @ e377b15. VPX draws raytraced ball shadows only on a primitive whose `lightmap` light has `shadows` on; the table's room light (Table → Light) never casts one (VPX source, `primitive.cpp`), so the old note here was wrong. Baked build: the GI shadows come from the 29 GI lights on their `LM_GI_*` lightmaps, and the room shadow from a new invisible `RoomLight` that `vlm_finish.py` adds (spec `finish.room_shadow_light`: x 1340, y 2970, height 3000, light radius 2120, set as `lightmap` of `BM_Playfield` and `BM_Overlay`). Those values were fitted to Blender renders of a ball in the room-only scene (`vlm_shadow_test.py`, `shadow_fit.py`, `shadow_compare.py`; output in `build/vlm/shadowtest/room`), so re-fit after changing the HDRI or world settings. `BM_Parts` is static, so posts and guides get no room shadow. The source table only has GI shadows. Room shadow seen in play (per Stephen, Dec 7): about 30% darker at the ball's edge, up-table and to the left, fading by about two ball radii; weaker than in Blender because the GI lightmaps add more light in play. A smaller light radius would make it darker. Height lowered from 8600 to 3000 in the working tree (after @ 5e73d96).

- **D80** (was T44, Inbox, Dec 7) FD Punch roaming jackpot reworked @ 9777165. The orbits can't be completed in FD Punch, on purpose: the redirects send the left orbit to Luke's (drop target kicker) and the right orbit to the Mansion (hidden upper right kicker) (per Stephen). So the mode's shots are now the two kickers: `l51`+`l60` light and score as Luke's, `l52`+`l61` as the Mansion (no more `*_orbit_sequence_hit`). The roaming jackpot moves between six spots: left ramp `l53`, right ramp `l55`, scoop `l59` (`s_VUK1`), Luke's (`l51`+`l60`), Mansion (`l52`+`l61`), captive ball `l57`. Two-light spots use a new show, `flash_color_with_fade_pair` (`shows/general_shows.vbs`); the super-jackpot flash after Luke's now lights both Mansion arrows too. The roam timer pauses while the scoop holds the ball. **Verify** in play: every spot can be collected, both arrows flash together, and the jackpot doesn't jump while the ball is in the scoop.

- **D81** (was T37) New VLM bake done (per Stephen, Dec 7): the five diverters as baked movables (both orbit diverters, the skill shot diverter, both pink ramp diverters), the updated insert text, the stray lines under the inlane guides gone, and the skill shot bulb (D70). **Verify** B18, B23 and D70 in play (B19 is closed, D84).

- **D82** (was T4) Sookie and Lane rewards (per Stephen, Dec 7), collected at Luke's like Kirk's and Paris's (D75). **Lane** = +10 s in every timed mode for the rest of the game: `lane_extra_mode_time` = 10, added through `ModeTimeExpr` (`_configuration.vbs`) to the timer and the slide's starting time in Dance Marathon, Town Meeting, Dinner, Kim's, LBTB and FD Punch @ 5da41da, slide "LANE +10 SEC IN MODES" @ 99d5ddf. **Sookie** = hold bonus: `sookie_bonus_held` = 1; at the end of that ball's bonus the switch count is saved as `bonus_held_total` and paid on the next ball's bonus as a "BONUS HELD" line at the current bonus X (`eob-bonus.vbs` lines 58 and 262–275), slide "SOOKIE HOLD BONUS" @ e518023. The hold lasts one ball, the next one (per Stephen, Dec 7), and `bonus_held_total` now starts at 0 (`Glf_SetInitialPlayerVar`) @ 74ffab3. **Verify.**
- **D83** (was B21) Logan MB ball no longer flies out of the drain subway: new `DrainSubwayLid` and `DrainSubwayOuterWall` parts over the hairpin @ 86be57e. Verified fixed (per Stephen, Dec 7).
- **D84** (was B19) Insert text on the "LITE ?" inlanes, EXTRA BALL and SHOOT AGAIN now reads well after the D81 bake. Verified fixed (per Stephen, Dec 7). The EXTRA BALL insert stays partly hidden by the wire ramp: left as is on purpose (per Stephen, Dec 7).
- **D85** (Inbox, Dec 7) The ball in the subway and other parts under the playfield no longer show through it: VLM exports "Hide parts behind" (depth mask) off, so `scripts/vlm/spec.yaml` now sets `use_depth_mask: true` (bias left at 0; -500 broke the plastics and ramp refraction) @ a8e8041 (per Stephen). **Verify** in the next bake.
- **D86** (was T46) **Score Log** table option (balance logging) @ ea4f695: `_score_log.vbs` writes one tab-separated line, starting with the build it came from (`ScoreLog_Build`, stamped by `build-dev.js` and CI; `local` from source), per award (source event, score event, base, playfield X, points, score after), deferred timed-mode points, mystery pick, bonus line, nonzero `mode_*_score` at ball end, and ball/game end to `score_logs\<game>_<date>_scores.tsv`, separate from `glf_logs\`. The source comes from a `src:glf_lastPinEvent` kwarg on `ScoreEvent`/`ScoreEventExpr`/`ModeScoreEvent` (`_scores.vbs`); the score mode listens on `ScoreEventName`, and rampshot's transitions now post `rampshot_lit_ramp_award` (transitions can't carry kwargs). Off by default; `build-dev.js` turns it on. It does **not** turn GLF's light-show logging off (the T46 note suggested that). **Regenerate `cached-functions.vbs`** with a local dev-mode run before the next release build. **Verify** a log from a real game.
- **D87** (Inbox, Dec 8) Mystery is collected at the scoop in Jess/Dean and Logan MB @ 2870ef1f: the scoop holds the ball for the award, then releases it (`mystery.vbs` lines 16–29). Logan's win light keeps the scoop as the lock-away shot (`shot_win_logan_light != 1`), and *Advance Logan* is only picked while Logan qualify runs. One eject per entry in the MBs @ 38e1c2b5; Logan MB no longer starts from the scoop during Jess/Dean MB, it waits until JD ends (`minigame.vbs` line 49) @ 8c0574a6. Fixed (per Stephen, Dec 8). Explains B5.
- **D88** (Inbox, Dec 8: "still some situations where we lose the captive ball") Captive return hardened: dt2 rises on `captive_return_done`, not `captive_ball_is_home` @ af9a5a00; the captive lane ceiling is solid from below @ beeefa34; `DrainSubwayGate` keeps a second drained ball out of the subway @ 1cb6295a; a knock-back during the settle restarts it from the captive ramp and upper kickers, and dt2 is dropped before the upper kick (`basement.vbs`, `14_ZKIC_Kickers.vbs`) @ 3b9396ef, c09ab03c; captive ramp kick lowered 30 → 22 @ ceb4ce79. Fixed (per Stephen, Dec 8). See B6.
- **D89** (Inbox, Dec 8: "desynchronize the skillshots lights") Skill shot flash sped up from Speed 3 / SyncMs 667 to Speed 10 / SyncMs 200, so a lane change no longer leaves the lit lane dark for up to a second (`skillshots.vbs` line 194) @ 5e61b0f3. Fixed (per Stephen, Dec 8).
- **D90** (Inbox, Dec 8: "build wall(s) that keep you from getting into the right bumper stuck area") `Bumper5PocketBlocker` fills the pocket behind the right bumper @ eb3c357b. Also `LeftPlasticJumpBlocker`, a raised wall that stops balls hopping onto the left plastic, gazebo or Luke's box @ b5b29043. VLM finish now copies invisible physics-only parts (`spec.yaml` `finish.physics_only_parts`) into the baked pack @ 4e31c63f. Fixed (per Stephen, Dec 8).
- **D91** Scoring balance from the December score logs @ bfd84916: timed-mode completion awards (Dinner, FD Punch, Town Meeting, Dance Marathon, LBTB) need the mode to have scored a shot (`ModeScoredCondition()`); Luke's → Mansion is never multiplied; `BonusModePlayedFactor`/`BonusMultiballWonFactor` removed; Dinner's Mansion jackpot starts lit, goes out when collected and an orbit relights it (the super needs it lit); FD Punch's roaming jackpot pays only the jackpot; Logan is totally bashed after `LoganHitsToWin` (25) bumper hits per MB, and Kirk's super bumpers no longer shorten it. **Regenerate `cached-functions.vbs`.** **Verify** in play.
- **D92** Character reward ready also flashes that character's three backwall lights (`flash_color_with_fade_triple`, Speed 2, SyncMs 1000), stopped on `<name>_reward_collected` (`characters.vbs` line 225) @ 77b04400. Extends D75. **Verify.**
- **D93** "Side Rails" table option (Hidden/Shown) for real cabinets (`02_ZOPT_User_Options.vbs` line 65) @ 77bbbd83. **B25** (setting was inverted) fixed after 77b04400: "Shown" now shows the rails, and the default is Hidden (per Stephen, Dec 8). Verified (per Stephen, Dec 11).
- **D94** (Inbox, Dec 10) Lane's light at Luke's was too purple: Lane's backwall colour `Light007`–`009` changed `d938c7` → `f502da` (with Sookie `49c1c4` and Paris `d40231`) in `psc/hardware.yaml`, which also drives `LaneColor` on Luke's arrow (D75) @ 774483a1 (per Stephen).
- **D95** (Inbox, Dec 10) Ball stuck between the bonus lane guide and the skill shot cup, really at (575.8, 212.5, 25.0): the Ramp002 subway wall poked up through the playfield; lowered @ 54b5f02c, which fixed it (per Stephen). The skill shot cup (`Wall005`/`Wall018`) was also adjusted @ 102c0216.
- **D96** (was T35) Every jackpot shot lit in `JackpotColor` (Dinner's Mansion, Dance Marathon's second shot, the Logan MB orbits and win arrow, the Jess/Dean MB Jess ramp, Town Meeting's Luke's, FD Punch's roaming and super jackpots, Luke's during the hurry-up) @ 614c04b. Skill shots, mystery, Kim's arrow and extra ball keep their own colours. Verified (per Stephen, Dec 11).
- **D97** (was T42) E110 (top sling) added in the DOF Config Tool, on toy 26 "5 Flasher Right" with E109 and E128 (`dof/Stars Hollow Showdown_config.json` line 137). Verified (per Stephen, Dec 11).
- **D98** (was T43) FL2/FL3 DOF toys: the spec had them swapped, not the config. `scripts/psc/SPEC.md` now puts FL3 (E128) on "5 Flasher Right" and FL2 (E126) on "5 Flasher Outside Right" @ 29d6fa36. Verified (per Stephen, Dec 11).
- **D99** (was T47) 10.9 physics conversion done: the three flippers keep their 10.8 inertia (Mass 1 → 1.1198, Mass / k) @ 26194096, plus the rest of the conversion. Verified (per Stephen, Dec 11).
- **D100** (Inbox, Dec 11) Outlane drain DOF was swapped (the right outlane lit the leftmost flasher and vice versa): the `s_LeftOutlane_active`/`s_RightOutlane_active` DOFPlayer entries in `base.vbs` swapped back @ 2d337695. Verified (per Stephen).
- **D101** (was I35) Jackpot sweep on big moments: `psc_jackpot_sweep` (`psc/shows/psc_jackpot_sweep.yaml`, base ShowPlayer on `jackpot_sweep`, priority 2000) plays on the Mansion shot, JESS/DEAN bank completes, ramp completes, skill shots, extra ball lit, hurry-up collected, and the jackpots in Dance Marathon, Dinner, FD Punch, Kim's, Town Meeting (Luke's), Jess/Dean MB and Logan MB @ b42f4afc. Verified (per Stephen, Dec 11).
- **D102** (was T36) Mystery light show slowed so it reads as fanning out from the scoop: sweep speed 3000 → 930, width 250 → 100, using the new `distance`/`falloff` sweep parameters (@ 35c9e7a8), eight passes over 6 s (`psc_mystery.yaml`) @ 77a623e4. **Verify.**
- **D104** (Inbox, Dec 11) Jackpot sweep on every character advancement: each `<name>_lit` level (1, 2, 3/complete) and `<name>_reward_collected` now post `jackpot_sweep` (`characters.vbs` lines 73–80) @ e848a13f (per Stephen: "just finished this"). Extends D101. **Verify.**
- **D105** (was T45) Points for the character modes: levels 1, 2 and 3 score `CharacterLevel1Score`–`CharacterLevel3Score` (1X / 2X / 5X, `characters.vbs` lines 73–75) @ 8512806b. Done and verified (per Stephen, Dec 12).
- **D106** (Inbox, Dec 16) Orbit guide walls combined: `OrbitWall` replaces `Wall007` and `Wall37`, and the duplicate `Wall004` is gone @ 01189ddb. `Wall012` stays as its own wall for the lower leg, which has to stay 29 high; the two meet with no gap @ e931fc21. Verified (per Stephen, Dec 26).
- **D107** (Inbox, Dec 20) Backwall bulbs no longer reflect in the playfield as bare bulbs: their `LM_FL_Light0nn_Parts` lightmaps are kept out of the reflection (`spec.yaml` `disable_lightmaps`), while the glow through the frosted backwall still reflects @ ae52f6e2. Verified (per Stephen, Dec 26).
- **D108** (was T61) Add-a-Ball waits for the scoop: the mystery award now posts `queue_add_a_ball`, and the ball is added on `scoop_eject_show_complete` (`base.vbs` line 145). It also has a 5 s shoot-again, plus 3 s hurry-up and 2 s grace (`base.vbs` line 196) @ e0387a95. Verified, including in FD Punch (per Stephen, Dec 26).
- **D109** (was T50, I26) Mansion shot DMD image: a "WELCOME TO GILMORE MANSION" widget on the shot (`base.vbs` line 968, `display_config.vbs` line 412) @ 3e900fe5. Done and verified (per Stephen, Dec 29). Picture version: T72.
- **D110** (was T51) Luke's shot DMD image: a "WELCOME TO LUKES" widget on the shot (`base.vbs` line 963, `display_config.vbs` line 411) @ 3e900fe5. Done and verified (per Stephen, Dec 29). Picture version: T72.
- **D111** (was T5, I20; plus Inbox, Dec 29) Secret skill shot callouts and slides: Babette's meteorologists and Tom's "suit guy" line, picked in turn (`secret_skillshot_callout`, `base.vbs` line 415) @ 3f7dc761, each with its own slide: "SECRET SKILLSHOT" as big text on the left, the character's picture and name on the right @ 1676e006. Done and playtested (per Stephen, Dec 29). More characters: T71.
- **D112** (was T49, I12) Lorelai's "woman of mystery" on mystery: `voc_lorelai_womanofmystery` is in, alongside `voc_mystery` (`mystery.vbs` lines 180–187) @ 3f7dc761. Verified (per Stephen, Dec 29).
- **D113** (Inbox, Dec 29) DMD slides that sat too high moved down 1 px (`display_scenes.vbs`) @ c0ca0e8b, 5887f251. Fixed, and all of them verified (per Stephen, Dec 29).
- **D114** (Inbox, Dec 19 and 29; from T9) Apron text covers lane change as well as the status report: "FLIPPERS CHANGE LANES OR HOLD BUTTON FOR STATUS REPORT" on both sides @ e4cd2dd4. Done and playtested (per Stephen, Dec 29). The status report itself is still T9.

**Callouts and music (one line per mode)**
- **D21** **Jess/Dean MB:** every clip in your bold lists exists and is wired (start, lock, lose, target, complete, ramp, win), plus `voc_tall`/`voc_exboyfriend`
- **D22** **Lock Away Logan:** every listed clip is wired (captive hit, 60 seconds, MB intro, progress, beat him, return him, lose); has its own music
- **D23** **Friday Night Dinner:** 10 shot callouts, 3 jackpot callouts, including "two glasses of wine" and "I'm not a bee"; has music
- **D24** **Founder's Day Punch:** 17 callouts, including "This is tasty", "fall in a hole", "his face to my face", "spank"; has music
- **D25** **Kim's Antiques:** 5 Mrs. Kim lines plus shared dance lines; has music
- **D26** **Town Meeting:** deer, cart/kiosk, gavel and more; has music
- **D27** **Luke Breaks the Bells:** 11 bell callouts, bell loop and guitar music
- **D28** **Dance Marathon:** dance callouts, Neeson, "flip all you want"; has music
- **D29** **Characters:** Sookie 4, Kirk 8 (including "naked" and "pants"), Lane 5, Paris 4
- **D30** **Base music rotation:** Go, Happy, Alternate, Book, How Much Longer, Maybe Next Week, Popcorn
- **D31** **Shoo** plays under the EOB bonus, and "Your enthusiasm shocks me" is on the hurry-up
- **D37** (was I17) Plates and cups clinking SFX (per Stephen)
- **D103** (from I15) Quotes in and verified (per Stephen, Dec 11): Kirk "We're not supposed to be arguing, Taylor…", Mrs. Kim "demon boy", Lorelai "you broke the bells", Lane "She'd be so proud", and FD Punch's "Plbbt", "Dirty devil boy" and whatever Paris says to Carole King.

*I can't tell from filenames which song each `mus_` file is. If your bold picks (One Line, Hero Takes a Fall, One Step Beyond, Time Bomb) are what's in those files, the music section is done.*

---

## 5. Ideas you've effectively chosen not to do

- **R1** → moved to D32 (done part) and T19 (still wanted), per Stephen
- **R2** **Kim's Antiques as "shoot the ramps"**. Replaced by "avoid Miss Kim".
- **R3** **Single-digit segment displays for the Jess v. Dean score**. Replaced by four-bulb signs.
- **R4** **Town Meeting "after N shots, go to Luke's"**. You built a 20-second timer instead.
- **R5** **"Coffee coffee coffee" on the spinner**. It plays on launch instead, and the spinner version is commented out.
- **R6** **Saving `logan_qualify_complete` between balls**. Rejected in the doc itself (no autofire to clear the captive ball).
- **R7** **Taylor gavel toy**. Your own note says "probably not".
- **R8** **Unpicked music alternatives**: Oh My Love, Hit Me With Your Best Shot, Girl From Mars, a Hep Alien clip
- **R9** → moved to I21 (not rejected, per Stephen)
- **R10** → moved to I22 (not rejected, per Stephen)
- **R11** (was I4) **Kirk & Lulu mode** (per Stephen)
- **R12** (was I17) **Crowd-talking SFX** (per Stephen)

---

## 6. Sound inventory: registered but unused

*Checked @ 7147986. Every `voc_`/`sfx_`/`mus_` file in `table/sounds` is registered in `_configuration.vbs`, and every registration has a file (256 of each). Of those, 21 were never played by any mode; `voc_babette_meteorologists` has since been used (D111), leaving the 20 below. Each one either gets a home or gets removed (T6).*

| Sound | Notes |
|---|---|
| `voc_dean_causeidkillyou` | "Because I'd kill you!" is in the doc's quote list |
| `voc_youaimedforme` | |
| `voc_tm_central_nervous_system` | Town Meeting |
| `voc_tm_gavel_twinkle` | Town Meeting |
| `voc_jess_areyouupset` | |
| `voc_jess_asyouwish` | |
| `voc_jess_didntbringasmiletoyourface` | |
| `voc_jess_innocentboylikeme` | |
| `voc_jess_manipulator` | |
| `voc_jess_missyaleeditor` | |
| `voc_jess_shegotyouuncleluke` | |
| `voc_jess_wemadefunofguyslikethis` | |
| `voc_jess_westsidestorydean` | |
| `voc_jess_whatdoyouthinksgoingtohappen` | |
| `voc_jess_youcancountonmenow` | |
| `voc_jess_yougilmores` | |
| `voc_jess_yourhairlooksdifferent` | |
| `sfx_victory` | I18 ("something achieved") |
| `mus_magictodo1` | Initials use `mus_magictodo3` |
| `mus_magictodo2` | Initials use `mus_magictodo3` |

---

## About this file

*Built from the "Gilmore Girls Pinball table ideas" doc. Last full check against `hughfitzgerald/starshollow` @ `5a6f6b4` (Dec 6, 2026). Bugs re-checked @ `dcd3524`; the B3, B14, B15 and B22 fixes are committed @ `1b31ff9`. Inbox triaged @ `ce00909` (Dec 6). P0 code items worked @ `614c04b` (Dec 7). Inbox and Google Doc triaged @ `92c0aec` (Dec 7). Inbox triaged @ `a8e8041` (Dec 7; Google Doc not re-read), D82 re-checked @ `74ffab3`; D80 is committed @ `9777165`. T46 → D86 @ `ea4f695` (Dec 8). Inbox triaged and commits `775e4071..77b04400` logged @ `77b04400` (Dec 8; Google Doc not re-read). Inbox triaged @ `0f5ee480` (Dec 9; Google Doc not re-read). Inbox triaged @ `54b5f02c` (Dec 10; Google Doc unchanged since Dec 5, nothing new). Inbox triaged, commits `c12a56af..77a623e4` logged and the observations section (O1–O18) retired @ `77a623e4` (Dec 11; Google Doc unchanged since Dec 5, nothing new; the O-items are in git history). Inbox and Google Doc triaged @ `e848a13f` (Dec 11; Google Doc unchanged, nothing new). Inbox triaged @ `30da1160` (Dec 12; Google Doc not re-read). Inbox triaged @ `8512806b` (Dec 26; Google Doc unchanged since Dec 5, nothing new). Inbox triaged again @ `e0387a95` (Dec 26; Google Doc not re-read). Inbox triaged @ `1676e006` (Dec 29; Google Doc not re-read). "Done" means the code or assets show it. Items marked "verify" look handled in the code, but only playing the table will confirm it.*

**Priority key:** **P0** = next up: Stephen's hand-picked list, ahead of everything else (per Stephen, Dec 6) · **P1** = fix it or make it true: bugs a player will hit, and anything the apron or rules card already promises · **P2** = finish the core rules: rewards, jackpots, mystery and mode features that round out a game · **P3** = content and polish: callouts, shows, attract and someday ideas
