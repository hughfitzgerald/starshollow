// build-vlm.js
// Like build-dev.js, but packages the VLM table: table/ with the baked layer (table-vlm/)
// on top, assembled by vlm/vlm_assemble.py from the current table and game script. Needs no
// bake files or VPinball. Glf stays in dev mode; debug logging and the score log are on.
// Output: build/<game>-vlm-<count>-<sha>.zip, with the table as a .vpz

const fs = require('fs');
const path = require('path');
const yaml = require('js-yaml');
const { projectRoot, game, die, run, gitBuildId, stampBuild, copyPack, packageBuild } = require('./project');
const { buildIni } = require('./table-options');

const stageDir = path.join(projectRoot, 'build', 'vlm-release');

function main() {
    const spec = yaml.load(fs.readFileSync(path.join(__dirname, 'vlm', 'spec.yaml'), 'utf8'));
    const assembled = path.join(projectRoot, spec.build_dir, 'out', spec.pack);
    run('uv', ['run', 'vlm/vlm_assemble.py'], { cwd: __dirname });

    const build = `vlm-${gitBuildId()}`;
    const name = `${game}-${build}`;
    const ini = buildIni({ extra: { 'Glf Debug Log': 1, 'Glf Debug Log Level': 1, 'Score Log': 1 } });
    if (ini.errors.length) die(ini.errors.join('\nerror: '));

    // Stage a copy of the assembled pack with the script in LF, like the repo (even when built on Windows)
    fs.rmSync(stageDir, { recursive: true, force: true });
    const staged = path.join(stageDir, 'pack');
    copyPack(assembled, staged);
    const scriptPath = path.join(staged, 'script.vbs');
    const script = stampBuild(fs.readFileSync(scriptPath, 'utf8'), build);
    fs.writeFileSync(scriptPath, script.replace(/\r\n/g, '\n'));

    const zipPath = packageBuild({ pack: staged, name, iniText: ini.text, stageDir });
    fs.rmSync(stageDir, { recursive: true, force: true });
    console.log(`\nVLM build ready: ${path.relative(projectRoot, zipPath)}`);
}

main();
