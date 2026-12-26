# Park & Pop

Web-first parking puzzle for HTML5 portals (Yandex Games first via Playgama Bridge). Tap a vehicle whose way out is clear. It parks at the stop, and passengers of its colour hop in. Keep the stop from filling up with the wrong colours.

- Engine: Defold 1.14, HTML5 (wasm-web), vendored Playgama Bridge v2.5.0 (`bridge/`, MIT), Yandex Games config
- Bundle: about 2.5 MB zipped / 5.0 MB raw
- 24 parking shapes, 13 queue walkways, 8 places that change every 5 levels, 200 tuned levels (then the last lap repeats)
- Portrait and landscape, mouse and touch
- UI localized in English, Russian, Turkish, German and Spanish (`modules/view/i18n.lua`, auto-detected through Playgama Bridge; `bus.lang` dev override)
- Every campaign level can be finished without boosters (checked by tests)
- Party mechanics: long 16/40-seat buses, two garages, belt stacks, hidden colours, static barriers, switching buses that turn around, 8 waiting spots, coins
- Filled buses reverse out of the spot and leave along the road; every bus keeps its own length (no stretching to fit a slot)

## Portal SDK (Playgama Bridge / Yandex Games)

- `bridge/`: Playgama Bridge (`bridge-defold` v2.5.0, MIT) vendored as a local Defold extension — no `Fetch Libraries` / GitHub download needed; HTML5 shell `/web/engine_template.html` (own loader, a retry button when a file did not download)
- `res/web/playgama-bridge-config.json`: Yandex Games platform settings (`platforms.yandex`, Playgama analytics off on Yandex to keep the bundle free of extra external hosts); it ships next to `index.html` in the bundle
- `modules/platform/ads.lua`: `gameplay_start` / `gameplay_stop`, `game_ready`, level messages, interstitial from level 5 (150 s gap), rewarded ads, pause/audio events
- `modules/platform/save.lua`: progress through `bridge.storage` (cloud saves on Yandex with an authorized player, local fallback off-portal)
- `modules/platform/leaderboards.lua`: Yandex leaderboard `bus` on completed levels (Playgama config id `bus` -> `yandex: "bus"`); the trophy button in the header opens the in-game table, guests can sign in from it to submit their score
- `modules/platform/bridge.lua`: lazy loader so pure-Lua tests don't need the Defold dependency
- Locally Playgama Bridge uses its mock platform: no real ads, storage through the browser fallback; `?platform_id=yandex` forces the Yandex adapter for manual debugging when a Yandex SDK is available

## Run

Open `game.project` in the Defold editor and press Build (Ctrl+B).

Dev options (engine `--config=...`; in the browser on localhost as `?arg=--config=...`):

| option | effect |
|---|---|
| `bus.start_level=N` | start at level N |
| `bus.dev_popup=1` | open the Out of Spots popup right away |
| `bus.dev_popup=2` | open the "+1 slot" video offer; `3` the win window, `4` the settings |
| `bus.theme=beach` | place: `park`, `beach`, `autumn`, `sakura`, `desert`, `winter`, `candy`, `night` |
| `bus.shape=heart` | queue walkway (`modules/view/path_loop.lua`) |
| `bus.photo=1` | store pictures: no letters or digits on the screen |
| `bus.fingerprint=200` | puts the fingerprints of levels 1..200 into `window.__levels` (must match `tools/level_hash.lua`) |
| `bus.dev_leaderboard=1` | show the leaderboard button with demo entries (local testing without Yandex) |
| `bus.autoplay=1` | the game plays itself with the solver plan (smoke tests) |
| `bus.lang=ru` | force UI language: `en`, `ru`, `tr`, `de`, `es` |
| `bus.skip_intro=1` | hide the booster intro popup |
| `bus.intro=jumble` | force a booster intro popup: `vip`, `arrange`, `jumble` |
| `bus.coins=N` | add N coins on level start (screenshots) |

## Tools

```
cd tools && npm install            # once: puppeteer-core (headless browser), fengari (Lua in Node)
node tools/run_tests.js            # all tests, about a second. LuaJIT when it is found (LUAJIT=path), otherwise fengari
node tools/tune_levels.js          # re-pick the seeds of 200 levels against the difficulty targets (about 10 s)
node tools/preview_lots.js out.png # picture of all parking shapes or levels

python tools/build.py              # release: wasm-web/ParkPop, wasm-web/ParkPop.zip, yandex.zip
python tools/build.py --debug      # dist/debug: Lua errors and print() reach the browser console

node tools/web_smoke.js <bundle dir> <out dir>          # headless: levels played to the end, ads, leaderboard, settings, languages, a failed download
node tools/web_shots.js <bundle dir> <out dir> "name|540x960@2|start_level=3,theme=beach|wait 2; shot"  # any scene
node tools/web_screenshots.js <bundle dir> docs/store/screenshots   # store pictures: 5 without text + 4 per language, both sizes; --burst=5 takes several moments to choose from
```

Assets are made by scripts, nothing is drawn by hand:

| what | how |
|---|---|
| 3D models (`assets/models`) | `blender --background --factory-startup --python tools/blender/gen_models.py` (Blender 5) |
| booster icons | the same with `tools/blender/gen_icons.py` |
| UI pictures and `assets/game.atlas` | `node tools/gen_sprites.js` |
| model prefabs and factories | `node tools/gen_entities.js` |
| sounds, music | `node tools/gen_sounds.js`, `node tools/gen_music.js` (needs ffmpeg) |
| font glyphs | `node tools/gen_font.js` after any change of the texts |

`gen_placeholders.js`, `update_ground_sprites.js` and `update_ui_sprites.js` belong to the old flat look and would overwrite the new pictures: do not run them.

`yandex.zip` has `index.html` and `playgama-bridge-config.json` at its root: upload it as it is. Everything in the browser tests is headless, no window opens on the desktop.

## Docs

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): modules, data flow, decisions
- [docs/RELEASE.md](docs/RELEASE.md): Playgama Bridge / Yandex Games submission checklist and status
- [docs/YANDEX.md](docs/YANDEX.md): Yandex Games store card texts (ru, en, tr, de, es), autofill JSON (`docs/yandex_autofill/`) and localized screenshots (`docs/store/screenshots/`)
- [AGENTS.md](AGENTS.md): rules for coding agents

## Credits

- Font: Nunito Black by the Nunito Project Authors, SIL Open Font License 1.1 (`assets/fonts/LICENSE-Nunito.txt`)
- Models, pictures, icons, sounds and music: generated by the scripts in `tools/`
- Playgama Bridge v2.5.0: MIT (`bridge/LICENSE`), vendored in `bridge/`
