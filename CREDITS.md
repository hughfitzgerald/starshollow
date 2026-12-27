# Credits and licensing

Stars Hollow Showdown is a non-commercial fan table by Stephen Jones ([hughfitzgerald](https://github.com/hughfitzgerald), bass2496). It is built on a lot of other people's work, listed here.

This is a first pass (T66 in the [roadmap](docs/ROADMAP.md)). **Still to find out** at the bottom lists what has no confirmed author or license yet. Missing from the list, or listed wrongly? Please open an issue.

## Licenses

| What | License |
| --- | --- |
| Stephen's own scripts and tools (`scripts/`, except what's listed below) | [MIT](LICENSE) |
| GLF | MIT, see [its README](https://github.com/mpcarr/vpx-glf#license) |
| Scripts from the VPW Example Table | MIT, © 2026 VPin Workshop and contributors |
| Sounds, images, models and table parts from the VPW Example Table | [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/), credit VPin Workshop and the authors below. Adapted for this table |
| Third-party 3D models and textures | As listed below |
| Stephen's own art, layout and models for this table | No license granted yet |

**The MIT license does not cover the table's sounds, images, models or other assets.** Most of them aren't Stephen's to license.

*Gilmore Girls*, its characters, logos, music and dialogue belong to their owners. This table isn't affiliated with or endorsed by them. The music, callouts and effects taken from the show aren't in this repository.

## Scripts

| Work | Authors |
| --- | --- |
| [GLF, the VPX Game Logic Framework](https://github.com/mpcarr/vpx-glf) (`scripts/src/glf/glf.vbs`, built from [a fork](https://github.com/hughfitzgerald/vpx-glf)) | mpcarr (flux) and contributors, MIT |
| [vpx-example-glf](https://github.com/mpcarr/vpx-example-glf), which this project started from | mpcarr (flux), MIT |
| [Dark Chaos](https://github.com/apophis79/darkchaos), examples adapted here | apophis and the Dark Chaos team |
| VPW Example Table script, the base of `scripts/src/vpx/` | VPin Workshop |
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
| Luke's Diner (`LukesDiner`) | Adapted from a Creative Commons Attribution-ShareAlike model. **Author and link to be added** |
| Red mug (`mug1`) | ["Mug w/PBR material."](https://blendswap.com/blend/19089) by terec, Blend Swap. The download's license file says [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/); the site now lists it as CC0. Modified |
| Orange mug (`mug2`) | From a different download (`mug.zip`, files dated April 2024). **Author, link and license to be added** |
| Gazebo (`Gazebo`) | Adapted from a downloaded model, `10073_Gazebo_V2_L3`. **Author, link and license to be added** |
| Gilmore Mansion (`GilmoreMansion`) textures | `sandstone_blocks_08` and `roof_slates_03`, [Poly Haven](https://polyhaven.com), CC0. *To confirm: that the shipped texture uses them* |

VLM-baked builds only (made with `scripts/vlm/`):

| Work | Source |
| --- | --- |
| [VPX Lightmapper](https://github.com/vbousquet/vpx_lightmapper) | vbousquet and contributors |
| pinball-parts library: inserts, bulbs, flippers, targets, guides, ramp parts | **Authors, link and license to be added** |
| `bank_vault` lighting environment | Poly Haven, CC0 |

## Playtesting and other help

*To be filled in.*

## Still to find out

- **Luke's Diner:** author and link. ShareAlike means the adapted model, and possibly its texture, must carry the same license.
- **Gazebo:** author, link, and whether it may be redistributed at all.
- **Orange mug:** the same. Using the red mug's model for both would settle it.
- **pinball-parts library:** its license, and what it asks of a table that ships baked meshes.
- **Dark Chaos:** its repository has no license. Ask apophis whether the adapted code can be shared under MIT, and how the team would like to be credited.
- **DMD art** (`StarsHollowDMD/`): who drew each image, and which ones are from the show.
- **Backglass, title cards and logo:** which parts are from the show.
- **Fonts** in the playfield, plastics and DMD art.
- **`PlungerCover.png` and `mm.png`:** VPW doesn't know who made these. Replace them if they came from there. (The plunger cover art was redrawn in Dec 2026.)
- **Stephen's own art:** pick a license. CC BY-NC 4.0 would match VPW's; art containing show material can't be licensed freely either way.
