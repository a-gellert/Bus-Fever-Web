// A stand-in portal for browser tests: tools/web_smoke.js appends this file to playgama-bridge.js.
// window.__log records what the game told the portal. With window.__fake it also answers for the portal:
// ads open and close, the leaderboard takes scores, sign-in works.
(function () {
  var log = window.__log = window.__log || [];
  var bind = function (o, k) { var v = o[k]; return typeof v === 'function' ? v.bind(o) : v; };
  var over = function (o, fake) {
    return new Proxy({}, { get: function (_, k) { return k in fake ? (fake[k] && fake[k].get ? fake[k].get() : fake[k]) : bind(o, k); } });
  };
  var wait = function (ms) { return new Promise(function (r) { setTimeout(r, ms); }); };
  function spy() {
    var real = window.bridge, handlers = {};
    var on = function (o) { return function (name, f) { (handlers[name] = handlers[name] || []).push(f); return o.on(name, f); }; };
    var emit = window.__emit = function (name, v) { (handlers[name] || []).forEach(function (f) { f(v); }); };
    var parts = {
      platform: over(real.platform, {
        language: window.__lang || 'ru',
        sendMessage: function (x) { log.push(typeof x === 'string' ? x : JSON.stringify(x)); return Promise.resolve(); },
        on: on(real.platform)
      })
    };
    if (window.__fake) {
      var user = { in: false }, scores = {};
      var show = function (kind, states) {
        log.push('ad:' + kind);
        states.reduce(function (p, s) {
          return p.then(function () { return wait(s === 'opened' ? 60 : 300); }).then(function () { log.push(kind + ':' + s); emit(kind + '_state_changed', s); });
        }, Promise.resolve());
      };
      parts.advertisement = over(real.advertisement, {
        isInterstitialSupported: true, isRewardedSupported: true, on: on(real.advertisement),
        showInterstitial: function () { show('interstitial', ['opened', 'closed']); },
        showRewarded: function () { show('rewarded', window.__adFail ? ['opened', 'closed'] : ['opened', 'rewarded', 'closed']); }
      });
      parts.leaderboards = over(real.leaderboards, {
        type: 'in_game',
        setScore: function (id, v) { scores[id] = v; log.push('score:' + id + ':' + v); return Promise.resolve(); },
        getEntries: function (id) {
          if (window.__boardFail) return Promise.reject(new Error('no net'));
          var names = ['Марина К.', 'dragon_77', 'Олег', 'Ayşe', 'João', 'очень-длинное-имя-игрока-2009', 'Света', 'Mr. Pink', '', 'Тимур'];
          var rows = names.map(function (n, i) { return { id: 'p' + i, name: n, score: 140 - i * 9, rank: i + 1 }; });
          if (scores[id] && user.in) rows[7] = { id: 'me', name: 'Я', score: scores[id], rank: 57 };
          return Promise.resolve(rows);
        }
      });
      parts.player = over(real.player, {
        isAuthorizationSupported: true, id: 'me',
        authorize: function () { user.in = true; log.push('authorize'); return Promise.resolve(); },
        isAuthorized: { get: function () { return user.in; } }
      });
    }
    window.bridge = new Proxy(real, {
      set: function (t, k, v) { t[k] = v; return true; },
      get: function (t, k) { return parts[k] || bind(t, k); }
    });
  }
  var init = window.bridge.initialize.bind(window.bridge);
  window.bridge.initialize = function () { return init.apply(null, arguments).then(function (r) { spy(); return r; }); };
})();
