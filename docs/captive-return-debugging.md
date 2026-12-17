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
  `InvisibleCaptiveBallCeiling` had it off, so it did nothing from below (a popped ball rode on its
  top at z 95); it is on now.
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

## Test bed

`scripts/captive-testbed.js` plays the table in VPinball, sets up the captive return over and over,
logs every run, and closes VPinball when it's done. Nothing is added to the real table: it stages a
copy of the pack under `build/captive-testbed/<time>/pack/` with `scripts/testbed/captive_testbed.vbs`
appended to the script, and a timer part, `CTB_Timer`, that drives it. Next to the staged pack it
puts what the table loads from there (`finish.companion_files` in `scripts/vlm/spec.yaml`: the
StarsHollowDMD folder, backglass and ini) and a copy of `user/`. Without StarsHollowDMD the table's
init stops with "Object required" in the FlexDMD attract scene. If the table script fails, the runner
prints the failing line and stops.

```
cd scripts
npm run captive-testbed                                   # every scenario in testbed/captive-scenarios.json
npm run captive-testbed -- --only subway_real --repeat 50
npm run captive-testbed -- --vlm                          # the baked VLM pack, build/vlm/out/starshollow
npm run captive-report -- ../build/captive-testbed/<time> # plots and per-run analysis
```

**What you see.** By default the staged table is in x-ray view: playfield, plastics, inserts and GI
overlays hidden, and the subway's invisible ramps drawn (with low walls), so the ball can be watched
from the drain to the captive spot. Only `visible` flags change; collisions are the same
(`--no-xray` keeps the normal look). The lid and outer wall stay invisible. The terminal shows the
test bed's log as it goes: each run, every switch the ball hits (time and position), each outcome.

Drop target 2 sits between the upper kicker and the captive spot. Attract mode raises it, which in
the first real run sent the upper kicker's kick back into the kicker over and over. Each run now
knocks it down (`"dt2": "down"`, as Logan qualify leaves it) unless the scenario says `"up"` or
`"as_is"`; `drain_dt2_up` runs the route with it standing. A route switch hit more than
`max_switch_repeats` (4) times ends the run as `loop:<switch>`.

In the first real runs, `drain_real` and `subway_real` came home 25 out of 25 with the lid and outer
wall in place, and every run took the same path to within a few ms. VPX physics is deterministic,
so repeating an identical setup repeats one run. The kick jitter (below) is there to make repeats
differ.

Other options: `--pack <dir>` (any pack, with its own script.vbs), `--out <dir>`, `--timeout <min>`,
`--no-timer`, `--dry-run` (stage only). `VPINBALL` picks the executable, as for `npm run play`.

**How a run works.** The table is in attract mode (no game). The test bed waits for GLF to finish
starting up, then for each run: sets the machine vars as they are when a Logan multiball drains to one
ball (`captive_ball_captive` 0), posts `disable_captive_ramp_kicker_hold`, and moves `LoganBall` to the
scenario's start. From there it is the table's own code: `KickDrainToCaptivity`, the
`drain_subway_kicker` device and `DrainSubwayKickerEject`, the ramp kickers, and the basement mode's
`captive_ball_is_home` / `captive_return_done`. Afterwards the ball is put back at the captive spot.
If a kicker holds the ball, the test bed first kicks it out with the kicker's own eject, and moves
it only once the kicker's count has dropped to 0. A kicker only lets go of a ball it sees leave, and
VPX sees that only once the ball is past the kicker's radius plus its own. A ball moved before then
stays counted for good, which is what stopped the first sweep session.
the captive machine vars are reset, and the next run starts once the table is clean (ball home, drain
empty, trough full, subway kickers empty); three failed clean-ups stop the session.

**Outcomes** (`results.tsv`, one line per run):
`home` (GLF posted `captive_return_done` and the ball is at the captive spot), `home_left`, `fell`
(center below z -250), `escaped_up` (center above z -25 over the subway, where playfield kickers can
grab it), `switch:<name>` (a switch that isn't on the route home fired, e.g.
`switch:s_HiddenUpperRightKicker`), `out_of_bounds`, `stalled`, `timeout`, `setup_failed`.
Each line also has the time the ball reached each kicker, the highest point after the subway kick,
and every switch hit. `traj/<scenario>_<run>.tsv` has every sample: every 10 ms, and every 1 ms from
150 to 700 ms after the subway kick (the hairpin); VPX fires timers in its 1 ms physics loop.
`session.txt` starts with the build and whether `DrainSubwayLid` / `DrainSubwayOuterWall` are in the
running table, so a VLM build without them is obvious.

**Scenarios** (`scripts/testbed/captive-scenarios.json`): `start` is `drain` (ball dropped in the
drain, then `KickDrainToCaptivity`, or with `"trigger": "recovery"` the attract-mode
`CaptiveRecoveryStart`), `subway_kicker` (ball dropped into `s_DrainSubwayKicker`), or `position`
(ball placed at `x y z` with `vx vy vz`, e.g. just before the hairpin), or `game_drain` (below).
`subway_kick_angle` / `subway_kick_force` replace the table's kick (8, 85) through the device's
eject callback, `ramp_kick_*` the captive ramp kicker's kick home (-167, 30), `upper_kick_*` the
upper kicker's (-160, 45), and `drain_kick_angle` / `drain_kick_force` the drain kick (93, 10).
`kick_force_jitter` / `kick_angle_jitter` add a random ± change to each of the three route kicks on
every run (the `kicks` column has the kicks actually made; `settings.seed` makes a session repeatable).
The force sweeps `subway_force` (30–90), `ramp_force` (6–40) and `upper_force` (25–55) run with a
jitter of ±1 force and ±0.5°. The report prints, for each, the lowest force from which every
value up came home every time: that, with some margin, is the weakest kick to use. Two sweep
sessions, 10 runs per value each:

| kick | table | home every time | fails |
|---|---|---|---|
| subway | 8, 85 | 35 to 90 | 30: the ball rolls back into the subway kicker every 4.4 s |
| captive ramp | -167, 30 | 14 to 30 | 6 and 10 fall short; 33 failed 1 run in 10 in both sessions and 36 in one; 40 failed 10 of 10. All of them stop in the dip at about (770, 710, -68), short of the upper kicker |
| upper | -160, 45 | 38 to 55 | 25 and 30: falls back into its kicker (`loop:`); 34: reaches the captive spot, then leaves it in 5 of 10 |

The subway kick has a wide margin. The ramp kick sits at the strong edge of its window, so the low
20s would leave room on both sides. The upper kick has about 7 to spare.

`home_left` means the ball reached the captive spot (`s_captive_ball`, then `captive_return_done`),
and 1.5 s later it was on the lower playfield at playfield height, with no other switch hit on the
way: (467,1744), (450,1674), (409,2022), (472,1742), and once in the drain. It happened in 4 of
about 330 runs at the table's own upper kick, and in 5 of 10 at an upper kick of 34. In a game, that
is a ball loose on the playfield while GLF counts the captive ball as home. The captive lane runs
from the upper kicker down to the captive spot, between `InvisibleCaptiveBallWall` and `Wall017`,
under `InvisibleCaptiveBallCeiling` (z 68), and two invisible posts (`Primitive014` at 698,950 and
`Primitive021` at 638,930, 44 units apart) close its lower end. The `home_escape` scenario repeats
upper kicks of 32 to 36. A run's detail says where and how fast the ball left the spot.

`home_escape` (20 runs each): at 32 every run looped in the upper kicker. At 34, 16 of 20 left the
captive spot (2 looped, 2 stayed home), and at 36 one of 20 did. Every one left at about (676, 997),
just below the posts, in the air: z 29 to 80 and falling at 7 to 18 units per frame. So the ball
does not squeeze between the posts: it comes down the lane high enough to clear them. The posts
reach z 50, and `InvisibleCaptiveBallCeiling` (z 68) only covers the lane itself. The
`upper_max_z` columns now give the highest point after the upper kicker and where it was, and the
first 1.2 s after the upper kicker is sampled every 1 ms.

**Cause, from the trajectories** (`home_escape_uf34_002` and `_004`): the ball rolls down the lane at
playfield height, about 4 units per frame. At about (706, 845), right over drop target 2 (705, 822),
it trips `s_captive_ball`. Within 10–20 ms it gets vz +18 and rises to z 95 (riding on top of
`InvisibleCaptiveBallCeiling`) or 138, then comes down past the posts. `s_captive_ball` posts
`captive_ball_is_home`, which posted `dt2_enable_keepup`. `DTEnableKeepup` raises the target at
once, and the Roth drop target code gives any ball over a rising target `velz = 20` (`DTAnimate`,
the raise branch). A slow ball is still over the target when the switch fires, which is why weak
upper kicks escape more often. Fix: `dt2_enable_keepup` now comes with `captive_return_done`, once
the ball has settled at the captive spot, instead of on `captive_ball_is_home` (basement mode). And
`InvisibleCaptiveBallCeiling`, which covers the lane from below the upper kicker to the captive spot
at z 68–70, now has `is_bottom_solid` on, so it holds a ball down from below. It is in
`finish.physics_only_parts`, so the VLM build gets it without a re-bake. `home_escape_old_dt2` runs
the old drop target timing (`"raise_dt2_on_arrival": true`) to test the ceiling on its own. Result: `home_escape`
came home in every run that got past the upper kicker (0 escapes in 60, against 16 of 20 at 34
before). `home_escape_old_dt2` came home in 18 of 20, 2 looped in the upper kicker: the popped
ball topped out at z 42.7, under the ceiling (68 less the ball's radius). `disable_parts` turns collision off
on the listed parts for the run (`drain_no_lid`, `drain_no_lid_no_wall` run without the fixes), and `ball_mass` / `ball_radius` change
the ball for the run. A list value makes one scenario per value (a sweep). `settings` holds the
thresholds above.

**Report** (`scripts/testbed/captive_report.py`): rebuilds the `DrainSubway` centerline (length 2644,
as above) and, for each run, where the ball left the ramp and how high above the floor it got;
plots outcome counts, top view of the hairpin and left leg, height above the floor and distance from
the centerline along the ramp, and home rate against swept values.

**Real game, several balls draining** (`"start": "game_drain"`). Every other start runs in attract
mode. This one runs a real game. With free play on it starts a game the way the start key does (`request_to_start_game`), then launches the ball in the
plunger lane with `auto_launch_plunger` and holds it still above the upper-left playfield once it is up the
shooter lane. It clears `ball_just_started` first, so the new-ball ball save never starts. With
`"balls": 3` it adds a ball as a multiball does (BIP + 1, `Glf_ReleaseBall`), launches it and holds
it too. Then it frees the captive ball as `SetCaptiveBallFreeListener` does (BIP + 1) and drops
`drains` of the balls into the drain, `drain_gap_ms` apart. From there it is the game:
`Drain_Hit`, `Glf_Drain`, the basement mode's `return_captive_from_drain`, `ReturnCaptiveFromDrain`
(kicks only at BIP 1), and `UpdateTroughDebounced` (100 ms after a drain hit, kicks the drain's ball
to the trough when the trough has room). The run follows whichever ball reaches the subway kicker.
`sent_ball` says which in drain order. A run where none does ends as `not_sent`. `t_ball_started` is
when the next ball started, if it did during the run. After the run, balls still held drain, and the
next run starts from the next ball, or from a new game. `game_drain2` is Logan multiball's last two
balls: the first to drain goes to the subway and the second ends the ball. `game_drain3` is three
balls, two draining: the second goes to the subway, perhaps while the first is still in the drain.
A ball that drains while another is at the drain waits behind it in the one-ball-wide funnel
above the drain (`queue_dx` / `queue_dy` / `queue_spacing`), as on a real table. (Side by side
across the drain, as earlier sessions did, is two balls where only one fits; with the gate in, they
jammed and neither dropped into the drain.) If a second ball reaches the subway kicker during a run, the run is `two_sent`, and the
session stops there (`"stop_on_two_sent": false` to go on), since the clean-up can't sort out two
balls on the way home. The report's `game_drain.tsv` sums these up by gap. In a game run, `session.txt` logs
each `ball_drain` before and after GLF's handlers (with BIP, the drain's count, the captive machine
var and every ball's position), `return_captive_from_drain`, `ball_will_end`,
`captive_ball_is_home`, and every change in the drain's count; the trajectory file's `game`
column has the same for every sample.

First `game_drain2` run with the balls side by side (gap 0): ball 2 (in drop order) went to the subway
first (366 ms), and ball 1 followed at 1041 ms with BIP still 1, so `two_sent`.

Cause (from `vpinball.log`): `ball_drain` was posted once. The drain kicker holds one ball; the
other ball rested against it, uncounted, because `Drain_Hit` only fires for a ball that drops into
an empty drain. With BIP 1, `ReturnCaptiveFromDrain` kicked the drain towards the subway (93, 10),
and the kick swept the waiting ball in too, then the kicked one followed. In a game this puts two
balls on the way to the captive spot while GLF counts one in play, which can happen whenever two
balls drain together.

Fix (`vpx/14_ZKIC_Kickers.vbs`): `ReturnCaptiveFromDrain` now checks `DrainHasCompany()` (another
ball within 70 of the drain's centre, below z 60). If there is one, it doesn't kick; the drained
ball goes to the trough as usual, the other drops into the drain and is counted, the ball ends,
and the captive recovery (`ball_ended`) sends the ball left in the drain home once the trough is
full. `ball_starting` already waits for `captive_return_done`. A ball still rolling towards the
drain, not yet beside it, isn't caught by this; the other gaps test that.

That wasn't enough. With the fix in (run at 3c2b76f), `ReturnCaptiveFromDrain` held back, but the
trough kick (57) hit the ball beside the drain, knocked it into the subway hole (516 ms), and
bounced back short of the trough. The kicked ball then sat at x 502 and crept right along the
pocket's lower wall (it runs downhill from x 472 to the hole at x 550–621) until it fell in too
(3257 ms). Neither ball was counted. The hole is open to any ball that ends up right of the drain,
in or out of a captive return.

Second fix: `DrainSubwayGate`, an invisible wall (z 0–65) that fills the notch cut into `Wall78`
for the hole. The trough's lower wall then runs from (555, 2051) to (471.3, 2098.65), as on a
standard table's drain and trough, 32 from the drain's centre. (A first version ran to (468, 2117),
46 from the drain's centre: that left a gap beside a ball in the drain.) `KickDrainToCaptivity` (and the test bed's own drain kicks)
call `OpenDrainSubwayGate`, which makes it non-collidable; `DrainSubwayKickerEject` closes it again,
or a 2 s delay does. It's in `finish.physics_only_parts`, so a VLM build picks it up without a bake.

Result (6813b13a): `game_drain2` and `game_drain3`, every gap, 80 runs: all `home`, no `two_sent`.
In `game_drain2` at gap 0 and 50, the first drained ball goes to the trough, the second is counted
and ends the ball, and the recovery sends it home (subway at about 2.45 s). From gap 100 on, the
first drained ball goes straight home (subway at about 0.32 s) while the second ends the ball.
`game_drain3` sends the second drained ball home at every gap.

Full suite at 05d4fa77 (620 runs): `drain_real` and `subway_real` 50/50 home, `game_drain*` 80/80,
no `home_left` or `two_sent` anywhere. Failures only at the weak or strong ends of the sweeps
(subway 30; ramp 6, 10, 33, 40; upper 25–34) and in the controls (`drain_dt2_up`, `drain_no_lid*`).

Captive ramp kick lowered from 30 to 22 (`CaptiveRampKickerEjectCallback`), the middle of the
14–30 range that always came home; 33 had timed out once. The test bed's defaults follow it.
Quick check: `npm run captive-testbed -- --only 'ramp22*'` (76 runs: the real route from the
drain, all kicks jittered, ramp 18 and 26, and two-ball game drains).
Result: 76/76 home.

Before an attract-mode scenario, and at the end,
a running game is played out (each ball launched and drained) and the table's own recovery brings
a ball home. `drop_dx` / `drop_dy` / `drop_z` / `drop_vy` in `settings` place a draining ball
relative to `Drain`.

Not covered: the rest of Logan multiball (its modes, shows and ball saves). The test bed was written
without a VPinball to run it in, so it may still need fixes; VPinball's own log is `vpinball.log` in
the output folder.

Open questions: why the hairpin launches the ball (likely the ramp floor's tight turn); whether the
lid's bounce changes how often the ball reaches the kicker; whether other playfield kickers sit over
the subway's path.

## Captive ball knocked back before it settled

From a game log: the captive ball came home at the end of Logan multiball, and the live ball hit
it back up the lane into the captive ramp kicker within the 1.5 s settle. The settle timer only
restarts on `s_captive_ball`, so it ran out while the ball was away: `captive_return_done` raised
dt2, and the ball, kicked on by the ramp and upper kickers, bounced off dt2 back into the upper
kicker over and over.

Fix:
- `basement.vbs`: while `captive_returning` is 1, `s_CaptiveRampKicker` and
  `s_CaptiveRampUpperKicker` also restart the settle, so it can't run out while the ball goes
  round again.
- `CaptiveRampUpperKickerEjectCallback`: that kick only ever sends the ball home, so if dt2 is up
  it knocks it down first and posts `captive_return_resume` (sets `captive_returning` and restarts
  the settle), and dt2 goes back up once the ball has settled.

Test bed: `knockback` puts the ball back into the captive ramp kicker `knockback_ms` after it
reaches home (300, 800, 1300: within the settle; 3000: after it, dt2 already up), 5 runs each.
Outcomes `early_done` and `dt2_down` mark the failures.


First run of that fix (86eeaefe): 3 of 20 home.
- `early_done` / settle: restarting the settle on the kicker hits didn't hold it. In one run
  `captive_return_done` came 25 ms after the upper kicker hit, 1.25 s after the ramp kicker hit.
  Now the kicker hits and `captive_return_resume` post `captive_return_away`, which *stops* the
  settle; only `s_captive_ball` starts it again, so it can't end while the ball is away.
- `loop`: the knockdown didn't clear the way. `dt2_knockdown` goes through GLF, which ignores it
  while it counts the target as down, and keep-up (on since dt2 last went up) turns a ball hitting
  the dropping target into a hit that keeps it up. The upper kicker now turns keep-up off and
  drops dt2 straight through ZRDT (`DTDisableKeepup 2`, `DTDrop 2`), and holds the ball until
  `DTDropped(2)` (polled every 50 ms, at most 1 s) before kicking. `dt2_enable_keepup` on
  `captive_return_done` turns keep-up back on.
- Test bed: most loop runs started with dt2 up: a `captive_return_done` from the last run's
  clean-up raised it after `CTB_ApplyDt2`. A run now posts `captive_return_away` first to stop
  that settle. `dt2_down` was checked the moment `captive_return_done` came, before dt2 had time
  to rise; it now waits 500 ms (`dt2_up_wait_ms`).

Second run (503e5461): 20 of 20 home, dt2 up after each. In the 3000 ms runs dt2 was already up
when the ball was knocked back; the upper kicker dropped it and held the ball for about 150 ms
(upper kicker to captive switch took about 770 ms, against 650 ms with dt2 already down).

## Second ball in the scoop after Logan is locked away (e87e4227, ccr-4315f67b-txosg4)

The fix: after the win, `ll_multiball` keeps its handlers while its end callout plays (up to 10 s)
and `shot_win_logan_light` is still 1, so a second ball in the scoop scored the jackpot again
(`logan_ball_captured`), and `CaptureCaptiveBall` took it out of `glf_BIP` and set
`captive_capture_pending` with nothing to clear it: the scoop kicked it at the closed captive
diverter and it dropped back in, over and over. Now `logan_ball_captured` needs `llmb_won == 0`,
a second ball after the win is released (unless mystery is lit), and `CaptureCaptiveBall`
releases the ball when the captive ball is already home.

Test bed: `llmb_scoop` scenarios (`scoop2_*`) play a real game. Each run starts a new game,
launches and parks the ball, frees the captive ball, starts Logan multiball (`start_ll_multiball`;
its intro posts `initiate_ll_multiball`, and the ball it adds is launched and parked), waits out the
multiball's ball save, lights the win (`logan_totally_bashed`), and puts ball A in the scoop. Ball B
goes in `second_ms` after A reaches the captive spot (or after `logan_ball_captured`). 6 s later it
checks the capture count, the scoop, BIP and `captive_capture_pending`; then the balls left in play
drain, and 3 s into the next ball it checks the captive ball is home, nothing is pending, the scoop
is empty and no minigame is running. A run ends `ok` or with the first problem; the detail lists
them all, with the counts.

| Scenario | Ball B | Without e87e4227 | With it |
|---|---|---|---|
| `scoop2_control` | none | ok | ok |
| `scoop2_home` | 0-9 s after A is home (mode still stopping) | double_capture, scoop_loop, bip, audit, pending_stuck, ball_ended_with_b_looping | ok |
| `scoop2_after_mode` | 14 s after (mode stopped) | same as with | same as without |
| `scoop2_inflight` | 400 ms after the capture, A still on its way | b_captured (not what the fix is for) | same |
| `scoop2_mystery` | 1 s after, mystery lit | double_capture | ok: mystery collects B and releases it after the award |
| `scoop2_minigame` | 1 s after, Town Meeting lit | double_capture | minigame_started, and the fix's release kicks B out during the intro |

GLF's `StopMode` sets the mode's `active` to False before it posts `_stopping`, so while
`ll_multiball` waits for its end callout the base game already treats it as over: `check_mystery`
lets mystery collect the scoop ball (the fix's release line rightly needs mystery unlit), and
`check_minigame` can start a lit minigame with the multiball's balls still in play (Town Meeting in
the game log behind the fix). Every `scoop2` run checks for a minigame started by ball B
(`minigame_started`); a fresh game may have one lit already.

From the game log behind the fix: every kick after the bogus capture went up at the closed captive
diverter, over `s_lock3_trigger` and back into the scoop, 26 times; with the flippers off in bonus
nothing could break it. So when the balls drain at the end of a run, a ball B still looping (a scoop
hit in the last 2 s) is left alone and the ball ends with it looping, as in that game. Between runs
the test bed sets `captive_capture_pending` back to 0 if it is stuck, so the game can be played out.
`audit` is GLF's ball audit (the `Ball Audit: MISMATCH` log lines), checked 6 s after B and at the
next ball.

To run the same scenarios with and without the fix, `--revert <commit>` builds the table script
with that commit's changes to `scripts/src` taken back out (only in the staged copy):
```
npm run captive-testbed -- --only 'scoop2*'
npm run captive-testbed -- --only 'scoop2*' --revert e87e4227
```
The build line at the top of `session.txt` ends `WITHOUT e87e4227` for the second.

### Results with the fix (build c3b5cd5b, 30 runs)

- No run captured twice, looped in the scoop, left `captive_capture_pending` at 1 or showed an
  audit mismatch. BIP only dropped when a ball drained by itself.
- `minigame_started` in every `scoop2_home` run up to 6 s and in `scoop2_after_mode`: the second
  scoop ball started whichever minigame was lit (Kim's Antiques at game start), with the
  multiball's balls still in play, and the fix's release kicked it out during the intro.
  Pre-existing; a design call.
- `scoop2_inflight`: B entering while A is still on its way is sent to the captive spot too
  (both reach `s_captive_ball`). Pre-existing race, not covered by the fix.
- `stuck_in_scoop` in `scoop2_mystery`, `scoop2_after_mode` and late `scoop2_home` runs was the
  test's 6 s window, not the table: mystery's award show (`restart_qualify_mystery` came 600 ms
  after the test's own safety release) and minigame intros hold the ball longer. The test now
  waits up to `hold_ms` (20 s) for such a hold to let the ball go before calling it stuck.

## Logan ball lost in the drain subway (debug log, 2026-12-16)

In a real game a Logan multiball was lost: three balls in play, the shoot-again over, a drain at
21:55:04 (BIP 3 -> 2), then a drain at 21:55:11 (BIP 2 -> 1) that `ReturnCaptiveFromDrain` sent to
the subway. The ball was heard on the subway and never reached `s_DrainSubwayKicker` (no switch, no
`drain_subway_kicker` device line, no `captive_ball_is_home`); the ball left in play went into the
scoop 2 s later. The existing scenarios all came home, but none matched that: `game_drain3` gaps go
to 1 s, every test-bed drain dropped in gently (`drop_vy` 3), and `scoop2_lost` drains 1.5 s apart and
puts B in the scoop only once the drained ball is home.

New scenario keys:
- `drop_speed` (sweep `ds`, `game_drain` and `llmb_scoop`): a draining ball starts `drop_back` (40)
  units up the funnel above the drain and comes down it at this speed, like a ball off the flippers
  or an outlane. Queued balls (one already at the drain) wait as before.
- `lost_gap_ms` (sweep `lg`, lost `llmb_scoop` only): time between the two drains, was 1500 fixed.
- `second_after: "drain"` (lost `llmb_scoop` only): B into the scoop `second_ms` after ball 3's drain,
  while ball 3 is on its way home. `not_home` if ball 3 is not at the captive spot when B is checked.

A ball lost before it reaches the subway kicker now ends a `game_drain` run at once as `fell` or
`out_of_bounds`, naming the ball and where it went, instead of `not_sent` 20 s later; in an
`llmb_scoop` run it is a `fell` / `out_of_bounds` problem. Either way the ball is put back at the
captive spot so the next runs can go on. The `game` column of the trajectory files already has
every ball's position at every sample, so a lost ball's path is in `traj/`.

`log_drain3` (`game_drain3` at 3 and 7 s, drop speeds 3, 10, 20: 30 runs) and `log_llmb_lost`
(real multiball, gaps 1.5 and 7 s, B in 2 s after the drain, drop speeds 3 and 15: 12 runs):
```
npm run captive-testbed -- --only 'log_*'
```
The test bed's own recovery (`CTB_RecoverHome`) now also clears `captive_drain_return_pending`
(main's guard; the table clears it on `captive_ball_is_home`, which the recovery bypasses).

### First run of the new scenarios (b0c4aa1f, full suite)

`log_drain3`: 30/30 home at every gap and drop speed; drains at speed 20 are caught and sent home
like the rest. The rest of the suite matches the earlier results (only the sweep ends and the
no-lid controls fail).

`log_llmb_lost`: 10 of 12 `bogus_jackpot`, a test-bed fault. The Logan multiball gives back
any drain for 15 s, plus a 2 s grace period, from `llmb_ready`, but the test bed timed its wait
(`llmb_wait_ms`) from `initiate_ll_multiball`, which comes earlier. Ball 1's drain was given back
(BIP stayed 3), the replacement ball wasn't tracked, ball 3's drain left 2 in play (no subway),
and B in the scoop was then a real Logan win. `scoop2_lost` had the same fault: it passed because the
untracked replacement ball drained by itself about 10 s in and went home in ball 3's place.
`scoop2_lost_b24000` #3's `bip` was a mystery add-a-ball award, not a fault.

Fixes: the multiball setup also waits until `llmb_save_ms` (18 s) after `llmb_ready`; a lost run
whose multiball isn't lost when B goes in (BIP not 1) is `not_lost`, not a jackpot problem; and
the `bip` check counts `add_a_ball`.

Rerun at a29115bc (`--only 'log_llmb*,scoop2_lost*'`, 18 runs): all `ok`, no problems logged. Every
lost run now drops BIP 3 -> 2 -> 1 and the second drained ball goes home through the subway
(subway kicker about 0.23 s after the drain, home about 3.1 s after it). In `log_llmb_lost`, B goes into the scoop
while that ball is between the captive ramp kicker and the upper kicker; main's
`captive_drain_return_pending` guard releases B back into play, with no capture and no jackpot.
`scoop2_lost` now sends ball 3 home itself, not an untracked replacement ball. The lost ball from
the 2026-12-16 game is still not reproduced by any scenario.

## Drain subway tracer (in the table)

Since the test bed can't reproduce the 2026-12-16 loss, the table now traces the real thing
(`14_ZKIC_Kickers.vbs`, end of file). `KickDrainToCaptivity` starts it on the ball in the drain;
every 50 ms it writes `subway_trace` lines to the GLF debug log with that ball's x/y/z, velocity and
whether `DrainSubwayGate` is collidable; `DrainSubwayKickerEject` stops it with an `arrived ... after
N ms` line. If the ball isn't at the subway kicker 5 s after the kick, a `LOST:` line lists every
ball on the table. Only at `glf_debug_level = "Debug"`. Find a loss with `grep "subway_trace" log`,
or `grep "LOST:"`. Reading the track is the same as in "The logging" above (z far below -120: fell
out of the subway).
