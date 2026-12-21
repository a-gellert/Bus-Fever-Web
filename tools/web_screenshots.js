// Localized store screenshots from the HTML5 bundle in headless Chrome/Edge (no window on the desktop).
// Usage: node tools/web_screenshots.js <bundle dir> <out dir> [langs...]
// Output: <out>/<lang>/1080x1920/0N_name.png and <out>/<lang>/1920x1080/0N_name.png
// (5 languages x 4 scenes x 2 orientations = 40 PNGs).
const http = require('http');
const fs = require('fs');
const path = require('path');
const puppeteer = require('puppeteer-core');

function edgeCorePaths() {
  const root = 'C:/Program Files (x86)/Microsoft/EdgeCore';
  try {
    return fs.readdirSync(root)
      .sort().reverse()
      .map((v) => `${root}/${v}/msedge.exe`)
      .filter((p) => fs.existsSync(p));
  } catch (_) {
    return [];
  }
}

const BROWSERS = [
  path.join(process.env.LOCALAPPDATA || '', 'ms-playwright/chromium-1255/chrome-win64/chrome.exe'),
  ...edgeCorePaths(),
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Microsoft/Edge/Application/msedge.exe',
];

const LANGS = ['de', 'en', 'es', 'ru', 'tr'];

const ORIENTATIONS = [
  { name: '1080x1920', w: 1080, h: 1920 },
  { name: '1920x1080', w: 1920, h: 1080 },
];

// 4 scenes per orientation; waits are wall-clock seconds after the game reports ready.
const SCENES = [
  {
    name: '01_start',
    args: ['--config=bus.start_level=1'],
    wait: 0.7,
  },
  {
    name: '02_gameplay',
    args: ['--config=bus.start_level=13', '--config=bus.autoplay=1', '--config=bus.coins=90'],
    wait: 4.8,
  },
  {
    name: '03_booster',
    args: ['--config=bus.start_level=13', '--config=bus.intro=jumble'],
    wait: 2.5,
  },
  {
    name: '04_late',
    args: ['--config=bus.start_level=34', '--config=bus.skip_intro=1', '--config=bus.coins=180'],
    wait: 2.5,
  },
];

const MIME = {
  '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm', '.json': 'application/json',
  '.png': 'image/png', '.ico': 'image/x-icon', '.css': 'text/css',
};

function serve(dir) {
  const server = http.createServer((req, res) => {
    const url = new URL(req.url, 'http://x');
    let file = path.join(dir, decodeURIComponent(url.pathname));
    if (url.pathname === '/') file = path.join(dir, 'index.html');
    if (!file.startsWith(dir) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
      res.writeHead(404); res.end(); return;
    }
    let body = fs.readFileSync(file);
    if (file.endsWith('index.html')) {
      // engine arguments from ?arg=... (Defold reads CUSTOM_PARAMETERS.engine_arguments)
      body = body.toString().replace('// From here you can configure game startup parameters',
        'CUSTOM_PARAMETERS.engine_arguments = CUSTOM_PARAMETERS.engine_arguments.concat(new URLSearchParams(location.search).getAll("arg"));\n// From here you can configure game startup parameters');
      // Release HTML5 builds don't forward Lua print() to the browser console: mirror the lifecycle messages.
      body = body.replace('</body>', `<script>
(function () {
  var hooked = false;
  var timer = setInterval(function () {
    var b = window.bridge || window.playgamaBridge;
    if (!b || hooked || typeof b.on !== 'function') return;
    hooked = true;
    clearInterval(timer);
    b.on('platform_message_sent', function (msg) {
      if (msg === 'game_ready') console.log('[game] ready');
      else if (msg === 'level_completed') console.log('[game] level_complete');
      else if (msg === 'level_failed') console.log('[game] level_failed');
    });
  }, 5);
})();
</script></body>`);
    }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(file)] || 'application/octet-stream' });
    res.end(body);
  });
  return new Promise((ok) => server.listen(0, '127.0.0.1', () => ok(server)));
}

function pngSize(file) {
  const b = fs.readFileSync(file);
  return { w: b.readUInt32BE(16), h: b.readUInt32BE(20) };
}

async function newContext(browser) {
  if (typeof browser.createBrowserContext === 'function') return browser.createBrowserContext();
  if (typeof browser.createIncognitoBrowserContext === 'function') return browser.createIncognitoBrowserContext();
  return browser;
}

(async () => {
  const [bundleArg, outArg, ...langArgs] = process.argv.slice(2);
  if (!bundleArg || !outArg) {
    console.error('usage: node tools/web_screenshots.js <bundle dir> <out dir> [langs...]');
    process.exit(2);
  }
  const dir = path.resolve(bundleArg);
  const out = path.resolve(outArg);
  const langs = langArgs.length ? langArgs : LANGS;
  fs.mkdirSync(out, { recursive: true });
  const server = await serve(dir);
  const port = server.address().port;
  const executablePath = BROWSERS.find((b) => fs.existsSync(b));
  if (!executablePath) throw new Error('No Chromium browser found for headless screenshots');
  const browser = await puppeteer.launch({
    executablePath,
    headless: true,
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--mute-audio', '--autoplay-policy=no-user-gesture-required'],
  });
  let failed = 0;
  let total = 0;
  for (const lang of langs) {
    for (const o of ORIENTATIONS) {
      for (const sc of SCENES) {
        const ctx = await newContext(browser);
        const separate = ctx !== browser;
        const page = await ctx.newPage();
        try {
          await page.setViewport({ width: o.w, height: o.h, deviceScaleFactor: 1 });
          const errors = [];
          const game = [];
          page.on('console', (m) => {
            const t = m.text();
            if (t.includes('[game]')) game.push(t.replace(/^.*\[game\] /, '').trim());
            if (m.type() === 'error' || /ERROR:|FATAL|stack traceback/.test(t)) errors.push(t);
          });
          page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
          const args = [...sc.args, `--config=bus.lang=${lang}`];
          const q = args.map((a) => 'arg=' + encodeURIComponent(a)).join('&');
          await page.goto(`http://127.0.0.1:${port}/index.html?${q}`, { waitUntil: 'load' });
          const until = Date.now() + 60000;
          while (!game.includes('ready') && Date.now() < until) await new Promise((r) => setTimeout(r, 100));
          if (!game.includes('ready')) errors.push('game never reported ready');
          const t0 = Date.now();
          await new Promise((r) => setTimeout(r, Math.max(0, sc.wait * 1000 - (Date.now() - t0))));
          const file = path.join(out, lang, o.name, `${sc.name}.png`);
          fs.mkdirSync(path.dirname(file), { recursive: true });
          await page.screenshot({ path: file, type: 'png' });
          const size = pngSize(file);
          if (size.w !== o.w || size.h !== o.h) errors.push(`bad size ${size.w}x${size.h}`);
          const real = errors.filter((e) => !/yandex|playgama|Failed to load resource|net::ERR/i.test(e));
          const ok = real.length === 0;
          if (!ok) failed++;
          total++;
          console.log(`${ok ? 'ok  ' : 'FAIL'} ${lang}/${o.name}/${sc.name}.png ${size.w}x${size.h}` +
            `${real.length ? '\n     ' + real.slice(0, 3).join('\n     ') : ''}`);
        } finally {
          await page.close();
          if (separate) await ctx.close();
        }
      }
    }
  }
  await browser.close();
  server.close();
  console.log(`${total - failed}/${total} screenshots written to ${out}`);
  process.exit(failed ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
