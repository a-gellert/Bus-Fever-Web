// Headless Edge/Chrome for tools: nothing opens on the desktop.
const fs = require('fs');
const path = require('path');
const puppeteer = require('puppeteer-core');

const EXE = [
  process.env.SMOKE_BROWSER,
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
  '/usr/bin/google-chrome',
].find((p) => p && fs.existsSync(p));

// gpu: the real video card through ANGLE; without it a software renderer (slower, same picture)
function launch({ gpu = true, uncap = false } = {}) {
  if (!EXE) throw new Error('No Edge or Chrome found (set SMOKE_BROWSER)');
  return puppeteer.launch({
    executablePath: EXE, headless: true,
    args: ['--mute-audio', '--autoplay-policy=no-user-gesture-required', '--no-first-run',
      ...(gpu ? ['--use-angle=d3d11', '--ignore-gpu-blocklist'] : ['--use-angle=swiftshader', '--enable-unsafe-swiftshader']),
      ...(uncap ? ['--disable-frame-rate-limit', '--disable-gpu-vsync'] : [])],
  });
}

// Renders an HTML string to PNG. The page is as wide as `width` and as tall as its content.
async function shoot(html, file, width, height) {
  const browser = await launch();
  try {
    const page = await browser.newPage();
    await page.setViewport({ width, height: height || 800 });
    await page.setContent(html);
    fs.mkdirSync(path.dirname(file), { recursive: true });
    await page.screenshot({ path: file, fullPage: !height, omitBackground: true });
  } finally { await browser.close(); }
}

module.exports = { launch, shoot, EXE };
