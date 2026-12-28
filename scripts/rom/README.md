# ROM build: the table without GLF

All rules run in a PinMAME ROM: modes, scores, shows, sounds, slides, ball devices, locks, the captive ball, drop targets, diverters, replay, credits. There is no GLF code in the script. No Python and no extra VPX plugin: the player needs a PinMAME with Stern Spike 1 support.

- `rom.vbs` is the wiring of a real machine: a switch goes to the ROM, a coil the ROM names moves its part. It decides nothing about the game.
- `build-rom.py <rom folder> <mpfrom folder> [script]` writes the script: `src/vpx` and the display, plus `rom.vbs` and mpfrom's `link.vbs`. `glf.vbs`, `_configuration.vbs`, `14_ZKIC_Kickers.vbs`, the modes, the shows and the score log are left out. It stops if a GLF name is left, if the ROM has a coil or switch nothing answers, or if a kick in `14_ZKIC_Kickers.vbs` changed and `rom.vbs` does not know it yet.
- `package.py <rom folder> <mpfrom folder> <out.vpxz>` makes the file for desktop and phone. It also takes GLF's timer and collections out of the table. The pack folder is only read.

For the baked (VLM) table, both also take `--pack build/vlm/out/table --linemap scripts/dest/vlm-script.vbs.linemap.json`. It needs a ROM of its own, compiled from `build/vlm/out/glf_mpf`, because the skill shot light is called `SSLight` there.

GLF is still what the rules are written in. After changing a mode or a show: run the table once with GLF so that it writes `glf_mpf/`, then convert and pack with mpfrom, then `package.py`.
What was code in `_configuration.vbs`, `14_ZKIC_Kickers.vbs` and `minigame.vbs` is rewritten as rules in mpfrom's `tables/starshollow_settings/settings.py`. **A change there has to be made in both places.**

What the script still does itself: the balls rolling on in the trough, the flippers, slings and bumpers while the ROM's relay is on, nudging, the display's drawing.

Balls per game (3 or 5) and free play are options in the tweak menu. Free play is off by default, so a game needs a coin, as with GLF. Start held for two seconds abandons the game. Not there: the score log. Not tried: the wizard mode's magnet.
