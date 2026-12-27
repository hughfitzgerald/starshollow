# ROM build

The rules of the table run in a PinMAME ROM instead of GLF. No Python and no extra VPX plugin: the player needs a PinMAME with Stern Spike 1 support.

- `src/vpx` and `src/game/_configuration.vbs` are used as they are. `glf.vbs`, the modes and the shows are left out; the ROM has them, compiled from GLF's MPF export (`glf_mpf/`).
- `romglf.vbs` stands in for `glf.vbs`: switches, flippers, slings, bumpers, diverters, drop targets, magnet, trough and kickers. mpfrom's `link.vbs` and `glf_shim.vbs` carry the messages and answer GLF's calls.
- `build-rom.py <rom folder> <mpfrom folder> [script]` writes the script. It replaces three lines of `14_ZKIC_Kickers.vbs` (`glf_BIP = glf_BIP ± 1`), since the ROM keeps that count.
- `package.py <rom folder> <mpfrom folder> <out.vpxz>` makes the file for desktop and phone.

For the baked (VLM) table, both scripts also take `--pack build/vlm/out/starshollow --linemap scripts/dest/vlm-script.vbs.linemap.json`. They then start from its finished script: VLM's patches, movables and lightmap code are kept. It needs a ROM of its own, compiled from `build/vlm/out/glf_mpf`, because the skill shot light is called `SSLight` there.

After changing a mode or a show: run the table once with GLF so that it writes `glf_mpf/`, then convert and pack with mpfrom, then `package.py`.
What the script tells the ROM and hears from it is listed in mpfrom's `tables/starshollow_settings/settings.py`.

Done in the ROM rather than the script: `SubwayReturnHandler` (it has to answer while GLF is counting a drain) and the tilt's count of balls to wait for.
Not there: credits (always free play) and the wizard mode's magnet has not been tried.
