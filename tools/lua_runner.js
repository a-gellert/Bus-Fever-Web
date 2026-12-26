// Runs a Lua file for tests and tools. LuaJIT (the language level of Defold) when it can be found,
// otherwise fengari in a separate Node process. Result: { code, out }.
//   LUAJIT=path/to/luajit.exe overrides the search.
const { spawn } = require('child_process');
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const LUAJIT = [process.env.LUAJIT, path.join(root, '../_tools/luajit/luajit-64.exe'), '/usr/bin/luajit']
  .find((p) => p && fs.existsSync(p));

function runLua(file, env = {}) {
  const [cmd, args] = LUAJIT
    ? [LUAJIT, [file]]
    : [process.execPath, [path.join(__dirname, 'fengari_run.js'), file]];
  return new Promise((resolve) => {
    const p = spawn(cmd, args, { cwd: root, env: { ...process.env, ...env } });
    let out = '';
    p.stdout.on('data', (d) => { out += d; });
    p.stderr.on('data', (d) => { out += d; });
    p.on('error', (e) => resolve({ code: 1, out: String(e) }));
    p.on('close', (code) => resolve({ code, out }));
  });
}

// Runs jobs [() => Promise] with at most `limit` at once, keeps the order of results.
async function pool(jobs, limit) {
  const results = new Array(jobs.length);
  let next = 0;
  await Promise.all(Array.from({ length: Math.min(limit, jobs.length) }, async () => {
    while (next < jobs.length) { const i = next++; results[i] = await jobs[i](); }
  }));
  return results;
}

module.exports = { runLua, pool, root, engine: LUAJIT ? 'LuaJIT' : 'fengari' };
