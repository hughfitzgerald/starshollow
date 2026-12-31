# /// script
# requires-python = ">=3.11"
# ///
"""
Compile the table's rules, the MPF config files in mpf/, for the LibMPF plugin.

    npm run rules            # from scripts/. After any change in mpf/
    npm run check-rules      # only says whether what is compiled fits mpf/ and the script (CI runs this)

Writes, both kept in git so that a build needs neither MPF nor the compiler:

    libmpf/<game>.mpfr                     the compiled rules, which the plugin reads
    scripts/src/game/rules_tables.vbs      the numbers the plugin uses for lights, coils, messages

The compiler is mpfrom, from a checkout of https://github.com/hughfitzgerald/mpf-pinmame-rom next to this
repo, or wherever MPFROM_DIR says. MPF itself loads and checks the files first, so an error names the file and
the setting. What the engine cannot do is an error too, never left out quietly.
"""

import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GAME = (ROOT / "gamename.txt").read_text(encoding="utf-8").split()[0]
MPF, SRC, PACK = ROOT / "mpf", ROOT / "scripts" / "src", ROOT / "table"
COMPILED, TABLES = ROOT / "libmpf" / f"{GAME}.mpfr", SRC / "game" / "rules_tables.vbs"
MPFROM = Path(os.environ.get("MPFROM_DIR") or ROOT.parent / "mpf-pinmame-rom")
KINDS = ("SOUND_PLAY", "SOUND_STOP", "SLIDE", "WIDGET", "EVENT", "PLAYER_VAR", "MACHINE_VAR")   # mSoundPlay... in the script


def die(msg):
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def rel(path):
    return path.relative_to(ROOT).as_posix()


def sources():
    return sorted(p for p in MPF.rglob("*.yaml") if not any(x.startswith(".") for x in p.relative_to(MPF).parts))


def fingerprint():
    """What the rules were compiled from, whatever the line endings and the system."""
    h = hashlib.sha256()
    for p in sources():
        h.update(p.relative_to(MPF).as_posix().encode() + b"\0" + p.read_bytes().replace(b"\r\n", b"\n") + b"\0")
    return h.hexdigest()[:16]


def script_text():
    """The table's own script, without comments."""
    out = []
    for p in sorted(SRC.rglob("*.vbs")):
        if p != TABLES:
            out += [re.sub(r"""^((?:[^"']|"[^"]*")*)'.*$""", r"\1", line) for line in p.read_text(encoding="utf-8").splitlines()]
    return "\n".join(out)


def names(tables, array):
    return re.findall(rf'^\t{array}\(\d+\) = "(\w+)"', tables, re.M)


def check():
    """The compiled rules are the ones in mpf/, and the script answers everything they name."""
    if not COMPILED.exists() or not TABLES.exists():
        die("the rules were never compiled: run npm run rules")
    tables, script, problems = TABLES.read_text(encoding="utf-8"), script_text(), []
    said = re.search(r"^' Rules (\w+), compiled (\w+)$", tables, re.M)
    if not said or said[1] != fingerprint():
        problems.append("mpf/ has changed since the rules were compiled: run npm run rules")
    if said and said[2] != hashlib.sha256(COMPILED.read_bytes()).hexdigest()[:16]:
        problems.append(f"{rel(COMPILED)} and {rel(TABLES)} are not from the same run: run npm run rules")
    for coil in names(tables, "RulesCoilName"):
        if not re.search(rf'Case (?:"\w+", )*"{coil}"', script):
            problems.append(f"the rules use the coil {coil}, but RulesCoil in rules.vbs does nothing with it")
    for coil in set(re.findall(r'Case "(c_\w+)"', script)) - set(names(tables, "RulesCoilName")):
        problems.append(f"rules.vbs waits for the coil {coil}, which the rules do not have")
    switches = set(re.findall(r"^' switch (\w+)$", tables, re.M))
    for switch in sorted(switches):
        if f'"{switch.lower()}"' not in script.lower() and not re.search(rf"^Sub {switch}_Hit\(\)", script, re.M | re.I):
            problems.append(f"the rules have a switch {switch}, but nothing in the script reports it")
    for switch in sorted(set(re.findall(r'\bSw(?:Set|Pulse)\s+"(\w+)"', script)) - switches):
        problems.append(f"the script reports a switch {switch}, which the rules do not have")
    for problem in problems:
        print(f"error: {problem}", file=sys.stderr)
    return not problems


def lightmaps(lights):
    """Primitives and flashers of the table that carry a light's name between underscores get its colour. (The baked
    layer's are not in table/; VLM_Update colours those.)"""
    maps = {}
    for p in sorted((PACK / "parts").glob("*.json")):
        n = p.stem
        if "_" in n and json.loads(p.read_text(encoding="utf-8"))["$type"] in ("primitive", "flasher"):
            for light in lights:
                if f"_{light.lower()}_" in f"_{n.lower()}_":
                    maps.setdefault(light, []).append(n)
    return maps


def seconds(s):
    m = re.fullmatch(r"([\d.]+)(ms|s|)", str(s))
    return (float(m[1]) / 1000 if m[2] == "ms" else float(m[1])) if m else 0


def write_tables(c, m, blob):
    q = lambda s: '"' + str(s).replace('"', '""') + '"'
    lights = list(m["lights"])
    missing = [n for n in lights if not (PACK / "parts" / f"{n}.json").exists()]
    if missing:
        die(f"mpf/config: the table has no light {', '.join(missing)}")
    maps = lightmaps(lights)
    size = max(len(m["messages"]), 1) - 1
    out = ["'*******************************************",
           "'  The rules' numbers",
           "'*******************************************",
           "' GENERATED by `npm run rules` (scripts/rules.py) from mpf/ - DO NOT EDIT.",
           f"' Rules {fingerprint()}, compiled {hashlib.sha256(blob).hexdigest()[:16]}",
           "",
           f"Const cRules = {q(GAME)}\t\t' libmpf/{GAME}.mpfr, next to the table",
           f"Const LastLight = {len(lights) - 1}",
           "Const " + ", ".join(f"{n} = {i}" for i, n in enumerate(("mSoundPlay", "mSoundStop", "mSlide", "mWidget", "mEvent", "mPlayerVar", "mMachineVar"))),
           f"Dim LightObj({len(lights) - 1}), LightMaps({len(lights) - 1}), RulesCoilName({max(m['coils'].values())}), RulesKeyName({len(m['keys']) - 1})",
           f"Dim MsgKind({size}), MsgName({size}), MsgFile({size}), MsgLoops({size}), MsgVolume({size}), MsgAction({size}), MsgExpire({size}), MsgPriority({size}), MsgMode({size})",
           "",
           "Sub MsgSound(id, name, file, loops, volume)",
           "\tMsgKind(id) = mSoundPlay : MsgName(id) = name : MsgFile(id) = file : MsgLoops(id) = loops : MsgVolume(id) = volume",
           "End Sub",
           "Sub MsgStop(id, name, file)",
           "\tMsgKind(id) = mSoundStop : MsgName(id) = name : MsgFile(id) = file",
           "End Sub",
           "Sub MsgShow(id, kind, name, mode, action, priority, expire)",
           "\tMsgKind(id) = kind : MsgName(id) = name : MsgMode(id) = mode : MsgAction(id) = action : MsgPriority(id) = priority : MsgExpire(id) = expire",
           "End Sub",
           "Sub MsgOther(id, kind, name) : MsgKind(id) = kind : MsgName(id) = name : End Sub",
           "",
           "Sub RulesTables()"]
    out += [f"\tSet LightObj({i}) = {n}" for i, n in enumerate(lights)]
    out += [f"\tLightMaps({lights.index(n)}) = Array({', '.join(v)})" for n, v in maps.items()]
    out += [f"\tRulesCoilName({i}) = {q(n)}" for n, i in sorted(m["coils"].items(), key=lambda x: x[1])]
    out += [f"\tRulesKeyName({i}) = {q(k)}" for i, k in enumerate(m["keys"])]
    for i, x in enumerate(m["messages"]):
        k = x["kind"]
        if k == "SOUND_PLAY":
            volume = f"{float(x['volume']):g}" if x.get("volume") else f"BusVolume({q(x['bus'])})"
            out.append(f"\tMsgSound {i}, {q(x['sound'])}, {q(x['file'])}, {x['loops']}, {volume}")
        elif k == "SOUND_STOP":
            out.append(f"\tMsgStop {i}, {q(x['sound'])}, {q(x['file'])}")
        elif k in ("SLIDE", "WIDGET"):
            kind = "mSlide" if k == "SLIDE" else "mWidget"
            out.append(f"\tMsgShow {i}, {kind}, {q(x['item'])}, {q(x['mode'])}, {q(x['action'])}, {x['priority']}, {seconds(x['expire']):g}")
        else:
            kind = {"EVENT": "mEvent", "PLAYER_VAR": "mPlayerVar", "MACHINE_VAR": "mMachineVar"}[k]
            out.append(f"\tMsgOther {i}, {kind}, {q(x['name'])}")
    out += ["End Sub", "", "' What the script has to report (npm run check-rules looks):", *(f"' switch {n}" for n in m["switches"])]
    TABLES.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
    print(f"{rel(TABLES)}: {len(lights)} lights with {sum(map(len, maps.values()))} lightmaps, {len(m['messages'])} messages, {len(m['coils'])} coils, {len(m['switches'])} switches")


def compile_rules():
    try:
        import mpfrom
        import pack
    except ImportError:
        if not (MPFROM / "tools" / "mpfrom.py").exists():
            die(f"the compiler is not in {MPFROM}. Clone https://github.com/hughfitzgerald/mpf-pinmame-rom there, or set MPFROM_DIR")
        env = {**os.environ, "PYTHONPATH": str(MPFROM / "tools"), "PYTHONUTF8": "1"}
        env.pop("VIRTUAL_ENV", None)
        sys.exit(subprocess.run(["uv", "run", "--project", str(MPFROM), "python", str(Path(__file__).resolve()), *sys.argv[1:]], env=env).returncode)
    try:
        c = mpfrom.compile_folder(str(MPF), False, True)
    except mpfrom.Unsupported as e:
        die(e)
    except Exception as e:                              # MPF's own words about a mistake in a file
        die(f"the rules do not load: {e}")
    for line in pack.left_out(c):
        print(line.replace("not in the ROM", "not in the rules"))
    if c.unposted:
        print("nothing ever posts:", ", ".join(c.unposted))
    blob = c.blob()
    COMPILED.parent.mkdir(exist_ok=True)
    COMPILED.write_bytes(blob)
    print(f"{rel(COMPILED)}: {len(blob)} bytes from {len(sources())} files")
    write_tables(c, pack.table_map(c), blob)


if __name__ == "__main__":
    if "--check" not in sys.argv:
        compile_rules()
    if not check():
        sys.exit(1)
    print("The compiled rules fit mpf/ and the script")
