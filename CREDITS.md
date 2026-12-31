# Credits and licensing

Stars Hollow Showdown is a non-commercial fan table by Stephen Jones ([hughfitzgerald](https://github.com/hughfitzgerald), bass2496) and his oldest kid (who brainstormed a lot of the ideas/modes/etc. with me). It is built on a lot of other people's work, listed here.

Missing from the list, or listed wrongly? Please open an issue.

## Licenses

| What | License |
| --- | --- |
| Stephen's own scripts and tools (`scripts/`, except what's listed below) | [MIT](LICENSE) |
| GLF, MPF | MIT, see [GLF's README](https://github.com/mpcarr/vpx-glf#license) and [MPF's license](https://github.com/missionpinball/mpf/blob/dev/LICENSE.md) |
| Scripts from the [VPW Example Table](https://github.com/VPin-Workshop/vpw-example-table) | MIT, © 2026 VPin Workshop and contributors |
| Sounds, images, models and table parts from the [VPW Example Table](https://github.com/VPin-Workshop/vpw-example-table) | [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/), credit VPin Workshop and the authors below. Adapted for this table |
| Third-party 3D models and textures | As listed below |
| Stephen's own art, layout and models for this table | [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) |

**The MIT license does not cover the table's sounds, images, models or other assets.** Most of them aren't Stephen's to license.

*Gilmore Girls*, its characters, logos, music and dialogue belong to their owners. This table isn't affiliated with or endorsed by them. The music, callouts and effects taken from the show aren't in this repository.

## Scripts

| Work | Authors |
| --- | --- |
| [GLF, the VPX Game Logic Framework](https://github.com/mpcarr/vpx-glf), which the rules were first written in | mpcarr (flux) and contributors, MIT |
| [Mission Pinball Framework](https://github.com/missionpinball/mpf), whose config format and behaviour the rules use | The MPF team, MIT |
| [vpx-example-glf](https://github.com/mpcarr/vpx-example-glf), which this project started from | mpcarr (flux), MIT |
| [Dark Chaos](https://github.com/apophis79/darkchaos), examples adapted here | apophis and the Dark Chaos team |
| [VPW Example Table](https://github.com/VPin-Workshop/vpw-example-table) script, the base of `scripts/src/vpx/` | VPin Workshop |
| Flipper and physics corrections, dampeners | nFozzy, Rothbauerw |
| Drop targets and stand-up targets | Rothbauerw |
| Target Bouncer | iaakki, wrd1972, apophis |
| Slingshot corrections | apophis |
| Mechanical sound script | Fleep |
| Ramp rolling sounds | nFozzy, fluffhead35 |
| Flasher domes | Flupper, RobbyKingPin |
| Bumpers | Flupper |
| Trigger animation | Wylte |
| Debug shot tester | gtxjoe |
| FlexDMD starting point | oqqsan |

## Sounds

| Work | Authors |
| --- | --- |
| Mechanical sound effects | Fleep |
| Ball and ramp rolling sounds | nFozzy, fluffhead35 |
| Other table sounds | VPin Workshop |

## Images and models

From the VPW Example Table:

| Work | Authors |
| --- | --- |
| 3D inserts | Flupper, Benji |
| Flasher domes and bumpers | Flupper, RobbyKingPin |
| Gottlieb flippers | BorgDog |
| VR cabinet and room | Sixtoe, Flupper, 3rdaxis |
| Ball shadows | iaakki, apophis, Wylte |
| Everything else from the example table | VPin Workshop: see [its credits](https://github.com/VPin-Workshop/vpw-example-table/blob/main/CREDITS.md) |

From elsewhere:

| Work | Source |
| --- | --- |
| Luke's Diner (`LukesDiner`) | Adapted from a [Creative Commons Attribution-ShareAlike](https://creativecommons.org/licenses/by-sa/4.0/) model by kabrumble. [HO Scale Luke's Diner](https://www.thingiverse.com/thing:7254644) |
| Red mug (`mug1`) | ["Mug w/PBR material."](https://blendswap.com/blend/19089) by terec, Blend Swap. The download's license file says [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/); the site now lists it as [CC0](https://creativecommons.org/publicdomain/zero/1.0/deed.en). Modified |
| Orange mug (`mug2`) | Adapted from [Mug](https://www.thebasemesh.com/asset/mug) by the Base Mesh, [CC0](https://creativecommons.org/publicdomain/zero/1.0/deed.en).|
| Gazebo (`Gazebo`) | Adapted from a downloaded model, [Gazebo_V2_L3](https://free3d.com/3d-model/gazebo-v2--724710.html) by printable_models under Free3d's [Royalty Free License](https://free3d.com/help/en/articles/9937609-royalty-free-license)|
| Gilmore Mansion (`GilmoreMansion`)  mesh | Generated after yelling at Claude for 2 hours 😔|
| Gilmore Mansion (`GilmoreMansion`) textures | `sandstone_blocks_08` and `roof_slates_03`, [Poly Haven](https://polyhaven.com), [CC0](https://creativecommons.org/publicdomain/zero/1.0/deed.en).

VLM-baked builds only (made with `scripts/vlm/`):

| Work | Source |
| --- | --- |
| [VPX Lightmapper](https://github.com/vbousquet/vpx_lightmapper) | vbousquet and contributors |
| [pinball-parts](https://github.com/vbousquet/pinball-parts) library: inserts, bulbs, flippers, targets, guides, ramp parts | This library is licensed under the CC BY-SA (see [license file](https://github.com/vbousquet/pinball-parts/blob/main/LICENSE.md)) except the 'Thin Film Interaction' Nodegroup which is licensed [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.en). See also their listed [credits](https://github.com/vbousquet/pinball-parts?tab=readme-ov-file#credits). |
| `bank_vault` lighting environment | Poly Haven, [CC0](https://creativecommons.org/publicdomain/zero/1.0/deed.en) |

## Playtesting and other help

- A ton of help and advice, especially on playfield layout and shot tweaking, from apophis and Sixtoe (credit to Sixtoe for the great idea of replacing a bumper with a sling!)
- VLM learnings from example Blender files provided by apophis, tomate, JamFactory
