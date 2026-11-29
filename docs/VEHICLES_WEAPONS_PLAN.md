# Blobfall plan — more vehicles, a second weapon slot, smoother play (28 Nov 2026)

Follows [`UPGRADE_PLAN.md`](UPGRADE_PLAN.md). Goal: the Garage offers real choice — many vehicle types and two kinds of
weapons (main cannon + side weapon) — and the playground feels smooth on 60 and 90 Hz phones.

## Ground rules (unchanged)
* Godot draws the playground, Kotlin/Compose draws the menus. Both read the same save file.
* The simulation stays deterministic. Validated levels use the blaster with no side weapon and the Classic Zip, so
  nothing new can make them harder; new gear only makes the player stronger, which is what buying it is for.
* Device tests only on the Samsung (volume muted while testing, keep-awake tap every 15 min).

## 1. Vehicles: 6 → 10

| Vehicle | id | Unlock | Price | Perk | Look |
|---|---|---|---|---|---|
| Moon Buggy | `moon_buggy` | Lv 40 | 11,000 | +10% fire rate | Open space buggy with a roll cage, dish antenna, big spoked wheels |
| Tread Tank | `tread_tank` | Lv 65 | 20,000 | Starts every level with a shield | Armoured tank on a rubber track with four road wheels |
| Blaze Rig | `blaze_rig` | Lv 120 | 40,000 | +10% damage | Red fire-rescue rig with a ladder, siren and three wheels |
| Jet Bike | `jet_bike` | Lv 150 | 90 gems | Dash every 1.2 s, +5% crit | Sleek hover bike floating on two thrusters |

Work: model in `art/project/rovers.gd` (body + wheel/thruster), render with `art/snap.sh rovers:<id>`, pack with
`art/pack.py rovers`, sync with `tools/sync_native_assets.py`. Hover vehicles are detected from the manifest's
`wheel_kind` instead of the hard-coded `hover_tank` check (Godot, Kotlin, pack.py). Perks in `game/meta/player.gd`
and `app/.../data/Player.kt` (same numbers), shield start in `sim.gd`.

## 2. Side weapons (new slot next to the cannon)

Side weapons float beside the rover and fire automatically while the cannon fires. Their damage is a share of the
main weapon's damage per second, so they stay useful at every upgrade level.

| Side weapon | id | Unlock | Price | Behaviour | Share |
|---|---|---|---|---|---|
| Wing Blasters | `wing_blasters` | Lv 12 | 1,500 | Two pods fire quick bolts | 16% |
| Seeker Missiles | `seeker_missiles` | Lv 35 | 8,000 | A homing mini-missile with a small blast every 0.9 s | 20% |
| Arc Drone | `arc_drone` | Lv 60 | 18,000 | A drone zaps the nearest Gloob every 0.6 s | 18% |
| Side Lasers | `side_lasers` | Lv 100 | 45,000 | Two angled beams burn anything they cross | 16% |

Work:
* Save: `owned.sides` (list) and `equipped.side` ("" = none) in `save.gd` and `SaveStore.kt`; old saves get the
  defaults automatically.
* Catalog: `SIDES` in `catalog.gd` and `Catalog.kt` (+ "No side weapon" card), `Group.SIDES` in Kotlin.
* Simulation: side fire timer, bullet kinds 7 (seeker) and 8 (wing bolt), drone zap, side-laser beam ticks.
* View: pods drawn next to the rover (bobbing, recoil, muzzle flash), drone zap bolts, side-laser beams.
* Art: four small pod models (`art/project/sides.gd`), packed to `sprites/sides/`, synced as `ps_<id>`.
* Garage: section rows become two rows of three — UPGRADES · CANNONS · SIDE ARMS / VEHICLES · PETS · SUPERS;
  the turntable and Home rover show the equipped side pods.

## 3. Smooth playground
* The rover, bullets and pickups are drawn interpolated between simulation steps (like the Gloobs already are), so
  motion is even at 60 and 90 Hz and the rover no longer trails the finger by a frame.
* Check frame pacing on the Samsung at 60 and 90 FPS.

## 4. Bug sweep and polish
* Monkey stress test on the Samsung (save backed up and restored), logcat for crashes and script errors.
* Screen-by-screen UI pass for the new Garage sections, cards, turntable, Shop deals with new items.
* Kotlin unit tests + regenerated Godot fixtures (catalog and save defaults change), script check, release build.

## Done when
- [x] 10 vehicles and 4 side weapons buyable, equippable and visible in battle, Garage and Home (checked on the Samsung)
- [x] Side weapons balanced: bot boss clears 3–5% faster with any of them, never slower (`weapon_balance.gd ... sides`)
- [x] Interpolated rover/bullets/pickups; display refresh rate follows the FPS setting. Samsung (120 Hz panel):
      90 FPS frames were 8 ms / 16 ms (judder) → now 99% at 11 ms; 60 FPS 99% at 16–17 ms
- [x] Monkey test: ~3,500 events, then the phone dropped off Wi-Fi (see TEST_REPORT); no crash seen before that
- [x] Tests (46/46, fixtures regenerated, new parity checks for vehicle perks and side weapons), script check,
      debug + release builds
- [x] Final device pass of the last build on the Samsung: double-tap on the power button no longer dashes (control
      double-tap on open ground still dashes); squeezed side pods rise above the rover at both walls
