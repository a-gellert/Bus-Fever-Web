# Architecture

Web-first parking puzzle with a passenger loop. Defold 1.14, HTML5, Playgama Bridge (Yandex Games first). Target build size 3–5 MB.

## Layers

```
modules/
  config.lua            all tuning knobs (sizes, capacities, timings, booster unlocks, ads)
  sim/                  PURE Lua: no Defold API, deterministic, runs in tests
    geometry.lua        OBB, SAT overlap, exit sweep (first_hit) — no Box2D, no grid
    rules.lua           discrete rules + state: lot, garages, barriers, hidden, bays, queue, win/stuck
    sim.lua             real-time driver: tap, timers, boarding pace, events for the view
    boosters.lua        VIP, Arrange, Jumble, "+" bay unlock (effects only)
    templates.lua       24 lot shapes: grid, rings, herringbone, heart, star, spiral, clover, carpark ...
    level_gen.lua       lot size that fits the shape -> reverse disassembly -> colours/queue (solvable by construction)
    solver.lua          bounded DFS over rules (tests, Jumble guard) + casual-player model (tuning)
    rng.lua             seeded RNG, same sequence in every engine (float state)
  meta/
    levels.lua          level n -> generator params on a sawtooth curve; HANDMADE overrides
    level_seeds.lua     per-level seed offsets picked by tools/tune_levels.js (generated)
    fingerprint.lua     one number per level: the browser and the tuner must agree on it
    progress.lua        level, booster stock, tutorial flag (the only owner of save data; validates old saves)
  platform/
    bridge.lua          lazy loader for the vendored Playgama Bridge extension (`bridge/`)
    ads.lua             Playgama Bridge wrapper: game_ready, gameplay start/stop, level messages,
                        interstitial gate, rewarded state machine, pause/audio events; no-op off-portal
    leaderboards.lua    Playgama Bridge leaderboards: Yandex id "bus" = completed levels; auth + submit + fetch
    save.lua            Bridge Storage (key "progress"), async load; validated by meta/progress.lua
  view/                 Defold-side presentation, no rules
    layout.lua          portrait/landscape zones projected onto the ground, lot->pixel transform (pure math)
    themes.lua          8 places: colours, light, props, what drifts in the air; one place = 5 levels
    path_loop.lua       13 walkway shapes for the queue, path by arc length, clearance check (pure math)
    ribbon.lua          walkway mesh (paving, kerb) built along the path
    decor.lua           where props stand: away from roads, walkway and buttons (pure math)
    ambient.lua         leaves, petals, snow, fireflies
    route.lua           driving route lot -> road ring -> bay, local corner fillets (pure math, tested)
    board_view.lua      ground, roads, lot, spots, garages, barriers, props, vehicles; sim events -> animations; picking
    queue_view.lua      passenger crowd on the walkway, three abreast; slides on boarding; a sign with the number left
    hud.lua             header (settings, leaderboard, level with progress, coins, restart), booster buttons, modal popups,
                        in-game leaderboard table, tutorial hand, win banner
    i18n.lua            UI strings en/ru/tr/de/es; language from Playgama platform / device, dev `bus.lang` override
    tile.lua            tile prefabs: 9-slice panels, images, text (one object type for UI)
    juice.lua           squash, lurch, shake, pop, flash, pulse, confetti
    audio.lua           named sounds (only registered names play)
    palette.lua         colour ids -> tints (own palette)
entities/
  level/level.script    the ONLY flow script: input, start/restart/advance, boosters, ads
  bus/                  bus_<size>.collection = root + body (mesh, roof arrow) + badge; no script
  passenger/, prop/     model prefabs (written by tools/gen_entities.js)
  ground/               the ground quad and the walkway mesh
  tile/, panel/, overlay/, hud/  sprite prefabs (tile = image + label, panel = 9-slice + label)
  audio/audio.go        sound components (assets/sounds)
main/
  main.collection       /level controller + /audio
  render/               world units = window pixels, tilted camera; ground -> walkway -> flat shadows (stencil) -> models -> overlay -> HUD
assets/                 game.atlas + images (tools/gen_sprites.js), models (tools/blender/), materials (toy, toy_shadow, ground, ribbon), sounds (tools/gen_sounds.js, gen_music.js), fonts (Nunito Black, OFL; glyph bank via tools/gen_font.js)
tests/                  headless Lua tests (node tools/run_tests.js)
```

## Data flow

```
input -> level.script -> sim:tap / sim:use_* -> rules (state change)
                               |
              sim:update(dt) -> events {drive, blocked, board, full, depart, reveal, spawn, won, stuck ...}
                               |
          board_view / queue_view / hud animate events; nothing in the view decides rules
```

- The sim owns time (drive, board rate, depart). Views only animate towards sim state.
- Vehicles and passengers have no scripts and no `update()`; one controller moves everything.
- No `msg.post` between game parts: direct Lua calls into modules.
- Level data is plain tables (see the header of `rules.lua`), so hand-made levels and generated ones are the same thing.

## Key decisions

| Decision | Why |
|---|---|
| OBB + SAT exit sweep instead of a grid | 45°, rings and spirals need free angles; ~100 lines, no physics |
| Discrete `rules` + timed `sim` | solver and tests reuse the exact game rules |
| Boarding priority = tap order | a fast player and the instant solver get the same result (no timing-dependent dead ends) |
| Seeds tuned offline | each level picks the seed whose casual-player fail rate is closest to its sawtooth target |
| Solvable by construction | exit order from reverse disassembly; queue mixes at most `window` vehicles, neighbours in a window never share a colour; `window` <= open bays |
| Initial facings retried, never flipped mid-run | a switching bus's start angle must not depend on disassembly history |
| One scale for every bus in the waiting row | short buses stay short; the longest bus in the level sets `bay_unit`, no per-size stretching |
| Reverse out, then sideways | a full bus backs out of its spot, turns onto the road under the pier and leaves sideways (it never drives through the passenger loop) |
| Open walkways, capped at the pool | a closed ring compresses the inner lanes and folds distant passengers onto the head; an open path plus a fixed pool of figures keeps the far tail out of sight |
| Every walkway is scaled until it clears itself | shapes can be added as a few points; `tests/test_path.lua` checks both orientations |
| Switching buses turn by 180° | a quarter turn put them on top of their neighbours |
| Tint and gloss per instance | one material draws all vehicles, people and props in a few instanced draw calls |
| Flat stencil shadows | as cheap as drawing the models twice; `level.script` turns them off when the frame rate stays below 34 |
| Long buses and belt garages | l/xl carry 16/40; some late garages show their stack on a conveyor belt (same chained rules, readable visually) |
| Coins + rewarded ads | level wins pay coins; booster refills, extra spots and "clear spots" can be bought or earned with a video; rewarded-only buttons hide when the portal doesn't support rewarded ads |
| Playgama Bridge (Yandex Games) | one wrapper for ads, lifecycle, pause/audio and cloud saves; async storage restores progress before the first playable frame, then `game_ready`; Yandex config keeps extra external hosts off |
| Yandex leaderboard "bus" | score = completed levels (`progress.level() - 1`), submitted on win/startup/open; own in-game table because Yandex leaderboards are `in_game`; guests read the table and can sign in from it |
| World-space HUD (not GUI) for now | one coordinate system, no dependency; swap to Druid inside `view/hud.lua` only |
| Own render script | exact pixel mapping for any window size and orientation |
| Seeded `rng.lua` | the same level everywhere: in tests, in the browser, after a restart |

## Rules for changes

- `modules/sim/*` must stay pure: no `go`, `msg`, `vmath`, `sys`. Lua 5.1 subset (no `//`, no `goto`, no bit ops).
- Portal SDK calls live only in `modules/platform/` (`ads.lua`, `leaderboards.lua`, `save.lua`); views and sim never touch `bridge.*`. Bundle ships `res/web/playgama-bridge-config.json` and `/web/engine_template.html`.
- Tuning goes into `config.lua` or `meta/levels.lua`, never into views.
- New booster or vehicle feature: rules/boosters first, an event for the view, then a test if it can silently break solvability.
- Switching buses turn around inside `rules.send`; the generator and solver must use the same turn, and a turner's initial angle is never changed mid-disassembly.
- Tests only for logic that breaks silently: geometry, rules, solvability, real-time replay, boosters, difficulty, barriers/turners, screen zones, walkways.
- After any change to rules, templates, generator or the curve: `node tools/tune_levels.js`, then the tests.

## Commands

See [README](../README.md#tools).

## Roadmap mapped to modules

| Sprint days | Work | Where |
|---|---|---|
| 1–3 lot core | OBB exits, tap, drive to bay, blocked lurch + honk | geometry, rules, sim, board_view, juice |
| 4–6 loop and boarding | path, crowd slide, machine-gun boarding, depart, Out of Spots, instant restart | path_loop, queue_view, sim, hud |
| 7–9 content and boosters | VIP/Arrange/Jumble, "+" bays, garages, hidden, 30 shaped levels | boosters, templates, level_gen, levels |
| 10–12 web polish and SDK | landscape, juice and sounds, portal SDK, first player test | layout, audio, platform/ads, platform/save |
| 13+ party update | reverse departures, one bus scale, long buses, barriers, switching buses, belt stacks, coins | board_view, rules, level_gen, levels, progress |

Status 2026-12-26: new look (3D models, 8 places), 24 parking shapes, 13 walkways, settings, music, win window; 200 levels tuned (casual fail rate: breather 2%, rising 11/18/30%, peak 39%). Waiting for a real-device pass. See RELEASE.md.

## Open decisions (for the director)

- Final name (working title "Park & Pop") and a hand-made store icon.
- HUD: keep world-space or move to Druid GUI.
