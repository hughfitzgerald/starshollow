// project.js
// Shared by the build and maintenance scripts: where the table pack is, what the
// game is called, and how a pack becomes a .vpz.
//
// The pack folder is always table/. The game's own name (gamename.txt) only
// names what ships and what VPX/GLF/DOF store under it (cGameName).
//
//   node project.js zip-pack <pack folder> <out.vpz>
//   node project.js build-id [commit]     e.g. 1207-6fb83284, as in the build names

const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawnSync } = require('child_process');

const projectRoot = path.join(__dirname, '..');
const PACK = 'table';
const packDir = path.join(projectRoot, PACK);
const game = fs.readFileSync(path.join(projectRoot, 'gamename.txt'), 'utf8').split(/\r?\n/)[0].trim();
const backglass = path.join(projectRoot, 'b2s', 'Projects', 'Stars Hollow Showdown', `${game}.directb2s`);

function die(msg) {
    console.error(`error: ${msg}`);
    process.exit(1);
}

function run(cmd, args, options = {}) {
    const result = spawnSync(cmd, args, {
        stdio: 'inherit',
        shell: process.platform === 'win32',
        ...options,
    });
    if (result.error || result.status !== 0) {
        die(`${cmd} ${args.join(' ')} failed${result.error ? ` (${result.error.message})` : ''}`);
    }
}

// <commit count, zero-padded so filenames sort in order>-<short sha>[-dirty]
// Given a commit, that commit's id, whatever the working tree looks like
function gitBuildId(commit) {
    const git = (...args) => spawnSync('git', args, { cwd: projectRoot, encoding: 'utf8' });
    const sha = git('rev-parse', '--short=8', commit || 'HEAD');
    const count = git('rev-list', '--count', commit || 'HEAD');
    if (sha.status !== 0 || count.status !== 0) return 'local';
    const dirty = !commit && git('status', '--porcelain').stdout.trim();
    return `${count.stdout.trim().padStart(4, '0')}-${sha.stdout.trim()}${dirty ? '-dirty' : ''}`;
}

// Zip a folder's contents (not the folder itself)
function zipFolder(dir, out) {
    fs.rmSync(out, { force: true });
    if (process.platform === 'win32') {
        // Compress-Archive only writes to a .zip name
        const tmp = `${out}.zip`;
        fs.rmSync(tmp, { force: true });
        run('powershell', ['-NoProfile', '-Command', `Compress-Archive -Path '${dir}\\*' -DestinationPath '${tmp}'`]);
        fs.renameSync(tmp, out);
    } else {
        run('zip', ['-rqX', path.resolve(out), '.'], { cwd: dir });
    }
}

// Copy a pack without what VPX and the OS leave in it
function copyPack(src, dest) {
    fs.rmSync(dest, { recursive: true, force: true });
    fs.cpSync(src, dest, {
        recursive: true,
        filter: (f) => path.basename(f) !== '.DS_Store' && path.relative(src, f) !== 'cache',
    });
}

// Stamp the build id into the score log (see _score_log.vbs), so a log says which build wrote it
function stampBuild(script, build) {
    const line = /^Const ScoreLog_Build = "local"(\r?)$/m;
    if (!line.test(script)) die('Could not find the ScoreLog_Build line to stamp in script.vbs');
    return script.replace(line, `Const ScoreLog_Build = "${build}"$1`);
}

// A .vpz is the pack's files zipped, with manifest.json at the top level
function zipPack(pack, out) {
    if (!fs.existsSync(path.join(pack, 'manifest.json'))) die(`no pack at ${pack} (manifest.json missing)`);
    if (!fs.existsSync(path.join(pack, 'script.vbs'))) die(`${pack} has no script.vbs: concatenate it first`);
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'vpz-'));
    try {
        copyPack(pack, path.join(tmp, 'pack'));
        zipFolder(path.join(tmp, 'pack'), out);
    } finally {
        fs.rmSync(tmp, { recursive: true, force: true });
    }
}

// Zip a local build: <name>.vpz, the backglass, the ini (if any) and the DMD art
function packageBuild({ pack, name, iniText, stageDir }) {
    const releaseDir = path.join(stageDir, 'release');
    fs.mkdirSync(releaseDir, { recursive: true });
    zipPack(pack, path.join(releaseDir, `${name}.vpz`));
    if (!fs.existsSync(backglass)) die(`Backglass not found at ${backglass}`);
    fs.copyFileSync(backglass, path.join(releaseDir, `${name}.directb2s`));
    if (iniText) fs.writeFileSync(path.join(releaseDir, `${name}.ini`), iniText);
    fs.cpSync(path.join(projectRoot, 'StarsHollowDMD'), path.join(releaseDir, 'StarsHollowDMD'), { recursive: true });
    for (const f of ['CREDITS.md', 'LICENSE']) fs.copyFileSync(path.join(projectRoot, f), path.join(releaseDir, f));

    const zipPath = path.join(projectRoot, 'build', `${name}.zip`);
    zipFolder(releaseDir, zipPath);
    return zipPath;
}

module.exports = { projectRoot, PACK, packDir, game, backglass, die, run, gitBuildId, stampBuild, copyPack, zipFolder, zipPack, packageBuild };

if (require.main === module) {
    const [cmd, pack, out] = process.argv.slice(2);
    if (cmd === 'build-id') {
        const id = gitBuildId(pack);
        if (id === 'local') die(`no such commit: ${pack || 'HEAD'}`);
        console.log(id);
        process.exit(0);
    }
    if (cmd !== 'zip-pack' || !pack || !out) die('usage: node project.js zip-pack <pack folder> <out.vpz>');
    zipPack(path.resolve(pack), path.resolve(out));
    console.log(`Wrote ${out} (${(fs.statSync(out).size / 1e6).toFixed(0)} MB)`);
}
