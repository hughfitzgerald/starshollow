# Settings and defaults

Where each kind of setting gets its default, what can override it, and where to
make a change so it actually takes effect.

## The short version

| To change… | Edit | Then |
|---|---|---|
| A table option's default (anything in VPX's F12 / options menu) | The 5th argument of its `Table1.Option(...)` call | Nothing for players. Locally, `npm run reset-local-state`, or reset options in VPX |
| A machine variable's or player variable's starting value | `machine_vars` / `player_vars` in `mpf/config/config.yaml` | `npm run rules`. If the variable has `persist: true`, also `npm run reset-local-state` to see it locally |
| The default high score table | `defaults` in `mpf/modes/high_scores` | `npm run rules`, then `npm run reset-local-state` to see it locally |
| Anything else (sound bus volumes, `VRRoomChoice`, `UseFlexDMD`, colors) | The VBS line itself | Nothing. These have no other copy |

## Layer by layer

### VPX table options (`Table1.Option`)

```vbs
VolumeDial = Table1.Option("Mech Volume", 0, 1, 0.01, 0.8, 1)
'                          name           min max step default unit
```

- **Default:** the 5th argument. That's the only copy. The globals these
  calls assign (`VolumeDial`, `ColorLUT`, …) are declared without a value in
  `02_ZOPT_User_Options.vbs`, because `Table1_OptionEvent` sets them at
  startup before anything reads them.
- **Override:** `[TableOption]` in `<table>.ini` next to the `.vpx`. VPX
  writes it when the player changes options. It may also come from the
  release, if `release_ini_overrides.txt` has entries.
- **Key format:** VPX turns the display name into the ini key by replacing
  every character other than a letter, digit or underscore with `_`:
  `Tilt Sensitivity (digital nudge)` → `Tilt_Sensitivity__digital_nudge_`.
  `release_ini_overrides.txt` takes either form.
- **Declared twice:** if an option is read in more than one place, every call must
  pass identical arguments. The build checks this.

`npm run check-table-options` lists the options and validates the overrides.
Both builds run the same check, and it fails the build if an override names an
option that doesn't exist, has a value out of range, or one option is declared
two different ways.

### What ships in the ini

Every build comes with an ini that turns on the LibMPF plugin (`[Plugin.LibMPF] Enable = 1`),
plus the `release_ini_overrides.txt` entries, normally none.

An ini only supplies defaults for a fresh install. A player who already
has saved options for the table keeps them.

### Machine variables, high scores, credits

They are declared in `mpf/`, and the plugin keeps what outlasts a session in
`libmpf/<game>.scores.txt`, next to the compiled rules.

- **`persist: false`:** `initial_value` applies every session.
- **`persist: true`:** `initial_value` applies only until the first save. After
  that the saved value wins. High scores and credits work the same way.
- `game_modes_enabled`, `balls_per_game` and free play are set from table options
  (`RulesOptions` in `scripts/src/game/rules.vbs`), so their initial values are
  only placeholders.

### VPX table-level settings

Difficulty, exposure, tone mapper and similar are stored in the table itself
(`table/table.json`, set in the VPX editor). Your local `table.ini`
may have a `[TableOverride]` section that replaces them for you only, so what
you play locally can differ from what players get.

## Seeing what a new player sees

```sh
cd scripts
npm run reset-local-state -- --dry-run   # show what would be removed
npm run reset-local-state
```

This removes `[TableOption]` and `[TableOverride]` from `table.ini` (it
keeps window placement and plugin settings), and deletes `libmpf/starshollow.scores.txt`.
Changed files are backed up to `.bak` first.
