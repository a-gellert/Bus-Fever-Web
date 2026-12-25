# Release checklist (Playgama Bridge / Yandex Games)

Status 2026-12-21: Playgama Bridge v2.5.0 integrated (Yandex Games first), in-game UI localized (en/ru/tr/de/es), 40 localized store screenshots. Checked headlessly on the release HTML5 bundle; no real-device/Yandex sandbox test yet.

## Done

- [x] Playgama Bridge (`bridge-defold` v2.5.0, vendored in `bridge/` as a local extension, no Fetch Libraries download) through `modules/platform/` only (`ads.lua`, `leaderboards.lua`, `save.lua`, `bridge.lua`), HTML5 shell `/bridge/engine_template.html`, `bundle_resources = /res`
- [x] `res/web/playgama-bridge-config.json` ships next to `index.html`, preconfigured for `platforms.yandex`
- [x] `game_ready` on the first playable frame; `gameplay_start` on the first board tap; `gameplay_stop` on win, on Out of Spots and before every ad; `level_started/completed/failed` messages
- [x] Interstitial only between levels, from level 5; the 150 s gap is given to Bridge and also enforced as a break gate; a rewarded video counts as the break
- [x] Rewarded only on the player's request: "+" bays (with a confirm popup), boosters at 0 stock, rescue options; reward granted only on the `rewarded` state; no ad overlap; ad buttons hidden when the platform reports rewarded unsupported
- [x] Platform pause and audio state events pause the game/mute audio; initial `platform.is_audio_enabled()` checked; player mute persisted
- [x] Progress saved and loaded only through Bridge Storage (`progress` key, async restore before gameplay), old-save validation kept; no `sys.save`/localStorage in game code
- [x] Leaderboard `bus` on completed levels: config maps Playgama id `bus` to Yandex `bus`; score submitted on win (and on startup/open for authorized players); in-game leaderboard modal (trophy button under sound) with top entries, own-row highlight, guest "Sign in" button; hidden when the platform has no leaderboards
- [x] Telemetry through `bridge.analytics.send` (`ads.measure`: level restarted, booster/rescue used, coins earned; life-cycle events via platform messages). On Yandex `sendAnalyticsEvents` is off in the config like in Playgama's sample, so the game makes no external Playgama analytics call there; flip it on if Yandex CSP allows the host
- [x] Zero-friction start: level 1 opens directly, with a tutorial hand on the right bus
- [x] Levels 1–3 can't be lost; levels 1–6 have one free rescue
- [x] Every campaign level is solvable without boosters, also for a fast real-time player (`tests/test_replay.lua`)
- [x] Sawtooth difficulty, tuned per level (casual-player fail rate: breather 7%, rising 13/26/37%, peak 60%)
- [x] Portrait and landscape layouts; 360x640 phone checked
- [x] Party mechanics: up to 8 waiting spots, two garages, belt stacks, hidden colours, static barriers, switching buses, long 16/40-seat buses, limousines
- [x] Filled buses reverse out of the waiting spot, turn onto the road and leave sideways
- [x] One shared bus scale in the waiting row: short buses are not stretched to fill a slot
- [x] Coins for level wins; booster refills, extra spots and "clear spots" for coins or a rewarded video
- [x] Own name, palette, font and UI ("inspired, not imitated")
- [x] In-game UI localized in en, ru, tr, de, es (`modules/view/i18n.lua`, Nunito Black OFL with Cyrillic and Turkish glyphs, auto language via Playgama Bridge / device, `bus.lang` override); 40 localized store screenshots in `docs/store/screenshots/<lang>/` (4 scenes × 1080×1920 and 1920×1080), captured headlessly by `tools/web_screenshots.js`
- [x] Bundle without pthread files: about 1.9 MB gzipped / 4.2 MB raw including the 400 KB Playgama bridge script
- [x] Headless smoke on the release HTML5 build: no console errors, autoplay clears levels (`tools/web_smoke.js` mirrors SDK lifecycle messages)
- [x] Licenses: Nunito Black (OFL, `assets/fonts/LICENSE-Nunito.txt`; Lilita One OFL kept in `assets/fonts/OFL.txt`); Bridge is MIT (`bridge/LICENSE`); UI icons (sound, mute, trophy, restart, lock, video, coin, hand) come from the HyperCasual Game UI pack; all other art and audio generated in-repo

## Before upload

- [ ] Create/link the game in the Yandex Games console (and Playgama developer console if publishing through Playgama). `playgama-bridge-config.json` needs no Yandex app id; keep `useSignedData` false unless server verification is added.
- [ ] Create the Yandex leaderboard in the developer console with technical name `bus`, numeric score, descending order (more completed levels on top); its title/description is shown by Yandex.
- [ ] Test in the Yandex Games sandbox / Playgama Bridge DevTools: LoadingAPI `game_ready` hides the loader, real fullscreen and rewarded ads, reward only after the rewarded state, Yandex pause/audio toggles, cloud save survives a reload, authorized and guest players, leaderboard `bus` setScore/getEntries, guest Sign in flow, own row highlight.
- [ ] Final name: "Park & Pop" is still mentioned in code/docs; the card uses localized "Автобусная лихорадка. Отсортируй пассажиров" / "Bus Fever. Sort the Passengers" etc. Check that it is free on Yandex Games and in the stores.
- [ ] Hand-made 512/628 px icon. `docs/store/thumb_*.png` are gameplay crops that can stand in.
- [ ] Release bundle: `--variant release --architectures wasm-web` (see README). Upload a zip whose root holds `index.html` and `playgama-bridge-config.json` (contents of the `ParkPop` bundle folder, no wrapper folder).
- [ ] Test on a real phone (touch, high-DPI, audio unlock) inside Yandex Games.
- [ ] Player Fit Test, then tune `modules/meta/levels.lua` with real fail rates. Telemetry: `ads.measure` events (level restarted, booster/rescue used, coins earned) and platform life-cycle messages.

## Store material

`docs/store/`: `thumb_628.png`, `thumb_314.png`, `screenshot_portrait.png`, `screenshot_phone.png`, `screenshot_landscape.png`.

Yandex Games localized screenshots: `docs/store/screenshots/<lang>/1080x1920/0{1..4}_*.png` and `.../1920x1080/0{1..4}_*.png` for `de`, `en`, `es`, `ru`, `tr` (4 scenes × 2 orientations per language).
