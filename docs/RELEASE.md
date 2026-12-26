# Release checklist (Playgama Bridge / Yandex Games)

Status 2026-12-26: new look and level shapes, settings, music, win window, 10 store screenshots without text plus 40 localized ones; Playgama Bridge v2.5.0 (Yandex Games first), UI in en/ru/tr/de/es. Checked headlessly on the release HTML5 bundle; no real-device/Yandex sandbox test yet.

## Done

- [x] Playgama Bridge (`bridge-defold` v2.5.0, vendored in `bridge/` as a local extension, no Fetch Libraries download) through `modules/platform/` only (`ads.lua`, `leaderboards.lua`, `save.lua`, `bridge.lua`), HTML5 shell `/web/engine_template.html`, `bundle_resources = /res`
- [x] `res/web/playgama-bridge-config.json` ships next to `index.html`, preconfigured for `platforms.yandex`
- [x] `game_ready` on the first playable frame; `gameplay_start` on the first board tap; `gameplay_stop` on win, on Out of Spots and before every ad; `level_started/completed/failed` messages
- [x] Interstitial only between levels, from level 5; the 150 s gap is given to Bridge and also enforced as a break gate; a rewarded video counts as the break
- [x] Rewarded only on the player's request: "+" bays (with a confirm popup), boosters at 0 stock, rescue options; reward granted only on the `rewarded` state; no ad overlap; ad buttons hidden when the platform reports rewarded unsupported
- [x] Platform pause and audio state events pause the game/mute audio; initial `platform.is_audio_enabled()` checked; music and sound switches persisted
- [x] Progress saved and loaded only through Bridge Storage (`progress` key, async restore before gameplay), old-save validation kept; no `sys.save`/localStorage in game code
- [x] Leaderboard `bus` on completed levels: config maps Playgama id `bus` to Yandex `bus`; score submitted on win (and on startup/open for authorized players); in-game leaderboard modal (trophy button in the header) with top entries, own-row highlight, guest "Sign in" button; hidden when the platform has no leaderboards
- [x] Telemetry through `bridge.analytics.send` (`ads.measure`: level restarted, booster/rescue used, coins earned; life-cycle events via platform messages). On Yandex `sendAnalyticsEvents` is off in the config like in Playgama's sample, so the game makes no external Playgama analytics call there; flip it on if Yandex CSP allows the host
- [x] Zero-friction start: level 1 opens directly, with a tutorial hand on the right bus
- [x] Levels 1–3 can't be lost; levels 1–6 have one free rescue
- [x] Every campaign level is solvable without boosters, also for a fast real-time player (`tests/test_replay.lua`)
- [x] Sawtooth difficulty, tuned per level (casual-player fail rate: breather 2%, rising 11/18/30%, peak 39%). The tuned seeds really ship now: before 2026-12-26 the web build silently played untuned levels
- [x] Portrait and landscape layouts; 360x640 phone checked
- [x] Party mechanics: up to 8 waiting spots, two garages, belt stacks, hidden colours, static barriers, switching buses, long 16/40-seat buses, limousines
- [x] Filled buses reverse out of the waiting spot, turn onto the road and leave sideways
- [x] One shared bus scale in the waiting row: short buses are not stretched to fill a slot
- [x] Coins for level wins; booster refills, extra spots and "clear spots" for coins or a rewarded video
- [x] Own name, palette, font and UI ("inspired, not imitated")
- [x] In-game UI localized in en, ru, tr, de, es (`modules/view/i18n.lua`, Nunito Black OFL with Cyrillic and Turkish glyphs, auto language via Playgama Bridge / device, `bus.lang` override); 40 localized store screenshots in `docs/store/screenshots/<lang>/` (4 scenes × 1080×1920 and 1920×1080), captured headlessly by `tools/web_screenshots.js`
- [x] Bundle without pthread files: about 2.5 MB zipped / 5.0 MB raw including the 400 KB Playgama bridge script
- [x] `yandex.zip` from `python tools/build.py`: paths with forward slashes, `index.html` at the root (the zip before 2026-12-26 had Windows backslashes in its paths)
- [x] A failed download shows a retry button instead of an endless loader
- [x] Shadows switch off by themselves on slow devices
- [x] Headless smoke on the release HTML5 build (`tools/web_smoke.js`): levels from 1 to 120 played to the end, rewarded video watched and refused, leaderboard and sign-in on a fake portal, settings kept after a reload, five languages, eight window sizes, no console errors
- [x] Licenses: Nunito Black (OFL, `assets/fonts/LICENSE-Nunito.txt`; Lilita One OFL kept in `assets/fonts/OFL.txt`); Bridge is MIT (`bridge/LICENSE`); all in-game art, icons, sounds and music are generated in-repo

## Before upload

- [ ] Create/link the game in the Yandex Games console (and Playgama developer console if publishing through Playgama). `playgama-bridge-config.json` needs no Yandex app id; keep `useSignedData` false unless server verification is added.
- [ ] Create the Yandex leaderboard in the developer console with technical name `bus`, numeric score, descending order (more completed levels on top); its title/description is shown by Yandex.
- [ ] Test in the Yandex Games sandbox / Playgama Bridge DevTools: LoadingAPI `game_ready` hides the loader, real fullscreen and rewarded ads, reward only after the rewarded state, Yandex pause/audio toggles, cloud save survives a reload, authorized and guest players, leaderboard `bus` setScore/getEntries, guest Sign in flow, own row highlight.
- [ ] Final name: "Park & Pop" is still mentioned in code/docs; the card uses localized "Автобусная лихорадка. Отсортируй пассажиров" / "Bus Fever. Sort the Passengers" etc. Check that it is free on Yandex Games and in the stores.
- [ ] Upload `yandex.zip` (rebuild with `python tools/build.py` after any change).
- [ ] Test on a real phone (touch, frame rate, audio unlock) inside Yandex Games, and listen to the music and sounds: they were never heard by a person.
- [ ] Player Fit Test, then tune `modules/meta/levels.lua` with real fail rates. Telemetry: `ads.measure` events (level restarted, booster/rescue used, coins earned) and platform life-cycle messages.

## Store material

`docs/store/`: `thumb_628.png`, `thumb_314.png`, `screenshot_portrait.png`, `screenshot_phone.png`, `screenshot_landscape.png`.

Yandex Games screenshots, each set in 1080×1920 and 1920×1080 (`node tools/web_screenshots.js`):

- `docs/store/screenshots/universal/<size>/`: 5 scenes without a letter or a digit, for any language;
- `docs/store/screenshots/<lang>/<size>/`: 4 scenes with the interface in `de`, `en`, `es`, `ru`, `tr`.

`docs/store/cover_800x470.png` and `icon_512.png` go to the Yandex card. They are illustrations made before the new look (`icon_800.png` is the source of the icon); the small pictures listed above are scaled-down new screenshots.
