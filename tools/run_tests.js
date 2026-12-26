// Headless tests for pure Lua modules (modules/sim, modules/view/path_loop, ...), in parallel.
// Run from anywhere: node tools/run_tests.js [tests/test_x.lua ...]
const fs = require('fs');
const os = require('os');
const path = require('path');
const { runLua, pool, root, engine } = require('./lua_runner');

const files = process.argv.slice(2).length
  ? process.argv.slice(2)
  : fs.readdirSync(path.join(root, 'tests')).filter((f) => /^test_.*\.lua$/.test(f)).map((f) => 'tests/' + f);

(async () => {
  let failed = 0;
  const limit = Math.max(1, Math.min(6, os.cpus().length - 2));
  await pool(files.map((f) => async () => {
    const t0 = Date.now();
    const r = await runLua(f);
    if (r.code !== 0) failed++;
    console.log(`${r.code === 0 ? 'ok  ' : 'FAIL'} ${f} (${Date.now() - t0} ms)${r.out.trim() ? '\n  ' + r.out.trim().split(/\r?\n/).join('\n  ') : ''}`);
  }), limit);
  console.log(failed ? `${failed} of ${files.length} failed` : `all ${files.length} passed (${engine})`);
  process.exit(failed ? 1 : 0);
})();
