# BLOBFALL — Rover Blaster
## Single‑Phase Build Plan (for approval) · 22 Nov 2026

> **Blobfall** is a working title; rename it freely before release. It is an **original** arcade shooter in the "cannon pops bouncing, splitting targets" genre. It has its own name, characters, worlds, art, sounds and level data, and none of the reference app's assets, names or look.
> When you approve, everything below is built in **one continuous phase**, in the order of section 18. Then it is tested on your Realme (RMX5313) and fixed.

---

## 0. What I analysed

### 0.1 Hands‑on with the reference app on your Realme
*Ball Blast Cannon blitz mania* v4.6.0 (package `com.nomonkeys.ballblast`, targetSdk 36), played over adb on the RMX5313. My screenshots are in `docs/research/`.

| Area | What I saw |
|---|---|
| Launch | Reopens straight into the last result card ("score / best score / % completed", "TAP TO CONTINUE"). No splash or onboarding on return. |
| Home | "LEVEL 1 / HIGHSCORE" title, a static cannon on a meadow, one weapon‑upgrade card (LVL + coin cost) and a big **BATTLE** button. Bottom bar: Shop · 🔒 · Battle · 🔒 · Inventory. Three currencies: coins, gems and tickets. |
| Shop | A "Diamond Membership" subscription, an ad‑gated daily reward chain, an "Extra Cannon" IAP (₹85) and chests. |
| Inventory | Card collection with four rows: Abilities, Weapons, Ultimates, Drones (0/10 card shards each). |
| Settings | A bottom sheet with avatar, name, player ID, music/sound sliders, vibration, Discord, language, "your data" and Google sign‑in. |
| Gameplay | The starting cannon fires about 3 shots/s in one stream. Green faceted rocks with an HP number enter from the side edges, bounce, and split in two at 0 HP, with an orange burst and a cyan shock ring. Score with a progress ring at top left. |
| Difficulty | **I lost level 1 twice, each time in about 6 seconds.** A single touch kills, and the very first failure shows "FREE EXTRA LIFE!" (ad) plus Retry. There was no tutorial on retry. |
| Art | Flat cartoon look, one static mountain backdrop, small UI text. |

**Takeaways:**
1. New players hit a wall on the very first level.
2. Ad pressure starts at the first failure.
3. One backdrop gets repetitive.
4. One‑touch death feels unfair.
5. There is no level map or sense of a journey.

We fix all five (section 1.2).

### 0.2 Your store screenshots
They show boss fights, ultimate beams, chain ("snake") levels, block columns, drones and the gear‑up/upgrade screens. These are **genre conventions** that we keep as ideas. We build them **our own way, with our own visuals and names** (section 6).

### 0.3 Market and Play Store research
See **section 2**.

---

## 1. Product vision

### 1.1 The pitch
A cosmic storm is raining **Gloobs**: wobbly, cheeky jelly creatures that bounce across 8 colorful planets. You drive **Zippy**, a little robot rover with a big cannon. Blast a Gloob and it **splits into two smaller Gloobs**, then smaller ones, until it splats into goo and coins. Upgrade your cannon, collect rovers, pets and planet themes, and travel a **10,000‑level Star Route**, with a boss planet at the end of every row of 10.

### 1.2 How we differ from the reference app and its clones

| Reference genre norm | **Blobfall** |
|---|---|
| Hard faceted rocks / plain balls | **Soft‑body jelly Gloobs** with faces and moods (happy, angry when hit, dizzy before splitting), squash‑and‑stretch bounces, goo splats |
| A plain cannon on wheels | **Zippy** the robot mascot + collectible rovers + pets |
| One meadow backdrop | **8 animated planets** with parallax, weather and day/sunset/night lighting (24 looks) |
| One touch = death, even in level 1 | **Hearts + invulnerability frames**; levels 1–3 can't be lost; "Focus" slow‑motion when you lift your finger |
| Ad offer at the first failure | **No ads in v1**. Later: rewarded only, always opt‑in, never in levels 1–20 |
| No map, just "Level N" | **Star Route map** of all 10,000 levels, with boss planets, stars and chests |
| Move‑and‑shoot only | Skill moves: **Dash** (double‑tap), **Fever mode**, **Color Chain** coin combos |
| Random chests, subscriptions | Fixed, visible rewards; no spin wheels or loot boxes; everything is earnable in play |

### 1.3 Design pillars
1. **It looks and feels like a premium game**: every action has motion, particles, sound and haptics.
2. **Fair and readable**: telegraphed danger, clear numbers, no cheap deaths. The first 10 levels are guaranteed wins.
3. **Always a next goal**: the next level, the next upgrade, the next theme, the next boss, today's quests.

---

## 2. Market analysis (Google Play + web, Nov 2026)

### 2.1 The reference app
*Ball Blast Cannon blitz mania* (VOODOO, `com.nomonkeys.ballblast`):
- **Rating:** 4.2★ with about 600K reviews; 50M+ installs (about 72M per Play's counter).
- **History:** released Sep 2018, updated Nov 2026. Rated Everyone, with ads and IAP up to $109.99.
- **Rebuild:** Voodoo rebuilt the meta in 2022 (4 weapons, 3 abilities, ultimates, paid revives) and says that lifted IAP from 7% to 39% of revenue.
- **Live ops:** leagues, events (races), an energy limit, idle earnings, an ad‑boosted daily shop, and ad removal for about $10 plus a no‑ads subscription.
- **Data safety:** it collects and shares location, device IDs and app activity.
- **Listing text:** generic ("defend the galaxy") and never explains the real loop. **That's an easy store‑listing (ASO) opening for us.**

### 2.2 Competitors on Google Play

| Game (developer) | Rating / reviews | Installs | Notable |
|---|---|---|---|
| Power Ball Blast (UBoxStudio) | 4.5 / 5.9K | 1M+ | Survival + boss modes, gun unlocks, space themes |
| Color Ball Blast (mobirix) | 3.9 / 7.1K | 1M+ | **Offline**, skins, idle earnings, endless mode, Play Pass |
| Cannon Ball Blast – Jump Ball (Koiking) | 3.7 / 1.8K | 100K+ | Story, map areas, monster bosses |
| Drop Ball Blast: Salvage Earth (Wu Team) | 4.4 / 747 | 50K+ | Bullet patterns, up to 4 drones, bosses |
| Number Blast: Cannon Shooter (Inspired Square) | 4.6 / 62 | 5K+ | Upgrade paths, giant boss balls (2026 launch) |
| Balls Breaker: Cannon Shot (SplashOfGames) | 4.1 / 46 | 10K+ | Level + endless modes, offline earnings, bosses |
| *Adjacent:* Cannon Shot! (SayGames) | 4.4 / 273K | 50M+ | Physics puzzle, collectible cannons |
| *Adjacent:* Bricks n Balls (PeopleFun) | 4.3 / 64K | 10M+ | Power‑ups, gravity/endless modes, tournaments |
| *Adjacent:* Brick Blast (Easybrain) | 4.8 / 99K | 5M+ | Special blocks (laser, multiplier) |
| *Adjacent:* BALL x PIT (Devolver) | 4.7 / 15K | 1M+ (paid) | Roguelite ball fusion, bosses, base building |

**The field:** Voodoo has the genre almost to itself. No direct rival passes about 1.4M installs, and the many tiny 2026 clones (all under 3K installs) put "Ball Blast" in their titles. **A polished, clearly different game has room to stand out.**

### 2.3 What players complain about, and our answer

| Complaint (from about 700 reviews read) | Blobfall answer |
|---|---|
| **Ads** (in 120 of Ball Blast's 150 most‑relevant reviews): ads after every round, ads during play, ads you can't close, loud ads, "no ads" purchase still shows ads | No ads in v1. Later: **rewarded only, opt‑in, never during play, never in L1–20**, closeable, muted with game audio (ad charter in the README) |
| Online‑only; offline is why players switched to Color Ball Blast | **Fully offline**, no account needed |
| Crashes or freezes at level end and on result screens; lag with many balls | Pooled objects, no allocations in the battle loop, perf budget (max 9 Gloobs + boss), **device stress tests** (section 15) |
| **Difficulty walls** (5K–10K HP balls at about L60 against about 400 DPS); one‑hit restarts; undodgeable hits | HP is set from the **simulated expected DPS** (section 8.3); hearts + i‑frames; every attack telegraphed; the Lose screen names the best upgrade |
| Leagues and events full of bots | No fake competition: personal bests only, honestly labelled |
| Repetition and idle feel after about L120; music wears thin | 14 Gloob types, 10 modes/modifiers, 8 bosses × tiers, 24 planet looks, 5 music loops + Fever layer, music volume slider |
| Ad creatives that don't match the game | Store screenshots and video captured from real gameplay only |

**What players love (we keep and amplify it):** one‑finger play in short sessions, the **satisfying split**, boss fights, feeling overpowered after upgrades, progress without paying, endless mode, offline play.

### 2.4 Genre trends 2025–2026 that we use
- **Meta early:** hybrid‑casual hits introduce collections, map progress and cosmetics within the first 3–5 sessions. For us: Garage after L3, Route map from the start, Shop themes from L5, Daily Challenge from L12.
- **Live‑ops‑style daily loop:** daily missions, login track, free chest. (Race events and a battle pass can come later, once there is a server.)
- **Build variety:** weapons, pets and Supers give each player their own style. A roguelite in‑run upgrade pick is a candidate for v1.1.
- **Ads later, done right:** rewarded only, at the placements players accept: revive, double rewards, free chest, unlocking a level. Frequency is capped.

### 2.5 IP and policy findings (important)
- **"BALL BLAST" is a registered trademark of Voodoo SAS** (USPTO reg. no. 6,845,357, live, game software; EU mark 018407015). Using it in a title, icon or keywords invites a Play IP complaint and suspension. **We never use it** (decision 2: package rename).
- **Voodoo has a history of legal action:** it won against a clone that copied look and name (Wood Shop, 2020) and lost where the games were clearly different (Craft Island, 2023). The lesson: **mechanics are free, but look, name and trade dress are not.** That's why everything about Blobfall's identity is new.
- **Play Ads policy:** no interstitials at level start or during play; full‑screen ads closeable within 15 s unless opted in. **Loot boxes** must show odds (ours have fixed contents, so this doesn't apply). **Families:** cartoon art may draw a check, so declare 13+ (section 14). **Metadata:** title of 30 characters or fewer, no other brands, real screenshots.

*Sources:* [Play listing](https://play.google.com/store/apps/details?id=com.nomonkeys.ballblast&hl=en_US) · [Play data safety](https://play.google.com/store/apps/datasafety?id=com.nomonkeys.ballblast&hl=en_US) · [Voodoo case study](https://voodoo.io/news/how-ball-blast-increased-5x-iap-in-just-6-months) · [AppGoblin](https://appgoblin.info/apps/com.nomonkeys.ballblast) · [USPTO record](https://tsdr.uspto.gov/statusview/sn90893609) · [AppMagic Q3 2025](https://appmagic.rocks/blog/q3hybrid2025) · [AppMagic H1 2026](https://appmagic.rocks/blog/casual-report-H12026) · [Hybrid‑casual design 2026](https://gamegrowthadvisor.com/blog/2026-04-16-hybrid-casual-game-design-strategy-2026/) · [Unity: rewarded placements](https://unity.com/blog/the-fundamentals-of-rewarded-video-ad-placements) · [Play IP policy](https://support.google.com/googleplay/android-developer/answer/9888072) · [Play Ads policy](https://support.google.com/googleplay/android-developer/answer/9857753) · [Play Payments (loot boxes)](https://support.google.com/googleplay/android-developer/answer/9858738) · [Play Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) · [Play Metadata policy](https://support.google.com/googleplay/android-developer/answer/9898842) · [Voodoo v Rollic](https://www.pocketgamer.biz/voodoo-wins-court-case-rollic/) · [Homa v Voodoo](https://www.pocketgamer.biz/news/83238/homa-wins-craft-island-defence-in-court-case-with-voodoo-lasting-almost-three-years/)

---

## 3. Technology decision

**Godot 4.7.2 (free, MIT license) runs the whole game**: gameplay, all game screens and UI, using the 2D engine with the **Compatibility renderer** (OpenGL ES 3).

| Question | Decision and reason |
|---|---|
| Why Godot | You asked for it. It's free, light, and has a strong 2D engine: shaders, GPU particles, 2D lights, **glow (supported in Compatibility since 4.x)**, tweens, MSDF fonts and audio buses. |
| 2D or 3D | **2D at runtime** (mobile 3D is less mature, as you noted). We still get a **3D look**: rovers, cannons, pets, bosses and icons are modeled in 3D and **pre‑rendered offline by Godot** into HD sprite sheets. This is the "art studio" pipeline you already use in BubbleReef and Sorting. |
| Renderer | **Compatibility** (OpenGL ES 3.0). It's the safest and fastest choice for 2D on budget GPUs; your Realme has a **Mali‑G57 with Unisoc UMS9230E, 6 GB RAM and a 720×1600 90 Hz screen**. The Mobile (Vulkan) renderer gets benchmarked once on the device, and we keep whichever is faster. |
| Android integration | **Exactly the setup already proven in your `RealitySimulation` project**: the official Godot Android library `org.godotengine:godot:4.7.2.stable` (debug: `godot-debug`) from Maven Central, a `GodotFragment` inside a `FragmentActivity` + `GodotHost`, a Kotlin bridge plugin, and a Gradle task that exports the Godot project headlessly into APK assets on every build. No 1 GB export‑template download needed. |
| Native Kotlin part (small) | Android 12+ system splash, **LegalActivity (WebView for the Terms/Privacy HTML in assets)**, haptics, the fake‑ad screen (debug) and, later, the AdMob SDK. |
| Why the UI is in Godot, not Compose | Two reasons. Your RealitySimulation test report shows Compose redraws on top of the Godot surface cost frames (minimum frame rate dropped to 14 FPS until they were removed). And game UI effects (coins flying from the battlefield into the counter, chest bursts, a live rover preview in the store) need one render tree. |
| Physics | **Our own deterministic fixed‑step physics** (60 Hz logic, swept bullet hits, render interpolation up to 90 Hz), not Godot's physics engine. Bounces are exact and readable (each Gloob size has a fixed bounce height, which is what makes the genre feel good). The **level validator runs this same code headless**, so there is zero logic drift. |
| Screen | Portrait, base canvas **1080×1920**, `canvas_items` stretch with `expand` (tall 20:9 phones see more sky). 60 FPS target; **90 FPS option** on 90 Hz phones like yours. |
| Size | arm64‑v8a only (as in RealitySimulation). Estimate: **APK ≈ 35–45 MB** (the engine is ~25 MB compressed). |
| Play rules | targetSdk 37 (already set). Godot 4.7 native libraries are built for **16 KB page sizes**; this is verified in testing with `zipalign -c -P 16`. |

---

## 4. Project structure

```
BallBlast/                         (this Android Studio project)
├─ app/                            Android host (Kotlin)
│  ├─ MainActivity.kt              GodotFragment host, immersive, back handling → Godot
│  ├─ legal/LegalActivity.kt       game‑styled top bar + WebView (assets/legal/*.html)
│  ├─ bridge/BlastBridge.kt        Godot plugin "BlastBridge": haptics, open_legal, show_ad, build info
│  ├─ ads/AdGateway.kt             FakeAdGateway (debug) · NoAdGateway (release) → AdMob later
│  ├─ ads/FakeAdActivity.kt        full‑screen "Ad placeholder" with countdown (debug only)
│  └─ src/main/assets/legal/       terms.html, privacy.html (+ bundled font)
├─ game/                           Godot 4.7.2 project
│  ├─ core/        deterministic simulation: Gloob physics, bullets, weapons, damage,
│  │               pickups, bosses, level runtime, bots (no nodes; pure logic)
│  ├─ levels/      starter_levels.gd (L1–10 hand‑made), level_forge.gd (L11–10,000),
│  │               difficulty.gd, level_table.bin (validated seed per level)
│  ├─ render/      Gloob shader, worlds/parallax, particles, trails, camera shake, post FX
│  ├─ ui/          theme, components (GameButton, CurrencyBar, Card, Dialog, Toast, TabBar)
│  │   screens/    Splash, Onboarding, Home (5 tabs), Route map, Garage, Shop, Quests,
│  │               Settings, Pause, Win, Lose, Unlock dialog, Debug menu
│  ├─ meta/        save, economy, upgrades, unlocks, missions, achievements, daily, factory
│  ├─ audio/       AudioDirector (music crossfade/layers, SFX pools, pitch variance, ducking)
│  └─ tools/       validate_levels.gd, economy_sim.gd, bench.gd, test runner
├─ art/            Godot "photo studio": 3D models → HD WebP sprite sheets + icon layers
├─ sound/          blobsynth.py: every SFX + music loop, original and synthesized
├─ qa/qa.py        device test runner (adb, Realme 0074474012214d06)
├─ store/          icon 512, feature graphic 1024×500, listing.md
└─ docs/           GAME_PLAN.md (this file), TEST_REPORT.md, research/
```

---

## 5. App flow and screens

```
Android 12+ system splash (icon on night‑indigo, seamless hand‑off)
 └► Animated splash (~2 s; preloads and pre‑warms shaders/particles)
     ├ first launch ─► Onboarding (4 pages, NO skip) ─► Level 1 (interactive tutorial)
     └ later        ─► Home
Home · bottom bar:  SHOP │ GARAGE │ ▶ PLAY (center, big) │ ROUTE │ QUESTS
   ⚙ Settings ─► Terms of Use / Privacy Policy ─► LegalActivity (themed HTML from assets)
PLAY ─► Battle ─► Win (stars, coins, chest) / Lose (retry, upgrade tip) ─► next
```

### 5.1 Splash
- The **system splash** uses the same night‑indigo background and icon as the Godot boot image, so there is no white flash.
- **Animated splash in Godot:**
  - The jelly letters **B‑L‑O‑B‑F‑A‑L‑L** drop and wobble into place.
  - Zippy drives in and fires one shot that "pops" the dot of a star.
  - A **goo‑filled loading bar** fills while we preload, and **pre‑warm every shader and particle effect off screen**. This avoids the known first‑use stutter of particles in the Compatibility renderer.

### 5.2 Onboarding (first launch only, **no skip button**)
Four full‑screen **live mini‑scenes**, each with one large **NEXT** button and page dots. The last button reads **LET'S BLAST!**

| Page | Shows |
|---|---|
| 1 · *Gloobs are falling!* | A sky rift opens and jelly Gloobs bounce onto a planet |
| 2 · *Drag to move · Hold to blast* | **Interactive**: the player drags Zippy and fires at a training Gloob |
| 3 · *Pop big into small* | A Gloob splits into smaller ones, splats, and coins fly to the counter |
| 4 · *Upgrade · Collect · Explore* | Montage of the garage, pets, 8 planets and a boss silhouette → **LET'S BLAST!** |

### 5.3 Home (PLAY tab)
- **Top bar:** avatar with player‑level ring, coins, gems, ⚙ settings (with a red badge when something is new).
- **Center:** a **live diorama** of the current planet. Zippy idles (looks around, blinks, wheels jiggle), Gloobs bounce in the far background, and weather particles drift.
- **Title:** "LEVEL 37", the planet name, and the level's three star goals.
- A big **PLAY** button with a pulse and a shine sweep. A **"Next upgrade"** quick card (one tap to upgrade).
- **Side widgets:**
  - **Daily Gift** (7‑day track)
  - **Coin Factory** (idle coins, claim with a fly‑in animation)
  - **Daily Challenge** (unlocks at L12)
  - **Endless Storm** (unlocks at L15)
  - **Boss Rush** (unlocks at L30)

### 5.4 SHOP tab
- **Daily Deals:** 3 rotating items, priced in coins.
- **Themes**, two kinds (your "theme option"):
  - **Battle Themes**: planet backdrops you can lock in.
  - **UI Themes**: menu color schemes such as Galaxy Violet (default), Candy Pink, Ocean Teal, Lava Orange and Mint Frost.
- **Rover skins**, **Bullet trails**, **Gloob skins** (cosmetic only).
- **Free Chest** (every 4 h, fixed contents shown before opening) and a **Gem → Coin exchange**.
- Paid items are hidden in v1, and the layout already has room for IAP/ads later.

### 5.5 GARAGE tab
- **Preview:** the rover on a turntable (pre‑rendered 3D frames) with the equipped cannon and pet.
- **Sub‑tabs:**
  - **Cannons**: 30 weapon types in six rarities, 1–5 stars each.
  - **Side Arms**: 4 side weapons (pods or a drone beside the rover).
  - **Vehicles**: 30, each with one perk.
  - **Pets**: 4 helpers.
  - **Supers**: 3 ultimates.
- *Updated 29 Nov 2026:* the Garage grew from 5 cannons and 6 rovers. Cannons, Vehicles and Side Arms are rarity
  grids with a detail sheet and TRY (see `GEAR_EXPANSION_PLAN.md`).
- **Upgrade panel:**
  - **Power**
  - **Fire Rate** (extra bullet streams at Rate 12/24/36)
  - **Armor** (+1 heart, up to 3)
  - **Magnet** range
  - **Crit** chance
  - **Coin Bonus**
- Each upgrade has animated stat bars and a "+X" preview before you buy.

### 5.6 ROUTE tab — Star Route map
- One vertical winding route through space, with all **10,000 level nodes**. Only the visible nodes exist at any moment (a pool of about 40), so it scrolls smoothly.
- **Every row of 10 levels is an "Orbit"**: levels 1–9, then a **boss planet** at level 10.
- **Every 50 levels** a new planet banner appears.
- Nodes show 0–3 stars. Locked nodes are dim with a lock. The current node pulses, with Zippy parked on it.
- A **"Jump to current"** button, plus **star chests** every 30 stars.

### 5.7 QUESTS tab
- **3 daily missions** (from a pool of ~25 templates).
- **7‑day login calendar**.
- **40 achievements** (bronze/silver/gold).
- **Statistics:** Gloobs popped, bosses beaten, best Endless wave, play time, accuracy.

### 5.8 Battle HUD
- **Top:** pause, level + progress bar (HP destroyed / total), coins collected this run, hearts.
- **Bottom corner:** **Super** button (fills as you pop); Fever meter.
- **Level start banner:** "LEVEL 37 · LAVA FORGE"; boss levels get a letterbox intro with the boss name card.
- **Lift your finger:** **Focus** slow‑motion (time eases to 15%) and a "HOLD TO BLAST" pulse.

### 5.9 Win / Lose / Pause
- **Win:** a slow‑mo final splat, then the stars fly in one by one, coins count up, and any chest opens → **NEXT** (primary) / Replay / Home.
- **Lose:** "So close! 78%" → **Retry** (primary) / **Upgrade** tip (shows the most useful upgrade) / Revive (costs gems in v1; becomes a rewarded‑ad option later).
- **Pause:** Resume, Restart, Settings (sound and haptics), Home.

### 5.10 Settings
- Music volume, SFX volume, Vibration (Off / Light / Strong)
- **Graphics:** Auto / High / Low. Auto runs a 3‑second benchmark on first launch.
- Frame rate: 60 / 90
- **Focus slow‑mo on release** (on/off), Damage numbers (on/off), **Reduced motion** (no screen shake or flashes)
- Language: English; all strings are in translation files
- **Terms of Use**, **Privacy Policy**, Credits, Reset progress (double confirm), version

### 5.11 Terms & Privacy (HTML in assets)
- The files are `app/src/main/assets/legal/terms.html` and `privacy.html`. They are **custom‑themed** like the game: night‑indigo gradient, glowing cards, Gloob ornaments drawn in pure CSS, and the bundled game font. They load no external resources.
- They open in **LegalActivity**: a native screen with a game‑styled top bar (back button + title) and a WebView. JavaScript is off; file access is limited to `android_asset`; external links open in the browser.
- The privacy text describes v1 truthfully (offline, no data collected, no ads yet). The developer name and email are placeholders for you. **It must be updated when ads are added.**

### 5.12 Dialogs and toasts
Unlock level (watch ad), Not enough coins, Revive, New Gloob type intro card, New mechanic intro card, Reset confirm, Daily gift, Achievement toast, Chest open.

---

## 6. Gameplay design

### 6.1 Controls
- **Drag anywhere** to move Zippy (relative drag with a slight speed gain; clamped to the screen edges). **Auto‑fire while the finger is down.**
- **Lift the finger:** Focus slow‑mo. Time eases to 15% in 0.25 s, and touching again resumes instantly. You can turn this off in Settings; then lifting the finger pauses the game.
- **Double‑tap:** **Dash** (unlocked in L6). A 0.18 s sidestep with invulnerability, 3 s cooldown, shown as a ring on the rover.
- **Back button / gesture:** pause in battle; otherwise it closes the top dialog or goes back.

### 6.2 Zippy and the hearts
- The rover starts with **2 hearts**. **Armor** upgrades add up to 1 more heart, and one rover perk adds another.
- When hit, Zippy:
  - loses a heart, with 1.2 s of invulnerability (blinking),
  - knocks the Gloob back,
  - triggers a hit‑stop (80 ms), a screen shake and a haptic pulse.
- Hearts refill every level.
- **Levels 1–3:** a Guardian shield means Zippy **can't lose**.

### 6.3 Gloobs (the targets)
- **Five sizes:** S, M, L, XL and XXL, with radii of 34, 50, 70, 95 and 125 px on the 1080 canvas. Each size has a **fixed bounce height** (high and floaty for big ones, low and quick for small ones). They bounce off the side walls.
- **At 0 HP a Gloob splits into 2 children**, one size smaller, with a little upward pop. Each child's HP is set by the level script. **S** Gloobs splat into goo + coins.
- **HP labels:**
  - big, bold numbers with an outline, scaled to the Gloob, abbreviated as K/M/B
  - each hit makes the number "tick" with a pop
  - when HP is low, the jelly shows **cracks** and an "uh‑oh" face

**Gloob types** (each new type gets a one‑time intro card):

| Type | Look | Behaviour | Intro |
|---|---|---|---|
| Gloob | Glossy jelly, big eyes | Bounces, splits into 2 | L1 |
| Shellback | Jelly inside a crystal shell | The shell absorbs hits first and cracks visibly | L15 |
| Triplet | Three eyes | Splits into **3** | L25 |
| Springo | Coil antenna | Bounces 40% higher | L35 |
| Dart | Streamlined | 1.6× sideways speed | L45 |
| Mendy | Green, "+" mark | Regenerates HP (its own and neighbours') unless hit within 2 s | L60 |
| Fizz | Fuse on top | Pops into 6 falling goo drops you must dodge (shadows telegraph them) | L80 |
| Wisp | Translucent | Phases out for 1 s every 3 s; a shimmer warns first | L110 |
| Guardo | Orbiting shield plates | The plates block bullets; aim through the gaps | L150 |
| Magno | Horseshoe hat | Bends nearby bullets toward itself (protects others) | L200 |
| Frosty | Icy | When popped, freezes a floor patch (Zippy slows there) | L260 |
| Crowny | Tiny crown | Bonus: when popped, a coin shower + gem | L320 |
| Twinlink | Two Gloobs joined by a goo string | Break the string first, or they swing together | L400 |
| Chromo | Mirror chrome | Reflects 20% of bullets | L500 |

From L500 on, **elite combos** appear (for example an armored Triplet), and every type gets a stronger tier every 1,000 levels.

### 6.4 Level modes and planet modifiers

| Mode / modifier | What changes | Intro |
|---|---|---|
| Classic | Gloobs come through sky rifts and side portals in scripted waves | L1 |
| Jelly Tower | A stack of Gloobs slides down slowly; pop the bottom and the stack drops | L12 |
| Parachute Drop | Gloobs float down on balloons; pop the balloon early for bonus coins | L18 |
| Comet Shower | Fast one‑hit mini comets fall diagonally between big waves | L27 |
| Night Shift | Darkness: Zippy's **headlight cone** + glowing Gloobs (2D lighting) | L40 |
| Rift Storm | Several rifts open at once, so waves come faster | L50 |
| Low Gravity | Moon gravity: floaty bounces, higher arcs | L55 |
| Windy | Gusts push bullets and Gloobs sideways (wind streaks show direction) | L75 |
| Ice Floor | Zippy slides with momentum | L95 |
| Wrap Portals | Gloobs leaving one side come back on the other | L130 |

### 6.5 Pickups, combos and Supers
- **Drops:**
  - **coins** (magnet‑collected) and **gems** (rare)
  - power‑ups for a few seconds each: **Rapid Fire** ×2, **Spread** +2 streams, **Freeze** (Gloobs at 40% speed), **Shield Bubble** (blocks one hit), **Magnet**, **Mega Bomb** (damages everything on screen)
- **Fever:** quick pops fill the Fever meter. When it's full you get 6 s of **Fever mode**: rainbow bullets, +50% damage, a music layer and sparkles.
- **Color Chain:** popping the same color in a row gives a ×2, ×3, ×4 coin multiplier, shown as floating text.
- **Supers** (one equipped; charged by popping; tap the button to fire):
  - **Mega Beam**: a 2 s piercing laser
  - **Freeze Nova**: stops all Gloobs for 3 s
  - **Meteor Call**: 6 homing meteors

### 6.6 Cannons, vehicles, side weapons and pets (Garage content)
*Updated 29 Nov 2026.* The full lists (names, rarities, unlock levels, prices, perks) live in `tools/gen_catalog.py`;
the design and the market research behind them are in `GEAR_EXPANSION_PLAN.md`.

**Cannons (30)**, each with its own mechanic, in six rarities (Common grey, Uncommon green, Rare blue, Epic purple,
Legendary gold, Mythic red):

| Rarity | Cannons |
|---|---|
| Common | Blaster (start), Scatter Gun, Burst Rifle, Twin Spread |
| Uncommon | Wave Gun, Spiral Blaster, Gatling Buzz, Acid Spitter, Pulse Laser |
| Rare | Star Thrower, Flame Jet, Tesla Coil, Boomerang, Ricochet Discs, Bubble Mortar |
| Epic | Star Sniper, Plasma Orb, Swarm Launcher, Thunder Cannon, Rocket Pod, Shrapnel Cannon |
| Legendary | Rail Gun, Frost Shard, Prism Beam, Cryo Storm, Inferno |
| Mythic | Void Launcher, Sun Lance, Meteor Gun, Rainbow Ray |

Mechanics used: straight, fan, burst, sine wave, sweep, continuous beam(s), chain lightning, wall bounce, boomerang,
lobbed shell, homing, splash, shards, pierce, instant rail, sky strike, chill (slow) and burn (damage over time).
With the bot at the expected upgrades every cannon clears levels at about the Blaster's pace.

**Side weapons (4):** Wing Blasters (L12), Seeker Missiles (L35), Arc Drone (L60), Side Lasers (L100). They fire
while the cannon fires and deal a share of its damage per second.

**Vehicles (30)**, each a different archetype with one perk:

| Rarity | Vehicles |
|---|---|
| Common | Classic Zip (start), Taxi, Tuk-Tuk, Police Cruiser |
| Uncommon | Monster Wheels, Ice Cream Van, Hover Tank, School Bus |
| Rare | Moon Buggy, Ambulance, Candy Cart, Tractor, Tread Tank, Hot Rod |
| Epic | Steam Crawler, F1 Racer, Bulldozer, Star Shuttle, Garbage Truck, Blaze Rig, Cement Mixer |
| Legendary | Mars Rover, Jet Bike, Snowmobile, Pirate Cart, UFO Saucer |
| Mythic | Mech Walker, Dragon Wagon, Lunar Lander, Pumpkin Coach |

Perk types: extra hearts, damage, fire rate, crit, faster dash, Super charge, magnet, coin bonus, starting shield,
a shield every 20 s, free revive.

**Pets (4):**

| Pet | What it does |
|---|---|
| **Spark** (firefly) | fires homing sparks |
| **Orbi** (mini‑UFO) | collects coins |
| **Buzz** (bee‑bot) | slows nearby Gloobs |
| **Shelly** (space turtle) | gives a shield every 20 s |

### 6.7 Bosses (every 10th level)
Boss *k* = L/10. The family cycles through 8 bosses; the **tier** rises every 8 bosses (more HP, phases and attacks, shorter warnings). **Every attack is telegraphed** with a shadow, line or glow, at least 0.6 s ahead (1.5 s on early bosses).

| # | Boss | Signature |
|---|---|---|
| 1 | **King Gloop** | Huge crowned jelly. At 50% HP it splits into two princes. Crown‑spike drops. |
| 2 | **Magma Belly** | Spits lava droplets in arcs, with red landing markers |
| 3 | **Frost Warden** | Icicle columns (warning lines), freezes floor zones |
| 4 | **Mecha Gloob** | Telegraphed horizontal laser sweep (jump it with a dash), stomp |
| 5 | **Twin Gloobs** | A linked pair that shield each other; alternate fire |
| 6 | **Hive Queen** | Spawns minis; her shield drops when the minis are popped |
| 7 | **Void Eye** | Teleports, fires slow homing orbs (you can shoot them) |
| 8 | **Nebula Titan** | Finale mix of all patterns, 3 phases |

**L10 is "Baby King Gloop"**: slow, with no attacks in phase 1 and one slow crown drop with a 1.5 s warning. It's tuned so the starting cannon plus the first upgrades win in about 40 s.
A boss win plays a slow‑mo finisher with a big goo explosion, then a **boss chest** with fixed contents.

### 6.8 Stars (three independent goals per level)
★ **Clear** · ★ **Flawless** (no heart lost) · ★ **Speedy** (clear under the par time). Star totals open **Route chests** and some themes, which gives a reason to replay.

### 6.9 Extra modes (beyond the reference app)
- **Daily Challenge**: one fixed‑seed level per day with a special modifier; rewards gems.
- **Endless Storm**: survive escalating waves; personal best per planet.
- **Boss Rush**: fight your defeated bosses back to back; weekly best.

---

## 7. Worlds — 8 planets × 3 times of day = 24 looks

| Planet | Palette and atmosphere | Ambient FX |
|---|---|---|
| **Candy Moon** (start) | Peach‑pink sky, gummy hills, lollipop trees | Sugar sparkles, cotton‑candy clouds |
| **Coral Lagoon** | Teal sky, sea‑glass shore, palm silhouettes | Floating bubbles, light shafts |
| **Lava Forge** | Ember‑red sky, volcano glow, obsidian ground | Rising embers, heat haze shader |
| **Frost Comet** | Ice blue, crystal spires | **Aurora shader**, snowfall |
| **Neon City** | Night skyline, neon signs | Rain streaks, flickering signs |
| **Jungle Ruins** | Misty green, temple silhouettes | Fireflies, drifting leaves |
| **Desert Mirage** | Sunset dunes, rock arches | Heat shimmer, sand gusts |
| **Nebula Core** | Deep‑space nebula, ringed planets | Twinkling stars, comet trails |

- The planet changes **every 50 levels**. After 400 levels the cycle repeats in the next time of day (day → sunset → night), so there are 24 distinct looks across the route.
- The planet also sets the music variant and the modifier mix.
- **Battle Themes** in the Shop let the player override the backdrop (cosmetic).

---

## 8. 10,000 levels — generation, difficulty curve and proof

### 8.1 Levels 1–10: hand‑made "Starter Orbit" (guaranteed wins)

| L | Name | Content | Teaches |
|---|---|---|---|
| 1 | Hello Gloob | 1 slow M Gloob, low HP; tutorial hand; **can't lose** | Drag + hold to blast |
| 2 | Split! | 1 L Gloob → splits; can't lose | Splitting |
| 3 | Coin Rain | 2 M Gloobs, lots of coins; can't lose | Coins + magnet → first upgrade prompt |
| 4 | Two at Once | L + M, 2 hearts introduced | Hearts and dodging |
| 5 | Power Up | Guaranteed Rapid Fire drop | Power‑ups |
| 6 | Dash! | Low bouncers; dash tutorial | Double‑tap dash |
| 7 | Big One | 1 XL Gloob | Big splits, patience |
| 8 | Color Chain | Same‑color trio | Combo coins |
| 9 | Fever | Fast pops, guaranteed Fever | Fever mode |
| 10 | **Baby King Gloop** | Gentle first boss | Boss pattern + telegraphs |

**Safety net in L1–10:**
- HP is tuned to the **starting cannon** (no upgrades needed).
- After a loss, the next try has −15% HP (down to −40% at most), plus **one free auto‑revive**.
- **Validation:** a slow, clumsy "Novice bot" with zero upgrades must win **100% of 50 seeded runs** for every one of these 10 levels.

### 8.2 Difficulty curve (L11–10,000): every row of 10 is harder than the last

Row `r = ceil(L/10)`, position `p = 1..10` in the row:

```
Base(r) = 0.15 + 0.82 × (1 − e^(−(r−2)/300))^0.8           // keeps rising all the way to row 1000
Wave(p) = [−.030, −.015, 0, +.010, −.005, +.015, +.025, +.010, +.035, +.080]
D(L)    = Base(r) + Wave(p) × (0.6 + 0.4·Base(r))            // breather at row start, boss spike at p=10
```

**Checked numerically:** the **average difficulty of every row is strictly higher than the row before, for all 1,000 rows**, and the curve never flattens (D ≈ 0.13 at L11, 0.25 at L100, 0.51 at L1,000, 0.92 at L5,000, 1.02 for the L10,000 boss).

**What D controls:**

| Knob | Formula / range |
|---|---|
| HP pressure (total HP ÷ what the expected player can deal in the target time) | 0.50 → 0.95 |
| Target clear time | 28 s → 58 s (bosses separate) |
| Max Gloobs on screen | 2 → 9 |
| Gloob speed | ×0.9 → ×1.4 |
| Wave spacing | 4.0 s → 1.5 s |
| Special‑type share | 0% → 50% (only types already introduced) |
| Modifier chance | 0 before L40 → up to 40% |
| Boss telegraph time | 1.5 s → 0.6 s |

### 8.3 Economy and power curve (simulated; this keeps the HP numbers fair)

| Level | Damage upg. | Rate upg. | Expected DPS | Level HP total | Coins/level |
|---|---|---|---|---|---|
| 10 | 8 | 2 | 37 | 365 | ~60 |
| 20 | 12 | 4 | 64 | 1.2K | ~85 |
| 100 | 26 | 12 | 455 | 9.9K | ~180 |
| 500 | 79 | 35 | 6.4K | 167K | ~580 |
| 1,000 | 150 | 43 | 28.9K | 909K | ~1.2K |
| 5,000 | 537 | 43 | 303K | 15.3M | ~4.6K |
| 10,000 | 889 | 43 | 802K | 45M | ~7.5K |

- **Upgrade formulas:**
  - Damage `1 + 0.6n + 0.012n²`
  - Fire rate `5 + 0.35m` shots/s, up to 20/s
  - Streams +1 at Rate 12, 24 and 36
  - Costs grow as `n^1.45` and `m^1.6`
- `economy_sim.gd` replays the full 10,000 levels with a "sensible spender". The generator then sets each level's HP from the **expected DPS at that level**, so a player who upgrades normally always faces a fair fight, and numbers stay readable (at most about 45M).

### 8.4 Generator (LevelForge)
- Each level is **generated on the fly from its number** (seeded, deterministic, instant). The game ships only a tiny `level_table.bin` (10,000 bytes) that records which seed attempt passed validation.
- **Inputs:** D(L), planet, introduced types and modifiers. **Output:** a wave script (spawn times/triggers, rift positions, sizes, HP split, types, drops).
- The generator is **versioned**, so app updates never change levels people have already played.

### 8.5 Validation: "all levels must be perfect"
`validate_levels.gd` runs headless on the Mac, using the **same simulation code as the game**, on 8 cores in parallel. **For every one of the 10,000 levels:**

- ✔ The **Standard bot** (realistic reaction time, dodging, aim) **with the expected upgrades** wins **≥ 70%** of 5 seeded runs (bosses ≥ 55%).
- ✔ With **+25% power** it wins **100%**, so upgrading always helps.
- ✔ Clear time is inside the target band.
- ✔ **No spawn‑kills**: no Gloob enters within the rover's safe zone, and first possible contact is at least 1.5 s after a spawn.
- ✔ There is **always a dodge gap** at least 1.5× the rover's width.
- ✔ Every boss attack can be dodged (a perfect bot can win without taking a hit).
- ✔ Only introduced types and modifiers appear; there are no duplicate level signatures.
- ✔ **Measured** difficulty (bot clear time ÷ target, hits taken) rises row by row.
- ✔ L1–10: 100% wins for the Novice bot with zero upgrades.

A level that fails is re‑rolled with the next seed attempt. Output: a CSV, a summary report and a difficulty chart in `game/tools/out/`.

---

## 9. Meta systems
- **Currencies:**
  - **Coins**: main currency; earned from levels, pickups, quests and the factory.
  - **Gems**: rare; earned from bosses, achievements, daily rewards and challenges.
  - **Stars**: earned from level goals.
- **Coin Factory:** idle coins per hour, scaled to your best level and capped at 8 h. You can upgrade its capacity with gems.
- **Player level / XP**: unlocks avatars and profile frames.
- **Daily login:** a 7‑day track (day 7 = gem chest). Rewards are fixed and shown in advance.
- **Daily missions and 40 achievements**, with gem rewards.
- **Save system:**
  - JSON in `user://` with a checksum
  - atomic writes plus a backup copy
  - mid‑battle state is saved when the app goes to the background
  - Android auto‑backup is enabled
- **No real money in v1.** Ads and IAP plug in later without touching the screens.

---

## 10. Level unlocking and the "Watch Ad" rule (exactly as you asked)

| Situation | Debug build | Release build |
|---|---|---|
| Fresh install | **Only Level 1 unlocked** | **Only Level 1 unlocked** |
| Win level N | N+1 unlocks | Same |
| Tap any locked level on the Route map | **"Unlock Level N?" dialog → WATCH AD** → full‑screen fake ad (5 s countdown, "Ad placeholder") → **that level unlocks and opens** | Dialog "Level locked: finish Level X first" + **Play Level X**. The Watch Ad button appears once a real ad SDK is added. |

- Godot calls `BlastBridge.show_rewarded("unlock_level", N)`, and Kotlin replies `ad_finished(rewarded)`. The debug build uses **FakeAdGateway**; release uses **NoAdGateway** for now. Adding AdMob later means one new class plus the UMP consent flow; no screen changes.
- The save keeps **unlocked** and **completed** sets separately, so an ad‑unlocked level doesn't mark earlier ones as beaten.
- **Debug‑only menu** (hidden in release): jump to any level, add coins/gems, god mode, FPS overlay, bot autoplay.

---

## 11. Graphics production (the biggest share of the time)

### 11.1 Battlefield
- **Gloob shader** (signed‑distance rendering, crisp at any size, no textures):
  - jelly gradient, inner glow, rim light and a moving specular highlight
  - **wobble** driven by velocity and impacts, **squash and stretch** on every bounce
  - white **hit flash**, crack overlay at low HP
- **Gloob faces:** an expression layer (idle, blink, angry when hit, dizzy before splitting, shocked during Freeze).
- **Rover:** pre‑rendered 3D frames for wheel spin, body bob, cannon recoil and barrel heat glow at high fire rates, plus additive **muzzle flashes**.
- **Bullets** with glow and trails; each weapon has its own style, and Fever turns them rainbow.
- **Particles** (pooled): goo splats with droplets and **fading goo decals on the ground**, coin sparkles, star bursts, confetti, dust behind the wheels, per‑planet weather.
- **Game feel:** trauma‑based screen shake, hit‑stop, slow‑mo final blow, boss letterbox intro, chromatic flash on boss hits, per‑planet color grading and vignette, glow (bloom). A **Reduced motion** setting turns off the shake and flashes.
- **Backgrounds:** 5–7 parallax layers per planet:
  - an animated sky shader (clouds, stars, aurora, nebula)
  - far mountains, mid hills, foreground props, and an animated ground strip
  - sway and drift, plus day/sunset/night tints

### 11.2 UI that feels like a game
- **Buttons:** chunky 3D candy buttons (gradient + bevel + drop shadow) with a press‑down animation, a shine sweep and haptic ticks.
- **Panels** spring in with an overshoot. **Numbers** count up. **Coins fly** to the counter along arcs. **Red badges** mark new items.
- **Tab bar:** the selected tab rises, its icon bounces, and the background glows.
- **Icon set:** coin, gem, star, chest, gear, lock, trophy, cannons and pets, all pre‑rendered in 3D by the art studio at high resolution.
- **Fonts:** **Lilita One** (titles and numbers) and **Nunito** (body text). Both are free OFL fonts, rendered as MSDF so they stay sharp at every size.
- **Quality presets:** High, or Low (fewer particles, no full‑screen shaders). The Auto setting picks one.

### 11.3 Art studio (offline Godot rendering)
- `art/` holds procedural 3D models, lit with studio lighting: **6 rovers × 5 cannons**, 4 pets, **8 bosses** (expression frames), pickups, chests and UI icons.
- Godot **renders them headlessly to WebP sprite sheets at 2× resolution**. This is the same proven "photo session" method as BubbleReef.

---

## 12. Audio (100% original, synthesized)
- `sound/blobsynth.py` (Python standard library only, deterministic) makes **~40 sound effects**:
  - a shot sound per weapon (pitch‑randomized, auto‑thinned at high fire rates)
  - Gloob hit squelch, split "gloop", splat pop
  - coin pickups (pitch rises with the combo), gem chime
  - power‑up, Fever start, dash whoosh, heart lost, Super charge/fire
  - boss roar, telegraph warning, win fanfare, lose sting
  - UI tap, tab switch, chest open, upgrade, purchase, error
- **Music, 5 seamless loops:** menu, battle A, battle B, boss, and a **Fever layer** that fades in on top. Bright synth‑pop and chiptune‑inspired.
- They are stored as Godot‑compressed audio (QOA) to keep the APK small.
- **Mixing:** separate Music/SFX buses with a limiter; music ducks on win; a voice limit for rapid fire; everything pauses in the background or during a phone call.

---

## 13. Branding
- **App icon:** Zippy's cannon blasting a pink Gloob that splits in two, on a night‑indigo → magenta starburst. It's an adaptive icon (foreground + background layers) with a monochrome layer for Android 13+ themed icons, and it stays readable at 48 dp.
- **Splash:** the same icon on the brand background, then the animated logo (section 5.1).
- **Store:** 512×512 icon, 1024×500 feature graphic, phone screenshots captured from the real device, and a draft listing in `store/listing.md`.

---

## 14. Google Play compliance ("no violation")
- **Original IP:** our own title, characters, art, sounds and levels. "Ball Blast" never appears in the title, icon, screenshots or listing, and no competitor text or art is used.
- **Package name:** the current `com.ngstudio.ballblast` contains Voodoo's **registered trademark** "BALL BLAST" (US reg. 6,845,357). It is visible in the Play URL and **can never be changed after the first upload**. I recommend **`com.ngstudio.blobfall`** (decision 2). The Gradle root project name and app label change too; the folder name can stay.
- **Target API:** targetSdk **37** (Play requires at least 36 for new apps since 31 Aug 2026). **16 KB page‑size** support is verified.
- **Manifest:** `android:appCategory="game"` / `isGame`, portrait lock (games keep orientation on large screens), edge‑to‑edge, back handling.
- **Permissions:** only **VIBRATE** (normal, auto‑granted). The merged manifest is checked, and anything the Godot library adds that we don't need (for example INTERNET) is removed until ads arrive.
- **Data safety:** v1 collects and shares **nothing**. When ads arrive: update the Data safety form and privacy policy, and add the UMP consent dialog.
- **Privacy policy URL:** Play Console requires a public link. You host the same `privacy.html` (for example on GitHub Pages or Google Sites).
- **Target audience:** I recommend **13+** (content still rated "Everyone / PEGI 3–7, mild cartoon action"). If you choose to include under‑13s, the Families policy applies (certified ad SDKs only).
- **No gambling‑like mechanics:** chest contents are fixed and shown before opening; no spin wheels.
- **Photosensitivity:** no full‑screen flashes faster than 3 per second; Reduced motion setting.
- **Truthful listing:** "10,000 levels" is true, and the screenshots show real gameplay.

---

## 15. Testing plan (Mac + your Realme)

**Automated, on the Mac:**
- GDScript unit tests (our own small runner): physics, splitting, damage, weapons, economy, unlock rules (debug vs release), save/load, migration.
- **All 10,000 levels** validated as in section 8.5, plus the economy simulation.

**On the Realme RMX5313 (USB, already connected):**
- Install the **debug and release** builds. Measure cold start to Home (`am start -W`).
- Screenshot **every screen** for visual review: splash, onboarding (no skip), all 5 tabs, settings, both legal pages, dialogs, win/lose.
- **Bot autoplay on the device** (debug launch flag): levels 1–10 must all be won; then samples across 11–10,000, and **every boss family**.
- **Unlock rules:** debug shows the Watch Ad dialog, the fake ad, then unlock + open; release shows "finish Level X first".
- **Performance:** in‑game FPS logger + `dumpsys SurfaceFlinger --latency` in the busiest scenes (Fever + boss + particles). **Target: steady 60 FPS** (90 where possible), no hitch above 50 ms.
- **Stability:** 15‑minute thermal run, memory (`dumpsys meminfo`), `monkey` stress test, logcat scan for crashes and ANRs.
- **Lifecycle:** background/resume mid‑battle, phone call, low‑memory kill + resume, back gesture everywhere.
- Fix every issue found and **re‑run the full pass**. Results go into `docs/TEST_REPORT.md`.

**Targets:** 0 crashes/ANRs · cold start under 3 s · APK about 40 MB · every screen visually checked.

---

## 16. Extra features beyond the reference app (summary)
1. Jelly Gloobs with faces, moods and soft‑body motion
2. Zippy mascot, 6 rovers and 4 pets
3. 8 planets × 3 times of day, with weather and lighting
4. Star Route map of all 10,000 levels with boss planets and star chests
5. Hearts, Focus slow‑mo and Dash: fair, skill‑based dodging
6. Fever mode and Color Chain combos
7. 3‑goal star system per level
8. Daily Challenge, Endless Storm, Boss Rush
9. Coin Factory (idle income), daily quests, 7‑day login, 40 achievements, stats
10. Battle Themes + UI Themes in the Shop, all earnable in play
11. Every level validated by bots, and the first 10 are guaranteed wins
12. Accessibility: Reduced motion, haptic levels, damage‑number toggle, large touch targets

---

## 17. Honest limits
- The art is **procedural and pre‑rendered 3D** made by code and Godot, not hand‑painted by an illustrator. The plus side: it's 100% original, sharp in HD and small. The sounds and music are synthesized: polished and license‑safe, but not studio recordings. Both can be swapped for commissioned assets later without code changes.
- "All levels perfect" means **every level passes the bot fairness checks** in section 8.5. I hand‑tune the first ~100 levels by playing on the device; the rest follow the validated curve.
- Play Console steps (upload key, listing, hosting the privacy URL, content rating questionnaire) stay with you. I prepare all the materials.

---

## 18. Build order (one phase, run continuously after approval)
1. **Project setup:** Godot library + export task (copied from RealitySimulation), package rename, manifest, Kotlin host, BlastBridge, LegalActivity, fake ad.
2. **Core simulation:** Gloob physics, bullets, weapons, damage, pickups, Gloob types, modifiers, bosses, bots + unit tests.
3. **Levels:** starter levels 1–10, difficulty curve, LevelForge, economy simulation → **validate all 10,000 levels** → `level_table.bin` + report.
4. **Battlefield graphics:** Gloob shader + faces, 8 planet backdrops, particles, trails, post FX, game feel. *(Largest share of the time.)*
5. **Art studio bake:** rovers, cannons, pets, bosses, pickups, icons.
6. **UI:** theme + components, then every screen (splash, onboarding, home + 5 tabs, route map, garage, shop, quests, settings, dialogs, HUD, win/lose/pause).
7. **Meta:** save, economy, upgrades, unlock rules, themes, missions, achievements, daily rewards, factory, extra modes.
8. **Audio:** synthesis, AudioDirector, haptics.
9. **Content:** Terms & Privacy HTML, strings, intro cards.
10. **Branding:** adaptive + themed icon, splash, store graphics.
11. **Device testing** on the Realme (section 15) → fix → re‑test → final debug + release builds.
12. **Hand‑off:** README (build, regenerate levels, add AdMob, rename), TEST_REPORT.md, store listing draft.

---

## 19. Decisions included in this approval (my defaults; tell me if you want any changed)

| # | Decision | Default |
|---|---|---|
| 1 | Game title | **Blobfall: Rover Blaster** (working title; do a trademark / Play search before publishing) |
| 2 | Package / applicationId | **Change to `com.ngstudio.blobfall`** (the current id contains the registered trademark "BALL BLAST" and is permanent once uploaded) |
| 3 | Engine | **Godot 4.7.2 for the whole game** (2D, Compatibility renderer), embedded in this Android Studio project; Kotlin only for the legal screen, fake ad and haptics |
| 4 | Release build, tapping a locked level | "Finish Level X first" + Play Level X (the Watch Ad button appears once real ads exist) |
| 5 | Fonts | Download **Lilita One + Nunito** (free OFL, ~0.5 MB) from the official `github.com/google/fonts` repository. **Your approval of this plan covers this download.** |
| 6 | Money | No IAP or ads in v1; revive costs gems earned in play |
| 7 | Developer name / support email in Terms & Privacy | Placeholders for you to fill in |
| 8 | Release signing | Test release builds use the debug key; your Play upload key stays yours |
| 9 | Device support | arm64 phones only (covers about 99% of active Play devices), minSdk 24 |

---

## 20. Addendum (22 Nov 2026): redesign after the first device review

The owner rated the first build's design and playground "too poor". A second, deeper study of the reference
game on the Realme (gameplay video frame by frame, all menus) led to this redesign.

**What the reference does well, and what we changed**

| Finding | Change in Blobfall |
|---|---|
| Calm, soft-focus background + clean flat ground, so the targets pop | 24 **HD rendered planet backdrops** (8 planets × day/sunset/night) with depth-of-field blur and a crisp ground band; procedural soft-focus fallback |
| Big targets with a huge central number | Gloobs ~30% bigger (radius 56–168 px), **HP number dominant and centered**, small eyes on top, bolder outline, more saturated colors, no "dirty" crack overlay |
| Every hit gives feedback | Damage numbers on by default, star-flash bursts, shock rings, goo + sparks on every split/pop |
| Solid, readable bullets | Outlined capsule bolts (trail color) with a glowing streak; starting fire rate 6.5/s |
| Bright, high-contrast menus | New default **Daylight** UI theme: sky-blue patterned backgrounds, white cards with navy text, white bottom bar with a raised selected tab, navy currency pills. Dark themes remain as Shop options |
| Hero object on the home screen | Rover showcase standing on the planet ground above the upgrade card and a big PLAY button; **Orbit strip** shows this row of 10 levels and its boss |
| Smooth controls | Focus slow-mo is now **off by default** (optional in Settings) |

**Performance on the Realme (Mali-G57):** 60 FPS in battle and on every menu (UI is drawn from 9-slice
textures; static scenery is baked once), cold start about 3 s to the first frame.

## 21. Android 17 compatibility (API 37)

* `compileSdk` / `targetSdk` **37**; tested on an **Android 17 (API 37) emulator** and the Realme (Android 16).
* **16 KB page size**: native libraries are 16 KB aligned (ELF `LOAD` align 2^14) and the APK passes `zipalign -P 16`.
* **Edge-to-edge** (mandatory since Android 15): `enableEdgeToEdge()` in every activity, no deprecated bar colors,
  insets handled in the legal screen, the game hides system bars (immersive) and keeps content in the safe area.
* **Predictive back**: `android:enableOnBackInvokedCallback="true"`, all back handling through `OnBackPressedDispatcher`.
* **Large screens / foldables**: declared as a game (`appCategory="game"`, `isGame`), so the portrait lock stays
  valid on Android 16/17 large screens; layouts still adapt (backdrop covers wide screens, arena edges shown, menus
  capped to a readable width and centered).
* Explicit intents only, minimal permissions (VIBRATE), no exported components besides the launcher.
