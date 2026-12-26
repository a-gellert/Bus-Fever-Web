// Contact sheet of parking patterns, headless: node tools/preview_lots.js out.png [shapes|levels] [start] [end]
const fs = require('fs');
const path = require('path');
const { runLua } = require('./lua_runner');
const { shoot } = require('./browser');

const [out, mode = 'shapes', start = '1', end = '40'] = process.argv.slice(2);
const COLORS = ['#8b97a8', '#ff3b4e', '#1e90ff', '#ffbd00', '#28d160', '#9b51e0', '#ff5ca8', '#ff7b1c', '#3742fa', '#eef2f7'];
(async () => {
  const r = await runLua('tools/preview_lots.lua', { MODE: mode, START: start, END: end });
  if (r.code) { console.error(r.out); process.exit(1); }
  const lots = r.out.trim().split(/\r?\n/).map((l) => JSON.parse(l));
  const U = 15;
  const cells = lots.map((l) => `<figure><svg width="${l.w * U}" height="${l.h * U}" viewBox="0 0 ${l.w} ${l.h}"><rect width="${l.w}" height="${l.h}" fill="#dce5ef"/>${
    l.items.map(([x, y, a, len, wid, c, kind]) => `<g transform="translate(${x},${l.h - y}) rotate(${-a * 180 / Math.PI})"><rect x="${-len / 2}" y="${-wid / 2}" width="${len}" height="${wid}" rx=".18" fill="${kind === 'garage' ? '#5b3fa0' : kind === 'barrier' ? '#222' : kind === 'hidden' ? '#333a45' : COLORS[c]}" stroke="#334155" stroke-width=".06"/>${kind === 'garage' || kind === 'barrier' ? '' : `<path d="M${len / 2 - 0.55},-.25L${len / 2 - 0.15},0L${len / 2 - 0.55},.25" fill="none" stroke="${kind === 'turn' ? '#000' : '#fff'}" stroke-width=".12"/>`}</g>`).join('')
  }</svg><figcaption>${l.title}</figcaption></figure>`).join('');
  const html = `<style>body{margin:8px;display:flex;flex-wrap:wrap;gap:8px;font:14px sans-serif;background:#fff}figure{margin:0}</style>${cells}`;
  await shoot(html, path.resolve(out), 1500);
  console.log(out);
})();
