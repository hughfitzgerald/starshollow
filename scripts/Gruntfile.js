const path = require('path');

// The concatenated script goes to VPX as one file, so VPX reports script errors as
// "Runtime error on line N" against script.vbs. linemap:<target> writes a map of which
// source file each line range came from, and vpinball.js uses it to rewrite those
// errors to point at scripts/src/... (see the "vpx-script" problem matcher in .vscode/tasks.json).
const vpxSrc = ['src/vpx/**/*.vbs', 'src/game/**/*.vbs', 'src/glf/glf.vbs', 'src/glf/shows/*.vbs','src/glf/yamlshows/*.vbs', '!src/glf/yamlshows/*.yaml', '!src/unittests/**/*.vbs', '!src/**/*.test.vbs', '!src/**/*-mpf.vbs', '!src/**/*-ignore.vbs'];
const repoRoot = path.join(__dirname, '..');
const linemapPath = (dest) => path.join(__dirname, 'dest', path.basename(dest) + '.linemap.json');

module.exports = function (grunt) {
  grunt.initConfig({
    clean: {
      dest: ['dest/'] // Cleans the dest folder before recreating it
    },
    mkdir: {
      dest: {
        options: {
          create: ['dest/vpx'] // Creates the dest/vpx folder
        },
      },
    },
    concat: {
      vpx: {
        src: [...vpxSrc, '!cached-functions.vbs'],
        dest: '../table/script.vbs', // untracked; vpinball plays/edits the pack folder directly
      },
      prod: {
        src: [...vpxSrc, '../cached-functions.vbs'],
        // dest: 'dest/vpx/tablescript.vbs',
        dest: 'dest/script.prod.vbs', // CI finishes it and writes it to table/script.vbs
      },
    },
    watch: {
      vpx: {
        files: 'src/**/*.vbs',
        tasks: ['concat:vpx', 'linemap:vpx'],
        options: {
          atBegin: true
        }
      },
    }
  });

  grunt.loadNpmTasks('grunt-contrib-concat');
  grunt.loadNpmTasks('grunt-contrib-watch');
  grunt.loadNpmTasks('grunt-contrib-clean'); // Load the clean task
  grunt.loadNpmTasks('grunt-mkdir');       // Load the mkdir task

  // linemap:<target> maps each line of a concat target's output back to its source file.
  // Mirrors grunt-contrib-concat's join (files in glob order, separated by one linefeed),
  // then checks the result against the file concat actually wrote.
  grunt.registerTask('linemap', 'Write a line map for a concat target', function (target) {
    if (!target) grunt.fail.warn('Usage: linemap:<concat target>');
    const cfg = grunt.config(['concat', target]);
    const files = grunt.file.expand({ filter: 'isFile' }, cfg.src);
    const entries = [];
    let line = 1;
    for (const f of files) {
      const text = grunt.file.read(f);
      const newlines = (text.match(/\n/g) || []).length;
      entries.push({ file: path.relative(repoRoot, path.resolve(f)).split(path.sep).join('/'), start: line, lines: newlines + 1 });
      line += newlines + 1; // the separator ends the file's last line
    }

    // Sanity check: each source's first line must be where the map says it is in the output
    const out = grunt.file.read(cfg.dest).split('\n');
    const src0 = (e) => grunt.file.read(path.join(repoRoot, e.file)).split('\n')[0];
    const bad = entries.filter((e) => (out[e.start - 1] || '').replace(/\r$/, '') !== src0(e).replace(/\r$/, ''));
    if (bad.length) grunt.log.warn(`linemap: ${bad.length} file(s) don't line up with ${cfg.dest}, first is ${bad[0].file}`);

    const mapFile = linemapPath(cfg.dest);
    grunt.file.write(mapFile, JSON.stringify({
      script: path.relative(repoRoot, path.resolve(cfg.dest)).split(path.sep).join('/'),
      totalLines: out.length,
      files: entries,
    }, null, 1));
    grunt.log.ok(`linemap: ${entries.length} files -> ${path.relative(__dirname, mapFile)}`);
  });

  grunt.registerTask('script', ['concat:vpx', 'linemap:vpx']);

  // Default task(s).
  grunt.registerTask('default', ['clean:dest', 'mkdir:dest', 'concat']); // Run clean and mkdir before concat
};