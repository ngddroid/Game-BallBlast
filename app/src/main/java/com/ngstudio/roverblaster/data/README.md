# `com.ngstudio.roverblaster.data`: menu game logic in Kotlin

A port of the menu-side GDScript (`game/autoload/save.gd`, `game/meta/*.gd`, the menu helpers of
`game/levels/difficulty.gd`, and the rules that lived in `game/ui/**`). The numbers, prices, unlock
levels, random picks and texts are the same as in GDScript. Godot only runs battles. It reads and
writes the **same save file** with its unchanged `save.gd`.

There is no Android UI code and no extra dependency: only `java.io.File` and kotlinx-serialization-json's
`JsonElement` API. The code runs as plain JVM unit tests.

## Files

| File | Port of |
|---|---|
| `SaveStore.kt` | `autoload/save.gd`: file format, defaults, merge, migration, accessors, level bits |
| `GameData.kt` | the facade for the screens, plus the rules from `ui/tabs/*.gd`, `ui/dialogs.gd`, `ui/daily_gift.gd`, `ui/profile_dialog.gd`, `ui/screens/{home,settings}.gd` |
| `Views.kt` | the snapshots the facade returns (`ActionResult`, `ItemCard`, `PlayInfo`…) |
| `Econ.kt`, `Upgrades.kt`, `Catalog.kt`, `Missions.kt`, `Achievements.kt`, `Rewards.kt`, `Deals.kt`, `Modes.kt` (Daily / Endless / BossRush), `Player.kt` (player + the menu parts of progress.gd) | the `game/meta/*.gd` file with the same name |
| `Difficulty.kt` | menu helpers of `levels/difficulty.gd`, `StarterLevels.total_hp`, `BattleSim.BOSS_NAMES` |
| `GodotRandom.kt` | Godot 4 `RandomNumberGenerator` (PCG32), bit-exact |
| `Fmt.kt`, `Texts.kt` | `UIKit.num` / `UIKit.commas` / the `_hm` timers, plus the toast and dialog texts |
| `Gd.kt` | Variant-like save tree, JSON conversion, GDScript `int()` / `round()` / `"%.1f"` semantics |

## Wiring

```kotlin
val game = GameData(context.filesDir)      // Godot's user:// is filesDir; loads blobfall_save.json (or .bak)

// Compose without a Compose dependency in this package: one version counter + a listener.
@Composable fun rememberGameVersion(game: GameData): Long {
    var v by remember { mutableLongStateOf(game.version) }
    DisposableEffect(game) {
        val l = GameDataListener { ver, _ -> v = ver }
        game.addListener(l); onDispose { game.removeListener(l) }
    }
    return v
}
val v = rememberGameVersion(game)
val play = remember(v) { game.playTab() }    // rebuild snapshots when the version changes
```

* **Threads:** use the main thread only. Nothing is synchronized.
* **Notifications:** every action commits once: `version++`, one listener call with the changed keys
  (`coins`, `gems`, `levels`, `owned`, `settings`, `missions`, `all`…), and with `autoFlush` (the
  default) one atomic file write. Getters never notify. A few getters write to the save, as the
  GDScript did: `missions()` and `badges()` can create today's missions, and `factory()`,
  `playTab()`, `badges()` and `rewardReady()` start the Coin Factory on their first call. These
  getters only mark the save dirty. The write goes out with the next action, `flush()` or
  `prepareBattle()`.
* **Saving:** Godot saved 1.5 s after a change and on pause or close. Here the save is written after every
  action. Also call `game.flush()` in `onStop`, so the getter writes above reach the disk. With
  `autoFlush = false`, you call `flush()` yourself.

## Battle handover (one file, one writer at a time)

```
native menus                                  Godot (embedded, Save.writer = false)
game.prepareBattle()   // ensureToday + flush + lock actions
BlastBridge command "start" {level, mode} ──▶ Save.reload(); Save.writer = true; battle
  (pause overlay settings → command "settings";   Save.set_setting(...) inside Godot)
                                               Progress.finish(): stats, stars, coins, missions,
                                               Achievements.check(); Save.flush(); writer = false
event "finished" (result dict) / "closed"  ◀──
val newTiers = game.battleFinished()   // reload + unlock; returns achievement tiers reached
```

* `prepareBattle()` calls `ensureToday()`, then `flush()`, then records the achievement tiers.
  While `battleRunning` is true, every action returns `ActionResult.BattleRunning`. Godot writes the
  file at the end of the battle, so changes made in the menus at this point would be lost.
* `battleFinished()` re-reads the file and unlocks the actions. It returns the achievement tiers
  reached during the battle; Godot's `Achievements.check()` already recorded them in `ach_seen`.
  Call it after "finished" and after "closed" (quit from pause; Godot flushes in `_quit()` too).
* `reload()` re-reads the file without the battle bookkeeping. Changes not yet flushed are dropped.
* App start, as the old splash did: `ensureToday()`, then home if `onboardingDone()`, otherwise
  onboarding. The onboarding's last page calls `completeOnboarding()` and then starts battle level 1.
* **`ensureToday()`:** call it at app start (it replaces the splash's `Missions.refresh()`), on
  `onResume` (the UTC day may have changed), and before every battle (`prepareBattle()` does this).
  Godot's `Missions.track()` runs `Missions.refresh()`. That function regenerates the missions when
  `daily.mission_day` is not today's UTC day number or the list is empty. The Kotlin port writes
  exactly the dictionaries the GDScript writes (same seed `day*31+7`, same PCG32 draws, same keys
  `kind/text/goal/progress/reward/claimed`), so Godot finds today's missions and keeps them. A
  Godot round trip confirmed this (`regenerated = false`). If a battle crosses UTC midnight, Godot
  regenerates the missions itself, as before, and the result is identical to the Kotlin one.
* Battle results (`Progress.finish`, revive spending, `intro_seen`, `starter_losses`, stats, best
  scores, daily-challenge completion) stay in Godot. The native result panel uses Godot's "finished" dict.
  For its texts use `Texts.upgradeTip(game.upgrades.bestTip().name)`, `Player.REVIVE_GEMS` and
  `Texts.reviveProgress(%)`.

## File format (byte compatible with save.gd)

* `filesDir/blobfall_save.json` = `{"body":"<JSON text>","sum":"<first 16 hex of sha256(body UTF-8)>"}`.
  The body keys are sorted, as Godot's `JSON.stringify` sorts them. The checksum covers the exact body text.
* The body holds the `data` dictionary, plus `levels_b64`: standard base64 of 10,001 bytes (index 0
  unused). Per level: bit0 done, bit1 open, bits2..4 stars (clear 1, flawless 2, speedy 4).
* Load: start from the defaults, then merge the file (dictionaries merge recursively, everything
  else replaces). If the main file is missing, unparsable or fails the checksum, the backup is used.
  Level 1 is always opened. Then comes the `v2_theme` migration: set the flag, make sure `sky` is
  owned, and switch `galaxy` to `sky`. Keys the port does not know (`ach_seen`, future keys) are kept.
* Write: write `blobfall_save.json.tmp` (fsync), copy the current file to `blobfall_save.bak`, then
  rename the tmp file over the save.
* Numbers: Godot parses every JSON number as a float and writes floats as `5.0`. Kotlin keeps
  `5` as a Long and `5.0` as a Double. It writes Longs as `5`, whole Doubles as `5.0`, and others in
  plain notation. Both sides accept both forms, and all accessors convert like GDScript's `int()` and `float()`.
* Stored types are the same as in GDScript: settings `music`/`sfx` are floats, `vibration`/`fps` ints,
  `quality` a string, and the toggles are bools. `owned.cannons` is a `{id: stars}` dictionary; the other
  owned groups are arrays. `owned.sides` (array) and `equipped.side` (`""` = none) came with the side weapons; older
  saves get them from the defaults when loaded (both sides merge the file over the defaults).

## API (facade `GameData`)

**Reads:** `coins() gems() xp() playerLevel() playerLevelFraction() avatarId() currentLevel()
highestDone() totalStars() isDone(l) isOpen(l) starsMask(l) starCount(l) level(l): LevelInfo
stat(key) flag(key) onboardingDone() settings(): Settings loadout(): Loadout dashUnlocked()
bestEndlessWave() bestBossRush() equipped(Group) owned(Group,id) uiTheme(): UiTheme`

**Screens** (snapshots with Godot's texts):

| Screen | Call | Notes |
|---|---|---|
| Top bar / tab badges | `badges()` | quests = claimable missions + achievements + gift; shop = free chest; garage = can afford the best tip; `modes` / `rewards` = PLAY tiles |
| PLAY tab | `playTab(): PlayInfo` | title card, the level path for the row of 10, PLAY sub text, tile hints, best-tip upgrade |
| Modes dialog | `modes()`, `canStartMode("daily"/"endless"/"bossrush")` | Ok, or `NotReady(toast)`. Battle param: `mode`, `level = 0` |
| Rewards dialog | `loginIndex()`, `freeChest()`, `factory()` | `FactoryInfo.claimReady` = 50+ coins |
| Daily gift popup | `shouldShowDailyGiftPopup()`, `loginTrack()` | popup on PLAY when the gift is ready and level 1 is done |
| Garage | `upgradeCards()`, `items(Group.CANNONS/ROVERS/SIDES/PETS/SUPERS)`, `loadout().firepowerText` | PETS starts with `Catalog.NO_PET`, SIDES with `Catalog.NO_SIDE`; `CatalogItem.rarity` drives the rarity grid |
| Shop | `freeChest()`, `deals()`, `items(Group.THEMES)`, `items(Group.UI_THEMES)`, `items(Group.TRAILS)`, `exchange()`, `factory()` | `ItemCard.buttonText` follows each section's rules (`✓ ON`/`USE`/`LV 51`, `IN USE`…) |
| Quests | `loginTrack()`, `missions()`, `achievements()`, `stats()` | `Mission.subtitle`, `AchievementView.subtitle/progressText/claimGems` |
| Route map | `level(l)`, `isOpen(l)` | tapping a locked level opens the unlock dialog (`Texts.UNLOCK_WITH_AD` / `finishLevelFirst`) |
| Profile | `avatars()`, `playerLevel()`, `profileStatsLine()` | avatar `i` unlocks at player level `(i-1)*3+1` |
| Daily challenge | `dailyChallenge()` | base level / twist / planet (Godot builds the level) |

**Actions** return `ActionResult`: `Ok(message, loot, title)`, `NotEnough(currency)` (with the
"NOT ENOUGH" texts), `Locked(level, toast)`, `NotReady(toast)`, `Maxed`, `Invalid`, `BattleRunning`.

`buyUpgrade(key)` · `buy(group, id)` (garage items, trails, planet themes and menu colours are
equipped after buying, as their screens did. A level lock returns the screen's toast) · `equip(group, id)`
(`""` = no pet / Follow the Route) · `starUpCannon(id)` · `buyDeal(deal)` (not equipped) ·
`openFreeChest()` · `claimFactory()` · `upgradeFactory()` · `exchangeGems()` · `claimDailyGift()`
(`loot` = what was granted, `title` "DAY n GIFT") · `claimMission(index)` · `claimAchievement(id)` ·
`setAvatar(i)` · `setSetting(key, value)` / `setMusic` `setSfx` `setVibration` `setQuality` `setFps`
`setFocus` `setDmgNumbers` `setReducedMotion` · `toggleQuickSetting(key)` (pause menu: 0 ↔ 0.85, vibration 0 ↔ 1) ·
`setFlag(key)` · `completeOnboarding()` (flushes) · `unlockLevelByAd(level)` (flushes, debug/ad
unlock) · `resetProgress()` · `debugAddCoins(50000)` · `debugAddGems(100)`.

**Handover:** `ensureToday()`, `prepareBattle()`, `battleFinished()`, `reload()`, `flush()`, `battleRunning`, `version`,
`addListener` / `removeListener`.

**Modules** (the same functions as the GDScript classes, for anything the facade does not wrap): `game.save`
(`SaveStore`: `data`, `levels`, `complete()`, `unlock()`, `spend()`, …), `game.missions`, `game.achievements`,
`game.rewards`, `game.deals`, `game.catalog`, `game.upgrades`, `game.daily`, `game.endless`, `game.bossRush`, `game.player`.
These also contain static data and pure functions: `Econ`, `Difficulty`, `Upgrades.LIST`, `Catalog.CANNONS`…
`Catalog.CANNONS`, `ROVERS`, `SIDES`, `PERKS` (vehicle perks) and `RARITIES` are generated by `tools/gen_catalog.py`
(the block between `// GENERATED` and `// END GENERATED`); edit the tables there, not here. `loadout()` reads a
vehicle's perks from `Catalog.PERKS` exactly like `Player.loadout()` in GDScript (hearts, damage, fire rate, crit, dash,
Super, magnet, start shield, shield every N s, revives); `coinMultiplier()` adds the perk's coin bonus.
`Missions.generate(day, highest)`, `Deals.pick(day, highest)`.
Settings option lists: `Settings.VIBRATION_OPTIONS / QUALITY_OPTIONS / FPS_OPTIONS`.

## Not ported 1:1, and GDScript quirks kept as they are

* **Star chests do not exist in the GDScript.** Only the default key `star_chests_claimed: 0` exists
  (GAME_PLAN.md mentions "star chests every 30 stars"). There is no logic to port, so nothing is claimable.
* **Missions "fever", "dash" and "super" can never complete.** Nothing calls `Missions.track` with
  those kinds. The battle only counts `stats.fevers/dashes/supers`. Tracked kinds: levels, boss,
  flawless, pops and coins (Godot), and upgrade (menus, `Upgrades.buy`). Kept as is.
* `daily.deals_day`, `daily.deals`, `daily.deals_bought` and `owned.avatars` are written but never used. Deals are
  recalculated every day. A bought deal just goes into `owned`. Already-owned items can still show up
  as deals (shop shows OWNED).
* `Catalog.buy()` does not check unlock levels. The garage and shop screens did, and so does the facade
  `buy()`. Deals skip the check, but their pool only holds reachable items.
* `reset_all()` writes the defaults, which have no `v2_theme` flag. The next load sets the flag again.
* Some getters write to the save, as in GDScript: `factory_amount()` starts the factory on the first
  call, and `Missions.claimable()` and `missions()` refresh the missions.
* Godot reads all numbers as floats. So after a reload, Godot's own quests tab shows "Best Endless wave
  7.0" (`str(float)`). The port shows "7".
* Daily gift title: the popup said "DAY n GIFT" and the Quests-tab claim said "DAILY GIFT"
  (`Texts.DAILY_GIFT_TITLE`). `claimDailyGift()` returns the popup title.
* Daily challenge: only its base level, twist and planet are exposed. `LevelForge.build` stays in Godot,
  as do Endless waves and Boss Rush fights (`bossRush.levels()` is ported).
* Achievement toasts after a battle: Godot's `Achievements.check()` toasts and stores `ach_seen`
  during `Progress.finish`. `battleFinished()` returns the same tiers for a native toast.
* Floating point: every integer the menus use (incomes for all 10,000 levels, all costs, rewards)
  matches Godot exactly. The internal doubles of the expected-power table (`Econ.expected(l).p/.hp`,
  `Difficulty.d`) can differ by 1 ulp on a desktop JVM, because HotSpot's `Math.exp/pow` are not
  macOS libm. On Android, ART's `Math` calls bionic libm like Godot does. This has no effect on menu numbers.
* Godot's JSON writer escapes `\v` as `\v`, which is not valid JSON. kotlinx cannot read it. The save
  never contains a vertical tab.
* Number formatting uses `Locale.ROOT`, and `"%.1f"` rounds the exact binary value half-to-even like C
  printf (`1.25` → `1.2`, as in Godot).

## Tests and fixtures

`./gradlew :app:testDebugUnitTest`: 46 JUnit 4 tests in `app/src/test/java/com/ngstudio/roverblaster/data/`.

The fixtures (`fixtures/`) were produced by Godot 4.7.2 running the real GDScript on a **copy** of
`game/`. The project was renamed to `BlobfallPortScratch` so user:// does not touch the real one.
Scripts: `fixtures/godot_scripts/` (`run_all.sh <scratch dir>` shows the full recipe). They
need `ui/kit.gd` (`UIKit.num`, used by `meta/upgrades.gd`). The calls into the menu scripts that
were removed after the port are inlined. To catch drift after a GDScript change, regenerate the
fixtures and rerun the tests.

* `godot_dump.json`: PCG32 values for 14 seeds (randi / randf / randi_range / randf_range / state),
  hashes of the expected-power table plus samples, every cost, upgrade texts, `UIKit.num/commas`,
  catalog data, and, for 26 "highest level" states: missions, deals, chests, factory, unlocks, Boss
  Rush levels. It also has missions and deals for 12 other days, login-track cases, loadouts, player levels,
  difficulty helpers and achievements. The tests use the dump's own clock (`today` = 20779).
* `godot_save.json/.bak` + `godot_save_expect.json`: a save written through the GDScript API and
  what Godot reads back.
* `godot_read_kotlin.json` + `godot_after_kotlin.json`: Godot loading a Kotlin-written save
  (checksum accepted, missions not regenerated, unicode and escapes intact), then a simulated battle
  end that Kotlin reads back.
