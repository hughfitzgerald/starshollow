# Stars Hollow Showdown

A Gilmore Girls-themed Visual Pinball X table, whose rules are [Mission Pinball Framework](https://missionpinball.org) config files, run inside VPX by the [LibMPF plugin](https://github.com/hughfitzgerald/mpf-pinmame-rom/tree/main/plugin).

This is the `libmpf` branch. On `main`, the same table runs on [GLF](https://github.com/mpcarr/vpx-glf) (Game Logic Framework), which it was first built with.

Flip your way through Stars Hollow — chase rewards at Luke's, rack up jackpots, and see if you can out-talk Lorelai and Rory to the high score table.

---

## Credits

Built by Stephen Jones (aka [hughfitzgerald/bass2496](mailto:immobilesteelrims@gmail.com)) using the [GLF](https://github.com/mpcarr/vpx-glf) framework and the [VPW Example Table](https://vpuniverse.com/files/file/7787-vpin-workshop-example-resource-table/). Lots of work adapted from examples in [vpx-example-glf](https://github.com/mpcarr/vpx-example-glf) and [darkchaos](https://github.com/apophis79/darkchaos).

[CREDITS.md](CREDITS.md) lists everyone whose work is in the table, and which license covers what. The [MIT license](LICENSE) covers the scripts only, not the sounds, images and models.

---

## Development

| Path | What it is |
| --- | --- |
| `table/` | The table, as a VPX pack folder. Open this folder in VPX. |
| `table-vlm/` | The baked lighting (VLM): meshes, lightmaps and settings that go on top of `table/`. Git LFS. See [scripts/vlm/README.md](scripts/vlm/README.md). |
| `mpf/` | **The rules**: modes, shots, scores, shows, sounds, ball handling. An MPF machine folder. See [mpf/README.md](mpf/README.md). |
| `libmpf/` | The rules, compiled for the plugin (`npm run rules`). The plugin also keeps high scores here. |
| `scripts/src/` | The table's script: it moves the parts and draws the DMD, and decides nothing about the game. Grunt joins it into `table/script.vbs`, which Git ignores. |
| `scripts/` | Build, art and maintenance tools. Run them with `npm run` from here. |
| `StarsHollowDMD/` | DMD images. Must sit next to the table. |
| `b2s/`, `dof/` | Backglass project and DOF config. |
| `gamename.txt` | The game's name: names the builds, high scores and logs. |
| `vpx-version.txt` | The VPX build the pack was last saved with. |

Playing or editing the table needs VPX 10.9 with the LibMPF plugin.

**The plugin.** Install it as its [README](https://github.com/hughfitzgerald/mpf-pinmame-rom/blob/main/plugin/README.md#install) says. Builds come with an ini that turns it on. To play from the repo (`npm run play`), turn it on for yourself once, in `VPinballX.ini`:

```ini
[Plugin.LibMPF]
Enable = 1
```

**Changing a rule.** Edit the YAML in `mpf/`, then `npm run rules`, and commit `libmpf/` and `rules_tables.vbs` with it. The compiler is in [mpf-pinmame-rom](https://github.com/hughfitzgerald/mpf-pinmame-rom): clone it next to this repo, or say where it is with `MPFROM_DIR`. It needs [uv](https://docs.astral.sh/uv/). Nothing else does: playing and building use the compiled rules from the repo.

**Builds.** `npm run build-dev` and `npm run build-vlm` make a zip in `build/` with the table as a `.vpz`, which is the pack folder zipped. `build-dev` is the plain table, `build-vlm` the one with baked lighting. CI builds the table with baked lighting too, on every push to `main` and every pull request, after checking the pack (`npm run validate-pack`).

CI doesn't compile the rules, but fails if they were changed and not compiled again (`npm run check-rules`).

Builds are named by commit count and commit: `starshollow-dev-…`, `starshollow-vlm-…` and `starshollow-ci-1207-6fb83284`. Releases are named by their tag.

**Releases.** Push a version tag, such as `v0.3.0`. CI builds a `.vpz` and a `.vpx` and puts them in a draft release for you to check and publish.

**Baked lighting.** `npm run play` plays the plain table and `npm run vlm-play` the one with baked lighting. Edit `table/` either way: the VLM version is put together from it each time. It needs [Git LFS](https://git-lfs.com) (`git lfs install` once, then `git lfs pull`).

**VPX version.** `npm run edit` updates `vpx-version.txt` when you save the table. `npm run vpx-version -- --check` says whether your VPX matches it.

**Older clones.** The pack folder used to be `starshollow/`. After pulling the rename, close VPX and run `npm run migrate-table-folder` once, to move the files Git ignores (game audio, `.ini`, backglass).

See [docs/settings-and-defaults.md](docs/settings-and-defaults.md) for where table options, machine variables and high scores get their defaults, and how to reset your local copy to what a new player sees.
