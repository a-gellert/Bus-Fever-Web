// Store screenshots from a debug bundle in a headless browser (no window on the desktop).
// Usage: node tools/web_screenshots.js <bundle dir> <out dir> [universal] [ru en tr de es] [--burst=5]
//   universal: 5 scenes without a single letter or digit -> <out>/universal/<size>/0N_place.png
//   a language: 4 scenes                                 -> <out>/<lang>/<size>/0N_name.png
// Both sizes every time: 1080x1920 and 1920x1080. Without arguments: everything.
//   --burst=N: N moments of every scene (name_1.png ...), to pick the one where no buses run into each other
const fs = require('fs');
const path = require('path');
const { launch } = require('./browser');
const serve = require('./serve');

const SIZES = { '1080x1920': [540, 960], '1920x1080': [960, 540] }; // at two pixels per point
const LANGS = ['ru', 'en', 'tr', 'de', 'es'];

// Levels without switching buses: caught in the middle of a turn they look like a crash.
// wait = seconds after the level has started; the solver plays, so the picture is alive.
const UNIVERSAL = [
  ['01_park', 'start_level=54,theme=park,shape=heart', 1.5],
  ['02_beach', 'start_level=83,theme=beach,shape=wave', 1.5],
  ['03_sakura', 'start_level=97,theme=sakura,shape=spiral', 2],
  ['04_candy', 'start_level=72,theme=candy,shape=butterfly', 1.5],
  ['05_night', 'start_level=67,theme=night,shape=omega', 1.5],
].map(([name, opts, wait]) => ({ name, opts: 'photo=1,skip_intro=1,autoplay=1,' + opts, wait }));

const LOCALIZED = [
  { name: '01_start', opts: 'start_level=4,skip_intro=1', wait: 1.2 },
  { name: '02_gameplay', opts: 'start_level=28,skip_intro=1,autoplay=1,coins=90', wait: 2.2 },
  { name: '03_booster', opts: 'start_level=13,intro=jumble', wait: 1.4 },
  { name: '04_late', opts: 'start_level=37,skip_intro=1,autoplay=1,coins=180', wait: 1.6 },
];

(async () => {
  const burst = Number((process.argv.find((a) => a.startsWith('--burst=')) || '').slice(8)) || 1;
  const [bundle, out, ...only] = process.argv.slice(2).filter((a) => !a.startsWith('--'));
  if (!bundle || !out) { console.error('usage: node tools/web_screenshots.js <bundle dir> <out dir> [universal] [langs...]'); process.exit(2); }
  const sets = (only.length ? only : ['universal', ...LANGS]).map((s) => ({ dir: s, lang: s === 'universal' ? 'en' : s, scenes: s === 'universal' ? UNIVERSAL : LOCALIZED }));
  const jobs = [];
  for (const set of sets) for (const [size, view] of Object.entries(SIZES)) for (const scene of set.scenes) jobs.push({ ...scene, lang: set.lang, view, file: path.join(out, set.dir, size, scene.name + '.png') });

  const server = await serve(bundle, { 'playgama-bridge.js': fs.readFileSync(path.join(__dirname, 'web/fake_platform.js'), 'utf8') });
  const browser = await launch();
  let failed = 0;
  async function shoot(job) {
    const context = await browser.createBrowserContext();
    const page = await context.newPage();
    const cdp = await page.createCDPSession();
    await cdp.send('Emulation.setFocusEmulationEnabled', { enabled: true });
    await page.setViewport({ width: job.view[0], height: job.view[1], deviceScaleFactor: 2 });
    await page.evaluateOnNewDocument(`window.__fake = true; window.__lang = '${job.lang}'`);
    const errors = [];
    page.on('console', (m) => { if (/ERROR:|FATAL|stack traceback/.test(m.text())) errors.push(m.text()); });
    const q = job.opts.split(',').map((a) => 'arg=' + encodeURIComponent('--config=bus.' + a)).concat('lang=' + job.lang).join('&');
    await page.goto(`http://127.0.0.1:${server.port}/index.html?${q}`, { waitUntil: 'load' });
    await page.waitForFunction(() => (window.__log || []).includes('game_ready') && !document.getElementById('loader'), { timeout: 40000 });
    await new Promise((r) => setTimeout(r, Math.max(0, job.wait - 0.5) * 1000)); // the loader has faded for half a second
    fs.mkdirSync(path.dirname(job.file), { recursive: true });
    for (let i = 1; i <= burst; i++) {
      if (i > 1) await new Promise((r) => setTimeout(r, 500));
      await page.screenshot({ path: burst > 1 ? job.file.replace('.png', `_${i}.png`) : job.file });
    }
    if (errors.length) failed++;
    console.log((errors.length ? 'FAIL ' : 'ok   ') + path.relative(out, job.file) + errors.slice(0, 3).map((e) => '\n     ' + e).join(''));
    await context.close();
  }
  await Promise.all(Array.from({ length: 3 }, async () => { while (jobs.length) await shoot(jobs.shift()); }));
  await browser.close();
  server.close();
  process.exit(failed ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
