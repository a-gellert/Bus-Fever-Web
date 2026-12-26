// Screenshots of a web bundle in a headless browser.
// Usage: node tools/web_shots.js <bundle dir> <out dir> [--gpu=0] "name|540x960@2|start_level=3,theme=beach|wait 2; tap 270 400; shot; ..."
// Options in the third field become --config=bus.<option>. Steps: wait S, tap X Y (CSS pixels), shot [suffix], js CODE, fps S.
// Without steps: wait 1.5 and one shot.
const fs = require('fs');
const path = require('path');
const { launch } = require('./browser');
const serve = require('./serve');

(async () => {
  const flags = process.argv.slice(2).filter((a) => a.startsWith('--'));
  const [dir, out, ...scenes] = process.argv.slice(2).filter((a) => !a.startsWith('--'));
  fs.mkdirSync(out, { recursive: true });
  const server = await serve(dir);
  const browser = await launch({ gpu: !flags.includes('--gpu=0'), uncap: flags.includes('--uncap') });
  let failed = 0;
  const sleep = (s) => new Promise((r) => setTimeout(r, s * 1000));
  for (const scene of scenes) {
    const [name, view, opts = '', steps = 'wait 1.5; shot'] = scene.split('|');
    const [, w, h, dpr = 1] = view.match(/(\d+)x(\d+)(?:@([\d.]+))?/);
    const page = await browser.newPage();
    await page.setViewport({ width: +w, height: +h, deviceScaleFactor: +dpr });
    const errors = [], game = [];
    let ready = false;
    page.on('console', (m) => {
      const t = m.text();
      if (/game_ready|\[game\] ready/.test(t)) ready = true;
      if (/\[game\]|\[sdk\]/.test(t)) game.push(t.replace(/^.*?\[(game|sdk)\] /, '').trim());
      else if (m.type() === 'error' || /ERROR|FATAL|stack traceback|WARNING/.test(t)) errors.push(t);
    });
    page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
    const lang = (opts.match(/lang=(\w+)/) || [])[1];
    const q = opts.split(',').filter(Boolean).map((a) => 'arg=' + encodeURIComponent('--config=bus.' + a));
    if (lang) q.push('lang=' + lang);
    await page.goto(`http://127.0.0.1:${server.port}/index.html?${q.join('&')}`, { waitUntil: 'load' });
    for (const until = Date.now() + 40000; !ready && Date.now() < until;) await sleep(0.1);
    if (!ready) errors.push('the game never reported ready');
    for (const step of steps.split(';').map((s) => s.trim()).filter(Boolean)) {
      const [cmd, ...a] = step.split(' ');
      if (cmd === 'wait') await sleep(+a[0]);
      else if (cmd === 'tap') { await page.mouse.move(+a[0], +a[1]); await page.mouse.down(); await sleep(0.05); await page.mouse.up(); }
      else if (cmd === 'shot') await page.screenshot({ path: path.join(out, name + (a[0] || '') + '.png') });
      else if (cmd === 'js') console.log(name, JSON.stringify(await page.evaluate(a.join(' '))));
      else if (cmd === 'fps') {
        const n = await page.evaluate((s) => new Promise((ok) => { let n = 0; const t0 = performance.now(); const f = () => { n++; performance.now() - t0 < s * 1000 ? requestAnimationFrame(f) : ok(n / (performance.now() - t0) * 1000); }; requestAnimationFrame(f); }), +a[0] || 3);
        console.log(`${name}: ${n.toFixed(0)} fps`);
      }
    }
    // the portal SDK can't reach its servers from a local page
    const real = errors.filter((e) => !/yandex|playgama|Failed to load resource|net::ERR/i.test(e));
    if (real.length) failed++;
    console.log(`${real.length ? 'FAIL' : 'ok  '} ${name} | ${game.slice(0, 12).join(', ')}${real.length ? '\n     ' + [...new Set(real)].slice(0, 8).join('\n     ') : ''}`);
    await page.close();
  }
  await browser.close();
  server.close();
  process.exit(failed ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
