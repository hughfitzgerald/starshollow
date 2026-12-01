// build-vlm.js
// Like build-dev.js, but packages the VLM-baked table (build/vlm/out/<pack>, made by
// `npm run vlm-finish`) instead of the source pack. Glf stays in dev mode, the table
// unlocked, debug logging on. The source pack and build/vlm/out are not modified.
// Output: build/<game>-vlm-<count>-<sha>.zip
//
// If VLM's export ("<vpx_name> - VLM.vpx") is newer than the baked pack, vlm-finish
// runs first, so a fresh bake is never packaged half-finished.

const fs = require('fs');
const path = require('path');
const { spawnSync } = require('child_process');
const yaml = require('js-yaml');

const projectRoot = path.join(__dirname, '..');
const buildRoot = path.join(projectRoot, 'build');
const stageDir = path.join(buildRoot, 'vlm-release');
const { VPINBALL } = require('./vpinball');
const { buildIni } = require('./table-options');

function run(cmd, args, options = {}) {
    const result = spawnSync(cmd, args, {
        stdio: 'inherit',
        shell: process.platform === 'win32',
        ...options,
    });
    if (result.error || result.status !== 0) {
        console.error(`Failed: ${cmd} ${args.join(' ')}${result.error ? ` (${result.error.message})` : ''}`);
        process.exit(1);
    }
}

// <commit count, zero-padded so filenames sort in order>-<short sha>[-dirty]
function gitBuildId() {
    const git = (...args) => spawnSync('git', args, { cwd: projectRoot, encoding: 'utf8' });
    const sha = git('rev-parse', '--short', 'HEAD');
    const count = git('rev-list', '--count', 'HEAD');
    if (sha.status !== 0 || count.status !== 0) return 'local';
    const dirty = git('status', '--porcelain').stdout.trim();
    return `${count.stdout.trim().padStart(4, '0')}-${sha.stdout.trim()}${dirty ? '-dirty' : ''}`;
}

function main() {
    const game = fs.readFileSync(path.join(projectRoot, 'gamename.txt'), 'utf8').split(/\r?\n/)[0].trim();
    const spec = yaml.load(fs.readFileSync(path.join(__dirname, 'vlm', 'spec.yaml'), 'utf8'));
    const vlmBuild = path.join(projectRoot, spec.build_dir);
    const baked = path.join(vlmBuild, 'out', spec.pack);
    const vlmExport = path.join(vlmBuild, `${spec.vpx_name} - VLM.vpx`);

    // Make sure the baked pack is current
    const mtime = (p) => (fs.existsSync(p) ? fs.statSync(p).mtimeMs : 0);
    if (!mtime(vlmExport) && !mtime(path.join(baked, 'table.json'))) {
        console.error(`No VLM bake found (${path.relative(projectRoot, vlmExport)}): bake in Blender first.`);
        process.exit(1);
    }
    if (mtime(vlmExport) > mtime(path.join(baked, 'table.json'))) {
        console.log('VLM export is newer than the baked pack: running vlm-finish first');
        run('uv', ['run', 'vlm/vlm_finish.py'], { cwd: __dirname });
    }

    const name = `${game}-vlm-${gitBuildId()}`;

    // Stage a copy of the baked pack with the script in CRLF, as a Windows build would
    fs.rmSync(stageDir, { recursive: true, force: true });
    const stagedGame = path.join(stageDir, game);
    fs.cpSync(baked, stagedGame, { recursive: true });
    const scriptPath = path.join(stagedGame, 'script.vbs');
    const script = fs.readFileSync(scriptPath, 'utf8');
    fs.writeFileSync(scriptPath, script.replace(/\r?\n/g, '\r\n'));

    // Convert the pack folder to a .vpx with the same VPinball build used for editing
    const vpxOut = path.join(stageDir, `${game}.vpx`);
    run(VPINBALL, ['-Convert', stagedGame, vpxOut]);
    if (!fs.existsSync(vpxOut)) {
        console.error(`Conversion produced no file at ${vpxOut}`);
        process.exit(1);
    }

    // Package release files (same set as build-dev)
    const releaseDir = path.join(stageDir, 'release');
    fs.mkdirSync(releaseDir, { recursive: true });
    fs.renameSync(vpxOut, path.join(releaseDir, `${name}.vpx`));

    const b2s = path.join(projectRoot, 'b2s', 'Projects', 'Stars Hollow Showdown', `${game}.directb2s`);
    if (!fs.existsSync(b2s)) {
        console.error(`Backglass not found at ${b2s}`);
        process.exit(1);
    }
    fs.copyFileSync(b2s, path.join(releaseDir, `${name}.directb2s`));

    const ini = buildIni({ extra: { 'Glf Debug Log': 1, 'Glf Debug Log Level': 1 } });
    if (ini.errors.length) {
        for (const e of ini.errors) console.error(`error: ${e}`);
        process.exit(1);
    }
    if (ini.text) fs.writeFileSync(path.join(releaseDir, `${name}.ini`), ini.text);

    fs.cpSync(path.join(projectRoot, 'StarsHollowDMD'), path.join(releaseDir, 'StarsHollowDMD'), { recursive: true });

    // Zip it
    const zipPath = path.join(buildRoot, `${name}.zip`);
    fs.rmSync(zipPath, { force: true });
    if (process.platform === 'win32') {
        run('powershell', ['-NoProfile', '-Command', `Compress-Archive -Path '${releaseDir}\\*' -DestinationPath '${zipPath}'`]);
    } else {
        run('zip', ['-rq', zipPath, '.'], { cwd: releaseDir });
    }

    fs.rmSync(stageDir, { recursive: true, force: true });
    console.log(`\nVLM build ready: ${path.relative(projectRoot, zipPath)}`);
}

main();
