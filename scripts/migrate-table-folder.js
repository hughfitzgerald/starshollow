// migrate-table-folder.js
// Run once per clone after pulling the starshollow/ -> table/ rename. Git moves the
// tracked files itself, but leaves behind what it ignores:
//   starshollow/sounds/   the copyrighted music, callouts and effects
//   starshollow.ini, .info, .directb2s   next to the pack, found by VPX by the pack's name
// This moves them to table/ and table.*. High scores (<game>_glf.ini) are named after
// the game, not the folder, so they stay.
//
// Nothing is overwritten: if both the old and the new file exist and differ, both stay
// and it says so. Close VPX first.
//
// Usage: npm run migrate-table-folder [-- --dry-run]
//        npm run migrate-table-folder -- --back     to go back to a branch from before the
//                                                   rename (run it before switching)

const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const args = process.argv.slice(2);
const dryRun = args.includes('--dry-run');
const back = args.includes('--back');
const unknown = args.filter(a => !['--dry-run', '--back'].includes(a));
if (unknown.length) {
    console.error(`unknown option ${unknown.join(' ')}`);
    process.exit(1);
}
const [from, to] = back ? ['table', 'starshollow'] : ['starshollow', 'table'];

// Forward: the rename must be checked out already, or the old folder still holds the table
if (!back && (!fs.existsSync(path.join(root, 'table', 'manifest.json')) || fs.existsSync(path.join(root, 'starshollow', 'manifest.json')))) {
    console.error('error: this checkout still has the table in starshollow/. Pull or switch to the renamed version first.');
    process.exit(1);
}

const isGameAudio = (f) => /^(mus|voc|sfx)_.*\.(ogg|opus|flac)$/i.test(f);
let moved = 0, conflicts = 0;

function same(a, b) {
    return fs.statSync(a).size === fs.statSync(b).size && fs.readFileSync(a).equals(fs.readFileSync(b));
}

function move(src, dst, quiet) {
    const rel = `${path.relative(root, src)} -> ${path.relative(root, dst)}`;
    if (fs.existsSync(dst)) {
        if (!same(src, dst)) {
            console.log(`CONFLICT, left alone (the two differ): ${rel}`);
            conflicts++;
            return;
        }
        if (!dryRun) fs.rmSync(src);
    } else if (!dryRun) {
        fs.mkdirSync(path.dirname(dst), { recursive: true });
        fs.renameSync(src, dst);
    }
    moved++;
    if (!quiet) console.log(rel);
}

for (const ext of ['.ini', '.ini.bak', '.info', '.directb2s']) {
    const src = path.join(root, from + ext);
    if (fs.existsSync(src)) move(src, path.join(root, to + ext));
}

const soundsFrom = path.join(root, from, 'sounds');
if (fs.existsSync(soundsFrom)) {
    const audio = fs.readdirSync(soundsFrom).filter(isGameAudio);
    for (const f of audio) move(path.join(soundsFrom, f), path.join(root, to, 'sounds', f), true);
    console.log(`${audio.length} game audio file(s) in ${from}/sounds`);
}

// The old folder should now hold only generated files. Remove those, then the empty
// folders; anything else is left for you to look at.
if (!back && !dryRun && fs.existsSync(path.join(root, from))) {
    fs.rmSync(path.join(root, from, 'script.vbs'), { force: true });
    (function prune(dir) {
        for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
            const full = path.join(dir, e.name);
            if (e.isDirectory()) prune(full);
            else if (e.name === '.DS_Store') fs.rmSync(full);
            else console.log(`Left in place: ${path.relative(root, full)}`);
        }
        if (!fs.readdirSync(dir).length) fs.rmdirSync(dir);
    })(path.join(root, from));
}

console.log(`${dryRun ? 'Would move' : 'Moved'} ${moved} file(s)${conflicts ? `, ${conflicts} conflict(s)` : ''}.`);
if (conflicts) process.exitCode = 1;
