// The background tune: 16 bars, light and bouncy (marimba, plucked ukulele, soft bass, shaker), made in code.
// Usage: node tools/gen_music.js      needs ffmpeg in PATH; writes assets/sounds/music.ogg, a seamless loop
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');

const SR = 32000, BPM = 108, BEAT = 60 / BPM, BARS = 16;
const N = Math.round(BARS * 4 * BEAT * SR);
const L = new Float64Array(N), R = new Float64Array(N);
let seed = 7;
const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
const hz = (m) => 440 * Math.pow(2, (m - 69) / 12);

// adds a note; the tail wraps round to the start, so the loop has no seam
function add(beat, dur, pan, gain, fn) {
  const s0 = Math.round(beat * BEAT * SR), n = Math.round(dur * SR);
  const l = gain * Math.cos((pan + 1) * Math.PI / 4), r = gain * Math.sin((pan + 1) * Math.PI / 4);
  for (let i = 0; i < n; i++) {
    const v = fn(i / SR, i) * Math.min(1, (n - i) / (0.02 * SR));
    const k = (s0 + i) % N;
    L[k] += v * l; R[k] += v * r;
  }
}
const TAU = Math.PI * 2;
const marimba = (m) => { const f = hz(m); return (t) => (Math.sin(TAU * f * t) * Math.exp(-t * 5.5) + 0.32 * Math.sin(TAU * f * 3.93 * t) * Math.exp(-t * 22) + 0.10 * Math.sin(TAU * f * 9.2 * t) * Math.exp(-t * 55)) * Math.min(1, t / 0.002); };
const bass = (m) => { const f = hz(m); return (t) => (Math.sin(TAU * f * t) + 0.25 * Math.sin(TAU * 2 * f * t) * Math.exp(-t * 6)) * Math.min(1, t / 0.006) * Math.exp(-t * 3.2); };
const flute = (m, d) => { const f = hz(m); return (t) => { const v = 1 + 0.004 * Math.sin(TAU * 5.2 * t) * Math.min(1, t / 0.3); return (Math.sin(TAU * f * v * t) + 0.18 * Math.sin(TAU * 2 * f * v * t)) * Math.min(1, t / 0.05) * Math.min(1, Math.max(0, (d - t) / 0.12)); }; };
function pluck(m) { // Karplus-Strong
  const p = Math.round(SR / hz(m)), b = Array.from({ length: p }, () => rnd() * 2 - 1);
  for (let k = 0; k < 3; k++) for (let i = 0; i < p; i++) b[i] = (b[i] + b[(i + 1) % p]) / 2;
  let i = 0;
  return () => { const v = b[i], j = (i + 1) % p; b[i] = (v + b[j]) * 0.4965; i = j; return v; };
}
const shaker = () => { let y = 0; return (t) => { const x = rnd() * 2 - 1, h = x - y; y = x; return h * Math.min(1, t / 0.008) * Math.exp(-t * 48); }; };
const kick = () => { let ph = 0; return (t) => { ph += (48 + 70 * Math.exp(-t * 40)) / SR; return Math.sin(TAU * ph) * Math.exp(-t * 13); }; };
const snap = () => { let y = 0; return (t) => { const x = rnd() * 2 - 1; y += 0.45 * (x - y); return (x - y) * Math.exp(-t * 42) + 0.3 * Math.sin(TAU * 1900 * t) * Math.exp(-t * 90); }; };

// chords: root for the bass and four strings
const CH = { C: [36, [67, 72, 76, 79]], Am: [33, [69, 72, 76, 81]], F: [29, [69, 72, 77, 81]], G: [31, [67, 71, 74, 79]], Em: [28, [67, 71, 76, 79]], Dm: [26, [69, 74, 77, 81]] };
const PROG = ['C', 'Am', 'F', 'G', 'C', 'Am', 'F', 'G', 'F', 'G', 'Em', 'Am', 'Dm', 'G', 'C', 'G'];
// melody: [beat in the bar, note, length in beats]
const A1 = [[0, 76, .5], [.5, 79, .5], [1.5, 79, .5], [2, 81, .5], [2.5, 79, .5], [3, 76, 1]];
const A2 = [[0, 76, .5], [.5, 81, .5], [1.5, 81, .5], [2, 84, .5], [2.5, 81, .5], [3, 76, 1]];
const A3 = [[0, 77, .5], [.5, 81, .5], [1.5, 81, .5], [2, 79, .5], [2.5, 77, .5], [3, 72, 1]];
const A4 = [[0, 74, .5], [.5, 79, .5], [1.5, 77, .5], [2, 76, .5], [2.5, 74, 1.5]];
const A4b = [[0, 74, .5], [.5, 79, .5], [1.5, 83, .5], [2, 81, .5], [2.5, 79, 1.5]];
const B = [[[0, 81, 1.5], [1.5, 79, .5], [2, 77, 1], [3, 81, 1]], [[0, 79, 1.5], [1.5, 77, .5], [2, 74, 1], [3, 79, 1]], [[0, 76, 1], [1, 79, 1], [2, 83, 1], [3, 79, 1]],
  [[0, 81, 2], [2.5, 76, .5], [3, 79, .5], [3.5, 76, .5]], [[0, 77, 1], [1, 81, 1], [2, 86, 1], [3, 84, 1]], [[0, 83, 1.5], [1.5, 81, .5], [2, 79, 1], [3, 77, 1]], [[0, 76, .5], [.5, 79, .5], [1, 84, 2]], [[1, 79, .5], [1.5, 81, .5], [2, 83, 1], [3, 79, 1]]];
const TUNE = [A1, A2, A3, A4, A1, A2, A3, A4b, ...B];

for (let bar = 0; bar < BARS; bar++) {
  const at = bar * 4, [root, strings] = CH[PROG[bar]];
  add(at, 0.9, 0, 0.34, bass(root + 12)); add(at + 1.5, 0.5, 0, 0.22, bass(root + 24)); add(at + 2, 0.9, 0, 0.30, bass(root + 19)); add(at + 3.5, 0.4, 0, 0.18, bass(root + 24));
  // off-beat strum
  for (const [b, g] of [[0.5, .10], [1, .07], [1.5, .11], [2.5, .10], [3, .07], [3.5, .11]])
    strings.forEach((m, k) => add(at + b + k * 0.018, 0.55, -0.35, g, pluck(m)));
  for (const [b, m, d] of TUNE[bar]) {
    add(at + b, 0.8, 0.25, 0.26, marimba(m));
    if (bar >= 8) add(at + b, d * BEAT + 0.05, 0.1, 0.055, flute(m, d * BEAT + 0.05));
    else if (d <= 0.5) add(at + b + 0.25, 0.4, 0.45, 0.05, marimba(m + 12));
  }
  for (let k = 0; k < 8; k++) add(at + k * 0.5, 0.12, 0.5, k % 2 ? 0.05 : 0.026, shaker());
  add(at, 0.3, 0, 0.30, kick()); add(at + 2, 0.3, 0, 0.26, kick()); if (bar % 2) add(at + 2.5, 0.3, 0, 0.16, kick());
  add(at + 1, 0.15, -0.15, 0.085, snap()); add(at + 3, 0.15, -0.15, 0.085, snap());
}
let peak = 0;
for (let i = 0; i < N; i++) peak = Math.max(peak, Math.abs(L[i]), Math.abs(R[i]));
const data = Buffer.alloc(N * 4);
for (let i = 0; i < N; i++) {
  data.writeInt16LE(Math.round(Math.tanh(L[i] / peak * 1.3) / Math.tanh(1.3) * 0.8 * 32767), i * 4);
  data.writeInt16LE(Math.round(Math.tanh(R[i] / peak * 1.3) / Math.tanh(1.3) * 0.8 * 32767), i * 4 + 2);
}
const raw = path.join(os.tmpdir(), 'bus_music.raw');
fs.writeFileSync(raw, data);
const out = path.join(__dirname, '../assets/sounds/music.ogg');
execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-f', 's16le', '-ar', String(SR), '-ac', '2', '-i', raw, '-c:a', 'libvorbis', '-q:a', '1.5', out]);
fs.unlinkSync(raw);
console.log(`music.ogg: ${(N / SR).toFixed(1)} s, ${(fs.statSync(out).size / 1024).toFixed(0)} KB`);
