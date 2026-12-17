// captive-testbed.js
// Test bed for the captive ball's return through the drain subway.
// See docs/captive-return-debugging.md, "Test bed".
//
//   npm run captive-testbed                       all scenarios in testbed/captive-scenarios.json
//   npm run captive-testbed -- --only subway_real --repeat 50
//   npm run captive-testbed -- --vlm              the baked VLM pack (build/vlm/out/<game>) instead
//   npm run captive-testbed -- --dry-run          stage the pack and stop (no VPinball)
//   npm run captive-testbed -- --only 'scoop2*' --revert e87e4227   the same runs without that commit
//
// Options:
//   --scenarios <file>   scenario file (default testbed/captive-scenarios.json)
//   --only a,b           only these scenarios (names before sweep expansion, or expanded names;
//                        a trailing * matches a prefix, e.g. --only 'ramp22*')
//   --repeat N           override every scenario's repeat count
//   --pack <dir>         play this pack folder, with its own script.vbs (default: the source
//                        pack with a freshly concatenated dev script)
//   --vlm                same as --pack build/vlm/out/<game>
//   --out <dir>          output folder (default build/captive-testbed/<timestamp>)
//   --timeout <min>      give up after this many minutes (default: worked out from the scenarios)
//   --no-timer           don't add the CTB_Timer part (the test bed then ticks once per frame)
//   --no-xray            keep the table's look (by default the playfield, plastics, inserts and GI
//                        overlays are hidden and the invisible subway ramps shown, so the ball can be
//                        watched all the way home; hiding a part doesn't change its collisions)
//   --revert <commit>    build the table script with that commit's changes to scripts/src taken
//                        back out (the dev build only), to test the same thing with and without a fix
//   --dry-run            stage everything, print the VPinball command, don't run it
//
// What it does: stages a copy of the pack (big asset folders are symlinked) with the
// table script + testbed/captive_testbed.vbs + the scenarios, adds a timer part that
// drives the test bed, plays it with VPinball, follows results.tsv as the runs finish,
// and closes VPinball when the test bed writes DONE.

const fs = require('fs');
const path = require('path');
const { spawn, spawnSync } = require('child_process');
const { VPINBALL } = require('./vpinball');

const projectRoot = path.join(__dirname, '..');
const game = fs.readFileSync(path.join(projectRoot, 'gamename.txt'), 'utf8').split(/\r?\n/)[0].trim();

function parseArgs(argv) {
    const a = { scenarios: path.join(__dirname, 'testbed', 'captive-scenarios.json'), timer: true, xray: true };
    for (let i = 0; i < argv.length; i++) {
        const k = argv[i];
        const next = () => {
            if (i + 1 >= argv.length) die(`${k} needs a value`);
            return argv[++i];
        };
        switch (k) {
            case '--scenarios': a.scenarios = path.resolve(next()); break;
            case '--only': a.only = next().split(',').map(s => s.trim()).filter(Boolean); break;
            case '--repeat': a.repeat = parseInt(next(), 10); break;
            case '--pack': a.pack = path.resolve(next()); break;
            case '--vlm': a.pack = path.join(projectRoot, 'build', 'vlm', 'out', game); a.vlm = true; break;
            case '--out': a.out = path.resolve(next()); break;
            case '--timeout': a.timeoutMin = parseFloat(next()); break;
            case '--no-timer': a.timer = false; break;
            case '--no-xray': a.xray = false; break;
            case '--revert': a.revert = next(); break;
            case '--dry-run': a.dryRun = true; break;
            case '-h': case '--help':
                console.log(fs.readFileSync(__filename, 'utf8').split('\n').filter(l => l.startsWith('//')).map(l => l.slice(3)).join('\n'));
                process.exit(0);
            default: die(`unknown option ${k}`);
        }
    }
    return a;
}

function die(msg) {
    console.error(`error: ${msg}`);
    process.exit(1);
}

function stamp() {
    const d = new Date();
    const p = n => String(n).padStart(2, '0');
    return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}_${p(d.getHours())}${p(d.getMinutes())}${p(d.getSeconds())}`;
}

// --- scenarios ---
const SWEEP_KEYS = {
    subway_kick_force: 'sf', subway_kick_angle: 'sa',
    drain_kick_force: 'df', drain_kick_angle: 'da',
    ramp_kick_force: 'rf', ramp_kick_angle: 'ra',
    upper_kick_force: 'uf', upper_kick_angle: 'ua',
    kick_force_jitter: 'jf', kick_angle_jitter: 'ja',
    drain_gap_ms: 'gap', balls: 'b', knockback_ms: 'kb', second_ms: 'b2',
    ball_mass: 'm', ball_radius: 'r', drop_speed: 'ds', lost_gap_ms: 'lg',
};

// The table's own kicks: a scenario that gives only one of a kick's angle and force
// gets the table's value for the other.
const KICK_DEFAULTS = {
    subway: [8, 85], drain: [93, 10], ramp: [-167, 22], upper: [-160, 45],
};

function expandScenarios(list) {
    const out = [];
    for (const s of list) {
        let variants = [{ ...s, base: s.name }];
        for (const [key, short] of Object.entries(SWEEP_KEYS)) {
            if (!Array.isArray(s[key])) continue;
            const next = [];
            for (const v of variants) {
                for (const value of s[key]) {
                    next.push({ ...v, [key]: value, name: `${v.name}_${short}${String(value).replace('.', 'p').replace('-', 'm')}` });
                }
            }
            variants = next;
        }
        out.push(...variants);
    }
    for (const s of out) {
        for (const [k, [angle, force]] of Object.entries(KICK_DEFAULTS)) {
            if (s[`${k}_kick_force`] != null && s[`${k}_kick_angle`] == null) s[`${k}_kick_angle`] = angle;
            if (s[`${k}_kick_angle`] != null && s[`${k}_kick_force`] == null) s[`${k}_kick_force`] = force;
        }
        if (s.start === 'game_drain' && (s.drain_kick_force != null || s.trigger === 'recovery')) {
            die(`${s.name}: a game_drain run uses the game's own drain kick (no drain_kick_*, no trigger)`);
        }
        if (s.second_after === 'drain' && !(s.start === 'llmb_scoop' && s.lost)) {
            die(`${s.name}: second_after "drain" is only for a lost llmb_scoop run (start llmb_scoop, lost true)`);
        }
        if (s.lost_gap_ms != null && !(s.start === 'llmb_scoop' && s.lost)) die(`${s.name}: lost_gap_ms is only for a lost llmb_scoop run`);
        if (s.drop_speed != null && s.start !== 'game_drain' && s.start !== 'llmb_scoop') die(`${s.name}: drop_speed is only for game_drain and llmb_scoop runs`);
        if (!/^[A-Za-z0-9_]+$/.test(s.name)) die(`scenario name "${s.name}": letters, digits and _ only`);
    }
    const names = new Set();
    for (const s of out) {
        if (names.has(s.name)) die(`two scenarios are called ${s.name}`);
        names.add(s.name);
    }
    return out;
}

function vbsValue(v) {
    if (Array.isArray(v)) return `Array(${v.map(vbsValue).join(', ')})`;
    if (typeof v === 'number') return String(v);
    if (typeof v === 'boolean') return v ? 'True' : 'False';
    return `"${String(v).replace(/"/g, '""')}"`;
}

const LIST_KEYS = new Set(['disable_parts']);
const SCENARIO_KEYS = ['base', 'start', 'trigger', 'dt2', 'disable_parts', 'repeat', 'timeout_ms', 'subway_kick_angle', 'subway_kick_force',
    'drain_kick_angle', 'drain_kick_force', 'ramp_kick_angle', 'ramp_kick_force', 'upper_kick_angle', 'upper_kick_force',
    'kick_force_jitter', 'kick_angle_jitter', 'balls', 'drains', 'drain_gap_ms', 'raise_dt2_on_arrival', 'knockback_ms',
    'second_after', 'second_ms', 'mystery', 'minigame', 'lost', 'drop_speed', 'lost_gap_ms',
    'ball_mass', 'ball_radius', 'x', 'y', 'z', 'vx', 'vy', 'vz'];

function configVbs({ outDir, settings, scenarios, kickers, buildLabel }) {
    const L = [];
    L.push("' --- generated by scripts/captive-testbed.js ---");
    L.push('Sub CTB_LoadConfig()');
    L.push(`\tCTB_OutDir = ${vbsValue(outDir.replace(/\\/g, '/'))}`);
    L.push(`\tCTB_Cfg("build_label") = ${vbsValue(buildLabel)}`);
    for (const [k, v] of Object.entries(settings || {})) {
        if (k.startsWith('_')) continue;
        L.push(`\tCTB_Cfg(${vbsValue(k)}) = ${vbsValue(v)}`);
    }
    L.push(`\tCTB_Kickers = ${vbsValue(kickers)}`);
    L.push('\tDim s');
    for (const s of scenarios) {
        L.push(`\tSet s = CTB_NewScenario(${vbsValue(s.name)})`);
        for (const k of SCENARIO_KEYS) {
            if (s[k] == null) continue;
            if (Array.isArray(s[k]) && !LIST_KEYS.has(k)) die(`${s.name}.${k}: a list is only allowed for ${Object.keys(SWEEP_KEYS).join(', ')}`);
            L.push(`\ts(${vbsValue(k)}) = ${vbsValue(s[k])}`);
        }
    }
    L.push('End Sub');
    return L.join('\n') + '\n';
}

// --- staging ---
function stagePack(srcPack, stagedPack, script, timer) {
    fs.rmSync(stagedPack, { recursive: true, force: true });
    fs.mkdirSync(stagedPack, { recursive: true });
    const copyDirs = new Set(['parts', 'collections']);
    for (const ent of fs.readdirSync(srcPack, { withFileTypes: true })) {
        const src = path.join(srcPack, ent.name);
        const dst = path.join(stagedPack, ent.name);
        if (ent.isDirectory()) {
            if (copyDirs.has(ent.name)) fs.cpSync(src, dst, { recursive: true });
            else fs.symlinkSync(src, dst, process.platform === 'win32' ? 'junction' : 'dir');
        } else if (ent.name !== 'script.vbs') {
            fs.copyFileSync(src, dst);
        }
    }
    fs.writeFileSync(path.join(stagedPack, 'script.vbs'), script);

    // The test bed's driver: a timer part, CTB_Timer (10 ms; 1 ms around the hairpin).
    if (timer) {
        const tablePath = path.join(stagedPack, 'table.json');
        const table = JSON.parse(fs.readFileSync(tablePath, 'utf8'));
        const templatePath = path.join(stagedPack, 'parts', 'CorTimer.json');
        let part;
        if (fs.existsSync(templatePath)) {
            part = JSON.parse(fs.readFileSync(templatePath, 'utf8'));
        } else {
            const anyTimer = fs.readdirSync(path.join(stagedPack, 'parts'))
                .map(f => path.join(stagedPack, 'parts', f))
                .map(f => { try { return JSON.parse(fs.readFileSync(f, 'utf8')); } catch { return null; } })
                .find(p => p && p.$type === 'timer');
            if (!anyTimer) die('no timer part in the pack to copy for CTB_Timer (use --no-timer)');
            part = anyTimer;
        }
        part.timer_enabled = true;
        part.timer_interval = 10;
        fs.writeFileSync(path.join(stagedPack, 'parts', 'CTB_Timer.json'), JSON.stringify(part, null, 2));
        if (!table.parts.includes('CTB_Timer')) table.parts.push('CTB_Timer');
        fs.writeFileSync(tablePath, JSON.stringify(table, null, 2));
    }
}

// Things the table loads from next to its pack: FlexDMD reads ./StarsHollowDMD/ relative to
// the pack's parent folder, and the table's init stops with "Object required" without it.
// Same list as the VLM finish step (spec.yaml finish.companion_files), plus VPX's per-table
// user folder (table options). Folders are linked, files copied so VPX can't change the originals.
function stageCompanions(srcPack, stagedPack) {
    let names = ['StarsHollowDMD', `${game}.directb2s`, `${game}.ini`];
    try {
        const yaml = require('js-yaml');
        const spec = yaml.load(fs.readFileSync(path.join(__dirname, 'vlm', 'spec.yaml'), 'utf8'));
        const list = spec && spec.finish && spec.finish.companion_files;
        if (Array.isArray(list) && list.length) names = list;
    } catch { /* keep the defaults */ }
    const dest = path.dirname(stagedPack);
    const log = [];
    for (const name of [...names, 'user']) {
        const src = [path.join(path.dirname(srcPack), name), path.join(projectRoot, name)].find(f => fs.existsSync(f));
        if (!src) {
            if (name !== 'user') log.push(`${name} not found`);
            continue;
        }
        const dst = path.join(dest, name);
        fs.rmSync(dst, { recursive: true, force: true });
        if (fs.statSync(src).isDirectory()) {
            if (name === 'user') fs.cpSync(src, dst, { recursive: true });
            else fs.symlinkSync(src, dst, process.platform === 'win32' ? 'junction' : 'dir');
        } else {
            fs.copyFileSync(src, dst);
        }
        log.push(`${name} ok`);
    }
    return log;
}

// X-ray view: hide what's between the camera and the subway, show the subway's invisible
// ramps and floors. Only 'visible' flags change, so collisions are the same.
const XRAY_HIDE_GROUPS = new Set(['Playfield_Mesh_Layer', 'Plastics', 'GI_Layer', 'Insert_Lights', 'Insert_Primitives', 'PF_Sized_Flashers', 'Shadows']);
const XRAY_HIDE_NAME = /playfield|plastic/i;                        // also BM_/LM_ parts of a VLM bake
const XRAY_SHOW = /^(DrainSubway|DrainSubwayFloor|CaptiveRampHigh|CaptiveRampLow|CaptiveRampFloor|CaptiveSubwayFloor)$/;

function applyXray(stagedPack) {
    const dir = path.join(stagedPack, 'parts');
    let hidden = 0, shown = 0;
    for (const f of fs.readdirSync(dir)) {
        if (!f.endsWith('.json')) continue;
        const name = f.slice(0, -5);
        const file = path.join(dir, f);
        let p;
        try { p = JSON.parse(fs.readFileSync(file, 'utf8')); } catch { continue; }
        if (!('visible' in p)) continue;
        if (XRAY_SHOW.test(name)) {
            p.visible = true;
            // low walls, so they don't hide the ball from the camera
            for (const k of ['left_wall_height_visible', 'right_wall_height_visible']) if (k in p) p[k] = Math.min(p[k], 10);
            if ('side_visible' in p) p.side_visible = p.$type !== 'surface' || /Floor$/.test(name) ? p.side_visible : true;
            shown++;
        } else if (XRAY_HIDE_GROUPS.has(p.part_group) || XRAY_HIDE_NAME.test(name)) {
            if (!p.visible) continue;
            p.visible = false;
            if ('side_visible' in p) p.side_visible = false;
            hidden++;
        } else continue;
        fs.writeFileSync(file, JSON.stringify(p, null, 2));
    }
    return `x-ray: ${hidden} parts hidden, ${shown} subway parts shown`;
}

function kickerNames(packDir) {
    const partsDir = path.join(packDir, 'parts');
    const names = [];
    for (const f of fs.readdirSync(partsDir)) {
        if (!f.endsWith('.json')) continue;
        try {
            const p = JSON.parse(fs.readFileSync(path.join(partsDir, f), 'utf8'));
            if (p.$type === 'kicker') names.push(f.slice(0, -5));
        } catch { /* not a part */ }
    }
    // never kick the trough's balls or the captive ball's own kicker
    return names.filter(n => !/^swTrough/i.test(n) && n !== 'LoganBallKicker').sort();
}

function gitLabel() {
    const git = (...args) => spawnSync('git', args, { cwd: projectRoot, encoding: 'utf8' });
    const sha = git('rev-parse', '--short', 'HEAD');
    if (sha.status !== 0) return 'unknown';
    const dirty = git('status', '--porcelain').stdout.trim() ? '-dirty' : '';
    return `${sha.stdout.trim()}${dirty}`;
}

// Take a commit's changes to scripts/src back out of the concatenated table script: for
// each hunk of its diff, the new text must be in the script exactly once, and the old
// text goes back in its place. Nothing in the working tree changes.
function revertCommit(script, ref) {
    const git = (...args) => spawnSync('git', args, { cwd: projectRoot, encoding: 'utf8', maxBuffer: 64 << 20 });
    const sha = git('rev-parse', '--verify', `${ref}^{commit}`);
    if (sha.status !== 0) die(`--revert: no commit ${ref}`);
    const d = git('diff', '--no-color', '-U3', `${ref}^`, ref, '--', 'scripts/src');
    if (d.status !== 0) die(`--revert: git diff failed: ${d.stderr}`);
    const crlf = script.includes('\r\n');
    let text = script.replace(/\r\n/g, '\n');
    let hunks = 0;
    let file = '';
    const lines = d.stdout.split('\n');
    for (let i = 0; i < lines.length; i++) {
        if (lines[i].startsWith('+++ ')) { file = lines[i].slice(4); continue; }
        if (!lines[i].startsWith('@@')) continue;
        const oldL = [], newL = [];
        for (i++; i < lines.length && !lines[i].startsWith('@@') && !lines[i].startsWith('diff '); i++) {
            const l = lines[i], c = l[0], body = l.slice(1).replace(/\r$/, '');
            if (c === ' ') { oldL.push(body); newL.push(body); }
            else if (c === '-') oldL.push(body);
            else if (c === '+') newL.push(body);
        }
        i--;
        const from = newL.join('\n'), to = oldL.join('\n');
        const n = text.split(from).length - 1;
        if (n !== 1) die(`--revert ${ref}: a hunk of ${file} is in the script ${n} times, not once`);
        text = text.replace(from, () => to);
        hunks++;
    }
    if (!hunks) die(`--revert ${ref}: the commit changes nothing in scripts/src`);
    console.log(`--revert ${ref}: ${hunks} hunk(s) taken back out of the table script`);
    return { script: crlf ? text.replace(/\n/g, '\r\n') : text, label: sha.stdout.trim().slice(0, 8) };
}

// --- results ---
function readResults(dir) {
    const f = path.join(dir, 'results.tsv');
    if (!fs.existsSync(f)) return [];
    const lines = fs.readFileSync(f, 'utf8').split(/\r?\n/).filter(Boolean);
    if (lines.length < 2) return [];
    const head = lines[0].split('\t');
    return lines.slice(1).map(l => {
        const cols = l.split('\t');
        return Object.fromEntries(head.map((h, i) => [h, cols[i] ?? '']));
    });
}

function summary(rows) {
    const by = new Map();
    for (const r of rows) {
        if (!by.has(r.scenario)) by.set(r.scenario, new Map());
        const m = by.get(r.scenario);
        const o = r.outcome.startsWith('switch:') ? r.outcome : r.outcome;
        m.set(o, (m.get(o) || 0) + 1);
    }
    const out = [];
    for (const [scn, m] of by) {
        const total = [...m.values()].reduce((a, b) => a + b, 0);
        const home = (m.get('home') || 0) + (m.get('ok') || 0);
        const parts = [...m.entries()].sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${v}`).join(', ');
        out.push(`${scn.padEnd(28)} ${String(home).padStart(3)}/${String(total).padEnd(3)} ok    (${parts})`);
    }
    return out.join('\n');
}

function main() {
    const a = parseArgs(process.argv.slice(2));
    const cfg = JSON.parse(fs.readFileSync(a.scenarios, 'utf8'));
    let scenarios = expandScenarios(cfg.scenarios);
    if (a.only) {
        // "name*" picks every scenario whose name starts with name
        const hit = (n) => n != null && a.only.some(o => o.endsWith('*') ? n.startsWith(o.slice(0, -1)) : o === n);
        scenarios = scenarios.filter(s => hit(s.name) || hit(s.base));
    }
    if (!scenarios.length) die('no scenarios selected');
    if (a.repeat) for (const s of scenarios) s.repeat = a.repeat;
    for (const s of scenarios) {
        s.repeat = s.repeat ?? 10;
        s.timeout_ms = s.timeout_ms ?? 15000;
    }

    const srcPack = a.pack || path.join(projectRoot, game);
    if (!fs.existsSync(path.join(srcPack, 'table.json'))) die(`no pack at ${srcPack} (table.json missing)`);
    const out = a.out || path.join(projectRoot, 'build', 'captive-testbed', stamp());
    fs.mkdirSync(out, { recursive: true });

    // the table script
    let script;
    let buildLabel;
    if (a.pack) {
        const sp = path.join(srcPack, 'script.vbs');
        if (!fs.existsSync(sp)) die(`${sp} not found`);
        script = fs.readFileSync(sp, 'utf8');
        buildLabel = `${a.vlm ? 'VLM' : 'pack'} ${path.relative(projectRoot, srcPack) || srcPack} (git ${gitLabel()})`;
    } else {
        const r = spawnSync('npx', ['grunt', 'concat:vpx'], { cwd: __dirname, stdio: 'inherit', shell: process.platform === 'win32' });
        if (r.status !== 0) die('grunt concat:vpx failed');
        script = fs.readFileSync(path.join(srcPack, 'script.vbs'), 'utf8');
        buildLabel = `dev ${game} (git ${gitLabel()})`;
        if (a.revert) {
            const r = revertCommit(script, a.revert);
            script = r.script;
            buildLabel += ` WITHOUT ${r.label}`;
        }
    }
    if (a.pack && a.revert) die('--revert only works with the dev build (not --pack or --vlm)');
    const eol = script.includes('\r\n') ? '\r\n' : '\n';
    const testbed = fs.readFileSync(path.join(__dirname, 'testbed', 'captive_testbed.vbs'), 'utf8');
    const config = configVbs({ outDir: out, settings: cfg.settings, scenarios, kickers: kickerNames(srcPack), buildLabel });
    const full = script.replace(/\s*$/, '') + '\n\n' + testbed + '\n' + config;
    const stagedPack = path.join(out, 'pack', game);
    stagePack(srcPack, stagedPack, full.replace(/\r?\n/g, eol), a.timer);
    console.log(`Next to the pack: ${stageCompanions(srcPack, stagedPack).join(', ')}`);
    if (a.xray) console.log(applyXray(stagedPack));
    fs.writeFileSync(path.join(out, 'scenarios.json'), JSON.stringify({ settings: cfg.settings, scenarios }, null, 2));

    const totalRuns = scenarios.reduce((n, s) => n + s.repeat, 0);
    const settle = (cfg.settings && cfg.settings.settle_ms) || 1500;
    const budgetMs = a.timeoutMin ? a.timeoutMin * 60000
        : 120000 + scenarios.reduce((n, s) => n + s.repeat * (s.timeout_ms + settle + 4000 + (s.start === 'game_drain' ? 20000 : s.start === 'llmb_scoop' ? 80000 + (s.lost_gap_ms || 0) : 0)), 0);
    console.log(`Test bed: ${scenarios.length} scenario(s), ${totalRuns} run(s), build: ${buildLabel}`);
    console.log(`Output:   ${out}`);
    const args = ['-Play', stagedPack];
    if (a.dryRun) {
        console.log(`Dry run. To play it yourself: "${VPINBALL}" ${args.map(x => `"${x}"`).join(' ')}`);
        return;
    }

    const log = fs.openSync(path.join(out, 'vpinball.log'), 'a');
    const child = spawn(VPINBALL, args, { cwd: out, stdio: ['ignore', log, log] });
    let exited = false;
    child.on('error', e => { console.error(`Failed to launch ${VPINBALL}: ${e.message}`); process.exit(1); });
    child.on('exit', code => { exited = true; console.log(`VPinball exited (${code})`); });

    const t0 = Date.now();
    let resultsDir = out;
    let seen = 0;
    let sessionSeen = 0;
    let doneAt = 0;
    const candidates = [out, path.join(out, 'captive_testbed_out'), path.join(stagedPack, 'captive_testbed_out')];
    const scriptLines = fs.readFileSync(path.join(stagedPack, 'script.vbs'), 'utf8').split(/\r?\n/);
    let scriptError = '';
    const timer = setInterval(() => {
        // a script error pauses VPX and the test bed never runs (or stops): say where, and stop
        if (!scriptError) {
            const vlog = fs.readFileSync(path.join(out, 'vpinball.log'), 'utf8');
            const m = vlog.match(/OnScriptError[^\n]*?line (\d+), col (\d+): ([^\n]*)/);
            if (m) {
                const n = parseInt(m[1], 10);
                scriptError = `Script error at line ${n}, col ${m[2]}: ${m[3]}\n` +
                    scriptLines.slice(Math.max(0, n - 3), n + 2).map((l, i) => `${String(n - 2 + i).padStart(6)}${n - 2 + i === n ? '>' : ' '} ${l}`).join('\n');
                console.error(scriptError);
                console.error(`(line numbers are in ${path.join(stagedPack, 'script.vbs')})`);
            }
        }
        // the test bed falls back to a relative folder if it can't write to the absolute one
        if (!fs.existsSync(path.join(resultsDir, 'results.tsv'))) {
            const found = candidates.find(d => fs.existsSync(path.join(d, 'results.tsv')));
            if (found) resultsDir = found;
        }
        // the test bed's own log, as it happens: each run, each switch the ball hits, each outcome
        const sessionFile = path.join(resultsDir, 'session.txt');
        if (fs.existsSync(sessionFile)) {
            const lines = fs.readFileSync(sessionFile, 'utf8').split(/\r?\n/).filter(Boolean);
            for (const l of lines.slice(sessionSeen)) console.log(l.split('\t').slice(1).join(' '));
            sessionSeen = lines.length;
        }
        const rows = readResults(resultsDir);
        for (const r of rows.slice(seen)) {
            console.log(`[${String(rows.indexOf(r) + 1).padStart(3)}/${totalRuns}] ${r.scenario} #${r.run}: ${r.outcome}${r.detail ? ` (${r.detail})` : ''}  ${r.t_end} ms`);
        }
        seen = rows.length;
        const done = fs.existsSync(path.join(resultsDir, 'DONE'));
        if (done && !doneAt) doneAt = Date.now();
        const timedOut = Date.now() - t0 > budgetMs;
        const silent = Date.now() - t0 > 180000 && !fs.existsSync(path.join(resultsDir, 'session.txt'));
        if ((doneAt && Date.now() - doneAt > 1500) || timedOut || silent || exited || scriptError) {
            clearInterval(timer);
            if (!done) {
                if (scriptError) console.error('Stopped: the table script failed (above).');
                else if (silent) console.error('No session.txt after 3 minutes: the test bed never started (see vpinball.log).');
                else if (timedOut) console.error('Timed out.');
                else console.error('VPinball closed before the test bed finished.');
            } else {
                console.log(`Test bed: ${fs.readFileSync(path.join(resultsDir, 'DONE'), 'utf8').trim()}`);
            }
            if (!exited) {
                child.kill('SIGTERM');
                setTimeout(() => { if (!exited) child.kill('SIGKILL'); }, 5000).unref();
            }
            const sum = summary(readResults(resultsDir));
            if (sum) {
                fs.writeFileSync(path.join(resultsDir, 'summary.txt'), sum + '\n');
                console.log('\n' + sum);
            }
            console.log(`\nResults: ${resultsDir}`);
            console.log(`Report:  uv run testbed/captive_report.py "${resultsDir}"`);
            process.exitCode = done ? 0 : 1;
        }
    }, 1000);
}

main();
