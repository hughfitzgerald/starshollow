// reset-local-state.js
// Puts your local copy back to what a new player gets, so the defaults in the
// script are what you actually see:
//   table.ini            drops [TableOption] (your option menu choices) and
//                        [TableOverride] (your difficulty/exposure/tone mapper);
//                        window placement, plugins, etc. are kept
//   libmpf/starshollow.scores.txt   deleted (high scores, credits, last game's scores)
// Each changed file is backed up to <file>.bak first.
//
// Usage: npm run reset-local-state [-- --dry-run]

const fs = require('fs');
const path = require('path');

const { projectRoot, PACK, game } = require('./project');
const dryRun = process.argv.includes('--dry-run');

function removeSections(file, sections) {
    if (!fs.existsSync(file)) {
        console.log(`${path.basename(file)}: not found, nothing to do`);
        return;
    }
    const drop = new Set(sections.map(s => s.toLowerCase()));
    const text = fs.readFileSync(file, 'utf8');
    const eol = text.includes('\r\n') ? '\r\n' : '\n';
    const kept = [];
    const removed = [];
    let skipping = false;
    for (const line of text.split(/\r?\n/)) {
        const header = /^\s*\[(.+)\]\s*$/.exec(line);
        if (header) {
            skipping = drop.has(header[1].toLowerCase());
            if (skipping) removed.push(header[1]);
        }
        if (!skipping) kept.push(line);
    }
    if (!removed.length) {
        console.log(`${path.basename(file)}: none of [${sections.join('], [')}] present`);
        return;
    }
    console.log(`${path.basename(file)}: removing [${removed.join('], [')}]`);
    if (dryRun) return;
    fs.copyFileSync(file, `${file}.bak`);
    const out = kept.join(eol).trim();
    if (out) fs.writeFileSync(file, out + eol);
    else fs.rmSync(file);
}

removeSections(path.join(projectRoot, `${PACK}.ini`), ['TableOption', 'TableOverride']);

// Where the LibMPF plugin keeps what outlasts a session, next to the compiled rules
const scores = path.join(projectRoot, 'libmpf', `${game}.scores.txt`);
if (fs.existsSync(scores)) {
    console.log(`${path.relative(projectRoot, scores)}: deleting`);
    if (!dryRun) {
        fs.copyFileSync(scores, `${scores}.bak`);
        fs.rmSync(scores);
    }
} else console.log(`${path.relative(projectRoot, scores)}: not found, nothing to do`);

if (dryRun) console.log('\nDry run; nothing changed.');
