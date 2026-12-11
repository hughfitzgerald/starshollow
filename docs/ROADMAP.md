# Stars Hollow Showdown — Roadmap

*Built from the "Gilmore Girls Pinball table ideas" doc. Last full check against `hughfitzgerald/starshollow` @ `5a6f6b4` (Dec 6, 2026). Bugs re-checked @ `dcd3524`; the B3, B14, B15 and B22 fixes are committed @ `1b31ff9`. Inbox triaged @ `ce00909` (Dec 6). P0 code items worked @ `614c04b` (Dec 7). Inbox and Google Doc triaged @ `92c0aec` (Dec 7). Inbox triaged @ `a8e8041` (Dec 7; Google Doc not re-read), D82 re-checked @ `74ffab3`; D80 is committed @ `9777165`. T46 → D86 @ `ea4f695` (Dec 8). Inbox triaged and commits `775e4071..77b04400` logged @ `77b04400` (Dec 8; Google Doc not re-read). Inbox triaged @ `0f5ee480` (Dec 9; Google Doc not re-read). Inbox triaged @ `54b5f02c` (Dec 10; Google Doc unchanged since Dec 5, nothing new). "Done" means the code or assets show it. Items marked "verify" look handled in the code, but only playing the table will confirm it.*

**Priority key:** **P0** = next up: Stephen's hand-picked list, ahead of everything else (per Stephen, Dec 6) · **P1** = fix it or make it true: bugs a player will hit, and anything the apron or rules card already promises · **P2** = finish the core rules: rewards, jackpots, mystery and mode features that round out a game · **P3** = content and polish: callouts, shows, attract and someday ideas

---

## How this file works

- **IDs:** T = todo, B = bug, I = idea, D = done, R = rejected, O = observation. IDs never get reused; a moved item keeps its number and notes where it came from (e.g. "B2 → D".)
- **Inbox:** anything new goes here first, in Stephen's words. Triage moves each item into a list.
- **Checks:** every status from a code check says which commit it was checked at, e.g. "verified @ acda9b4".
- **Corrections from Stephen win.** They're marked "(per Stephen)", and a later code check doesn't overwrite them; it just flags a disagreement.
- **Commands:** "Idea: …", "Check T1, B2", "Correction: …", "Triage" (Inbox + the Google Doc), "Re-check verify items".

## Inbox

- we added the jackpot sweep to a bunch of stuff but let's also add it to each character advancement
- allow pressing start to start a new game on match
- look at other animations like Luke & Lorelai and logo attract slide — these should get the same treatment as the mystery animations
- coin on game over screen should should insert coins/press start slide? what happens on other games? I'm imagining it shows the insert coins/press start slide but the amount of time before changing to attract mode doesn't change (the music transition is always the same amount of time)

---

## 1. Prioritized TODO list

*Moved out of this list (IDs kept): T1 → D38 · T2 → D33 · T3 → D34 · T7 → D39 · T10 → D55 · T16 → D35 · T18 → D43 · T21 → D58 · T23 → D56 · T26 → D57 (what's left is T31) · T27 → D65 · T30 → D66 · T28 → D70 · T33 → D71 · T40 → D72 · T22 → D73 · T39 → D74 · T38 → D75 · T34 → D76 · T12 → D77 · T41 → D78 · T44 → D80 · T37 → D81 · T4 → D82.*

### P0 — next up (per Stephen, Dec 6)
- **T35** **Light every jackpot shot in `JackpotColor`** (Inbox, Dec 5). Now lit @ 614c04b: Dinner's Mansion (`dinner_jackpot` shot, `dinner.vbs`), Dance Marathon's second shot of a pair (`dm_profile` state `jackpot`), the Logan MB orbits until Logan is bashed (`ll_orbit_left`/`ll_orbit_right`), the Jess/Dean MB Jess ramp (D72), Town Meeting's Luke's (`tm_lukes`) and, once Logan is totally bashed, the scoop arrow `l59` (`win_logan_arrow`; Logan's scoop light `l72` stays `LoganColor`) (per Stephen, Dec 7), FD Punch's roaming and super jackpots (D77) and Luke's during the hurry-up (D76); rampshot, Kim's Dean-sign chase and Luke's → Mansion already were. **Other shots that score a jackpot or a big multiple and aren't in `JackpotColor`** (for Stephen to pick from): (1) the skill shots (up to 15X, `SkillshotColor`); (2) mystery at the scoop (up to 50X, `l58`'s default). Kim's arrow (`DeanRampColor`, D63/D72) and extra ball (`ExtraBallColor`) are their own colours on purpose. **Verify** the new lights.

### P1 — fix it or make it true
- **T32** **Playtest pass on the "verify" pile** (new, Dec 4). Most of what was built for the trip is only code-checked: B3, B4, B6, B7, B8, B14, B15, B22 and D38, D40–D42, D44–D46, D48–D50, D52–D61, plus D63–D67 (Dec 6), and B18, B23 and D70 after the D81 bake; D82 and D85 (Dec 7). One session that ticks them off (or files bugs) clears a lot of this file. The bug-side ones are in section 2, "Fixed in code, needs a playtest".
- **T31** (rest of T26) **Make the rules card true.** The card is on the apron (D57). **"Make scoop w/lit to start mode"** is now true (Start Mode light, D65); **"Complete all modes for 6-ball multiball"** still needs a wizard @ 5a6f6b4 (I1, O16). Either build it or reword the card (`scripts/playfield.svg` "instruction card" rect → `svg-to-playfield.py`). The new EXTRA BALL line matches the code (right ramp collects, `extraball.vbs` line 33).
- **T9** **Status report**. The apron says "HOLD FLIPPER BUTTON FOR STATUS REPORT" on both sides, so players will try it; nothing is built @ 5a6f6b4. Suggestion: O11 (hold one flipper ~2 s; both flippers are intro skip, `minigame.vbs` line 84).
- **T42** **Add E110 in the DOF Config Tool** (from D78, per Stephen, Dec 7). The top sling pulses E110 and the repo's `dof/Stars Hollow Showdown_config.json` maps it to toy 26 "5 Flasher Right" as `E110 Blue fd120` @ d1f1dee, but DOF reads the config the tool generates, so nothing lights until the same entry is added there.
- **T43** **Check the FL2/FL3 DOF toy swap** (from D78, per Stephen, Dec 7). `hardware.yaml`'s `dof_pulses` comments put FL2 (E126) on "5 Flasher Right" and FL3 (E128) on "5 Flasher Outside Right" (left to right by x: FL2 826, FL3 900), but the DOF config has E126 on toy 27 Outside Right and E128 on toy 26 Right @ d1f1dee. Fix whichever is wrong; if it's the config, move E110 (T42) with E128.
- **T47** **Do the 10.9-physics conversion we skipped** (Inbox, Dec 9). b2441f29 (Nov 12) only set `physic_profile: 1` in `table.json`, so none of the conversion wizard's changes or its recommended manual script fixes were made (per Stephen). The 10.9 upgrade guide (vpinball `docs/Upgrading Table 10.9.0.md`) lists them, and at 0f5ee480 these apply: (1) **Flippers:** `LeftFlipper`, `LeftFlipper2` and `RightFlipper` (20.2/12/115) still have the 10.8 Mass 1. "Keep the 10.8 flipper" means Mass / k ≈ 1.14 (k ≈ 0.88); the diverter flippers are thin bars and don't matter. (2) **nFozzy flipper script** (`08_ZFLP_Flippers.vbs`: `InitPolarity` curves, `FlipperTricks` writing rampup/eostorque/Elasticity at lines 781–831, `FlipperNudge`, `FlipperCradleCollision`), which the wizard flags for manual checks: re-check it, or swap in VPW's 10.9 versions if they exist. It writes no Mass or Strength, so no k scaling is needed there. (3) **Rubber dampeners** (`12_ZDMP_Rubber_Dampeners.vbs`) were tuned to 10.8 collision friction; the wizard's optional rubber step was skipped too. (4) **Gates** with height 50 and visible brackets need raising (ball diameter + 5% of the length + 1): `Gate001` (L70) → ~55, `OrbitGate` (L65) → ~54, `OrbitGate2` and `SubwayTroughGate` (L100) → 56; the ramp gates (70, 76) are fine. (5) **Kickers:** all are legacy mode except `s_HiddenUpperRightKicker`, which isn't on a raised surface, so none are affected. Then re-test what no setting restores: cradles and catches, orbits and ramps that balls barely make, the captive ball and locks (ball vs ball restitution 0.8 → 0.9; re-run the Logan ball test bed), balls stopping on scoop edges, and trigger timing.

### P2 — finish the core rules
- **T29** **Mode timeout when the ball is cradled** (Inbox, Dec 4: "see how long SpongeBob lets you cradle before timing out"). Timed minigames already lose clock while you cradle (their timers only pause in the scoop or the hurry-up, D38/D42), so this matters for the untimed parts: both multiballs, Logan qualify and the hurry-up's Luke's shot. Nothing watches for "no switch hit in N seconds" @ 5a6f6b4. Measure SpongeBob's limit first.
- **T46** → moved to D86 (Score Log option @ ea4f695)
- **T11** **More mystery awards**: video mode, hold bonus X. Done: extra ball, add-a-ball, Jess/Dean MB, advance Logan, bonus X, scores, with conditions on the random pick @ a317590 (`mystery.vbs` line 99; verify, part of T32). Dropped: Grandparents' hurry-up, quick 2-ball, Super Jets (per Stephen). See also I30 (tiers by game state). **New ideas** (Inbox, Dec 7): *Lite J-E-S-S* if you have JESS letters ≥ DEAN, *Lite D-E-A-N* if DEAN ≥ JESS, *Lite Lock* if all of JESS or all of DEAN is lit. Today the lock lights only when all eight are lit (`jess_and_dean_targets_lit_complete` → `lock_qualified`, `base.vbs` line 125; banks `jess_targets` `jd_target_11`–`14`, `dean_targets` `15`–`18`, line 967) @ a8e8041. Each fits as a `NewMysteryAward` with a condition on the `shot_jd_target_*` states (`_scores.vbs` line 225); "Lite Lock" can post `lock_qualified`.
- **T25** **Place "real" ramp entry/exit switches** (Nov 27). Unchanged @ 5a6f6b4: each ramp has `s_enter_*_ramp` (roll sounds), `s_*_ramp_gate` (`ramp_sfx`) and `s_complete_*_ramp` (all scoring). Decide which is the real exit on each ramp.
- **T5** **Find a home for Babette's meteorologists callout** *(bold)*. Still registered but never played @ 5a6f6b4. Candidates: tilt warning (O10) or the secret skill shot (I20).
- **T45** **Points for the character modes** (Google Doc, Dec 7 triage: "Rewards for the character modes!!! AND points for the character modes!!"). Progress and completion score nothing of their own today: `characters.vbs` has no score events @ 92c0aec. The doc's other ask, lower priority so their callouts don't talk over mode callouts, is already so: see O17. Rewards are done (D82).
- **T8** **Post-ball callouts**: "No more talking…" and "I can't talk to you when you're like this…". No clips yet @ 5a6f6b4.

### P3 — content and polish
- **T36** **Slow down the mystery light show** so it's clearer it fans out from the scoop (Inbox, Dec 5). The show is `psc_mystery`, started on `select_random_mystery` (`mystery.vbs` line 77); unchanged @ 5a6f6b4. Slow it with `.Speed` on that ShowPlayer entry, or in the show itself. (c525dbf sped up the *mystery-ready* shot flash instead, and daa3812 set it back.)
- **T20** **List the interactions that should get light shows, big and small** (Nov 25). Shows exist for spinners, JESS/DEAN letters, bumpers 1 and 5, scoop eject, mystery, Dance Marathon intro, EOB sweep and attract; the Mansion has none (I25) @ 5a6f6b4. Easier to judge now that the VLM lighting is in (D60).
- **T13** **Town Meeting: more topics** *(bold)*. Done: deer, cart/kiosk, coffee IV, punctuality. Not done: Taylor's wig, greenhouse, sores-and-boils alley, gnome banishing, Kirk leaving his mom's, "I'm a-gin it", Kirk under the sheet, and from the doc's longer list, releasing a pack of wolves and the town selectman.
- **T14** **Kim's Antiques**: callouts for Lane, plus Mrs. Kim lines when you run into her (per Stephen); the doc also wants Rory and Lane calling for each other, and Mrs. Kim's "half-boy" and "devil boy" lines (Dec 7 triage).
- **T15** **Arrow insert in front of the captive ball** so it's clearer when it's lit.
- **T17** **Sookie "math" line during the EOB tally**. The tally itself is done.
- **T24** **Blink the pending initial and its selection rectangle** (Nov 27). Both still static @ 5a6f6b4 (`display_scenes.vbs` `Letter Border` frame and `DmdTick_Initials`). Alternative (Inbox, Dec 10): leave the letter steady and blink a blank/underline bar beneath it instead, as some 90s game did.
- **T19** (was R1) **Attract extras** (per Stephen): a champion for each mode, "SAY NO TO DRUGS", maybe a second title slide or animation.
- **T6** **Unused sounds: find a place for them or remove them** (per Stephen, most may never be used). List in section 7.

---

## 2. Bugs

### Open bugs

*Only bugs that don't have a fix yet. Bugs fixed in code but not yet played are in the next table, and closed ones are below that.*

| ID | P | Bug | Status in code |
|---|---|---|---|
| B20 | P2 | Ball and yellow cup are invisible behind the clear scoop (Inbox, Dec 5) | **Open @ dcd3524.** VLM render issue: likely the clear scoop's material or depth/render order hides what's behind it. |

### Fixed in code, needs a playtest (T32)

| ID | P | Bug | Status in code |
|---|---|---|---|
| B14 | **P1** | Ball reaches the scoop before skillshots ends without hitting the skillshot trigger: should end skillshots, then check mystery and minigame (Nov 27) | **Fixed, verify @ 1b31ff9.** New handler `balldevice_scoop_ball_entered{current_player.ss1_started == 0}` → `stop_skillshots`, `check_mystery`, `unlight_scoop_minigame` (`skillshots.vbs` line 37). Check that the ball's first minigame is still picked and that mystery or the mode starts normally off that scoop. |
| B22 | **P1** | Skill shot DMD slide shows below character slides; skill shots should win (Inbox, Dec 5) | **Fixed, verify @ 1b31ff9.** The `skillshot` SlidePlayer entry in base now has `.Priority = 200` (110 + 200 = 310, above `characters` at 230; `base.vbs` line 850). |
| B3 | **P1** | Mode insert lights flash wrongly when Logan or Jess/Dean is lit or running *(bold)* | **Fixed, verify @ 1b31ff9.** Jess/Dean half done per O4: `mode_jd_multiball_started` posts `clear_selected_minigame` and `unlight_scoop_minigame`, `mode_jd_multiball_stopped` posts `minigame_select_delay`, and `check_choose_new_minigame` now also requires `modes.jd_multiball.active == False` (`minigame.vbs` lines 28 and 40–41). The lit mode is re-picked after the MB, as it already is after Logan. The Logan half was fixed earlier (verify). |
| B15 | **P1** | Stale timer value in the corner when a mode starts (Nov 27) | **Fixed, verify @ 1b31ff9.** Dinner, Dance Marathon, Town Meeting, Kim's and FD Punch now set `mode_display_timer` to their full time on `mode_*_started`, as LBTB already did. |
| B4 | P1 | Mystery during a mode traps the ball forever | **Verify** (T32). After the mystery show, `check_minigame` should release the scoop during single-ball modes. |
| B6 | P1 | Logan qualified but not started: the captive ball isn't back before the drop target resets, or `captive_ball_is_home` never fires | **Verify** (T32), reworked @ 81ab26d: the next ball waits for `captive_return_done` (1.5 s settle, 12 s failsafe, `basement.vbs` ~line 99). More captive-return fixes @ c09ab03c (D88). |
| B7 | P1 | During a minigame, lock isn't lit but the ramp diverter is open | **Verify** (T32). JD qualify posts `lock_unlit` and `close_ramp_diverter` whenever it stops for a mode. |
| B8 | P1 | Mode that ends by drain resumes base music instead of EOB music | **Verify** (T32). `bonus_start` stops base music. |
| B23 | P2 | FD Punch orbit diverters in the VLM build: the invisible redirect walls must not be baked, but the visible diverters should be baked as movables (Inbox, Dec 5) | **Baked, verify** (D81, per Stephen): the five diverters are movable blades @ 9fff6b4, c2d65bc. Check they move in play and that the invisible redirect walls (`ROrbitDiverterWallOpen`/`Closed`, `13_ZSOL_Other_Solenoids.vbs` lines 50–55) stay invisible. |
| B18 | P3 | VLM artifact: the outline of the old inlane guides is visible (Inbox, Dec 5) | **Baked, verify** (D81, per Stephen): the stray lines under the inlane guides should be gone. |

### Closed

- **B9** Sound priority: can one sound on a bus cut off another? **Mostly done.** `mus`/`sfx`/`voc` buses exist, `voc` plays one sound at a time, and GLF ranks sounds by mode priority.
- **B5** Mystery in Jess/Dean ejected the ball immediately. **Explained, not a bug now** (O2).
- **B10** Scoop sometimes ejects at the Dance Marathon intro on ball 2 *(bold)*. **Fixed.** `scoop_hold` lives in basement.
- **B11** Kim's Antiques doesn't award any shots *(bold)*. **Fixed.** Unlit shots score `KimsAntiquesShotScore`.
- **B25** → moved to D93 (Side Rails option inverted; fixed, default Hidden)
- Moved to Implemented: **B1** → D46 · **B2** → D41 · **B12** → D45 · **B13** → D52 · **B16** → D54 · **B17** → D62 · **B24** → D69 · **B21** → D83 · **B19** → D84

---

## 3. Ideas not yet implemented (no commitment)

**Modes and features**
- **I1** Wizard mode: Emily vs. Trix, or some kind of Luke/Lorelai mode (per Stephen). The draft rules card says completing all modes gives a **6-ball multiball** (Inbox, Nov 29); possible with the hardware, see O16. Not started @ 5a6f6b4. The rules card on the apron now promises it (T31).
- **I2** Video modes: egg hunt, driving the Jeep and dodging deer, Lorelai running from fiancés
- **I3** Egg-hunt mode (find hidden shots, then a final shot)
- **I4** → moved to R11 (per Stephen)
- **I5** → moved to D47 (built @ 9cca884, 251f88b)
- **I6** Character toys that light up and move with progress: Lane's drum and sticks, Sookie's spoon and bowl, Luke's sign flipping to "Kirk's". The code has a comment saying you still like the idea.
- **I7** → moved to D44 (built @ c7aac63)
- **I8** → moved to D36 (per Stephen)
- **I19** → moved to T38 (P0, per Stephen, Dec 6)
- **I20** Secret skill shot (`s_skillshot` → scoop, `skillshots.vbs` line 33): besides points, play a random funny minor-character callout, e.g. Babette's meteorologists (registered, unused; T5) or Tom's "I'm more of a suit guy" (no clip yet; see I15), and later a small DMD cartoon or animation of that character.
- **I21** (was R9) → moved to T39 (P0, per Stephen, Dec 6)
- **I22** (was R10) A light above the captive ball for some Logan feature (per Stephen). A Logan multiball insert has already been added among the mode inserts (per Stephen).
- **I24** **Outlane special** (from Inbox, Nov 24): Stephen has insert lights on the outlanes. Light one for a special bonus when you drain down that outlane, with conditions for lighting it and for rotating which side is lit (e.g. on slings or a lane change), and give it its own callout instead of the usual drain callout. Today `outlane_drain` always plays the poodles callouts and `sfx_lowtrill` (`base.vbs` lines 309 and 388); nothing drives the outlane inserts @ 5a6f6b4. A natural rotate trigger is the flipper lane change (see O12).
- **I25** **Mansion shot light show** (Inbox, Nov 25): a small localized flash of inserts/GI or a sweep outward from the Mansion, maybe a little bulb in the chimney. The shot (`s_HiddenUpperRightKicker_active`, `base.vbs` line 68) only scores and plays a callout; there's no show @ 5a6f6b4, and I found no chimney light in the parts. Part of T20. More from the Inbox (Dec 5): a short, instant light show, or pulse the GI inside the Mansion three times.
- **I27** **Multiballs keep progress within a game** (Inbox, Nov 25): restarting Jess/Dean MB picks up where it left off. Today the ramp and sign shots reset on `multiball_jdmb_started` (`jd-multiball.vbs` ~line 427), so every start is fresh; Logan MB already saves its qualify stage (D9) @ 07ea223.
- **I28** **Hurry-up to resume Jess/Dean MB** (Inbox, Nov 25): after the multiball ends, a timed shot to restart it. Builds on I27; not started @ 07ea223.
- **I29** **Mini-wizard: "A Christopher Interruption"** (Inbox, Nov 27). Final wizard is Luke (see I1), but every so often (e.g. after 3 and/or 5 modes, or 2 modes + 2 characters) shooting Luke's starts an interruption: the whole playfield stops scoring until you shoot the right ramp (or similar), maybe as a two-ball multiball. Annoying on purpose; it happens a few times before the final wizard mode. Nothing like it @ cbbea75.
- **I30** **Mystery award tiers by how the game is going** (Inbox, Nov 27), e.g. on ball 3 below X points or with no modes started, weight the good awards up. Today weights are fixed (`_scores.vbs` lines 227–234 @ 5a6f6b4). Since conditions are already applied on the random pick (`mystery.vbs` line 99), a tier can be a second entry for the same award with a game-state condition and a higher weight @ cbbea75.
- **I31** → moved to D59 (done another way @ 45ae1fd)
- **I33** **Diverters that rise out of the playfield** (Inbox, Dec 7): to look more realistic, the diverter walls could pop up from and drop into the floor instead of swinging. Not sure about the ramp diverter (per Stephen). Today the five diverters are swinging blades, baked as movables in D81 (@ 9fff6b4, c2d65bc), so this would mean new parts, animation and a rebake.
- **I34** **UnclePaulie/Redbone equirectangular ball images** (Inbox, Dec 10): EXR ball images with matching scratches, embedded in Laser Cue and Barracora (recent VPU updates), with script code and F12 options to switch ball and scratches on the fly. P3. Today the table uses one `ball_HDR` with no in-game switch (O18) @ 54b5f02c; this would add a ball/scratch table option in `02_ZOPT_User_Options.vbs`.
- **I35** **Quick bottom-to-top light sweep on big moments** (Inbox, Dec 10): skill shots, the Mansion shot, jackpots. P3. `psc_eob_sweep` (~1.3 s) and `psc_flasher_sweep_up` already exist (`shows/psc_shows.vbs`) @ 54b5f02c; a faster copy played from those events would do it. Overlaps I25 (Mansion show) and T20 (list of shows).
- **I23** Work the weird old TV Guide ads into the table somehow (Instagram post: https://www.instagram.com/p/DeEsFYYAcWr/?img_index=5).

**Callouts and DMD**
- **I9** Logan: hospital-bed image, "Hit bumpers to bash Logan" DMD, "You slow down, you die, Ace", "I'd beat the crap out of myself"
- **I10** Paris making a face at mopey Rory (DMD), "Complain to God, not to me", forest-animals quote
- **I11** Dean lines: "Why, you wanna dance?" (Richard), the psychologist line, Rory/Lorelai "Dean?"/"Rory" role-play
- **I12** Lorelai's "woman of mystery" for mystery
- **I13** Kirk "pink ribbon", "Kirk, sit down…"; Lane drummer and music-taste lines
- **I14** More Rory and Lorelai talking *about* Dean, Jess and Logan
- **I15** Loose quotes list: Zoltan Kamenei, Cat Kirk, "That's your cross to bear", "I'm in escarow", "Jess, are you a gigolo?", "Really? Cause I'm more of a suit guy" (see I20), Trix "You are bad", Kirk "We're not supposed to be arguing, Taylor…". From the doc (Dec 4 triage): Logan "I guess I'm going", "Do you love me?" "Do I what?!", Mrs. Kim "demon boy", Lorelai "Oh my God, you broke the bells!" (LBTB has no such clip @ 4d80325). From the doc (Dec 7 triage), no clips @ 92c0aec: Lane "You had sex at Miss Patty's? She'd be so proud."; the drain line "People keep taking my stuff"; FD Punch "Plbbt", "Dirty devil boy" and whatever Paris says to Carole King.
- **I32** New quotes from the doc (Nov 29), no clips yet @ 59e6939: Emily "In the safe there's an envelope labeled body shopping cash", "1 1 1 1, panic room", "You weren't invited" (second episode); Kirk "It's lucky for me I'm a real loud cryer" (A Year in the Life, part 1). The only Emily clip today is `voc_emily_spasareexploding`.
- **I26** **Mansion shot DMD image** (Inbox, Nov 25): a slide when you make the Mansion. None exists; the shot only plays a callout @ 07ea223. Pairs with I25.
- **I16** Cannonball line ("broke through the floor…")

**SFX**
- **I17** → moved to D37 (plates and cups) and R12 (crowd talking), per Stephen
- **I18** Scoop eject, spinner, "something started" and "something achieved" SFX (`sfx_victory` exists but isn't used). The doc links a list of foley ideas: https://share.gemini.google/kgm5XGKJwErt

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
- **D41** (was B2) Hurry-up no longer overwrites mode panels: it has its own `hurryup` slide, updated every tick, and the mode moved from priority 240 to 1100, so it shows above both multiballs (`hurryup.vbs` lines 57–70, `display_config.vbs` line 236) @ 658829a. This also settles O1. **Verify** on the table that the mode panel comes back when the hurry-up ends or is collected.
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
- **D76** (was T34) Luke's `l60` flashes in `JackpotColor` while the hurry-up counts (`hurryup.vbs` ShowPlayer, `start_hurryup_timer` → `hurryup_is_over`) @ 614c04b. **Verify.**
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
- **D87** (Inbox, Dec 8) Mystery is collected at the scoop in Jess/Dean and Logan MB @ 2870ef1f: the scoop holds the ball for the award, then releases it (`mystery.vbs` lines 16–29). Logan's win light keeps the scoop as the lock-away shot (`shot_win_logan_light != 1`), and *Advance Logan* is only picked while Logan qualify runs. One eject per entry in the MBs @ 38e1c2b5; Logan MB no longer starts from the scoop during Jess/Dean MB, it waits until JD ends (`minigame.vbs` line 49) @ 8c0574a6. Fixed (per Stephen, Dec 8). Answers O2.
- **D88** (Inbox, Dec 8: "still some situations where we lose the captive ball") Captive return hardened: dt2 rises on `captive_return_done`, not `captive_ball_is_home` @ af9a5a00; the captive lane ceiling is solid from below @ beeefa34; `DrainSubwayGate` keeps a second drained ball out of the subway @ 1cb6295a; a knock-back during the settle restarts it from the captive ramp and upper kickers, and dt2 is dropped before the upper kick (`basement.vbs`, `14_ZKIC_Kickers.vbs`) @ 3b9396ef, c09ab03c; captive ramp kick lowered 30 → 22 @ ceb4ce79. Fixed (per Stephen, Dec 8). See B6.
- **D89** (Inbox, Dec 8: "desynchronize the skillshots lights") Skill shot flash sped up from Speed 3 / SyncMs 667 to Speed 10 / SyncMs 200, so a lane change no longer leaves the lit lane dark for up to a second (`skillshots.vbs` line 194) @ 5e61b0f3. Fixed (per Stephen, Dec 8).
- **D90** (Inbox, Dec 8: "build wall(s) that keep you from getting into the right bumper stuck area") `Bumper5PocketBlocker` fills the pocket behind the right bumper @ eb3c357b. Also `LeftPlasticJumpBlocker`, a raised wall that stops balls hopping onto the left plastic, gazebo or Luke's box @ b5b29043. VLM finish now copies invisible physics-only parts (`spec.yaml` `finish.physics_only_parts`) into the baked pack @ 4e31c63f. Fixed (per Stephen, Dec 8).
- **D91** Scoring balance from the December score logs @ bfd84916: timed-mode completion awards (Dinner, FD Punch, Town Meeting, Dance Marathon, LBTB) need the mode to have scored a shot (`ModeScoredCondition()`); Luke's → Mansion is never multiplied; `BonusModePlayedFactor`/`BonusMultiballWonFactor` removed; Dinner's Mansion jackpot starts lit, goes out when collected and an orbit relights it (the super needs it lit); FD Punch's roaming jackpot pays only the jackpot; Logan is totally bashed after `LoganHitsToWin` (25) bumper hits per MB, and Kirk's super bumpers no longer shorten it. **Regenerate `cached-functions.vbs`.** **Verify** in play.
- **D92** Character reward ready also flashes that character's three backwall lights (`flash_color_with_fade_triple`, Speed 2, SyncMs 1000), stopped on `<name>_reward_collected` (`characters.vbs` line 225) @ 77b04400. Extends D75. **Verify.**
- **D93** "Side Rails" table option (Hidden/Shown) for real cabinets (`02_ZOPT_User_Options.vbs` line 65) @ 77bbbd83. **B25** (setting was inverted) fixed after 77b04400 (not yet committed): "Shown" now shows the rails, and the default is Hidden (per Stephen, Dec 8).
- **D94** (Inbox, Dec 10) Lane's light at Luke's was too purple: Lane's backwall colour `Light007`–`009` changed `d938c7` → `f502da` (with Sookie `49c1c4` and Paris `d40231`) in `psc/hardware.yaml`, which also drives `LaneColor` on Luke's arrow (D75) @ 774483a1 (per Stephen).
- **D95** (Inbox, Dec 10) Ball stuck between the bonus lane guide and the skill shot cup, really at (575.8, 212.5, 25.0): the Ramp002 subway wall poked up through the playfield; lowered @ 54b5f02c, which fixed it (per Stephen). The skill shot cup (`Wall005`/`Wall018`) was also adjusted @ 102c0216.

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

## 6. My observations and answers to your questions

- **O1** **"Hurry-up slide overwrites a lot of stuff — why?!"** Hurry-up plays the shared `mode` slide at priority 1000 (`hurryup.vbs` line 58), and `star_light_group_on_complete` starts it even while a minigame or multiball is running. So it takes over that mode's own panel. Fix: don't start it while `modes.<minigame>.active` or either multiball is active, or give it its own slide at a priority below the mode slides. **Update @ 658829a:** it now has its own slide (D41).
- **O2** **"When I allow mystery in Jess/Dean, it immediately shot out the ball — why?"** `jd-multiball.vbs` (priority 1020) posts `release_scoop_hold` on every scoop entry, before mystery (580) ever sees it. **Update @ 1d433ea:** mystery is now priority 1200, so it hears the scoop entry before Jess/Dean MB (1020). Its `select_random_mystery` handler still requires both multiballs to be inactive (`mystery.vbs` line 15), so keep that condition if you ever want mystery allowed during multiball. **Update @ 2870ef1f:** allowed now, except while Logan's win light owns the scoop (D87).
- **O3** **"Do I need conditions in minigame.vbs so minigames don't start?"** They're already there: every `start_<minigame>` requires both multiballs to be inactive.
- **O4** **"Can I stop the flashing minigame during multiball and pick a new one after?"** Yes. Post `clear_selected_minigame` on `mode_jd_multiball_started`/`mode_ll_multiball_started`, and `minigame_select_delay` on their `_stopped` events, the same way single-ball modes already do.
- **O5** **"Just pause the timer whenever the ball is in the hold."** GLF timers take `.Action = "pause"`. Add one control event on scoop entry and one `start` on the eject. Using `scoop_eject_show_complete` for the eject means the flasher warning doesn't eat clock. (Done this way @ 1d433ea; see D38.)
- **O6** **"Is the scoop-hold bug in GLF or in my usage?"** I can't be sure from the code. The symptom (the hold stops hearing `ball_enter` after its mode restarts) looks like a listener that isn't re-registered when the mode restarts, not a config mistake. Since you maintain a GLF fork, a minimal two-ball repro would settle it.
- **O7** **"Game Over in the Gilmore Girls font at low res?"** You've already done it: attract uses `game_over_128x32_gray.png`.
- **O8** **"Is that sneaking guitar cue Sam Phillips?"** Almost certainly. She scored the show, and those "la la" guitar cues are hers.
- **O9** **"Find a spot for How Much Longer."** It's already in the base-music rotation. If the sneaking guitar cue goes to the EOB tally instead, Shoo could move to post-ball.
- **O10** **Babette's meteorologists**: put it on the tilt warning. "Funny meteorologists" works as a joke about shaking the table, and the tilt path has no callout yet. The hurry-up start is a second choice. (I20, the secret skill shot, is now another option.)
- **O11** **Status report**: the usual convention is holding a flipper about 2 s during play. Both flippers together are taken by intro skip, so use one.
- **O12** **Changing the next mode with slings**: slings fire constantly, so they'd shuffle the mode nonstop. Most games use the lane-change flipper button or an inlane rollover. Your inlanes already light mystery, so a flipper press while the ball is in the plunger lane may be the cleanest choice. (Built that way @ 82f7cfe, D55.)
- **O13** **Spotted in passing, worth a 10-second fix before the demo:** the Jess/Dean MB start slide says **"TEAM JESS: LEFT RAMP - TEAM LOGAN: RIGHT RAMP"** (`jd-multiball.vbs` line 37). It should say TEAM DEAN. (Fixed with the T18 rewrite, D43.)
- **O15** **"LoganBall isn't in gBOT: what is it missing, and should I add it?"** (Inbox, Nov 25) Yes, add it. GLF fills `gBot` once with the five trough balls (`glf.vbs` lines 173–180), so LoganBall misses every gBOT loop, including all of Logan multiball when it's a free ball on the playfield:
  - **Rolling and drop sounds** (`19_ZBRL_Ball_Rolling_Sounds.vbs` line 40). It rolls silently. Ramp sounds and rubber dampening are fine: they use `ActiveBall` and `GetBalls`.
  - **Two flipper tweaks** in `08_ZFLP_Flippers.vbs`. `FlipperNudge` (line 652) is the end-of-stroke nudge when both flippers are up. `FlipperDeactivate` (line 796) is the cradle fix on release, which stops a cradled ball dribbling off. The main nFozzy physics (polarity, live catch, dampening) work through `ActiveBall` and already apply to LoganBall.
  - **Ball shadow** (`18_ZSHA_Ambient_Ball_Shadows.vbs` line 36). It has none.
  - **Drop-target pop** (`27_ZRDT_Drop_Targets.vbs` line 292). A rising drop target doesn't lift it.

  **How to add it:** in `Table1_Init`, after `CreateBall` (`04_ZINI` line 38), rebuild gBOT with LoganBall on the end. GLF never resets it later. Size and mass match, so the tweaks apply as they are. The rolling arrays already hold 6 balls (`tnob + 1`), and so does `RampBalls(6,2)`, but the shadows need two changes. First, there are only `BallShadow0`–`4`, so add a `BallShadow5` part and make `BSInit` loop to `tnob`. Second, the shadow loop starts at `lob` = 1, a convention where gBOT(0) is a captive ball. Here gBOT(0) is a real trough ball, so **one of your five balls has no shadow today**. Set `lob = 0` when you do this.
- **O16** **"Can wizard mode be a 6-ball multiball?"** (Inbox, Nov 29) Yes, physically: the trough holds 5 balls (`_configuration.vbs` line 6) and LoganBall is the 6th (`04_ZINI` line 38), and Logan MB already frees it onto the playfield. So a wizard MB would eject all 5 from the trough plus free the captive ball, and must end by getting LoganBall back home (the same return Logan MB uses). Do O15 first (LoganBall in gBOT), or the 6th ball rolls silently with no shadow. The rules card now promises it (T31): build the wizard or reword that line.
- **O17** **"Make the priority lower so [character] callouts don't go over the mission mode callouts"** (Google Doc, Dec 7 triage). Already so: `characters` runs at priority 230, below every minigame (670–720) and both multiballs (1005, 1020) (`modes/*.vbs` `CreateGlfMode`), and GLF ranks sounds by mode priority (B9) @ 92c0aec. If a character line still talks over a mode line in play, it's the `voc` bus letting both through, not the priority.
- **O18** **"Do I need to replace the ball image with an HDR image?"** (Inbox, Dec 9, after the Discord "legacy spherical mapping" warning) No, it's already done: `table.json` line 83 sets `ball_image: "ball_HDR"` (`images/ball_HDR.hdr`), with `ball_spherical_mapping: false` on line 84 and the `Scratches` decal, and it has been that way since at least d9392e97 (Nov 2). LoganBall (`LoganBallKicker.CreateBall`, `04_ZINI` line 37) and the trough balls (`CreateSizedballWithMass`, `glf.vbs` line 173) set no image of their own, so every ball uses the table default. None of the Dec 8 test bed `vpinball.log` files contain the warning @ 0f5ee480. If it appears again, look for a ball, kicker or ball-creating script that sets its own image.
- **O14** **The doc repeats itself.** The POST-BALL callouts, the Sookie math line and "we've got magic to do" each appear twice. Once these lists move here, the doc could shrink to a raw quotes inbox.

---

## 7. Sound inventory: registered but unused

*Checked @ 7147986. Every `voc_`/`sfx_`/`mus_` file in `starshollow/sounds` is registered in `_configuration.vbs`, and every registration has a file (256 of each). Of those, 21 are never played by any mode. Each one either gets a home or gets removed (T6).*

| Sound | Notes |
|---|---|
| `voc_babette_meteorologists` | T5; candidates I20, O10 |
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
