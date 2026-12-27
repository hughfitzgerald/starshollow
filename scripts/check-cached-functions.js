// check-cached-functions.js
// Is cached-functions.vbs up to date with the game script?
//
// In production mode GLF doesn't generate code: every condition, such as
// "s_scoop_active{current_player.lock_lit == 1}", must already have its function in
// cached-functions.vbs, which a dev-mode run writes. If one is missing the table stops with
// "Invalid procedure call or argument" at GetRef(m_condition).
//
// This looks up every condition written as a plain string in the game script. It can't see
// ones put together at run time, so passing doesn't prove the cache is complete.
//
// Usage: npm run check-cached-functions [-- <cached-functions.vbs>]

const fs = require('fs');
const path = require('path');
const { projectRoot } = require('./project');

const cacheFile = process.argv[2] ? path.resolve(process.argv[2]) : path.join(projectRoot, 'cached-functions.vbs');
const srcRoot = process.argv[3] ? path.resolve(process.argv[3]) : path.join(__dirname, 'src', 'game');

const unquote = (s) => s.replace(/""/g, '"');
const cache = fs.readFileSync(cacheFile, 'utf8');
const cached = new Set([...cache.matchAll(/^glf_funcRefMap\.Add "((?:[^"]|"")*)",/gm)].map(m => unquote(m[1])));

// The files grunt joins into the table script
const files = fs.readdirSync(srcRoot, { recursive: true })
    .filter(f => /\.vbs$/.test(f) && !/(\.test|-mpf|-ignore)\.vbs$/.test(f));

const missing = [];
let checked = 0;
for (const f of files) {
    fs.readFileSync(path.join(srcRoot, f), 'utf8').split(/\r?\n/).forEach((line, i) => {
        // String literals up to a ' comment. One joined to something with & is only part of a string.
        for (const m of line.matchAll(/"((?:[^"]|"")*)"|'.*$/g)) {
            if (m[1] === undefined) break;
            const text = unquote(m[1]);
            if (!/^[^{}\s]+\{.+\}$/.test(text)) continue;
            if (/&\s*$/.test(line.slice(0, m.index)) || /^\s*&/.test(line.slice(m.index + m[0].length))) continue;
            // As Glf_ParseEventInput: "event{condition}:delay" is cached without the delay
            const parts = text.split(':');
            const key = parts.length === 2 ? parts[0] : text;
            checked++;
            if (!cached.has(key)) missing.push({ file: path.join(srcRoot, f), line: i + 1, key });
        }
    });
}

if (missing.length) {
    const ci = process.env.GITHUB_ACTIONS;
    for (const { file, line, key } of missing) {
        const rel = path.relative(projectRoot, file).split(path.sep).join('/');
        console.error(ci ? `::error file=${rel},line=${line}::Not in cached-functions.vbs: ${key}` : `  ${rel}:${line}  ${key}`);
    }
    const msg = `cached-functions.vbs is out of date: ${missing.length} of ${checked} conditions are missing. Run "npm run play" until the table has started, then commit cached-functions.vbs.`;
    console.error(ci ? `::error::${msg}` : `\n${msg}`);
    process.exit(1);
}
console.log(`cached-functions.vbs has all ${checked} conditions written in the game script.`);
