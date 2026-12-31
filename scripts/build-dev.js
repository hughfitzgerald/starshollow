// build-dev.js
// Local build of the plain table, without the baked lighting (build-vlm.js has it).
// Works on a staged copy of the table pack so the working tree isn't modified.
// The table ships as a .vpz (the pack, zipped), so VPinball isn't needed.
// Output: build/<game>-dev-<count>-<sha>.zip

const fs = require('fs');
const path = require('path');
const { projectRoot, packDir, game, die, run, gitBuildId, copyPack, packageBuild } = require('./project');
const { buildIni } = require('./table-options');

const stageDir = path.join(projectRoot, 'build', 'dev');

function main() {
    const build = `dev-${gitBuildId()}`;
    const name = `${game}-${build}`;

    // Concat the script into table/script.vbs
    run('npx', ['grunt', 'concat:vpx', 'linemap:vpx'], { cwd: __dirname });
    const script = fs.readFileSync(path.join(packDir, 'script.vbs'), 'utf8');

    // Turns on the LibMPF plugin, plus any overrides in release_ini_overrides.txt. See table-options.js.
    const ini = buildIni();
    if (ini.errors.length) die(ini.errors.join('\nerror: '));

    // Stage a copy of the pack with the script in LF, like the repo (even when built on Windows)
    fs.rmSync(stageDir, { recursive: true, force: true });
    const staged = path.join(stageDir, 'pack');
    copyPack(packDir, staged);
    fs.writeFileSync(path.join(staged, 'script.vbs'), script.replace(/\r\n/g, '\n'));

    const zipPath = packageBuild({ pack: staged, name, iniText: ini.text, stageDir });
    fs.rmSync(stageDir, { recursive: true, force: true });
    console.log(`\nDev build ready: ${path.relative(projectRoot, zipPath)}`);
}

main();
