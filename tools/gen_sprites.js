// Draws every flat picture of the game (interface, road marks, effects) from SVG and writes the atlas.
// Usage: node tools/gen_sprites.js [name...]      icon_vip / icon_arrange / icon_jumble are 3D renders: tools/blender/gen_icons.py
const fs = require('fs');
const path = require('path');
const { launch } = require('./browser');

const OUT = path.join(__dirname, '../assets/images');
const NAVY = '#22304a';

// ---- panels: 128 px, stretched by 9 slices of 48 px (modules/view/tile.lua) ----
const panel = (top, bottom, lip, { gloss = 0.22, ring = 0.45, lipH = 12, r = 36 } = {}) => [128, 128, `
  <defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${top}"/><stop offset="1" stop-color="${bottom}"/></linearGradient></defs>
  <rect x="4" y="7" width="120" height="119" rx="${r}" fill="#0b1630" opacity=".22"/>
  <rect x="4" y="4" width="120" height="118" rx="${r}" fill="${lip}"/>
  <rect x="4" y="3" width="120" height="${119 - lipH}" rx="${r}" fill="url(#g)"/>
  <rect x="9" y="8" width="110" height="${109 - lipH}" rx="${r - 5}" fill="none" stroke="#fff" stroke-width="3.5" opacity="${ring}"/>
  <path d="M12 ${50 - lipH / 2} V${r + 4} A${r - 8} ${r - 8} 0 0 1 ${r + 4} 12 H${124 - r} A${r - 8} ${r - 8} 0 0 1 116 ${r + 4} V${50 - lipH / 2} Z" fill="#fff" opacity="${gloss}"/>`];

const outline = (stroke, sw, fill, fillA, a = 1) => [128, 128, `
  <rect x="${sw / 2 + 3}" y="${sw / 2 + 3}" width="${122 - sw}" height="${122 - sw}" rx="26" fill="${fill}" fill-opacity="${fillA}" stroke="${stroke}" stroke-width="${sw}" opacity="${a}"/>`];

const disc = (inner) => [128, 128, `
  <defs><radialGradient id="d" cx=".4" cy=".3" r=".8"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#dfe8f5"/></radialGradient></defs>
  <circle cx="64" cy="66" r="59" fill="#0b1630" opacity=".28"/>
  <circle cx="64" cy="63" r="57" fill="url(#d)"/><circle cx="64" cy="63" r="54" fill="none" stroke="${NAVY}" stroke-width="5"/>${inner}`];

const icon = (body, size = 128) => [size, size, `<g fill="#fff" stroke="#fff" stroke-linejoin="round" stroke-linecap="round" stroke-width="0">${body}</g>`];
const note = '<path d="M50 88V34l50-11v54" fill="none" stroke-width="11"/><ellipse cx="37" cy="90" rx="18" ry="14"/><ellipse cx="87" cy="79" rx="18" ry="14"/>';
const speaker = '<path d="M22 48h20l30-25v82L42 80H22a7 7 0 0 1-7-7V55a7 7 0 0 1 7-7z" stroke-width="5"/>';
const slash = '<path d="M22 20 L108 108" stroke="#22304a" stroke-width="24"/><path d="M22 20 L108 108" stroke="#ff5b6b" stroke-width="13"/>';
const person = (cx, cy, k) => `<g transform="translate(${cx} ${cy}) scale(${k})"><circle cx="0" cy="-19" r="19"/><path d="M-27 40c0-26 10-38 27-38s27 12 27 38a6 6 0 0 1-6 6h-42a6 6 0 0 1-6-6z"/></g>`;
const gear = (() => {
  let d = '';
  for (let i = 0; i < 8; i++) d += `<rect x="54" y="9" width="20" height="28" rx="6" transform="rotate(${i * 45} 64 64)"/>`;
  return d + '<path fill-rule="evenodd" d="M64 26a38 38 0 1 0 0 76 38 38 0 0 0 0-76zm0 22a16 16 0 1 1 0 32 16 16 0 0 1 0-32z"/>';
})();
const star = (cx, cy, R, r, n = 5) => Array.from({ length: n * 2 }, (_, i) => {
  const a = -Math.PI / 2 + i * Math.PI / n, q = i % 2 ? r : R;
  return `${(cx + Math.cos(a) * q).toFixed(1)},${(cy + Math.sin(a) * q).toFixed(1)}`;
}).join(' ');
const crown = (fill, extra = '') => `<path d="M20 96 L12 42 L42 62 L64 24 L86 62 L116 42 L108 96 Z" fill="${fill}" stroke="${fill}" stroke-width="8"/>${extra}`;

const S = {
  // panels
  round: [128, 128, '<rect x="1" y="1" width="126" height="126" rx="38" fill="#fff"/>'],
  ui_card: panel('#5db4ff', '#2f86f6', '#1c5fc4'),
  ui_card_off: panel('#b4c0d1', '#8e9cb2', '#6b7990', { gloss: 0.12, ring: 0.3 }),
  ui_btn_green: panel('#66e07a', '#27b84e', '#178a37'),
  ui_btn_gold: panel('#ffd84d', '#ffa51f', '#d3780a'),
  ui_btn_grey: panel('#8494ad', '#64748f', '#475570', { gloss: 0.12, ring: 0.3 }),
  ui_btn_red: panel('#ff8a8f', '#f0445a', '#bd2740'),
  ui_modal: panel('#ffffff', '#eaf2ff', '#b9cbe6', { gloss: 0, ring: 0, lipH: 10, r: 38 }),
  ui_modal_head: panel('#6aa9ff', '#3f74f2', '#2a50b8'),
  ui_pill: [128, 128, `<rect x="2" y="2" width="124" height="124" rx="44" fill="#fff" opacity=".22"/><rect x="6" y="6" width="116" height="116" rx="41" fill="${NAVY}" opacity=".88"/>
    <path d="M16 52V46A32 32 0 0 1 48 16H80a32 32 0 0 1 32 30v6z" fill="#fff" opacity=".10"/>`],
  ui_badge: [128, 128, `<circle cx="64" cy="67" r="58" fill="#0b1630" opacity=".3"/><circle cx="64" cy="62" r="58" fill="#fff"/>`],
  ui_bar: [128, 128, '<rect x="2" y="2" width="124" height="124" rx="48" fill="#fff"/>'],
  ui_bar_fill: [128, 128, `<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe169"/><stop offset="1" stop-color="#ff9f1f"/></linearGradient></defs>
    <rect x="2" y="2" width="124" height="124" rx="48" fill="url(#g)"/><rect x="26" y="20" width="76" height="26" rx="13" fill="#fff" opacity=".5"/>`],
  // road marks
  slot: outline('#ffffff', 9, '#ffffff', 0.10, 0.92),
  slot_vip: outline('#ffd23e', 11, '#ffc21a', 0.34),
  slot_locked: outline('#5ef08a', 9, '#35d86a', 0.24),
  spot: outline('#ffffff', 7, '#ffffff', 0.16, 0.75),
  // roof signs
  arrow: disc(`<path d="M30 52h32V32a5 5 0 0 1 8.500-3.600l32 31a5 5 0 0 1 0 7.200l-32 31A5 5 0 0 1 62 94V74H30a6 6 0 0 1-6-6V58a6 6 0 0 1 6-6z" fill="${NAVY}"/>`),
  // a bus that turns around after every departure: the way it looks now, and two arrows running round it
  turn: [128, 128, '<circle cx="64" cy="64" r="58" fill="#ffc21f" stroke="' + NAVY + '" stroke-width="5"/>' +
    `<g fill="none" stroke="${NAVY}" stroke-width="7" stroke-linecap="round"><path d="M27 45a42 42 0 0 1 60-16"/><path d="M101 83a42 42 0 0 1-60 16"/></g>` +
    `<path d="M84 17l17 20-24 5z M44 111L27 91l24-5z" fill="${NAVY}" stroke="${NAVY}" stroke-width="3" stroke-linejoin="round"/>` +
    `<path d="M38 57h24V45a4 4 0 0 1 6.800-2.900l21 19a4 4 0 0 1 0 5.800l-21 19A4 4 0 0 1 62 83V71H38a4 4 0 0 1-4-4v-6a4 4 0 0 1 4-4z" fill="${NAVY}"/>`],
  // icons
  icon_plus: icon('<rect x="52" y="18" width="24" height="92" rx="10"/><rect x="18" y="52" width="92" height="24" rx="10"/>'),
  icon_crown: [128, 128, crown('#a85a00') .replace('<path', '<path transform="translate(0 6)"') + crown('#ffd23e', '<circle cx="12" cy="38" r="9" fill="#ffe98f"/><circle cx="64" cy="20" r="10" fill="#ffe98f"/><circle cx="116" cy="38" r="9" fill="#ffe98f"/><rect x="22" y="84" width="84" height="12" rx="6" fill="#ff9f1f"/>')],
  icon_settings: icon(gear),
  icon_sound: icon(speaker + '<g fill="none" stroke-width="10"><path d="M86 46a24 24 0 0 1 0 36"/><path d="M100 30a46 46 0 0 1 0 68"/></g>'),
  icon_mute: icon(speaker + '<path d="M88 50l26 28M114 50L88 78" fill="none" stroke="#ff5b6b" stroke-width="12"/>'),
  icon_music: icon(note),
  icon_music_off: icon(note + slash),
  icon_restart: icon('<path d="M100 64a37 37 0 1 1-13-28" fill="none" stroke-width="14"/><path d="M96 14v32H64z" stroke-width="8"/>'),
  icon_leaderboard: icon('<path d="M38 18h52v26c0 20-11 33-26 33S38 64 38 44z" stroke-width="5"/><path d="M36 28H18c0 18 7 28 21 30M92 28h18c0 18-7 28-21 30" fill="none" stroke-width="9"/><path d="M58 74h12v20H58z"/><rect x="38" y="92" width="52" height="17" rx="6"/>'),
  icon_lock: icon('<path d="M40 60V44a24 24 0 0 1 48 0v16" fill="none" stroke-width="12"/><path fill-rule="evenodd" d="M36 56h56a12 12 0 0 1 12 12v32a12 12 0 0 1-12 12H36a12 12 0 0 1-12-12V68a12 12 0 0 1 12-12zm28 16a9 9 0 0 0-5 16.500V98h10v-9.500A9 9 0 0 0 64 72z"/>'),
  icon_ad: icon('<path fill-rule="evenodd" d="M24 28h80a14 14 0 0 1 14 14v44a14 14 0 0 1-14 14H24a14 14 0 0 1-14-14V42a14 14 0 0 1 14-14zm28 16v40l34-20z" stroke-width="0"/>'),
  icon_person: icon(person(64, 58, 1.18)),
  icon_check: icon('<path d="M24 66l28 28 54-60" fill="none" stroke-width="20"/>'),
  coin: [128, 128, `<defs><radialGradient id="c" cx=".38" cy=".3" r=".8"><stop offset="0" stop-color="#fff0a0"/><stop offset=".55" stop-color="#ffc928"/><stop offset="1" stop-color="#ff9d12"/></radialGradient></defs>
    <circle cx="64" cy="67" r="58" fill="#b85f00"/><circle cx="64" cy="62" r="58" fill="url(#c)"/><circle cx="64" cy="62" r="44" fill="none" stroke="#e08600" stroke-width="6"/><polygon points="${star(64, 63, 30, 14)}" fill="#fff3b8" stroke="#e08600" stroke-width="5" stroke-linejoin="round"/>`],
  hand: [128, 128, `<g stroke="${NAVY}" stroke-width="7" stroke-linejoin="round"><path d="M46 14a11 11 0 0 1 22 0v40l28 6c12 3 17 10 15 22l-5 24c-2 10-9 16-19 16H60c-8 0-13-3-18-9L18 82c-4-6-3-12 2-16s11-3 16 2l10 9z" fill="#ffd9bd"/></g><path d="M52 18v44" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".7"/>`],
  // effects
  ring: [128, 128, '<circle cx="64" cy="64" r="54" fill="none" stroke="#fff" stroke-width="10"/>'],
  spark: [32, 32, '<rect x="3" y="6" width="26" height="20" rx="5" fill="#fff"/>'],
  star: [128, 128, `<polygon points="${star(64, 71, 54, 26)}" fill="#c96a00" stroke="#c96a00" stroke-width="12" stroke-linejoin="round"/><polygon points="${star(64, 66, 54, 26)}" fill="#ffd23e" stroke="#ffb01f" stroke-width="9" stroke-linejoin="round"/><polygon points="${star(60, 60, 28, 14)}" fill="#fff3b0"/>`],
  puff: [64, 64, '<defs><radialGradient id="p"><stop offset="0" stop-color="#fff"/><stop offset=".55" stop-color="#fff" stop-opacity=".85"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><circle cx="32" cy="32" r="31" fill="url(#p)"/>'],
  glow: [128, 128, '<defs><radialGradient id="p"><stop offset="0" stop-color="#fff"/><stop offset=".35" stop-color="#fff" stop-opacity=".5"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><circle cx="64" cy="64" r="63" fill="url(#p)"/>'],
  leaf: [48, 48, '<path d="M6 42C4 18 20 5 43 5c0 24-12 38-31 36z" fill="#fff"/><path d="M6 43 32 16" stroke="#000" stroke-opacity=".22" stroke-width="3" fill="none"/>'],
  petal: [48, 48, '<path d="M24 44C6 32 6 14 18 5l6 7 6-7c12 9 12 27-6 39z" fill="#fff"/>'],
};
const ICONS_3D = ['icon_vip', 'icon_arrange', 'icon_jumble'];

(async () => {
  const only = process.argv.slice(2);
  const browser = await launch({ gpu: false });
  const page = await browser.newPage();
  for (const [name, [w, h, body]] of Object.entries(S)) {
    if (only.length && !only.includes(name)) continue;
    await page.setViewport({ width: w, height: h });
    await page.setContent(`<style>*{margin:0}svg{display:block}</style><svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${body}</svg>`);
    await page.screenshot({ path: path.join(OUT, name + '.png'), omitBackground: true });
  }
  await browser.close();
  const images = [...Object.keys(S), ...ICONS_3D].sort();
  fs.writeFileSync(path.join(__dirname, '../assets/game.atlas'),
    images.map((n) => `images {\n  image: "/assets/images/${n}.png"\n}\n`).join('') + 'margin: 0\nextrude_borders: 2\ninner_padding: 0\n');
  console.log(images.length + ' pictures in the atlas');
})();
