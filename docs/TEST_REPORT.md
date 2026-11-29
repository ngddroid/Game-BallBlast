# Blobfall test report (22 Nov 2026)

Devices: **Realme RMX5313** (Android 16, Unisoc UMS9230E, Mali-G57, 6 GB, 720×1600, 90 Hz) over USB, and the
**Android 17 (API 37) emulator** (Medium Phone). Desktop checks with Godot 4.7.2 (headless + screenshot mode).

## Levels
| Check | Result |
|---|---|
| Levels 1–10, Novice bot, zero upgrades, 60 seeds each | **600 / 600 wins** (L1–3 cannot be lost; L4–10 have one auto-revive) |
| Levels 11–10,000, Standard bot at the expected upgrades (≥4/5 wins, bosses ≥3/5), +25% power must win | **9,990 / 9,990 pass** (1,025 needed a re-rolled seed); details in `docs/validation/report.md` |
| Layout uniqueness (`game/tools/uniq.gd`) | **10,000 unique, 0 duplicates** |
| Measured struggle (Novice bot win %) | 66% at levels 11–510, falling to about 4% at the top end (chart: `docs/validation/difficulty_chart.png`) |
| Design difficulty: every row of 10 harder on average than the previous row | yes, all 1,000 rows |

## Flows verified on the Realme
| Flow | Result |
|---|---|
| Clean install → system splash → animated splash → onboarding (4 pages, **no skip**) → Level 1 | ✅ |
| Level 1 played by dragging (touch motion events): drag moves the rover, hold fires, lifting pauses | ✅ |
| Win panel (stars Clear/Flawless/Speedy, coin count-up, NEXT/REPLAY/HOME) | ✅ |
| Revive offer → NO THANKS → lose panel (progress ring, upgrade tip, RETRY/HOME) | ✅ |
| Home tabs SHOP / GARAGE / PLAY / ROUTE / QUESTS | ✅ all at 60 FPS |
| Settings → Terms of Use / Privacy Policy (themed HTML from assets, back returns) | ✅ |
| System back: Settings → Home; battle → Pause; Pause → Resume; Home → app to background | ✅ (release build) |
| **Debug**: tap a locked level → Watch Ad → fake ad 5 s → Claim → level unlocked and started | ✅ |
| **Release**: only Level 1 open; locked level → "Finish Level 1 first" + PLAY LEVEL 1 (no ad button) | ✅ |
| Boss levels (King Gloop L10, Mecha Gloob L40 at night), new-type intro cards | ✅ |
| Monkey stress test (4,000 random events) | ✅ no crash, no script errors |

## Performance (Realme)
| Screen | FPS | Draw calls |
|---|---|---|
| Battle (normal / boss) | 60 | 117–175 |
| Home tabs | 60 | 160–265 |
| Splash / onboarding | 60 (brief dips during screen loads) | ~20–120 |

Cold start to the first frame: about 3.0 s (0.7 s Android + library load, 1.5 s engine start, 0.8 s first scene).
Memory during a battle: ~296 MB PSS (graphics ~95 MB).

## Android 17 (API 37 emulator)
| Check | Result |
|---|---|
| Launch, splash, Home, battle | ✅ 60 FPS, no crash |
| Edge-to-edge: Terms of Use page draws under the status/navigation bars with correct padding | ✅ |
| Back: Terms → Settings → Home → background | ✅ |
| App updated while its task is in Recents (Android 17 shows an "updating" placeholder, then relaunches the task), then opened right away | ✅ in 5 runs after the fix (see below) |

## Android 17 / Play requirements
* targetSdk 37, edge-to-edge in every activity, predictive back enabled, game category (portrait allowed on
  large screens), wide-screen layouts checked on a 900×1000 window.
* 16 KB page size: native libs aligned to 2^14, `zipalign -c -P 16` passes.
* Permissions: VIBRATE only (+ AndroidX internal signature permission).
* Release APK: 41.5 MB (arm64-v8a); debug APK 49.8 MB. Release crash found and fixed (R8 + Kotlin facade keep rule).

## Issues found and fixed during testing
* Save file checksum never matched after reload (numbers re-serialized differently) → checksum now covers the stored text.
* Release build crashed at launch (`IllegalAccessError`, R8 packageScope) → keep rule in `app/keep-rules.pro`.
* Menus dropped to 35–44 FPS (one shader per button, Star Route redrawn every frame) → 9-slice textures, baked scenery, redraw only on scroll.
* Desktop safe-area values collapsed the tab bar → insets clamped and mobile-only.
* Arena-curtain script type error broke battles → caught by the new `tools/check_scripts.sh` before shipping.
* Back from Settings sent the game to the background → Settings now returns to Home.
* Back in a battle did nothing: Android delivers each back press to Godot twice, a few ms apart, so the
  pause panel opened and closed in the same instant → back requests within 150 ms count as one press.
* Android 17: if the game was opened during the post-update relaunch, a second game screen started while
  the first was closing, and Godot's force-quit ended the process, so the game vanished. Now the closing
  screen restarts the process cleanly into the new one. After the fix the race did not recur in 5 runs,
  so that branch is fixed by code reading, not yet seen running.

## Redesign pass (22 Nov 2026, later) — papercraft menus, Godot playground
| Check | Result |
|---|---|
| Realme, release build, fresh install: system splash → paper splash → onboarding (no skip) | ✅ |
| Home, all tabs, Settings, pause / intro / Level Complete dialogs in paper style | ✅ |
| HUD and top bar below the status bar and camera hole (real insets via `BlastBridge.safeInsets`) | ✅ Realme + Android 17 |
| Back: Settings → Home → background; battle → pause → resume; Terms → Settings | ✅ release build |
| Terms / Privacy pages in paper style, header bar paper | ✅ |
| Playground: glossy Godot-drawn Gloobs and rover kept; new cannon recoil/flash/heat, spawn portal, drop-in, landing dust and ripples | ✅ |
| Frame rate on the Realme: Home 60 FPS, battle 60 FPS | ✅ |
| Android 17 emulator: Home, battle, intro card, back | ✅ (emulator frame rate 40–56, not representative) |
| Script check (`tools/check_scripts.sh`) | ✅ 0 errors |
| APK sizes: release 45.3 MB, debug 52.8 MB (arm64-v8a) | |

## Native menus + Godot playground (22 Nov 2026, final)
| Check | Result |
|---|---|
| Kotlin data layer unit tests (save format both ways with Godot, economy, missions, deals, PCG32 …) | ✅ 46 / 46 |
| Realme: fresh install → native splash → onboarding (no skip) → LET'S BLAST → Godot Level 1 → native result → native Home (coins, level, daily gift correct) | ✅ |
| Emulator (Android 17): same fresh flow, all five tabs, Garage sections, Route map, Quests, Settings, Terms | ✅ |
| Debug: locked level → WATCH AD → fake ad → CLAIM → level unlocked and started | ✅ |
| Release: locked level → "Finish Level N first" + PLAY LEVEL N; no debug tools | ✅ |
| Back: battle → pause → resume; pause HOME → Home; result panel → Home; Settings → Home; Terms → Settings; Home → background | ✅ |
| Release build (R8) with Compose + Godot | ✅ after keeping name-looked-up resources (`res/raw/keep.xml`) |
| Realme, release build: onboarding → battle → Home → Shop / Garage / Route / Quests | ✅ |
| Realme menu smoothness (release): Home idle 0% janky frames over 6 s (~61 fps); Shop fast scrolling 3.5% janky | ✅ |
| APK sizes: release 52 MB, debug 70 MB (arm64-v8a) | |


## Upgrade pass (28 Nov 2026) — wrap fix, power button, 4 new cannons, graphics
Plan: [`UPGRADE_PLAN.md`](UPGRADE_PLAN.md). Device: **Samsung Galaxy A07 (SM-A076B)**, Android 16, MediaTek mt6835,
720×1600, 3-button navigation, volume muted during tests. Desktop checks with Godot 4.7.2.

| Check | Result |
|---|---|
| Lost balls, original code: rover parked at an edge, levels 11–70, 120 runs | ❌ 48 runs lost a ball for good (level could never finish) |
| Lost balls after the fix: levels 11–6020 + every new cannon, 510 runs | ✅ 0 lost |
| Bot, levels 11–60 × 2 seeds, original vs new simulation | ✅ identical results (100/100) |
| Cannon balance, bot at expected upgrades, levels 30–70 × 2 | ✅ all 9 cannons 82/82, average clear 16.5–19.6 s |
| Samsung: onboarding → Level 1 → Level 2, Level 60 boss and up to Level 65 with Tesla / Frost / Rocket / Plasma | ✅ 60 FPS, 18–126 draw calls |
| Samsung: Garage lists the 9 cannons with sprites; rover preview fits tall cannons | ✅ (preview fit in the build after the first install) |
| Script check, Kotlin unit tests (Godot fixtures regenerated for the new catalog) | ✅ 0 errors, 46 / 46 |
| Builds | ✅ debug 68 MB, release 52.7 MB (arm64-v8a) |
| Super button press on the Samsung, one finger (touch-down on the button, then drag) | ✅ Super fires on touch-down; the same finger keeps steering and firing |
| Super button, second finger while the first steers (real 2-pointer injection) | ✅ Super fires (pointer 1); the first finger keeps steering |
| Release build smoke test on the Samsung | ✅ Home + battle, no crash |

## Vehicles, side weapons, smoothness (28 Nov 2026, later)
Plan: [`VEHICLES_WEAPONS_PLAN.md`](VEHICLES_WEAPONS_PLAN.md). Device: Samsung Galaxy A07 (SM-A076B), volume muted.

| Check | Result |
|---|---|
| 4 new vehicles (Moon Buggy, Tread Tank, Blaze Rig, Jet Bike) in Garage, Home and battle | ✅ Samsung; Tread Tank starts with its shield |
| 4 side weapons (Wing Blasters, Seeker Missiles, Arc Drone, Side Lasers) in Garage, Home and battle | ✅ Samsung (Arc Drone) + desktop (all four) |
| Garage sections as two rows (UPGRADES · CANNONS · SIDE ARMS / VEHICLES · PETS · SUPERS) | ✅ Samsung |
| Side weapon balance, bot boss levels 40–110 × 3 | ✅ none 24.0 s → wing 23.2 s, seekers 23.1 s, drone 22.7 s, lasers 22.8 s |
| Frame pacing, 90 FPS setting on the 120 Hz panel (SurfaceFlinger timestats) | ❌ before: 66% at 8 ms + 32% at 16 ms (judder) → ✅ after: 99% at 11 ms |
| Frame pacing, 60 FPS setting | ✅ 99% at 16–17 ms |
| Battle FPS with new gear on the Samsung | ✅ 60 (draw calls 33–55) |
| Endless / Daily / Boss Rush with side weapons (desktop) | ✅ no script errors |
| Monkey test on the Samsung (taps + swipes, no system keys) | ⚠️ ~3,500 events without a crash, then the phone left Wi-Fi debugging — random swipes can open the quick-settings panel, so this phone's Wi-Fi was probably switched off. Not re-run. |
| After reconnecting: crash buffer and log after the monkey run | ✅ no crash, no script error, no ANR |
| Double-tap on the power button (2 taps 150 ms apart, real injected touches) | ✅ no dash (control double-tap on open ground: 1 dash) |
| Rover at the left / right wall with Wing Blasters | ✅ the outer pod rises above the body, no overlap |
| Kotlin unit tests (Godot fixtures regenerated; parity now covers vehicle perks, side weapon, start shield) | ✅ 46 / 46 |
| Builds | ✅ debug 69.4 MB, release 54.0 MB |

Bugs fixed in this pass: beams (Pulse Laser, Side Lasers) kept drawing for a moment after a loss; double-tapping the
pass-through power button triggered the double-tap dash; at the arena walls the outer side pod overlapped the rover
(it now rises above the body); 90 FPS judder on 120 Hz phones.

## Gear expansion (29 Nov 2026) — 30 cannons, 30 vehicles, collection Garage
Plan and market research: [`GEAR_EXPANSION_PLAN.md`](GEAR_EXPANSION_PLAN.md). Device: Samsung Galaxy A07, volume muted.

| Check | Result |
|---|---|
| 21 new cannons (data-driven mechanics) and 20 new vehicles rendered in the art studio, packed, synced | ✅ 30 + 30 sprites, manifest with per-wheel sizes for mixed-wheel vehicles |
| Cannon balance, bot at expected upgrades, levels 30–70 | ✅ all 30 cannons 41/41, average clear 16.5–19.7 s (Blaster 18.1 s) |
| Lost-ball stress test with the new weapons (flame, boomerang, mortar, rail, meteor) | ✅ 0 lost |
| Garage: rarity grid, COLLECTION x / 30, detail sheet, BUY → EQUIPPED, STAR UP | ✅ Samsung |
| TRY (debug ad → one level with an unowned cannon, "TRYING: WAVE GUN" banner) | ✅ Samsung; the item is not kept after the battle |
| Battles with Mech Walker + Inferno, UFO Saucer + Rainbow Ray, Pumpkin Coach + Star Thrower | ✅ Samsung, 60 FPS |
| Release build smoke test | ✅ Samsung, no crash |
| Kotlin unit tests (Godot fixtures regenerated, parity covers perks: shield every, revive) | ✅ 46 / 46 |
| Builds | ✅ debug 76.7 MB, release 61.2 MB (game data 20 MB) |
