// Headless browser test of a web bundle: whole levels played by the solver, popups with an ad, the
// leaderboard, saved settings, five languages, a failed download. Works with debug and release builds.
// Usage: node tools/web_smoke.js <bundle dir> <out dir> [--at-once=4] [scenario...]
const fs = require('fs');
const path = require('path');
const { launch } = require('./browser');
const { runLua } = require('./lua_runner');
const serve = require('./serve');

const sleep = (s) => new Promise((r) => setTimeout(r, s * 1000));
const count = (log, x) => log.filter((m) => m.startsWith(x)).length;

// play(p): p.log() = messages to the portal, p.tap(x, y) in fractions of the window (y down), p.shot(name)
const PORTRAIT = [540, 960], LANDSCAPE = [1280, 720];
const levels = (from, n, size = PORTRAIT, more = '') => ({
  name: `play-${from}-${size === PORTRAIT ? 'portrait' : 'landscape'}`, size, opts: `start_level=${from},autoplay=1${more}`, secs: 58,
  async play(p) {
    await p.until((log) => count(log, 'level_completed') >= n, 55, `${n} levels cleared`);
    await p.shot();
  },
});

const SCENARIOS = [
  levels(1, 3), levels(6, 2), levels(18, 1, LANDSCAPE), levels(24, 1), levels(34, 1, LANDSCAPE), levels(59, 1), levels(120, 1),
  { name: 'same-levels', size: PORTRAIT, opts: 'fingerprint=200', async play(p) {
    // the browser must play exactly the levels the tuner has chosen
    const here = (await p.page.evaluate(() => window.__levels || '')).split(' ');
    const { out } = await runLua('tools/level_hash.lua', { START: '1', END: '200' });
    const other = out.trim().split(/\r?\n/).filter((x, i) => x !== here[i]).map((x) => x.split(':')[0]);
    p.check(!other.length, `the levels of the tuner; different: ${other.slice(0, 12).join(' ')} (${other.length} in all)`);
  } },
  { name: 'win-ad', size: PORTRAIT, fake: true, opts: 'start_level=6,skip_intro=1,dev_popup=3', async play(p) {
    await sleep(0.6); await p.shot('-0');
    await p.tap(0.5, 0.615); // coins x3
    await p.until((log) => log.includes('rewarded:closed') && count(log, 'level_started') >= 2, 6, 'video, then the next level');
    await sleep(0.8); await p.shot('-1');
  } },
  { name: 'win-ad-refused', size: PORTRAIT, fake: true, before: 'window.__adFail = 1', opts: 'start_level=6,skip_intro=1,dev_popup=3', async play(p) {
    await sleep(0.6); await p.tap(0.5, 0.615);
    await p.until((log) => log.includes('rewarded:closed'), 5, 'video closed early');
    await sleep(0.5);
    p.check(count(p.last, 'level_started') === 1, 'an unwatched video gives nothing');
    await p.tap(0.5, 0.71); // next
    await p.until((log) => count(log, 'level_started') === 2, 6, 'NEXT still works');
  } },
  { name: 'stuck-ad', size: PORTRAIT, fake: true, opts: 'start_level=9,skip_intro=1,dev_popup=1,coins=500', async play(p) { await sleep(0.6); await p.shot(); } },
  { name: 'leaderboard', size: PORTRAIT, fake: true, opts: 'start_level=6,skip_intro=1', async play(p) {
    await p.tap(0.167, 0.035); await sleep(0.9); await p.shot('-guest');
    await p.tap(0.5, 0.70); // sign in
    await p.until((log) => log.includes('authorize'), 3, 'sign-in asked');
    await sleep(0.8); await p.shot('-me');
  } },
  { name: 'settings-kept', size: PORTRAIT, opts: 'start_level=5,skip_intro=1', async play(p) {
    await p.tap(0.076, 0.035); await sleep(0.6); await p.tap(0.5, 0.455); await sleep(0.6); await p.shot('-off');
    await p.reload(); await p.tap(0.076, 0.035); await sleep(0.7); await p.shot('-reloaded');
  } },
  ...['en', 'tr', 'de', 'es'].map((lang) => ({ name: 'lang-' + lang, size: PORTRAIT, fake: true, lang, opts: 'start_level=13,intro=jumble', async play(p) {
    await sleep(0.8); await p.shot('-intro'); await p.tap(0.5, 0.655); await sleep(0.5); await p.shot('-level');
  } })),
  { name: 'window-side', size: [640, 360], fake: true, opts: 'start_level=16,skip_intro=1,dev_popup=1,coins=500', async play(p) { await sleep(0.8); await p.shot(); } },
  { name: 'phone-small', size: [360, 640], opts: 'start_level=11,skip_intro=1', async play(p) { await sleep(1.5); await p.shot(); } },
  { name: 'phone-tall', size: [412, 915], opts: 'start_level=16,skip_intro=1', async play(p) { await sleep(1.5); await p.shot(); } },
  { name: 'phone-side', size: [844, 390], opts: 'start_level=16,skip_intro=1', async play(p) { await sleep(1.5); await p.shot(); } },
  { name: 'tablet', size: [820, 1180], opts: 'start_level=22,skip_intro=1', async play(p) { await sleep(1.5); await p.shot(); } },
  { name: 'turn-the-phone', size: [412, 915], opts: 'start_level=16,skip_intro=1', async play(p) {
    await sleep(0.8); await p.page.setViewport({ width: 915, height: 412, deviceScaleFactor: 1 }); await sleep(1); await p.shot();
  } },
  { name: 'no-download', size: PORTRAIT, opts: '', block: /\.wasm|archive/, async play(p) {
    await p.page.waitForFunction(() => getComputedStyle(document.getElementById('retry')).display !== 'none', { timeout: 15000 });
    await p.shot();
  } },
];

(async () => {
  const flags = process.argv.slice(2).filter((a) => a.startsWith('--'));
  const [bundle, outArg, ...only] = process.argv.slice(2).filter((a) => !a.startsWith('--'));
  if (!bundle || !outArg) { console.error('usage: node tools/web_smoke.js <bundle dir> <out dir> [scenario...]'); process.exit(2); }
  const out = path.resolve(outArg);
  fs.mkdirSync(out, { recursive: true });
  const atOnce = +((flags.find((f) => f.startsWith('--at-once=')) || '').split('=')[1] || 4);
  const server = await serve(bundle, { 'playgama-bridge.js': fs.readFileSync(path.join(__dirname, 'web/fake_platform.js'), 'utf8') });
  const browser = await launch();
  let failed = 0;

  async function run(sc) {
    const t0 = Date.now(), errors = [];
    const context = await browser.createBrowserContext(); // its own saves
    const page = await context.newPage();
    // several pages play at once: every one must think it is in front
    const cdp = await page.createCDPSession();
    await cdp.send('Emulation.setFocusEmulationEnabled', { enabled: true });
    await page.setViewport({ width: sc.size[0], height: sc.size[1], deviceScaleFactor: 1 });
    await page.evaluateOnNewDocument(`window.__fake = ${!!sc.fake}; window.__lang = '${sc.lang || 'ru'}'; ${sc.before || ''}`);
    page.on('console', (m) => { if (m.type() === 'error' || /ERROR:|FATAL|stack traceback/.test(m.text())) errors.push(m.text()); });
    page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
    if (sc.block) {
      await page.setRequestInterception(true);
      page.on('request', (r) => (sc.block.test(r.url()) ? r.abort() : r.continue()));
    }
    const q = sc.opts.split(',').filter(Boolean).map((a) => 'arg=' + encodeURIComponent('--config=bus.' + a));
    q.push('lang=' + (sc.lang || 'ru'));
    const p = {
      page, last: [],
      log: async () => (p.last = await page.evaluate(() => window.__log || [])),
      check: (ok, what) => { if (!ok) errors.push('expected: ' + what); },
      shot: (suffix = '') => page.screenshot({ path: path.join(out, sc.name + suffix + '.png') }),
      tap: async (fx, fy) => {
        const v = page.viewport(), x = v.width * fx, y = v.height * fy;
        await page.mouse.move(x, y); await page.mouse.down(); await sleep(0.12); await page.mouse.up();
      },
      until: async (ok, secs, what) => {
        for (const end = Date.now() + secs * 1000; Date.now() < end;) { if (ok(await p.log())) return true; await sleep(0.2); }
        errors.push(`not in ${secs} s: ${what}`);
        await p.shot('-late');
        return false;
      },
      open: async () => {
        await page.goto(`http://127.0.0.1:${server.port}/index.html?${q.join('&')}`, { waitUntil: 'load' });
        if (!sc.block) await p.until((log) => log.includes('game_ready'), 40, 'game_ready');
      },
      reload: () => p.open(),
    };
    try {
      await p.open();
      await sc.play(p);
      await p.log();
    } catch (e) { errors.push(String(e.message || e)); }
    // the portal SDK can't reach its servers from a local page; a blocked download is an error on purpose
    const real = sc.block ? [] : errors.filter((e) => !/yandex|playgama|Failed to load resource|net::ERR/i.test(e));
    if (real.length) failed++;
    const seen = p.last.filter((m) => !/^gameplay_/.test(m));
    console.log(`${real.length ? 'FAIL' : 'ok  '} ${sc.name.padEnd(20)} ${((Date.now() - t0) / 1000).toFixed(0).padStart(3)} s | ${seen.slice(0, 12).join(', ')}` +
      (real.length ? '\n     ' + [...new Set(real)].slice(0, 6).join('\n     ') : ''));
    await context.close();
  }

  const queue = SCENARIOS.filter((s) => !only.length || only.some((n) => s.name.startsWith(n)));
  await Promise.all(Array.from({ length: Math.min(atOnce, queue.length) }, async () => { while (queue.length) await run(queue.shift()); }));
  await browser.close();
  server.close();
  console.log(failed ? `${failed} failed` : 'all passed');
  process.exit(failed ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
