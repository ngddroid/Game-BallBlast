# Blobfall redesign (22 Nov 2026)

Decisions taken with the owner:

1. **Godot is used only for the battle playground** (cannon/rover, falling and bouncing Gloobs, bullets, effects,
   battle logic). It keeps the glossy jelly look, with upgraded cannon and ball-drop animation.
2. **Everything else is native Android (Kotlin + Jetpack Compose) in the Papercraft style** (option B in
   [`redesign/style_frames.html`](redesign/style_frames.html)): splash, onboarding, Home with Shop / Garage / Play /
   Route / Quests, Settings, Profile, daily gift, all popups, and the battle HUD + pause / revive / win / lose panels
   drawn over the playground.

## Architecture
- `MainActivity`: the Godot view at the bottom (one engine for the app's life, never focused, so Back stays native)
  and a Compose layer on top. Touches that hit no native button fall through to Godot (steering).
- `bridge/BattleLink.kt` + `BlastBridge`: native → Godot commands (`start`, `pause`, `resume`, `restart`, `quit`,
  `revive`, `decline_revive`, `super`, `settings`); Godot → native HUD state (~12/s) and events (`started`, `banner`,
  `hurt`, `boss`, `intro`, `tutorial`, `touch`, `paused`, `revive_offer`, `finished`, `closed`).
- Godot (`game/`) has two screens: `idle` (behind the menus, low frame rate, read-only save) and `battle`
  (no Godot UI when embedded). Its old menu scripts were moved to `legacy/godot-menus/`; menu-only assets are
  excluded from its package.
- `data/` (Kotlin port of `save.gd` + `meta/*.gd`, 46 unit tests): the native app owns the save file in menus.
  One file, one writer at a time: `prepareBattle()` flushes and locks, Godot reloads it, plays, writes it once at the
  end, the native app reloads it (`battleFinished()`). Saves are interchangeable with the Godot code.
- `ui/`: paper kit (`kit/PaperKit.kt`, `kit/Sprites.kt`), screens, `GameAdapter` (data → screens), `Menus.kt`.
- `tools/sync_native_assets.py` copies paper art, rover/cannon sprites, fonts and menu sounds into Android
  resources (`res/raw/keep.xml` keeps them in release builds).

## What changed

### System UI / Android 17
- The HUD and top bars no longer sit under the status bar or camera: the Android host reports the real safe area
  (status bar + cutout, measured even while the bars are hidden) through `BlastBridge.safeInsets()`;
  `Game.safe_top()` / `safe_bottom()` use it (`app/.../bridge/SafeArea.kt`, `game/autoload/game.gd`).
- During battles the bottom 200 dp are excluded from Android's edge-swipe Back gesture, so steering near the screen
  edges never triggers Back (`BlastBridge.setGestureExclusion`, `battle_screen.gd`).

### Papercraft menus (Godot)
- `tools/gen_ui.py` renders card-stock 9-slice buttons and cards (fibre grain, lighter cut edge, darker pressed lip,
  lifted shadow), a seamless paper texture and layered paper hills for each of the six UI themes.
- `ui/kit.gd`: paper colour styles, six paper UI themes (Meadow, Night Paper, Bubblegum, Seaside, Ember, Mint Leaf;
  same ids so purchases carry over), Fredoka display font (OFL), paper menu backdrop, `UIKit.paper_chip()`.
  Fix: font weights are now applied (Godot needs the numeric `wght` tag), so Nunito body weights work too.
- Paper ribbons (stitched card band with V-cut tails), paper Home: title card, level path, coral PLAY, three tiles
  (Modes, next Upgrade, Rewards) replacing six side widgets, paper dock, paper avatar frame, paper Garage turntable,
  paper splash loading strip. Old neon/candy colours in menus mapped to the paper palette.
- Terms / Privacy HTML and the legal screen header restyled to paper; system splash background is paper peach.
- Menu art (icons, avatars, Zippy, logo, launcher/splash icon, store graphics) redrawn as papercraft
  (`art/paper/`).

### Playground (Godot-drawn, glossy)
- Cannon: the battle now reacts to every shot (the simulation's `shot` event was never wired to the rover):
  springy recoil, body dip, rotating star muzzle flash, barrel heat glow under sustained fire, occasional muzzle
  smoke; dust when the rover races sideways.
- Ball drop: swirling spawn portal that flares before the drop, emerge burst, two-stage pop-in (stretched, then
  jelly settle), stronger fall stretch, soft motion trail for fast Gloobs, landing dust on both sides and a coloured
  ground ripple on every bounce.
- All gameplay scripts were verified identical to the pre-redesign originals apart from these additions.
