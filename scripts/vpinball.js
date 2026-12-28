// vpinball.js
// Single source of truth for the VPinball executable. Override with the VPINBALL env var.
//   require('./vpinball').VPINBALL      -> path, for use from other scripts
//   node vpinball.js -Play ../table -> launches VPinball with the given args
//
// When launched this way, VPinball's output is passed through, and each script error
//   "... Runtime error on line 41234, col 8: Type mismatch: 'foo'"
// is followed by a line pointing at the source file that line came from:
//   [vpx-script] scripts/src/game/modes/logan.vbs:212:9: Runtime error: Type mismatch: 'foo'
// using the map that `grunt linemap:vpx` writes next to the concat (scripts/dest/script.vbs.linemap.json).
// The "vpx-script" problem matcher in .vscode/tasks.json picks those lines up.
//
// When VPX saves the source pack, the build that saved it is noted in vpx-version.txt
// (from the "Starting VPX" line of its output, see vpx-version.js).

const fs = require('fs');
const path = require('path');
const readline = require('readline');
const { spawn } = require('child_process');
const { packDir } = require('./project');
const { parseVersion, writeVersion } = require('./vpx-version');

const VPINBALL = process.env.VPINBALL
    || '/Applications/VPinballX_BGFX.app/Contents/MacOS/VPinballX_BGFX';

const repoRoot = path.join(__dirname, '..');
const LINEMAP_DIR = path.join(__dirname, 'dest');
const ERROR_RE = /\b(Runtime|Compile) error on line (\d+), col (\d+): (.*)$/;
const ANSI_RE = /\x1b\[[0-9;]*m/g;

// The line map for the pack being launched: scripts/dest/*.linemap.json whose "script" is
// <pack>/script.vbs (the dev pack's from grunt linemap:vpx, the VLM pack's from vlm_assemble.py)
function findLinemap(args) {
    const packs = args.filter((a) => !a.startsWith('-')).map((a) => path.resolve(a, 'script.vbs'));
    let names = [];
    try { names = fs.readdirSync(LINEMAP_DIR).filter((n) => n.endsWith('.linemap.json')); } catch { /* none yet */ }
    for (const n of names) {
        const file = path.join(LINEMAP_DIR, n);
        try {
            const map = JSON.parse(fs.readFileSync(file, 'utf8'));
            if (packs.includes(path.resolve(repoRoot, map.script))) return { file, map };
        } catch { /* skip unreadable maps */ }
    }
    return null;
}

// Map a line of the launched script to { file, line }, or null if the map doesn't cover it
function loadLinemap(args) {
    const found = findLinemap(args);
    if (!found) return { script: null, stale: false, lookup: () => null };
    const { file: LINEMAP, map } = found;
    // A map older than the script it describes may point at the wrong lines
    let stale = false;
    try {
        stale = fs.statSync(LINEMAP).mtimeMs + 1000 < fs.statSync(path.join(repoRoot, map.script)).mtimeMs;
    } catch { /* script missing: leave it to VPinball to complain */ }
    const files = map.files;
    return {
        script: map.script,
        stale,
        lookup(line) {
            let lo = 0, hi = files.length - 1;
            while (lo <= hi) {
                const mid = (lo + hi) >> 1;
                const f = files[mid];
                if (line < f.start) hi = mid - 1;
                else if (line >= f.start + f.lines) lo = mid + 1;
                else return { file: f.file, line: line - f.start + (f.srcStart || 1) };
            }
            return null;
        },
    };
}

function rewrite(text, linemap) {
    const m = text.replace(ANSI_RE, '').match(ERROR_RE);
    if (!m) return null;
    const [, kind, line, col, desc] = m;
    // VBScript reports a 0-based character position; VS Code columns are 1-based
    const column = Number(col) + 1;
    const hit = linemap.lookup(Number(line));
    const where = hit
        ? `${hit.file}:${hit.line}:${column}`
        : `${linemap.script || 'table/script.vbs'}:${line}:${column}`;
    const note = linemap.stale ? ' (line map is older than the script; run the Script Watcher or vlm-finish again)' : '';
    return `[vpx-script] ${where}: ${kind} error: ${desc}${note}`;
}

function pipeLines(stream, out, linemap, onLine) {
    const rl = readline.createInterface({ input: stream, crlfDelay: Infinity });
    rl.on('line', (text) => {
        out.write(text + '\n');
        onLine(text);
        const mapped = rewrite(text, linemap);
        if (mapped) out.write(mapped + '\n');
    });
}

module.exports = { VPINBALL };

if (require.main === module) {
    const linemap = loadLinemap(process.argv.slice(2));
    const child = spawn(VPINBALL, process.argv.slice(2), { stdio: ['inherit', 'pipe', 'pipe'] });
    let version = null;
    const onLine = (text) => { version = version || parseVersion(text); };
    pipeLines(child.stdout, process.stdout, linemap, onLine);
    pipeLines(child.stderr, process.stderr, linemap, onLine);
    const savedAt = () => { try { return fs.statSync(path.join(packDir, 'manifest.json')).mtimeMs; } catch { return 0; } };
    const savedBefore = savedAt();
    child.on('error', (err) => {
        console.error(`Failed to launch ${VPINBALL}: ${err.message}`);
        process.exit(1);
    });
    for (const sig of ['SIGINT', 'SIGTERM']) process.on(sig, () => child.kill(sig));
    child.on('close', (code, signal) => {
        if (version && savedAt() !== savedBefore) writeVersion(version);
        process.exit(code ?? (signal ? 1 : 0));
    });
}
