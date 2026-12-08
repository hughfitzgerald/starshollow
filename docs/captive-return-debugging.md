# Captive ball return through the drain subway: debugging handoff

What one session learned (Nov 26 – Dec 7 2026) about the Logan captive ball getting lost on its
way home through the drain subway. Use this to keep troubleshooting or to build a testbed script.
Code locations were correct on branch `claude/sharp-davinci-mgkvpa`; check them before relying on them.

## The route home

When a Logan multiball drains to one ball (`ball_drain` with `machine.captive_ball_captive == 0`,
`basement.vbs`), `return_captive_from_drain` runs `ReturnCaptiveFromDrain` in
`scripts/src/vpx/14_ZKIC_Kickers.vbs`:

1. Only if `glf_BIP = 1`: `KickDrainToCaptivity` → `Drain.kick 93, 10` sends the drained ball into the subway.
2. It lands in `s_DrainSubwayKicker` (586, 2088, z≈-35). `DrainSubwayKickerEject` kicks `8, 85` and
   enables `s_CaptiveRampUpperKicker` as a catch-all.
3. The ball runs up the invisible `DrainSubway` ramp: right leg (x≈880–906) toward the top of the table,
   around a **hairpin** at y≈90–135, then down the left leg (x≈727→829) to `s_CaptiveRampKicker`
   (828, 467, floor z≈-115, ball center ≈-90 at rest).
4. `CaptiveRampKickerEjectCallback` kicks `-167, 30` toward the captive spot, normally by way of
   `s_CaptiveRampUpperKicker` (734, 738), which kicks `-160, 45`. `s_captive_ball` firing posts
   `captive_ball_is_home`. `captive_return_done` (settle timer, or a 12 s failsafe) releases the
   next ball, and `disable_captive_ramp_upper_kicker` turns the upper kicker off.
   The next ball waits for this (`QueueRelayPlayer` on `ball_starting`); a lost ball shows up as a
   12 s stall before the next ball, then a game with no captive ball (captive recovery never finds it).

Kick strength history: 100 and 90 were too hot (the ball flew over `s_CaptiveRampKicker`). It is 85 now.

`DrainSubway` ramp: invisible, `height_bottom` -115 at the kicker end (first drag point, 829,433),
`height_top` -60 at the drain end, width 65, wall height 62 on both sides (one value for the whole ramp).
Near the hairpin the floor is about -105 to -112, so the ramp's wall tops are about -45 to -50.

## How the ball escapes

The ball takes almost the same path every time, from the same kick. Four tracked runs, at the hairpin:
t≈285 ms (898, 137, z -78), on the floor. t≈345 ms: it comes out of the hairpin **airborne**, center
z ≈ -31 to -39 (≈70–80 above the floor), heading back down the left leg (+y). What happens next
decides it:

1. **Lands back on the ramp**: good return (center -52 at y 211, then rolls to the kicker).
2. **Flies over the hairpin's outer wall**: on the left leg it ends up 55–80 units outside the ramp's
   centerline near (735–765, 310–390), with no floor under it, and falls forever (z → -500,000).
   Seen in two runs.
3. **Comes up through the playfield and a playfield kicker grabs it**: the playfield doesn't collide
   from below. `s_HiddenUpperRightKicker` (768, 295, radius 40, playfield level) sits right over the
   left leg. The ball's top got above z 0 and the kicker captured it, put it on the playfield at z 25,
   GLF ejected it, and it rolled around until it drained (during bonus; the ball audit then reported a
   mismatch). Any playfield kicker over the subway can do this.

## Collision facts (from VPX 10.9 source, `surface.cpp` / `collide*.cpp`)

- Ramp floors and wall tops only collide **from above**; a rising ball passes through them.
- A wall's underside only collides with **Is Bottom Solid** ticked (`is_bottom_solid` in the part JSON).
  `InvisibleCaptiveBallCeiling` has it off, so it does nothing from below.
- Wall sides collide from both sides (VPX normalizes winding). A face is skipped if the ball gets
  more than one radius (25) into it in one step.
- Part groups with `space_reference` 0 (Inherit) resolve to Playfield; that is not a problem.

## Fixes in place, and the VLM catch

Source pack (`starshollow/parts/`), on main since 86be57e:
- `DrainSubwayOuterWall`: thin invisible wall just outside the ramp's outer edge (38–40 from the
  centerline), along the hairpin and the left leg down to y≈423, z -125 to -5 (stays under the playfield).
- `DrainSubwayLid`: invisible box x 680–945, y 45–425, z -30 to -2, `is_bottom_solid: true`. Caps the
  ball's center at -55, below the playfield kickers' reach.

They held in the dev build. **The VLM build did not have them**: it takes parts from the last Blender
bake, and `vlm_finish` only refreshes the script (log said `NOT IN TABLE`). `vlm_finish` now copies
`finish.physics_only_parts` (spec.yaml) into the baked pack on every run. Other physics changes to
source parts still need a re-derive and re-bake to reach the VLM build. **First check, always: which
build produced the log, and are the parts in it.** Not yet confirmed working in a VLM build.

## The logging (temporary, `captive_debug` in the GLF debug log)

In `14_ZKIC_Kickers.vbs`, a marked block at the end of the file plus one-line calls; needs
`glf_debug_level = "Debug"`:
- `CaptiveDbg msg`: a step (ReturnCaptiveFromDrain kicking or not, KickDrainToCaptivity, drain subway
  kick, ramp kicker eject direction, upper kicker eject, upper kicker disable, recovery paths), plus
  state: `BIP`, drain count, trough full, tilt, `captive_ball_captive`, `captive_returning`,
  `captive_capture_pending`, free-pending, each kicker's enabled/ball count, ramp hold count,
  captive/subway diverter states.
- `CaptiveTrackStart ball, label`: position and velocity every 50 ms for 8 s, from the drain kick
  (ball nearest the drain) and again from the drain subway kick, then every ball on the table
  (LoganBall marked; it isn't in gBOT, so balls come from `GetBalls`).
- `CaptiveDbgPart name`: at each drain kick, whether `DrainSubwayLid` / `DrainSubwayOuterWall` exist in
  the running table (via `Eval`) and their collidable / bottom-solid / height settings.

Reading a track: z far below -120 means it fell out of the subway; z = 25 with zero velocity at a
kicker's position means a playfield kicker caught it; lateral distance from the ramp centerline
> ~33 means it is outside the ramp. 50 ms samples miss the bounce itself (the hairpin takes ~60 ms).

Analysis helper used: rebuild the ramp centerline from `DrainSubway.json` drag points (Catmull-Rom,
corners at non-smooth points; total length ≈2644), floor height = -115 + 55 × (distance from the kicker
end / length), and compare tracked points by lateral offset and height above the floor. It matched
the good run to within ~12 units.

## Ideas for a testbed script (not built)

- Without playing a game: create a ball at `s_DrainSubwayKicker` (or drop one in the drain) and fire
  the same kick N times, with the same tracker, logging outcome per run: reached `s_CaptiveRampKicker`,
  fell below z -150, or a playfield kicker's switch fired. Report counts.
- Vary the kick strength (e.g. 80–90) and angle to find the margin, with and without the lid/wall.
- Sample faster (every frame) between ~250 and ~450 ms after the kick to see the hairpin launch.
- Print which subway parts exist at start (`CaptiveDbgPart`) so a VLM vs dev build is obvious.
- Keep it out of normal play: a debug key or table option, removed with the rest of the logging.

Open questions: why the hairpin launches the ball (likely the ramp floor's tight turn); whether the
lid's bounce changes how often the ball reaches the kicker; whether other playfield kickers sit over
the subway's path.
