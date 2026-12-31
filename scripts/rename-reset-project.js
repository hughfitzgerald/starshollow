// rename-reset-project.js
// Gives the game a new name: gamename.txt (names the builds), cGameName (high scores,
// logs), the DOF config's rom name and the backglass file. The table pack folder is
// always table/, so it isn't renamed.
//
// Usage: npm run rename-project -- <NewProjectName> [--git]
//   --git   also throw away the Git history and start a new repository

const fs = require('fs');
const path = require('path');
const { projectRoot, game: oldName, backglass, die, run } = require('./project');

const args = process.argv.slice(2);
const newName = args.find(a => !a.startsWith('--'));
if (!newName) die('usage: npm run rename-project -- <NewProjectName> [--git]');
if (!/^\w+$/.test(newName)) die('use only letters, digits and _ in the name');

const oldPattern = oldName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

function edit(file, re, to) {
    const text = fs.readFileSync(file, 'utf8');
    const out = text.replace(re, to);
    const rel = path.relative(projectRoot, file);
    if (out === text) return console.warn(`warning: "${oldName}" not found in ${rel}`);
    fs.writeFileSync(file, out);
    console.log(`Updated ${rel}`);
}

console.log(`${oldName} -> ${newName}`);
edit(path.join(__dirname, 'src', 'vpx', '01_ZCON_Constants_and_Global_Variables.vbs'),
    new RegExp(`^(Const cGameName = )"${oldPattern}"`, 'm'), `$1"${newName}"`);
const dofDir = path.join(projectRoot, 'dof');
for (const f of fs.readdirSync(dofDir).filter(n => n.endsWith('.json'))) {
    edit(path.join(dofDir, f), new RegExp(`("rom":\\s*)"${oldPattern}"`), `$1"${newName}"`);
}
if (fs.existsSync(backglass)) {
    fs.renameSync(backglass, path.join(path.dirname(backglass), `${newName}.directb2s`));
    console.log(`Renamed the backglass to ${newName}.directb2s`);
}
fs.writeFileSync(path.join(projectRoot, 'gamename.txt'), newName);
console.log('Updated gamename.txt');

if (args.includes('--git')) {
    fs.rmSync(path.join(projectRoot, '.git'), { recursive: true, force: true });
    run('git', ['init'], { cwd: projectRoot });
    run('git', ['add', '.'], { cwd: projectRoot });
    run('git', ['commit', '-m', 'Initial'], { cwd: projectRoot });
}
