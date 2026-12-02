# Blobfall: Rover Blaster

Package `com.ngstudio.roverblaster`. An original arcade shooter: Zippy's rover blasts bouncing jelly **Gloobs**
that split into smaller ones. 10,000 levels on a Star Route through 8 planets, a boss every 10th level.

**Two layers in one Android app:**
- **Godot 4.7.2** (2D, Compatibility renderer, embedded through the official Godot Android library
  `org.godotengine:godot`) draws only the **battle playground**: the rover, cannons, Gloobs, bullets and effects.
- **Kotlin + Jetpack Compose** draws **every menu** (splash, onboarding, Home with Shop / Garage / Play / Route /
  Quests, Settings, popups) and the battle HUD on top of the playground.

The two talk through `BattleLink` / `BlastBridge` and share one save file (see `docs/REDESIGN_PLAN.md`).

## Content at a glance

| What | Count | Where it is defined |
|---|---|---|
| Cannons | 30, six rarities (Common → Mythic), each with its own mechanic | `tools/gen_catalog.py`, mechanics in `game/core/weapons.gd` |
| Vehicles | 30 (wheels, tracks, skis, walking feet, hover thrusters), each with a perk | `tools/gen_catalog.py` |
| Side weapons | 4 pods / drone that fire beside the rover | `tools/gen_catalog.py`, `game/core/sim.gd` |
| Pets, Supers | 4 pets, 3 Supers | `game/meta/catalog.gd`, `app/.../data/Catalog.kt` |
| Levels | 10,000 validated levels, 8 bosses × tiers | `game/levels/` |
| Audio | 57 sound effects, 5 music loops (synthesized) | `sound/blobsynth.py` |

The Garage shows cannons, vehicles and side weapons as rarity grids with a collection counter, a detail sheet
(stats, BUY / EQUIP / STAR UP) and **TRY** (watch a rewarded ad, play one level with an item you do not own).

## Folders

| Folder | What it is |
|---|---|
| `game/` | The Godot project (the battle playground) |
| `game/core/` | Deterministic battle simulation (`sim.gd`), data-driven cannons (`weapons.gd`), the bot player (`bot.gd`) |
| `game/levels/` | Difficulty curve, starter levels 1–10, the level generator, `level_table.bin` (validated seeds) |
| `game/render/` | Gloob shader, planets/backdrops, sky light (`atmosphere.gd`), rover, effects, battle view |
| `game/ui/` | Battle screen (touch controls, Godot HUD for desktop runs), idle screen |
| `game/meta/` | Economy, upgrades, catalog, missions, achievements, rewards, modes (same rules as the Kotlin port) |
| `game/assets/` | Fonts (OFL), sprites + backdrops (art studio), audio (synthesized), UI textures |
| `game/tools/` | Headless checks: level runner, validator, `edge_test.gd`, `weapon_balance.gd` |
| `app/` | Android host: `MainActivity`, Compose menus (`ui/`), save + game rules port (`data/`), `bridge/`, ads, legal pages |
| `art/` | Godot "photo studio" that renders all sprites, icons, app icon and the HD planet backdrops |
| `sound/` | `blobsynth.py`, which synthesizes every sound effect and music loop |
| `tools/` | Godot export script, catalog generator, asset sync, level validator, UI texture generator |
| `store/` | Icon 512, feature graphic, listing draft |
| `docs/` | Plans, test report, research |

## Build
```bash
./gradlew :app:assembleDebug        # debug: fake rewarded ad (unlock levels, revive, TRY gear)
./gradlew :app:assembleRelease      # release: R8 + test signing with the debug key
./gradlew :app:testDebugUnitTest    # 46 unit tests: save format and game rules checked against Godot
```
Gradle runs `tools/build_game.sh`, which imports and exports the Godot project into the APK assets. Scripts look
for Godot at `.tools/Godot.app` (not in git); set `GODOT=/path/to/Godot` to use another copy. Script check:
`tools/check_scripts.sh`.

## Adding or changing gear
1. Edit the tables in `tools/gen_catalog.py` (id, name, text, rarity, unlock level, price, vehicle perks) and run
   `python3 tools/gen_catalog.py`. It rewrites the gear tables in both `game/meta/catalog.gd` and
   `app/.../data/Catalog.kt`, so the game and the menus always agree.
2. A new cannon mechanic is a row in `Weapons.SPECS` (`game/core/weapons.gd`) plus its projectile look in
   `BattleView.LOOKS` (`game/render/battle_view.gd`).
3. Model it in the art studio (`art/project/cannons*.gd`, `rovers*.gd`, `sides.gd`), then
   `art/snap.sh cannons:<id>` (or `rovers:<id>`, `sides`), `python3 art/pack.py rovers` (or `sides`) and
   `python3 tools/sync_native_assets.py` (copies sprites to the Android resources).
4. Check balance with the bot, then regenerate the Godot fixtures for the Kotlin tests
   (`app/src/test/.../fixtures/godot_scripts/run_all.sh`) and run the unit tests.
```bash
G=.tools/Godot.app/Contents/MacOS/Godot
$G --headless --path game --script res://tools/weapon_balance.gd -- 30 70 1                  # all cannons
$G --headless --path game --script res://tools/weapon_balance.gd -- 30 70 1 rail_gun,inferno # some cannons
$G --headless --path game --script res://tools/weapon_balance.gd -- 30 70 2 sides            # side weapons
$G --headless --path game --script res://tools/edge_test.gd -- 11 70 [cannon]                # no ball ever lost
```

## Levels
```bash
tools/validate_levels.sh            # validates all 10,000 levels on every core (~15–45 min)
```
Writes `game/levels/level_table.bin` and `tools/out/report.md` + `difficulty_chart.png`.
Quick checks: `.tools/Godot.app/Contents/MacOS/Godot --headless --path game --script res://tools/run_level.gd -- 1 10 novice 1.0 20`

## Art, sound, UI textures
```bash
art/snap.sh && python3 art/pack.py   # sprites, icons, app icon, store art (see art/README.md)
python3 tools/sync_native_assets.py  # copy art, fonts and menu sounds into the Android resources
python3 sound/blobsynth.py           # all audio (see sound/README.md)
python3 tools/gen_ui.py              # paper buttons, cards, panels (9-slice)
```

## QA on a device
Launch arguments through `adb` (the debug-only ones are marked):
```bash
adb shell am start -n com.ngstudio.roverblaster/.MainActivity -e args "--super-refill"
```
- `--cannon <id>`, `--rover <id>`, `--side <id>` (debug): battles use that gear without owning it.
- `--super-refill` (debug): the Super recharges at once, for testing the power button.
- Settings → Debug tools (debug builds): +50K coins, +100 gems, bot autoplay.
- Debug builds log `BLOBFALL_FPS` (frame rate, draw calls) and `BLOBFALL_SUPER` (power-button presses) to logcat.

Desktop runs of the playground (Godot HUD, handy for screenshots):
`Godot --path game --resolution 720x1600 -- --qa-screen battle --level 40 --autoplay --cannon tesla_coil --snap out.png --snap-after 6`
(`--mode daily/endless/bossrush`, `--autoplay` lets the bot play).

## Gameplay notes
- Balls that leave the arena sideways come back through the opposite edge (portal flash), so no ball is ever lost.
- The power (Super) button fires on touch-down and never takes the touch: the same finger keeps steering.
- The display refresh rate follows the FPS setting (60 / 90), so frames are evenly paced on 120 Hz phones.

## Unlock rules
* Fresh install: only Level 1 is open (debug and release).
* Debug: tapping a locked level offers **Watch Ad** → fake ad (5 s) → the level unlocks and starts.
* Release: "Finish Level X first" + Play Level X until a real ad SDK is added. TRY in the Garage is hidden until then.

## Adding AdMob later
Write `AdMobGateway : AdGateway` in `app/src/main/java/com/ngstudio/roverblaster/ads/`, return it from `Ads.gateway`
for release, add the Google Mobile Ads SDK + UMP consent, add the INTERNET permission, then update the privacy
policy (`app/src/main/assets/legal/privacy.html`) and the Play Data safety form. No screen changes are needed:
level unlocks, revives and Garage TRY already call the rewarded-ad gateway.

## Release signing
Release builds are signed with the debug key for testing. Create your Play upload key and replace the
`signingConfig` in `app/build.gradle.kts` before publishing. Keep `app/keep-rules.pro` (R8 / Kotlin fix) and
`app/src/main/res/raw/keep.xml` (sprites looked up by name).

## Docs
| File | Content |
|---|---|
| `docs/GAME_PLAN.md` | The original game design |
| `docs/REDESIGN_PLAN.md` | Papercraft Compose menus + Godot playground architecture |
| `docs/UPGRADE_PLAN.md` | Lost-ball fix, power button, graphics upgrade |
| `docs/VEHICLES_WEAPONS_PLAN.md` | Side weapons, smooth playground |
| `docs/GEAR_EXPANSION_PLAN.md` | Market research, 30 cannons, 30 vehicles, collection Garage |
| `docs/TEST_REPORT.md` | Device and tool test results for every pass |
