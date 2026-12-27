#!/usr/bin/env python3
"""Builds the ROM version of the table's script: build-rom.py <folder with map.json> <mpfrom folder> [output script]
For the baked table: build-rom.py <...> <...> <output script> --pack <its pack folder> --linemap <vlm-script.vbs.linemap.json>

Everything in src/vpx and src/game stays as it is, except that glf.vbs, the modes and the generated shows are left
out: romglf.vbs, and mpfrom's link.vbs and glf_shim.vbs, answer in their place. The rules themselves are in the ROM."""
import glob, json, os, re, sys
here = os.path.dirname(os.path.abspath(__file__)); src = os.path.join(here, "../src"); repo = os.path.join(here, "../..")
args = sys.argv[1:]
def option(name):
    if name not in args: return None
    i = args.index(name); v = args[i + 1]; del args[i:i + 2]; return v
pack = option("--pack") or f"{repo}/starshollow"; linemap = option("--linemap")
rom, mpfrom = args[:2]; out = args[2] if len(args) > 2 else f"{pack}/script.vbs"
sys.path.insert(0, f"{mpfrom}/tools")
from scripttables import script_tables
m = json.load(open(f"{rom}/map.json")); read = lambda p: open(p, encoding="utf-8-sig", newline="").read().replace("\r\n", "\n").replace("\r", "\n")
q = lambda s: '"' + str(s).replace('"', '""') + '"'

files = {}                                               # name -> text of every source file
if linemap:                                              # the finished script of the baked table: the same files, patched, and VLM's own code after them
    lines = read(f"{pack}/script.vbs").split("\n"); ranges = []
    for x in json.load(open(linemap))["files"]:
        n = x["file"]; own = n.startswith("scripts/src/"); n = n[len("scripts/src/"):] if own else n if n.endswith("vlm_runtime.vbs") or (ranges and ranges[-1][0].endswith("vlm_runtime.vbs")) else None   # None: a patched line
        if n and (not ranges or ranges[-1][0] != n) and not (not own and ranges and ranges[-1][0].endswith("vlm_runtime.vbs")): ranges.append([n, x["start"]])
    for (n, start), nxt in zip(ranges, ranges[1:] + [[None, len(lines) + 1]]): files[n] = "\n".join(lines[start - 1:nxt[1] - 1])
    tail = files.pop(ranges[-1][0]); assert "Sub VLM_Update" in tail, "the line map does not fit this script"
else:
    for p in glob.glob(f"{src}/**/*.vbs", recursive=True): files[os.path.relpath(p, src)] = read(p)
    tail = ""
parts = [(n, files[n]) for n in ["vpx/_main.vbs", *sorted(n for n in files if n.startswith("vpx/") and n != "vpx/_main.vbs")]]     # in the order of the grunt build
for p in ("_configuration", "_score_log", "_scores", "psc_backglass_mirror", "dmd/display_config", "dmd/display_scenes"): parts.append((f"game/{p}.vbs", files[f"game/{p}.vbs"]))
psc = files["game/shows/psc_shows.vbs"]; at = [re.search(rf"^Function {n}\b.*?^End Function$", psc, re.M | re.S) for n in ("PscBackglassBulbs", "PscColor")]
parts.append(("game/shows/psc_shows.vbs (colours only)", "\n".join(x[0] for x in at)))
if tail: parts.append(("vlm", tail))
baked = set(re.findall(r"\bLM_\w+", tail))               # VLM_Update colours these itself

# the places in the table script that change GLF's own ball count, or need to know about the ROM
def swap(name, old, new, count):
    for i, (n, t) in enumerate(parts):
        if n.endswith(name):
            t, k = re.subn(old, new, t, flags=re.M)
            if k != count: sys.exit(f"{name}: expected {count} x {old}, found {k}")
            parts[i] = (n, t); return
    sys.exit(f"no {name}")
swap("14_ZKIC_Kickers.vbs", r"glf_BIP = glf_BIP \+ 1", "RomBallAdded", 1)
swap("14_ZKIC_Kickers.vbs", r"glf_BIP = glf_BIP - 1", "RomBallRemoved", 2)
swap("04_ZINI_Table_Initialization_and_Exiting.vbs", r"^Sub Table1_Paused$", "Sub Table1_Paused\n\tRomPause True", 1)
swap("04_ZINI_Table_Initialization_and_Exiting.vbs", r"^Sub Table1_UnPaused$", "Sub Table1_UnPaused\n\tRomPause False", 1)

# link.vbs and glf_shim.vbs, with names that do not clash with the table's (DOF has a Controller of its own)
link = re.sub(r"\bController\b", "RomCtl", read(f"{mpfrom}/vpx/link.vbs")); link = link[:link.index("Sub ShowLight(i)")]
link += """Sub ShowLight(i)		' as GLF does it: only the colour changes, and the inserts' and bulbs' primitives follow it
	Dim v, m : v = LkLamp(LightLamp(i)) * 256 + LkLamp(LightLamp(i) + 1)
	v = RGB(((v \\ 2048) * 255) \\ 31, (((v \\ 32) Mod 64) * 255) \\ 63, ((v Mod 32) * 255) \\ 31)
	LightObj(i).Color = v
	If IsArray(LightMaps(i)) Then
		For Each m In LightMaps(i) : m.Color = v : Next
	End If
End Sub
"""
assert m["link"]["packed"]
has = lambda n: os.path.exists(f"{pack}/parts/{n}.json"); lights = [n for n in m["lights"] if has(n)]
missing = [n for n in m["lights"] if not has(n)]
tables = script_tables(m, lights, shim=True).replace("Const cGameName =", "Const cRomName =")

# lightmaps, found as GLF does: primitives and flashers with the light's name between underscores
maps = {}
for p in sorted(glob.glob(f"{pack}/parts/*.json")):
    n = os.path.basename(p)[:-5]
    if "_" in n and n not in baked and json.load(open(p))["$type"] in ("primitive", "flasher"):
        for l in lights:
            if f"_{l.lower()}_" in f"_{n.lower()}_": maps.setdefault(l, []).append(n)
tables += f"\nDim LightMaps({len(lights)})"

# more about the messages than link.vbs needs
seconds = lambda s: (lambda x: x and (float(x[1]) / 1000 if x[2] == "ms" else float(x[1])))(re.fullmatch(r"([\d.]+)(ms|s|)", str(s))) or 0
volume = {"mus": 0.2, "sfx": 0.3, "voc": 0.5}
for b, v in re.findall(r'CreateGlfSoundBus\("(\w+)"\).*?\.Volume = ([\d.]+)', files["game/_configuration.vbs"], re.S): volume[b] = float(v)
extra = []
for i, x in enumerate(m["messages"]):
    if x["kind"] == "SOUND_PLAY": extra.append(f"\tMsgVolume({i}) = {float(x['volume']) if x.get('volume') else volume[x['bus']]}")
    if x["kind"] in ("SLIDE", "WIDGET"):
        mode = {"high_score_entry": "high_score"}.get(x["mode"], x["mode"])
        extra.append(f"\tMsgAction({i}) = {q(x['action'])} : MsgExpire({i}) = {seconds(x['expire']):g} : MsgPriority({i}) = {x['priority']} : MsgMode({i}) = {q(mode)}")
kinds = {}
for n in m["switches"]:
    if has(n): kinds[n] = json.load(open(f"{pack}/parts/{n}.json"))["$type"]
level = [n for n in m["switches"] if kinds.get(n) in ("trigger", "kicker") or (n not in kinds and n != "s_tilt_warning") or n.startswith("s_DT") or n.startswith("s_ST") or n.startswith("s_slim_target")]
tables += "\nSub RomTables()\n\tTablesInit : ShimTables\n" + "".join(f"\tLightMaps({lights.index(l)}) = Array({', '.join(v)})\n" for l, v in maps.items()) + "\n".join(extra) + "\n" + "\n".join(f"\tSwLevelNames({q(n)}) = True" for n in level) + "\nEnd Sub"
# these are needed before Table1_Init, while the settings are read
tables += "\nDim RomCoils : Set RomCoils = CreateObject(\"Scripting.Dictionary\")\n" + "\n".join(f"RomCoils({q(n)}) = {v}" for n, v in m["coils"].items())
shim = read(f"{mpfrom}/vpx/glf_shim.vbs"); head = "Sub DispatchPinEvent(evt, kwargs)\n"; assert shim.count(head) == 1; shim = shim.replace(head, head + "\tRomSwitchEvent evt\n")
front = [("rom tables", tables), ("rom/link.vbs", link), ("rom/glf_shim.vbs", shim), ("rom/romglf.vbs", read(f"{here}/romglf.vbs").replace("'@SWITCHES@", ""))]
switches = "\n".join(f"RomSwitch({q(n)}) = {v}" for n, v in m["switches"].items()); front.append(("rom switches", switches))

everything = "\n".join(t for _, t in parts + front); code = re.sub(r'"[^"\n]*"', '""', everything); code = re.sub(r"'.*", "", code)
defined = {n.lower() for n in re.findall(r"(?:^|:)[ \t]*(?:Public |Private )?(?:Default )?(?:Sub|Function|Class)[ \t]+(\w+)", code, re.I | re.M)}
for d in re.findall(r"^\s*(?:Dim|Const|Public|Private)\s+(.*)$", code, re.M | re.I): defined |= {x.lower() for x in re.findall(r"\b(\w+)\b", d)}
# helpers that live next to a mode or show but serve the display too (AZLookup)
helpers = {}
for p in [n for n in files if n.startswith("game/modes/")] + ["game/shows/general_shows.vbs", "game/shows/backglass_shows.vbs"]:
    text_ = files[p]
    for x in re.finditer(r"^(?:Public |Private )?(Sub|Function)[ \t]+(\w+).*?^End \1", text_, re.M | re.S | re.I): helpers[x[2].lower()] = (p, x[0])
while True:
    used = {n.lower() for n in re.findall(r"(?<![.\w])([A-Za-z_]\w*)", code)}
    want = [n for n in helpers if n in used and n not in defined and not re.fullmatch(r"create\w+(mode|shows)", n)]
    if not want: break
    for n in want: front.append((f"{helpers[n][0]}: {n}", helpers[n][1])); defined.add(n); code += "\n" + re.sub(r"'.*", "", re.sub(r'"[^"\n]*"', '""', helpers[n][1])); print("kept", n)
# modes and shows that ConfigureGlfDevices asks for: the ROM has them
stubs = sorted({n for n in re.findall(r"\b(Create\w+(?:Mode|Shows))\b", code) if n.lower() not in defined})
front.append(("modes and shows are in the ROM", "\n".join(f"Sub {n}() : End Sub" for n in stubs)))
# anything of GLF's that is still used and has no stand-in
glf = files["glf/glf.vbs"]; glf_code = re.sub(r"'.*", "", re.sub(r'"[^"\n]*"', '""', glf))
glf_names = {n.lower() for n in re.findall(r"^(?:Public |Private )?(?:Sub|Function|Class|Const|Dim)\s+(\w+)", glf_code, re.M | re.I)}
used = {n.lower() for n in re.findall(r"(?<![.\w])([A-Za-z_]\w*)", code)}
lost = sorted(n for n in glf_names & used if n not in defined and n not in {s.lower() for s in stubs})
if lost: print("still needed from GLF:", *lost)
front = [(n, re.sub(r"\bKeyName\b", "RomKeyName", t)) for n, t in front]             # core.vbs has a KeyName
text = parts[0][1] + "\n" + "\n".join(f"\n'==== {n} ====\n{t}" for n, t in front) + "\n" + "\n".join(f"\n'==== {n} ====\n{t}" for n, t in parts[1:])
open(out, "w", newline="\r\n").write(text)
print(f"{out}: {text.count(chr(10))} lines, {len(lights)} lights with {sum(map(len, maps.values()))} lightmaps, {len(m['messages'])} messages, {len(stubs)} modes and shows left to the ROM", f"(no such light: {missing})" if missing else "")
