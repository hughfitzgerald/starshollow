// vpx-version.js
// Records which VPX build the table pack was last saved with, in vpx-version.txt.
// The pack format is still preliminary and a pack doesn't say which build wrote it.
//
// `npm run edit` does this by itself when you save the table. By hand:
//   npm run vpx-version                asks VPinball (-v) and writes the file
//   npm run vpx-version -- --check     only says whether your build matches the file
//
// VPX prints e.g. "Visual Pinball v10.9.0 Beta (Rev. 7482 (60138bc76), macos BGFX 64bits)".

const fs = require('fs');
const path = require('path');
const { spawnSync } = require('child_process');

const FILE = path.join(__dirname, '..', 'vpx-version.txt');
const HEADER = '# VPX build the table pack was last saved with. Written by scripts/vpx-version.js.\n';

// "v10.9.0 Beta (Rev. 7482 (60138bc76)": the platform after it doesn't matter to the pack
function parseVersion(text) {
    const m = /\bv(\d+\.\d+\.\d+)( Beta)? \(Rev\. (\d+) \(([^)]+)\)/.exec(text);
    return m ? `v${m[1]}${m[2] || ''} (Rev. ${m[3]}, commit ${m[4]})` : null;
}

function readVersion() {
    if (!fs.existsSync(FILE)) return null;
    return fs.readFileSync(FILE, 'utf8').split(/\r?\n/).find(l => l && !l.startsWith('#')) || null;
}

function writeVersion(version) {
    if (readVersion() === version) return;
    fs.writeFileSync(FILE, `${HEADER}${version}\n`);
    console.log(`vpx-version.txt: ${version}`);
}

module.exports = { parseVersion, readVersion, writeVersion };

if (require.main === module) {
    const { VPINBALL } = require('./vpinball');
    const r = spawnSync(VPINBALL, ['-v'], { encoding: 'utf8', timeout: 30000 });
    const version = parseVersion(`${r.stdout || ''}\n${r.stderr || ''}`);
    if (!version) {
        console.error(`error: no version in the output of "${VPINBALL} -v"${r.error ? ` (${r.error.message})` : ''}`);
        process.exit(1);
    }
    if (process.argv.includes('--check')) {
        const saved = readVersion();
        console.log(`Your VPX:   ${version}\nTable pack: ${saved || 'not recorded'}`);
        process.exit(saved === version ? 0 : 1);
    }
    writeVersion(version);
    console.log(`Recorded: ${version}`);
}
