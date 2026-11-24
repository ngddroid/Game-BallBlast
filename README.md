# Blobfall: Rover Blaster

Package `com.ngstudio.blobfall`. An original arcade shooter: Zippy's rover blasts bouncing jelly **Gloobs**
that split into smaller ones. 10,000 levels on a Star Route through 8 planets, a boss every 10th level.

The whole game runs in **Godot 4.7.2** (2D, Compatibility renderer), embedded in this Android Studio project
through the official Godot Android library (`org.godotengine:godot`). Kotlin is used only for the host
activity, the themed Terms/Privacy screen, the debug fake-ad screen and haptics.

| Folder | What it is |
|---|---|
| `game/` | The Godot project (everything you see and play) |
| `game/core/` | Deterministic battle simulation (`sim.gd`) and the bot player (`bot.gd`) – also used by the validator |
| `game/levels/` | Difficulty curve, starter levels 1–10, the level generator, `level_table.bin` (validated seeds) |
| `game/render/` | Gloob shader, planets/backdrops, rover, effects, battle view |
| `game/ui/` | UI kit, screens (splash, onboarding, home + 5 tabs, battle, settings), dialogs, HUD |
| `game/meta/` | Economy, upgrades, catalog, missions, achievements, rewards, modes |
| `game/assets/` | Fonts (OFL), sprites + backdrops (art studio), audio (synthesized), UI textures |
| `app/` | Android host: `MainActivity` (Godot), `LegalActivity` (assets/legal/*.html), `FakeAdActivity`, `BlastBridge` |
| `art/` | Godot "photo studio" that renders all sprites, icons, app icon and the HD planet backdrops |
| `sound/blobsynth.py` | Synthesizes all 53 sound effects and 5 music loops |
| `tools/` | Level validator, UI texture generator, Godot export script |
| `store/` | Icon 512, feature graphic, listing draft |
| `docs/` | Game plan, test report, reference research |

## Build
```bash
./gradlew :app:assembleDebug        # debug: fake rewarded ad unlocks any level
./gradlew :app:assembleRelease      # release: R8 + test signing with the debug key
```
Gradle runs `tools/build_game.sh`, which imports and exports the Godot project into the APK assets.

## Levels
```bash
tools/validate_levels.sh            # validates all 10,000 levels on every core (~15–45 min)
```
Writes `game/levels/level_table.bin` and `tools/out/report.md` + `difficulty_chart.png`.
Quick checks: `.tools/Godot.app/Contents/MacOS/Godot --headless --path game --script res://tools/run_level.gd -- 1 10 novice 1.0 20`

## Art, sound, UI textures
```bash
art/snap.sh && python3 art/pack.py  # sprites, icons, app icon, store art (see art/README.md)
python3 sound/blobsynth.py          # all audio
python3 tools/gen_ui.py             # candy buttons, cards, panels (9-slice)
```

## QA on a device
Launch arguments (debug or release) through `adb`:
```bash
adb shell am start -n com.ngstudio.blobfall/.MainActivity -e args "--qa-screen\ battle\ --level\ 40\ --autoplay"
```
`--qa-screen` = splash | onboarding | home (`--tab` shop/garage/play/route/quests) | battle (`--level N`, `--mode`
daily/endless/bossrush) | settings. `--autoplay` lets the bot play. Debug builds log `BLOBFALL_FPS` to logcat.
Desktop screenshots: `Godot --path game --resolution 540x1200 -- --qa-screen home --snap out.png --snap-after 3`.

## Unlock rules
* Fresh install: only Level 1 is open (debug and release).
* Debug: tapping a locked level offers **Watch Ad** → fake ad (5 s) → the level unlocks and starts.
* Release: "Finish Level X first" + Play Level X until a real ad SDK is added.

## Adding AdMob later
Write `AdMobGateway : AdGateway` in `app/src/main/java/com/ngstudio/blobfall/ads/`, return it from `Ads.gateway`
for release, add the Google Mobile Ads SDK + UMP consent, add the INTERNET permission, then update the privacy
policy (`app/src/main/assets/legal/privacy.html`) and the Play Data safety form. No screen changes are needed:
the game already calls `Bridge.show_rewarded(placement, payload)` for level unlocks and revives.

## Release signing
Release builds are signed with the debug key for testing. Create your Play upload key and replace the
`signingConfig` in `app/build.gradle.kts` before publishing. Keep `app/keep-rules.pro` (R8 / Kotlin fix).
