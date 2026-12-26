// Serves a web bundle on localhost for the headless tools.
const http = require('http');
const fs = require('fs');
const path = require('path');

const MIME = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm', '.json': 'application/json',
  '.png': 'image/png', '.ico': 'image/x-icon', '.css': 'text/css' };

// Release engines do not send Lua print() to the console: repeat the life-cycle messages of the SDK there.
const ECHO = `<script>(function () { var t = setInterval(function () {
  var b = window.bridge || window.playgamaBridge;
  if (!b || typeof b.on !== 'function') return;
  clearInterval(t);
  b.on('platform_message_sent', function (m) { console.log('[sdk] ' + m); });
}, 5); })();</script></body>`;

// append: { 'file.js': 'code added to its end' }
module.exports = function serve(dir, append = {}) {
  dir = path.resolve(dir);
  const server = http.createServer((req, res) => {
    const url = new URL(req.url, 'http://x');
    let file = path.join(dir, decodeURIComponent(url.pathname));
    if (url.pathname === '/') file = path.join(dir, 'index.html');
    if (!file.startsWith(dir) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) { res.writeHead(404); res.end(); return; }
    let body = fs.readFileSync(file);
    if (file.endsWith('index.html')) body = body.toString().replace('</body>', ECHO);
    const extra = append[path.basename(file)];
    if (extra) body = body.toString() + '\n' + extra;
    res.writeHead(200, { 'Content-Type': MIME[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    res.end(body);
  });
  return new Promise((ok) => server.listen(0, '127.0.0.1', () => ok({ port: server.address().port, close: () => server.close() })));
};
