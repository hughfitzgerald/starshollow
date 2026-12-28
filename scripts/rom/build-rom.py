#!/usr/bin/env python3
"""Builds the table's script without GLF, for the ROM: build-rom.py <folder with map.json> <mpfrom folder> [output script]
For the baked table: build-rom.py <...> <...> <output script> --pack <its pack folder> --linemap <vlm-script.vbs.linemap.json>
The parts that change in the pack folder itself (GLF's timer and collections) go to the folder named by --overlay.

Kept from the table: everything in src/vpx but the kickers' decisions, and the display. Left out: glf.vbs, _configuration.vbs, all
modes and shows, the score log. Their work is done by the ROM; rom.vbs moves the parts. The build stops if anything of GLF's is left."""
import glob, json, os, re, sys
here = os.path.dirname(os.path.abspath(__file__)); src = os.path.join(here, "../src"); repo = os.path.join(here, "../..")
args = sys.argv[1:]
def option(name):
    if name not in args: return None
    i = args.index(name); v = args[i + 1]; del args[i:i + 2]; return v
pack = option("--pack") or next(p for p in (f"{repo}/table", f"{repo}/starshollow") if os.path.exists(p)); linemap = option("--linemap"); overlay = option("--overlay")
rom, mpfrom = args[:2]; out = args[2] if len(args) > 2 else f"{pack}/script.vbs"
sys.path.insert(0, f"{mpfrom}/tools")
from scripttables import script_tables
m = json.load(open(f"{rom}/map.json")); read = lambda p: open(p, encoding="utf-8-sig", newline="").read().replace("\r\n", "\n").replace("\r", "\n")
q = lambda s: '"' + str(s).replace('"', '""') + '"'

# ---- the table's files, or the finished script of the baked table, cut into the same files, with VLM's own code after them
files = {}
if linemap:
    lines = read(f"{pack}/script.vbs").split("\n"); ranges = []
    for x in json.load(open(linemap))["files"]:
        n = x["file"]; own = n.startswith("scripts/src/"); n = n[len("scripts/src/"):] if own else n if n.endswith("vlm_runtime.vbs") or (ranges and ranges[-1][0].endswith("vlm_runtime.vbs")) else None   # None: a patched line
        if n and (not ranges or ranges[-1][0] != n) and not (not own and ranges and ranges[-1][0].endswith("vlm_runtime.vbs")): ranges.append([n, x["start"]])
    for (n, start), nxt in zip(ranges, ranges[1:] + [[None, len(lines) + 1]]): files[n] = "\n".join(lines[start - 1:nxt[1] - 1])
    tail = files.pop(ranges[-1][0]); assert "Sub VLM_Update" in tail, "the line map does not fit this script"
else:
    for p in glob.glob(f"{src}/**/*.vbs", recursive=True): files[os.path.relpath(p, src)] = read(p)
    tail = ""
KICKERS, CONFIG = next(n for n in files if n.endswith("14_ZKIC_Kickers.vbs")), "game/_configuration.vbs"
parts = [[n, files[n]] for n in ["vpx/_main.vbs", *sorted(n for n in files if n.startswith("vpx/") and n not in ("vpx/_main.vbs", KICKERS))]]
for p in ("psc_backglass_mirror", "dmd/display_config", "dmd/display_scenes"): parts.append([f"game/{p}.vbs", files[f"game/{p}.vbs"]])
psc = files["game/shows/psc_shows.vbs"]; parts.append(["the backglass bulbs", re.search(r"^Function PscBackglassBulbs\b.*?^End Function$", psc, re.M | re.S)[0]])
awards = re.findall(r'^\s*NewMysteryAward\("([^"]*)", "([^"]*)"', files["game/_scores.vbs"], re.M); assert awards
parts.append(["what the mystery awards are called", "Class MysteryAward\n\tPublic Short, Text\nEnd Class\nFunction NewMysteryAward(short, text)\n\tSet NewMysteryAward = New MysteryAward : NewMysteryAward.Short = short : NewMysteryAward.Text = text\nEnd Function\nDim mysteryAwards : mysteryAwards = Array(" + ", ".join(f'NewMysteryAward("{a}", "{b}")' for a, b in awards) + ")"])
if tail: parts.append(["vlm", tail])
def routine(text, name): return re.search(rf"^(?:Sub|Function) {name}\b.*?^End (?:Sub|Function)$", text, re.M | re.S)[0]
parts.append(["from the kickers", routine(files[KICKERS], "KickBall") + "\n\n" + routine(files[KICKERS], "DrainHasCompany") + "\n\nDim PlungerHasBall : PlungerHasBall = False"])

# ---- where these files speak to GLF: what they say instead
def swap(name, old, new, count=None, flags=re.M):
    n = 0
    for x in parts:
        if name == "*" or x[0].endswith(name): x[1], k = re.subn(old, new, x[1], flags=flags); n += k
    if not n or count and n != count: sys.exit(f"{name}: expected {count or 'some'} x {old}, found {n}")
O, T, I, K = "02_ZOPT_User_Options.vbs", "03_ZTIM_Timers.vbs", "04_ZINI_Table_Initialization_and_Exiting.vbs", "05_ZKEY_Key_Press_Handling.vbs"
D = "28_ZFBC_FlexDMD_Bcp_Controller.vbs"
swap(O, r'^\tglf_machine_vars\("game_modes_enabled"\)\.Value = (.*)$', r"\tRomSetVar True, varGameModes, \1", 1)
swap(O, r"^(?:\t'[^\n]*\n)*\tScoreLog_SetEnabled [^\n]*\n", "", 1); swap(O, r"^(?:\t'[^\n]*\n)*\tGlf_Options\(eventId\)\n(?:\s*\n)*(?:\t'[^\n]*\n)*", "\tRomOptions\n", 1)
swap(T, r"^' --- GLF event-pump fallback.*?^Dim glf_pump_fallback[^\n]*\n", "", 1, re.M | re.S); swap(T, r"^\tIf Not glf_pump_checked.*?Then Glf_GameTimer_Timer\n", "", 1, re.M | re.S)
swap(I, r"^(?:\t'[^\n]*\n)*\tConfigureGlfDevices\(\)\n\tGlf_Init\(Table1\)$", "\tRomInit", 1); swap(I, r"^\tScoreLog_Flush\(\)\n\tGlf_Exit\(\)$", "\tRomExit", 1)
swap(I, r"^Sub Table1_Paused$", "Sub Table1_Paused\n\tRomPause True", 1); swap(I, r"^Sub Table1_UnPaused$", "Sub Table1_UnPaused\n\tRomPause False", 1)
swap(K, r"^\tGlf_KeyDown\(keycode\)$", "\tRomKeyDown keycode", 1); swap(K, r"^\tGlf_KeyUp\(keycode\)$", "\tRomKeyUp keycode", 1)
swap(K, r"^(?:\t'[^\n]*\n)*\tIf keycode = LockbarKey Then\n[^\n]*glf_plunger[^\n]*\n\tEnd If\n", "", 1)
swap("17_ZRST_Standup_Targets.vbs", r'DispatchPinEvent (STArray\(STArrayID\(switchid\)\)\.Primary\.Name) & "_active", Null', r"SwSet \1, True", 1); swap("17_ZRST_Standup_Targets.vbs", r'DispatchPinEvent (STArray\(STArrayID\(switchid\)\)\.Primary\.Name) & "_inactive", Null', r"SwSet \1, False", 1)
swap("27_ZRDT_Drop_Targets.vbs", r'DispatchPinEvent (DTArray\(DTArrayID\(switchid\)\)\.Primary\.Name) & "_active", Null', r"SwSet \1, True", 1); swap("27_ZRDT_Drop_Targets.vbs", r'DispatchPinEvent (DTArray\(DTArrayID\(switchid\)\)\.Primary\.Name) & "_inactive", Null', r"SwSet \1, False", 1)
swap(D, r"^Sub FlexBcp_Attach\(\)\n.*?^End Sub$", "Sub FlexBcp_Attach()\n    If UseFlexDMD = 0 Or IsObject(DmdPlayer) Then Exit Sub\n    Set DmdPlayer = (new GlfFlexDmdBcpController)()\nEnd Sub", 1, re.M | re.S)
swap(D, r"^Dim glfFlexBcp : glfFlexBcp = Null$", "Dim DmdPlayer : DmdPlayer = Null", 1); swap(D, r"^\s*useBcp = False\n", "", 1)
swap(D, r"\bglfFlexBcp\b", "DmdPlayer"); swap(D, r"\bRemoveDelay ", "RomCancel "); swap(D, r"\bSetDelay ", "RomLater ")
swap(D, r"^Sub Glf_FlexDmdSlideExpired\(args\)\n(.*?)^End Sub$", r"Function Glf_FlexDmdSlideExpired(args)\n\1    Glf_FlexDmdSlideExpired = Null\nEnd Function", 1, re.M | re.S)
for old, new in (("GlfFlexDmdBcpController", "FlexDmdPlayer"), ("GlfFlexDmdStackItem", "DmdStackItem"), ("GlfDmdEntry", "DmdEntry"), ("Glf_FlexDmdSlideExpired", "DmdSlideExpired"), ("Glf_WriteDebugLog", "RomDebug"),
                 ("GlfInsertLights", "InsertLights"), ("GlfInsertPrims", "InsertPrims"), ("GlfInsertGlow", "InsertGlow"), ("UpdateGlfInserts", "UpdateInserts"), ("UpdateGlfBulbs", "UpdateSignBulbs"),
                 ("GlfBulbGain", "SignBulbGain"), ("GlfBulbLights", "SignBulbLights"), ("GlfBulbPrims", "SignBulbPrims"), ("GlfBulbLast", "SignBulbLast"), ("glf_lightNames", "RomLightNames")):
    if any(re.search(rf"\b{new}\b", t) for _, t in parts): sys.exit(f"the table has a {new} of its own")
    swap("*", rf"\b{old}\b", new)
swap("*", r"\bglf_machine_vars\(((?:[^()]|\((?:[^()]|\([^()]*\))*\))*)\)\.GetValue\(\)", r"RomVar(\1)")
swap("*", r"\bGetPlayerStateForPlayer\(x - 1, ", "RomPlayerVar(x, "); swap("*", r"\bGetPlayerState\(", "RomPlayerVar(RomPlayer, ")
swap("*", r"\bglf_playerState\.Count\b", "RomPlayers"); swap("*", r"\bGetglf_currentPlayerNumber\(\) = x - 1\b", "RomPlayer = x")
if tail: swap("vlm", r"^(?:'[^\n]*\n)*Sub VLM_ReleaseFromGlf\(\).*?^End Sub\n", "", 1, re.M | re.S); swap("vlm", r"^[^\n]*VLM_GlfReleased[^\n]*\n", "", 2)
def note(t):                                             # the comments tell of GLF; most of it is true of the ROM now
    def fix(x): return re.sub(r"\bglf_(\w+)", r"\1", re.sub(r"\bGLF's\b", "the ROM's", re.sub(r"\bGLF\b", "the ROM", x)))
    return "\n".join((lambda c: l if c is None else l[:c] + fix(l[c:]))(comment_at(l)) for l in t.split("\n"))
def comment_at(l):
    quoted = False
    for i, c in enumerate(l):
        if c == '"': quoted = not quoted
        if c == "'" and not quoted: return i
CREDIT = "' The rules of this version run in a PinMAME ROM (https://github.com/hughfitzgerald/mpf-pinmame-rom). The table was\n' first built with GLF (https://github.com/mpcarr/vpx-glf), which is itself an"
swap("_main.vbs", r"^' Built on GLF [^\n]*", "' @CREDIT@", 1)
for x in parts: x[1] = "\n".join(l for l in note(x[1]).split("\n") if not (l.lstrip()[:1] == "'" and "glf" in l.lower()))    # a line of comment about GLF's insides

# ---- the ROM's side: link.vbs and the tables
link = re.sub(r"\bController\b", "RomCtl", read(f"{mpfrom}/vpx/link.vbs")); link = link[:link.index("Sub ShowLight(i)")]
link += """Sub ShowLight(i)		' only the colour changes, and the inserts' and bulbs' primitives follow it
	Dim v, m : v = LkLamp(LightLamp(i)) * 256 + LkLamp(LightLamp(i) + 1)
	v = RGB(((v \\ 2048) * 255) \\ 31, (((v \\ 32) Mod 64) * 255) \\ 63, ((v Mod 32) * 255) \\ 31)
	LightObj(i).Color = v
	If IsArray(LightMaps(i)) Then
		For Each m In LightMaps(i) : m.Color = v : Next
	End If
End Sub
"""
assert m["link"]["packed"]
part = lambda n: json.load(open(f"{pack}/parts/{n}.json")); has = lambda n: os.path.exists(f"{pack}/parts/{n}.json"); lights = [n for n in m["lights"] if has(n)]; missing = [n for n in m["lights"] if not has(n)]
tables = script_tables(m, lights).replace("Const cGameName =", "Const cRomName =")
baked = set(re.findall(r"\bLM_\w+", tail)); maps = {}    # VLM_Update colours the baked lightmaps itself. The others are primitives and flashers with the light's name between underscores
for p in sorted(glob.glob(f"{pack}/parts/*.json")):
    n = os.path.basename(p)[:-5]
    if "_" in n and n not in baked and json.load(open(p))["$type"] in ("primitive", "flasher"):
        for l in lights:
            if f"_{l.lower()}_" in f"_{n.lower()}_": maps.setdefault(l, []).append(n)
seconds = lambda s: (lambda x: x and (float(x[1]) / 1000 if x[2] == "ms" else float(x[1])))(re.fullmatch(r"([\d.]+)(ms|s|)", str(s))) or 0
volume = {b: float(v) for b, v in re.findall(r'CreateGlfSoundBus\("(\w+)"\).*?\.Volume = ([\d.]+)', files[CONFIG], re.S)}; extra = []
for i, x in enumerate(m["messages"]):
    if x["kind"] == "SOUND_PLAY": extra.append(f"\tMsgVolume({i}) = {float(x['volume']) if x.get('volume') else volume[x['bus']]}")
    if x["kind"] in ("SLIDE", "WIDGET"): extra.append(f"\tMsgAction({i}) = {q(x['action'])} : MsgExpire({i}) = {seconds(x['expire']):g} : MsgPriority({i}) = {x['priority']} : MsgMode({i}) = {q({'high_score_entry': 'high_score'}.get(x['mode'], x['mode']))}")
score = re.search(r"^Function ScoreX\(multiplier\)\n\s*Dim points : points = Round\(BaseScore \* multiplier\)", files["game/_scores.vbs"], re.M) and int(re.search(r"^Const BaseScore = (\d+)", files["game/_scores.vbs"], re.M)[1]) * float(re.search(r"\bReplayScore\s*= ScoreX\(([\d.]+)\)", files["game/_scores.vbs"])[1])
tables += "\n" + "\n".join([f"Dim LightMaps({len(lights)}), RomCoilName(255)", f"Const varGameModes = {m['machine_vars']['game_modes_enabled']}, varBallsPerGame = {m['machine_vars']['balls_per_game']}, evFreePlay = {m['events']['enable_free_play']}, evCreditPlay = {m['events']['enable_credit_play']}", f"Const ReplayScore = {score:.0f}",
    "Sub RomTables()", "\tTablesInit", *(f"\tKeyName({i}) = {q(k)}" for i, k in enumerate(m["keys"][:256])), *(f"\tLightMaps({lights.index(l)}) = Array({', '.join(v)})" for l, v in maps.items()), *extra, *(f"\tRomCoilName({v}) = {q(n)}" for n, v in m["coils"].items()), "End Sub"])

# ---- cabinet effects: what the modes' DOF players do, from the ROM's events or, for a ball on a switch, at once
dof = {}
for p, t in files.items():
    if not p.startswith("game/modes/"): continue
    t = re.sub(r"(?m)^\s*'.*$", "", t)
    for block in re.findall(r"^( *)With \.DOFPlayer\(\)\n(.*?)^\1End With", t, re.M | re.S):
        for evt, act, n in re.findall(r"With \.EventName\((.*?)\)\s*\.Action = \"DOF_(\w+)\"\s*\.DOFEvent = (\d+)", block[1]): dof.setdefault({"GLF_BALL_DRAIN": "ball_drain"}.get(evt, evt.strip('"')), []).append(f"DOF {n}, {dict(ON='1', OFF='0', PULSE='DOFPulse')[act]}")
heard = {x["name"] for x in m["messages"] if x["kind"] == "EVENT"}; deaf = [e for e in dof if not re.fullmatch(r"s_\w+_(in)?active|ball_drain", e) and e not in heard]
if deaf or not dof: sys.exit(f"the ROM does not tell the script of these, which DOF needs (settings.py, hears): {deaf}")
tables += "\nSub RomDof(evt)\n\tSelect Case evt\n" + "".join(f"\t\tCase {q(e)} : {' : '.join(x)}\n" for e, x in dof.items()) + "\tEnd Select\nEnd Sub"

# ---- a _Hit sub for every switch. Targets are Roth's: he works out the hit, and closes the switch himself
targets = {}; config = files[CONFIG]
for n, ids in re.findall(r'For x = (\d+ To \d+)\n\s*With CreateGlf(?:Standup|Drop)target\(.*?RothSTSwitchID = ([^\n]*)', config, re.S): pass
for x in re.finditer(r"^\s*Set (ST|DT)(\w+) *= *\(new (?:StandupTarget|DropTarget)\)\(([^)]*)\)", files[next(n for n in files if n.endswith("17_ZRST_Standup_Targets.vbs"))] + "\n" + files[next(n for n in files if n.endswith("27_ZRDT_Drop_Targets.vbs"))], re.M | re.I):
    a = [y.strip() for y in x[3].split(",")]; targets[a[0].lower()] = f"{x[1].upper()}Hit {a[2] if x[1].upper() == 'ST' else a[3]}"
hits, manual = [], {"s_start", "s_left_flipper", "s_right_flipper", "s_lockbar_key", "s_plunger_key", "s_right_magna_key", "s_drain", "s_drain_company", "s_add_credit", "s_tilt_warning", *(f"s_trough{i}" for i in range(1, 6))}
for n in m["switches"]:
    if n in manual: continue
    if n.lower() in targets: hits.append(f"Sub {n}_Hit() : If Not RomTilted Then {targets.pop(n.lower())}\nEnd Sub"); continue
    if not has(n): sys.exit(f"the ROM has a switch {n}, but the table no such part")
    kind = part(n)["$type"]; hit = {"surface": "Slingshot", "spinner": "Spin"}.get(kind, "Hit")
    if kind in ("trigger", "kicker"): hits.append(f"Sub {n}_Hit() : SwSet {q(n)}, True : RomBallAt {q(n)}, ActiveBall : End Sub\nSub {n}_UnHit() : SwSet {q(n)}, False : RomBallLeaves {q(n)} : End Sub")
    elif kind in ("bumper", "gate", "surface", "spinner"): hits.append(f"Sub {n}_{hit}() : SwPulse {q(n)} : RomBallAt {q(n)}, ActiveBall : End Sub")
    else: sys.exit(f"switch {n}: what does a {kind} do?")
front = [["rom tables", tables], ["rom/link.vbs", link], ["rom/rom.vbs", read(f"{here}/rom.vbs")], ["switches", "\n".join(f"RomSwitch({q(n)}) = {v}" for n, v in m["switches"].items()) + "\n" + "\n".join(hits)]]
for n in m["coils"]:
    if f'"{n}"' not in front[2][1]: sys.exit(f"rom.vbs does nothing with the coil {n}")
said = set(re.findall(r'"(c_\w+)"', front[2][1])) - set(m["coils"])
if said: sys.exit(f"rom.vbs waits for coils the ROM does not have: {said}")
kick = lambda t: {(x[0], *map(float, x[1:])) for x in re.findall(r"\b(\w+)\.[Kk]ick (-?[\d.]+), (-?[\d.]+)", re.sub(r"'.*", "", t))} | {(x[0], *map(float, x[1:])) for x in re.findall(r"RomKick (\w+), (-?[\d.]+), (-?[\d.]+)", t)}
theirs = {x for x in kick(files[KICKERS])}; mine = {x for x in kick(front[2][1]) if not x[0].lower().startswith("swtrough") and x[1:] != (57.0, 10.0)}
if theirs - mine: sys.exit(f"14_ZKIC_Kickers.vbs kicks in a way rom.vbs does not know: {theirs - mine}")

# ---- small helpers the display still needs from a file that is left out
bare = lambda t: re.sub(r"'.*", "", re.sub(r'"[^"\n]*"', '""', t)); code = bare("\n".join(t for _, t in parts + front))
defined = {n.lower() for n in re.findall(r"(?:^|:)[ \t]*(?:Public |Private )?(?:Default )?(?:Sub|Function|Class)[ \t]+(\w+)", code, re.I | re.M)}
for d in re.findall(r"^\s*(?:Dim|Const|Public|Private)\s+(.*)$", code, re.M | re.I): defined |= {x.lower() for x in re.findall(r"\b(\w+)\b", d)}
kept = {n for n, _ in parts}; helpers, dropped = {}, {}
for p, t in files.items():
    if p in kept: continue
    if p != "glf/glf.vbs":
        for x in re.finditer(r"^(?:Public |Private )?(Sub|Function)[ \t]+(\w+).*?^End \1|^Function[ \t]+(\w+)[^\n]*End Function[^\n]*$", t, re.M | re.S | re.I): helpers.setdefault((x[2] or x[3]).lower(), (p, x[0]))
    for n in re.findall(r"^(?:Public |Private )?(?:Sub|Function|Class|Const|Dim)[ \t]+(\w+)", bare(t), re.M | re.I): dropped.setdefault(n.lower(), p)
while True:
    used = {n.lower() for n in re.findall(r"(?<![.\w])([A-Za-z_]\w*)", code)}; want = [n for n in helpers if n in used and n not in defined]
    if not want: break
    for n in want: front.append([f"{helpers[n][0]}: {n}", note(helpers[n][1])]); defined.add(n); code += "\n" + bare(helpers[n][1]); print("kept", n)
local = {x.lower() for t in re.findall(r"^\s*(?:Dim|ReDim)\s+(.*)$", code, re.M | re.I) for x in re.findall(r"\w+", t)} | {x.lower() for t in re.findall(r"(?:Sub|Function)\s+\w+\s*\((.*?)\)", code, re.I) for x in re.findall(r"\w+", t)}
lost = sorted(n for n in dropped if n in used and n not in defined and n not in local)
if lost: sys.exit("still needed from what is left out: " + ", ".join(f"{n} ({dropped[n]})" for n in lost))

front = [[n, re.sub(r"\bKeyName\b", "RomKeyName", t)] for n, t in front]             # core.vbs has a KeyName
text = parts[0][1] + "\n" + "\n".join(f"\n'==== {n} ====\n{t}" for n, t in front) + "\n" + "\n".join(f"\n'==== {n} ====\n{t}" for n, t in parts[1:]) + "\n"
left = [f"{i + 1}: {l.strip()}" for i, l in enumerate(text.split("\n")) if re.search("glf", l, re.I)]
if left: sys.exit("GLF is still there:\n" + "\n".join(left[:60]))
twice = [n for n in (y.lower() for y in re.findall(r"^(?:Sub|Function) (\w+)", bare(text), re.M | re.I))]; twice = {n for n in twice if twice.count(n) > 1}
if twice: sys.exit(f"defined twice: {twice}")
open(out, "w", newline="\r\n").write(text.replace("' @CREDIT@", CREDIT))
if overlay:                                              # GLF's timer gets the ROM's name; its four collections go
    os.makedirs(f"{overlay}/parts", exist_ok=True); t = read(f"{pack}/table.json"); d = json.loads(t)
    t = t.replace('"Glf_GameTimer"', '"RomTimer"'); t = re.sub(r',\n\s*"glf_\w+"', "", t); assert "glf" not in t.lower(), "GLF in table.json"; json.loads(t)
    open(f"{overlay}/table.json", "w").write(t); open(f"{overlay}/parts/RomTimer.json", "w").write(read(f"{pack}/parts/Glf_GameTimer.json")); json.dump(["parts/Glf_GameTimer.json", *(f"collections/{os.path.basename(p)}" for p in glob.glob(f"{pack}/collections/glf_*.json"))], open(f"{overlay}/leave_out.json", "w"))
print(f"{out}: {text.count(chr(10))} lines, {len(lights)} lights with {sum(map(len, maps.values()))} lightmaps, {len(m['messages'])} messages, {len(m['coils'])} coils, {len(hits)} switches", f"(no such light: {missing})" if missing else "")
