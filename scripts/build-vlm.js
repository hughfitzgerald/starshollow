// build-vlm.js
// Like build-dev.js, but packages the VLM-baked table (build/vlm/out/<pack>, made by
// `npm run vlm-finish`) instead of the source pack. Glf stays in dev mode and debug
// logging is on. The source pack and build/vlm/out are not modified.
// Output: build/<game>-vlm-<count>-<sha>.zip, with the table as a .vpz
//
// vlm-finish always runs first. It rebuilds the baked pack's script from the current
// game script (scripts/src, concatenated as build-dev does), so script changes need no
// new bake, and converts VLM's export ("<vpx_name> - VLM.vpx") again only when that
// or the spec is newer than the baked pack.

const fs = require('fs');
const path = require('path');
const yaml = require('js-yaml');
const { projectRoot, game, die, run, gitBuildId, copyPack, packageBuild } = require('./project');
const { buildIni } = require('./table-options');

const stageDir = path.join(projectRoot, 'build', 'vlm-release');

function main() {
    const spec = yaml.load(fs.readFileSync(path.join(__dirname, 'vlm', 'spec.yaml'), 'utf8'));
    const vlmBuild = path.join(projectRoot, spec.build_dir);
    const baked = path.join(vlmBuild, 'out', spec.pack);
    const vlmExport = path.join(vlmBuild, `${spec.vpx_name} - VLM.vpx`);

    // Make sure the baked pack is current, script included
    if (!fs.existsSync(vlmExport)) die(`No VLM bake found (${path.relative(projectRoot, vlmExport)}): bake in Blender first.`);
    run('uv', ['run', 'vlm/vlm_finish.py'], { cwd: __dirname });

    const name = `${game}-vlm-${gitBuildId()}`;
    const ini = buildIni({ extra: { 'Glf Debug Log': 1, 'Glf Debug Log Level': 1 } });
    if (ini.errors.length) die(ini.errors.join('\nerror: '));

    // Stage a copy of the baked pack with the script in LF, like the repo (even when built on Windows)
    fs.rmSync(stageDir, { recursive: true, force: true });
    const staged = path.join(stageDir, 'pack');
    copyPack(baked, staged);
    const scriptPath = path.join(staged, 'script.vbs');
    fs.writeFileSync(scriptPath, fs.readFileSync(scriptPath, 'utf8').replace(/\r\n/g, '\n'));

    const zipPath = packageBuild({ pack: staged, name, iniText: ini.text, stageDir });
    fs.rmSync(stageDir, { recursive: true, force: true });
    console.log(`\nVLM build ready: ${path.relative(projectRoot, zipPath)}`);
}

main();
