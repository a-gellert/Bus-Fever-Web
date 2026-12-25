# Park & Pop

Web-first parking puzzle for HTML5 portals (Yandex Games first via Playgama Bridge). Tap a vehicle whose way out is clear. It parks at the stop, and passengers of its colour hop in. Keep the stop from filling up with the wrong colours.

- Engine: Defold 1.14, HTML5 (wasm-web), vendored Playgama Bridge v2.5.0 (`bridge/`, MIT), Yandex Games config
- Bundle: about 1.9 MB gzipped / 4.2 MB raw
- Portrait and landscape, mouse and touch
- UI localized in English, Russian, Turkish, German and Spanish (`modules/view/i18n.lua`, auto-detected through Playgama Bridge; `bus.lang` dev override)
- Every campaign level can be finished without boosters (checked by tests)
- Party mechanics: long 16/40-seat buses, two garages, belt stacks, hidden colours, static barriers, switching buses, 8 waiting spots, coins
- Filled buses reverse out of the spot and leave along the road; every bus keeps its own length (no stretching to fit a slot)

## Portal SDK (Playgama Bridge / Yandex Games)

- `bridge/`: Playgama Bridge (`bridge-defold` v2.5.0, MIT) vendored as a local Defold extension — no `Fetch Libraries` / GitHub download needed; HTML5 shell `/bridge/engine_template.html`
- `res/web/playgama-bridge-config.json`: Yandex Games platform settings (`platforms.yandex`, Playgama analytics off on Yandex to keep the bundle free of extra external hosts); it ships next to `index.html` in the bundle
- `modules/platform/ads.lua`: `gameplay_start` / `gameplay_stop`, `game_ready`, level messages, interstitial from level 5 (150 s gap), rewarded ads, pause/audio events
- `modules/platform/save.lua`: progress through `bridge.storage` (cloud saves on Yandex with an authorized player, local fallback off-portal)
- `modules/platform/leaderboards.lua`: Yandex leaderboard `bus` on completed levels (Playgama config id `bus` -> `yandex: "bus"`); the trophy button under the sound button opens the in-game table, guests can sign in from it to submit their score
- `modules/platform/bridge.lua`: lazy loader so pure-Lua tests don't need the Defold dependency
- Locally Playgama Bridge uses its mock platform: no real ads, storage through the browser fallback; `?platform_id=yandex` forces the Yandex adapter for manual debugging when a Yandex SDK is available

## Run

Open `game.project` in the Defold editor and press Build (Ctrl+B).

Dev options (engine `--config=...`; in the browser smoke test as `?arg=--config=...`):

| option | effect |
|---|---|
| `bus.start_level=N` | start at level N |
| `bus.dev_popup=1` | open the Out of Spots popup right away |
| `bus.dev_popup=2` | open the "+1 slot" video offer |
| `bus.dev_leaderboard=1` | show the leaderboard button with demo entries (local testing without Yandex) |
| `bus.autoplay=1` | the game plays itself with the solver plan (smoke tests) |
| `bus.lang=ru` | force UI language: `en`, `ru`, `tr`, `de`, `es` |
| `bus.skip_intro=1` | hide the booster intro popup |
| `bus.intro=jumble` | force a booster intro popup: `vip`, `arrange`, `jumble` |
| `bus.coins=N` | add N coins on level start (screenshots) |

## Tools

```
cd tools && npm install           # once: fengari (Lua in Node) for tests
node tools/run_tests.js           # sim tests: geometry, rules, mechanics, solvable levels, real-time replay, boosters, difficulty
node tools/tune_levels.js 100     # re-pick level seeds against the difficulty targets (minutes)
node tools/gen_placeholders.js    # regenerate sprites
node tools/gen_sounds.js          # regenerate sound effects
node tools/gen_font.js            # rebuild assets/fonts/main.font glyph bank from modules/view/i18n.lua
node tools/web_smoke.js <bundle dir> <out dir>   # headless Chrome (release build): screenshots, console errors, autoplay clears levels
node tools/web_screenshots.js <bundle dir> docs/store/screenshots [langs...]  # 40 localized store screenshots (4 scenes x 2 orientations x 5 languages)
```

HTML5 bundle without the editor (bob ships inside the editor jar):

```
J="C:/Program Files (x86)/Defold/packages"
"$J/jdk-25.0.4.1+1/bin/java.exe" -cp "$J/defold-<sha>.jar" com.dynamo.bob.Bob \
  --root . --platform wasm-web --architectures wasm-web --archive --variant release \
  --bundle-output ../bus-web resolve build bundle
```

The bundle output must be outside `build/`. Upload the folder that holds `index.html` (or a zip of its contents, with `index.html` and `playgama-bridge-config.json` at the root). Test it with `tools/web_smoke.js`: it runs headless, so no window opens on the desktop. Release builds don't print Lua logs to the browser console, so the smoke test mirrors the game's Playgama platform messages from the SDK event bus.

## Docs

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): modules, data flow, decisions
- [docs/RELEASE.md](docs/RELEASE.md): Playgama Bridge / Yandex Games submission checklist and status
- [docs/YANDEX.md](docs/YANDEX.md): Yandex Games store card texts (ru, en, tr, de, es), autofill JSON (`docs/yandex_autofill/`) and localized screenshots (`docs/store/screenshots/`)
- [AGENTS.md](AGENTS.md): rules for coding agents

## Credits

- Font: Nunito Black by the Nunito Project Authors, SIL Open Font License 1.1 (`assets/fonts/LICENSE-Nunito.txt`)
- Sprites and sounds: generated procedurally by `tools/gen_placeholders.js` and `tools/gen_sounds.js`
- UI icons (sound, mute, trophy, restart, lock, video, coin, hand): HyperCasual Game UI pack, cropped and scaled into `assets/images/` (not regenerated by `gen_placeholders.js` / `update_ui_sprites.js`)
- Playgama Bridge v2.5.0: MIT (`bridge/LICENSE`), vendored in `bridge/`
