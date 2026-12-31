# The rules

This folder is the game: an ordinary [MPF](https://missionpinball.org) machine folder. The LibMPF plugin runs it inside VPX, from a compiled copy in `libmpf/starshollow.mpfr`. The table's script only moves parts, plays sounds and draws the DMD.

It was converted from the GLF script on `main`. From here on this folder is the source: rules changed on `main` don't arrive by themselves.

## Changing a rule

1. Edit the YAML.
2. `npm run rules` (in `scripts/`). It checks the files, says where a mistake is, and writes `libmpf/starshollow.mpfr` and `scripts/src/game/rules_tables.vbs`.
3. `npm run play`.
4. Commit the YAML and both written files. CI fails if they don't match.

## What is where

| | |
| --- | --- |
| `config/config.yaml` | Start here: the list of modes, and the files below |
| `config/hardware.yaml` | Switches, coils, ball devices. The names are those of the parts in the table |
| `config/lights.yaml` | Lights and their tags |
| `config/variables.yaml` | Player and machine variables, and what they start at |
| `config/shot_profiles.yaml` | The states a shot can be in, and what its light does in each |
| `config/events.yaml` | Events that lead to others whatever mode is running |
| `config/media.yaml` | Sounds, and what goes between rules and script (`script:`) |
| `modes/<name>/config/<name>.yaml` | One mode each. The first lines say what it is for |
| `shows/` | Light shows. The `psc_` ones are written by `npm run psc-compile`: change `scripts/psc` instead |
| `physics.py` | A rough imitation of the playfield, for comparing the plugin with real MPF. Not part of the game |

## Between rules and script

- **Switches**: `scripts/src/game/switches.vbs` reports each part's hits under the switch's name.
- **Coils**: `RulesCoil` in `scripts/src/game/rules.vbs` does what a coil would. A new coil needs a line there.
- **Slides, widgets, chosen events**: `RulesMessage` there. The script is told of an event only if `media.yaml` lists it under `script: hears`, and may post only those under `posts`.
- **Sounds**: named in `media.yaml`, played by the script through the table's own sounds.

## The captive ball

Logan's ball rests in its lane, and leaves it only for Logan's multiball. `modes/basement` looks after it.

- **Lighting it**: two hits drop the target behind the ball. The next one sends it up the ramp into `captive_ramp_kicker`, where `captive_ramp_kicker_hold` keeps it (`modes/ll_multiball_qualify`).
- **If the ball ends meanwhile**: after the bonus it is let go and rolls home. The next ball waits for `captive_return_done`, at most 12 seconds.
- **Multiball**: `free_captive_ball` puts it in play. `machine.captive_ball_captive` is 0 from then on.
- **Getting it back**: any ball will do. Either one shot into the scoop, or the last one to drain, which goes home through the subway (`drain_to_captivity`).

## Two places where MPF isn't GLF

- **Modes stop together.** MPF stops all modes as a ball ends, so a mode never sees `mode_base_stopping` then. For something to happen at the end of a ball, use `ball_ending`. It comes after the bonus.
- **Holds let go.** Unless told otherwise, a `ball_holds` entry releases its balls as the ball ends, and MPF then waits for them to drain. The captive ball never drains, so the game would stop there. That is what `reset_events` in `modes/basement` is for.
