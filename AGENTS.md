# Agent rules

Read [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) before changing code.

1. **Target**: HTML5 portals (Yandex Games first via Playgama Bridge), Defold 1.14, build 3–5 MB, portrait and landscape.
2. **No physics components.** Collisions are OBB math in `modules/sim/geometry.lua`.
3. **`modules/sim/` is pure Lua**: no Defold API, deterministic (`rng.lua`), Lua 5.1 subset. It must run in `node tools/run_tests.js`.
4. **One flow script**: `entities/level/level.script`. Prefabs (bus, passenger, tile) have no scripts.
5. **Views never decide rules**: they animate sim events. Legality lives in `rules.lua`.
6. **Every campaign level is solvable without boosters, also for a fast real-time player.** `tests/test_level_gen.lua` and `tests/test_replay.lua` check it. After any change to rules, templates, generator or the curve, re-run `node tools/tune_levels.js` and then all tests. The builder packs only modules it sees in a plain `require("...")`: never load game data through `pcall(require, ...)` (the tuned seeds were once missing from every web build because of that; `same-levels` in the smoke test guards it).
7. **Portal SDK only through `modules/platform/`**: vendored Playgama Bridge (`bridge/`, v2.5.0, MIT) in `ads.lua`, `leaderboards.lua` and `save.lua`, lazily loaded in `bridge.lua`; template `/web/engine_template.html` and `res/web/playgama-bridge-config.json` ship with the bundle; no Fetch Libraries network dependency. `game_ready` on the first playable frame, `gameplay_start` on the first input, `gameplay_stop` on level end and before ads; interstitials from level 5, at most once per 150 s; rewarded for "+" bays, boosters, rescue; Yandex leaderboard `bus` = completed levels. Respect platform pause/audio events and save/load only through Bridge Storage.
8. **Tuning in data**: `modules/config.lua`, `modules/meta/levels.lua`.
9. **Own identity**: no names, icons, UI or palette copied from the reference game.
10. **Test without opening windows.** Never start `dmengine.exe` (or any game window) on the developer's desktop. Use `node tools/run_tests.js` for logic and `node tools/web_smoke.js` (headless Edge or Chrome on an HTML5 bundle from `python tools/build.py`) for the real game: screenshots, console errors, `bus.autoplay=1` playthroughs.
11. **Finish = commit + push.** When a task is done and the tests pass, commit and push to the main branch (`master` on `origin`, the repository's default branch). Don't leave finished work uncommitted.
