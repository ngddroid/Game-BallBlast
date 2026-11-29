# Blobfall upgrade plan — graphics, wrap fix, power button, new cannons (28 Nov 2026)

One plan for the whole job. Round 1 builds everything below; Round 2 tests it on the Samsung phone and polishes
the game and its UI. Every item lists **what**, **where** and **done when**.

## Ground rules

* Godot draws the playground (`game/`); Kotlin/Compose draws every menu and the battle HUD (`app/`).
* The simulation (`game/core/sim.gd`) is deterministic and shared with the level validator. Changes to it must
  keep the 10,000 validated levels winnable: the blaster's behaviour and all ball physics inside the arena stay
  exactly as they are. New weapons are balanced against the blaster's damage per second.
* Device testing happens **only on the Samsung phone**. Other attached phones are left alone.
  During device sessions a harmless tap is sent every 15 minutes, because the phone sleeps after 20.
  The phone's volume is muted while testing; the game's sounds stay in the code.
* Performance budget: 60 FPS in battle on a mid-range phone, draw calls ≤ 200.

---

## Round 1

### 1. Balls that leave the screen and never return

**Root cause (found in `sim.gd`).** Balls that roll in from the side are flagged `entering` until they are fully
inside; while that flag is set the wall bounce is skipped. If the rover is parked near the edge, the ball lands on
it while still half outside and the rover bump flips its direction *outward*. The ball then flies away forever:
it never becomes visible again and the level cannot finish because a live ball is still "on the field".
The same can happen when the twin-link goo pulls an entering ball backwards.

**Fix.**
1. A rover bump never pushes a ball that is still entering back out; it keeps its inward direction.
2. **Portal edges** (the behaviour the owner asked for): any ball that goes fully past the left edge comes back
   in from the right edge with the same speed, and the other way round. Inside the arena the walls still bounce
   as before, so normal play and the validated levels are unchanged; the portal only catches balls that would
   otherwise be lost.
3. Safety net: a ball that stays outside the arena for more than 1.5 s for any reason is brought back in through
   the opposite edge.
4. The renderer snaps (no smear across the screen) and shows a small portal flash at both edges when a ball
   wraps. The same snap fixes levels with the "wrap" modifier.

**Done when:** a headless test that parks the rover at each edge during side spawns never loses a ball; level
validator spot checks still pass; the wrap is visible as a portal flash on screen.

### 2. Power (Super) button

**Problems.** The button is 74 dp, sits in the bottom-right area where the thumb steers, and it *eats* the touch:
reaching for it means lifting the steering finger, so the cannon stops and the rover stands still — the player
gets hit ("out"). It also sits above the bottom 200 dp gesture-safe band, so a touch near the right edge can trigger
Android's back gesture and pause the game.

**Fix (Compose HUD + MainActivity).**
1. Smaller button: 56 dp visual (ring + bolt icon), placed in the ground strip at the bottom-right, inset from the
   edge, fully inside the gesture-excluded band.
2. **Touch never lost:** the button no longer consumes touches. `MainActivity.dispatchTouchEvent` checks every
   finger-down (first or second finger) against the button's bounds (72 dp hit circle); when the Super is
   charged it fires instantly on touch-down. The same touch still reaches Godot, so the rover keeps steering
   and firing with that finger.
3. A second finger can tap the button while the first one steers.
4. The Godot fallback button (desktop builds) gets the same size and pass-through behaviour.

**Done when:** on the Samsung, tapping the button while steering fires the Super and the rover keeps moving and
shooting; tapping it as the only finger fires the Super and starts steering; no back gesture or pause.

### 3. New cannons (4 new, 9 in total)

| Cannon | Unlock | Price | Behaviour | Look |
|---|---|---|---|---|
| **Gatling Buzz** `gatling` | Lv 30 | 5,000 | 2.4× fire rate, 0.45× damage, slight random spread | Six-barrel rotary gun; tiny hot tracers |
| **Tesla Coil** `tesla_coil` | Lv 55 | 14,000 | Lightning auto-aims at the nearest Gloob above the rover and chains to 2 more (55 %, 30 %) | Copper coil tower with a glowing orb; jagged animated lightning |
| **Plasma Orb** `plasma_orb` | Lv 90 | 32,000 | Slow, big orbs that pierce up to 3 Gloobs; damage grows with streams | Bell-mouth emitter; swirling violet orbs with sparkle trail |
| **Frost Shard** `frost_shard` | Lv 160 | 90,000 | Ice bolts; every hit chills the Gloob (moves at 55 % speed for 1 s) | Ice-crystal barrel; cyan shards, frosty tint on chilled Gloobs |

Balance: single-target damage per second is 0.85–1.1× the blaster at the same upgrades; the strengths are crowds
(Tesla, Plasma) or control (Frost). Star upgrades work for all cannons.

Work items:
* `sim.gd`: volley code for the four weapons, bullet kinds 4 (tracer), 5 (plasma), 6 (frost), lightning zaps
  (hit-scan with a `zap` event carrying the chain points), per-ball chill timer.
* `battle_view.gd` / `rover_node.gd`: bullet visuals, lightning layer, chilled tint, weapon-coloured muzzle flash,
  spinning gatling barrel shine.
* Sounds: four new shot sounds synthesized in `sound/blobsynth.py`; quiet, rate-limited shot sounds for every
  cannon. (Device tests run with the phone muted; no sound is removed from the game.)

* Art: four new cannons modelled in `art/project/cannons.gd`, rendered with `art/snap.sh cannons`, packed with
  `art/pack.py rovers` (updates every rover's cannon scale), copied to Android with
  `tools/sync_native_assets.py`.
* Catalog in both `game/meta/catalog.gd` and `app/.../data/Catalog.kt` (same order, sorted by unlock level);
  Kotlin unit tests and Godot fixtures regenerated if they change.

### 4. Higher quality graphics (playground)

Cheap, batch-friendly upgrades only (no full-screen post-processing on phones):
1. **Gloob shader v2:** Fresnel rim light, softer wrap lighting, warm bounce light from the ground, a sharper
   crescent gloss with a second sparkle, inner core glow (subsurface look), slow caustic shimmer and a smoother
   outline. Same parameters, so nothing else changes.
2. **Bullets:** additive glow halo under every projectile; brighter cores; weapon-specific colours.
3. **Atmosphere:** drifting light motes, soft sun rays in the sky and a gentle vignette; fever adds a rainbow edge.
4. **Explosions:** extra glossy jelly droplets, a bright core flash and a shock ring for big pops.
5. **Rover:** soft under-glow, Super-ready glow on the cannon, weapon-tinted muzzle flash.
6. Quality "low" setting keeps the cheaper path for weak phones.

**Done when:** side-by-side desktop screenshots look clearly richer, and the Samsung holds 60 FPS in battle.

---

## Round 2 — polish (after the Samsung test)

1. Run the game on the Samsung: fresh battle, boss level, each new cannon (debug unlock), Super button with one and
   two fingers, back gesture near the edges, long play session (keep-awake tap every 15 min).
2. Fix everything found: HUD placement for the Samsung's aspect ratio and camera cut-out, text clipping, touch
   targets, frame drops.
3. UI polish: Garage cannon cards and preview for the new cannons, stats line per cannon, consistent spacing,
   readable result panels, button press feedback.
4. Final pass: script check (`tools/check_scripts.sh`), Kotlin unit tests, release build, short test report in
   `docs/TEST_REPORT.md`.

## Verification checklist
- [x] Wrap: original code lost balls in 48 of 120 edge-parking runs (levels 11-70); after the fix 0 lost in 510 runs
      across levels 11-6020 and all new cannons (`game/tools/edge_test.gd`); portal flash on screen
- [x] Second cause found and fixed: comets (diagonal balls from the top) bounced off the rover flew away for good;
      they now burst on the rover
- [x] Bot results for levels 11-60 identical to the original simulation (validated levels unchanged)
- [x] 4 new cannons: sprites rendered, in battle and Garage, prices/levels identical in Godot and Kotlin
- [x] Balance (bot, levels 30-70): all 9 cannons win 82/82, average clear 16.5-19.6 s (`game/tools/weapon_balance.gd`)
- [x] Graphics upgrade on the Samsung: 60 FPS in battle, up to ~126 draw calls
- [x] `tools/check_scripts.sh` clean, 46/46 Kotlin tests (fixtures regenerated), debug + release build
- [ ] Super button on the Samsung: press with one and two fingers (debug log `adb logcat -s BLOBFALL_SUPER godot`)
- [ ] Round 2 screen-by-screen UI pass on the Samsung with the latest build
