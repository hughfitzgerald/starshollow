// validate-pack.js
// Quick checks on the table pack, run by CI on every push and pull request:
//   - manifest.json says it's a VPX pack, every JSON file parses
//   - every part, collection, material and render probe table.json lists has its file
//   - every mesh a part names, and every image sidecar's image, is there
//   - nothing in the pack that VPX didn't put there, and no file over 50 MB
// Sounds may be missing only for mus_/voc_/sfx_ names: that audio isn't in the repo.
//
// Usage: npm run validate-pack [-- <pack folder>]

const fs = require('fs');
const path = require('path');
const { packDir } = require('./project');

const pack = path.resolve(process.argv[2] || packDir);
const MAX_BYTES = 50 * 1024 * 1024; // GitHub warns from 50 MB up
const ROOT_FILES = new Set(['.vpinball-pack.json', 'manifest.json', 'script.vbs', 'table.json', '.DS_Store']);
const FOLDERS = {
    parts: ['.json'],
    collections: ['.json'],
    materials: ['.json'],
    renderprobes: ['.json'],
    images: null, // any data file, with a .json sidecar
    sounds: null,
    fonts: null,
    meshes: ['.glb'],
};
const NOT_IN_REPO = /^(mus|voc|sfx)_/;

const errors = [];
const docs = new Map(); // "parts/x.json" -> parsed JSON
const files = new Set(); // every file, pack-relative with /

for (const e of fs.readdirSync(pack, { withFileTypes: true })) {
    if (e.isFile()) {
        if (ROOT_FILES.has(e.name)) files.add(e.name);
        else errors.push(`${e.name}: not part of a pack`);
        continue;
    }
    if (e.name === 'cache') continue; // VPX's runtime cache, ignored by git
    if (!(e.name in FOLDERS)) {
        errors.push(`${e.name}/: not a pack folder`);
        continue;
    }
    for (const f of fs.readdirSync(path.join(pack, e.name), { withFileTypes: true })) {
        if (f.name === '.DS_Store') continue;
        const rel = `${e.name}/${f.name}`;
        const exts = FOLDERS[e.name];
        if (!f.isFile()) errors.push(`${rel}/: unexpected folder`);
        else if (exts && !exts.includes(path.extname(f.name).toLowerCase())) errors.push(`${rel}: unexpected file type`);
        else files.add(rel);
    }
}

for (const rel of files) {
    const full = path.join(pack, rel);
    const { size } = fs.statSync(full);
    if (rel !== 'script.vbs' && size > MAX_BYTES) errors.push(`${rel}: ${(size / 1048576).toFixed(0)} MB, over the 50 MB limit`);
    if (!rel.endsWith('.json')) continue;
    try {
        docs.set(rel, JSON.parse(fs.readFileSync(full, 'utf8')));
    } catch (err) {
        errors.push(`${rel}: invalid JSON (${err.message})`);
    }
}

const manifest = docs.get('manifest.json');
if (!files.has('manifest.json')) errors.push('manifest.json is missing');
else if (manifest && manifest.file_format !== 'vpinball-pack') errors.push(`manifest.json: file_format is ${JSON.stringify(manifest.file_format)}, not "vpinball-pack"`);

// Names as VPX maps them to file names (JSONSerializer::SanitizeFileName)
const fileName = (name) => name.replace(/[/\\:*?"<>|\x00-\x1f]/g, '_').replace(/[. ]+$/, '') || '_';
const table = docs.get('table.json');
if (!files.has('table.json')) errors.push('table.json is missing');
else if (table) {
    for (const folder of ['parts', 'collections', 'materials', 'renderprobes']) {
        const renamed = new Set([...docs].filter(([rel, d]) => rel.startsWith(`${folder}/`) && d.name).map(([, d]) => d.name));
        for (const name of table[folder] || []) {
            if (!files.has(`${folder}/${fileName(name)}.json`) && !renamed.has(name)) errors.push(`table.json lists ${folder} "${name}", which has no file`);
        }
    }
}

for (const [rel, doc] of docs) {
    if (rel.startsWith('parts/') && doc.mesh && !files.has(doc.mesh)) errors.push(`${rel}: mesh ${doc.mesh} is missing`);
}
for (const folder of ['images', 'sounds', 'fonts']) {
    const data = new Set([...files].filter(f => f.startsWith(`${folder}/`) && !f.endsWith('.json')).map(f => f.slice(0, -path.extname(f).length)));
    for (const rel of docs.keys()) {
        if (!rel.startsWith(`${folder}/`)) continue;
        const stem = rel.slice(0, -5);
        if (data.has(stem)) continue;
        if (folder === 'sounds' && NOT_IN_REPO.test(path.basename(stem))) continue;
        errors.push(`${rel}: its ${folder.slice(0, -1)} file is missing`);
    }
}

if (errors.length) {
    console.error(`Pack validation failed (${pack}):`);
    for (const e of errors) console.error(process.env.GITHUB_ACTIONS ? `::error::${e}` : `  - ${e}`);
    process.exit(1);
}
console.log(`Pack validation passed: ${files.size} files, ${docs.size} JSON documents.`);
