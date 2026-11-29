# Blobfall art studio

Every 3D-look sprite in the game is modelled procedurally in GDScript and photographed offline by Godot
(4.7.2, Forward+, 8x MSAA, about 2.5x supersampled). Python/Pillow then trims, downscales, adds bloom and a
sticker outline, and writes the manifest. Nothing here runs in the game. The Gloobs themselves are drawn at
runtime by a shader, so they are not made here.

## Re-render everything

```sh
art/snap.sh                 # renders all jobs into art/out (about 2 min, opens a small Godot window)
python3 art/pack.py         # packs everything: sprites, manifest, app icons, store art, contact sheet (about 25 s)
```

You can render or pack just part of it:

```sh
art/snap.sh rovers cannons          # whole jobs
art/snap.sh icons:crown pets:orbi   # job:filter (one item)
python3 art/pack.py rovers icons sheet
```

`snap.sh` is a thin wrapper around:

```sh
.tools/Godot.app/Contents/MacOS/Godot --path art/project --resolution 256x256 --disable-vsync \
    --script res://snap.gd -- "$PWD/art/out" [job[:filter] ...]
```

The run must not be headless: headless Godot cannot render. The window may stay hidden behind others, because
the lens calls `RenderingServer.force_draw()` itself. A GDScript error pauses Godot instead of exiting it, so
`snap.sh` stops it after 15 min. Check `art/out/snap.log` for `SCRIPT ERROR`.

- **Snap jobs:** `rovers cannons sides zippy pets avatars pickups gear boss icons brand backdrops` (`brand:logo`, `brand:icon`,
  `brand:feature`; `backdrops:p3`, `backdrops:p3_1`, `backdrops:t2`), plus `test` for a material swatch.
- **Pack groups:** `rovers` (also packs the cannons) `sides zippy pets avatars pickups gear boss icons logo appicon feature backdrops sheet`.
- **Gear counts:** 30 vehicles (`rovers.gd` has the first ten, `rovers2.gd` the other twenty), 30 cannons (`cannons.gd`
  the first nine, `cannons2.gd` the rest), 4 side weapons (`sides.gd`). The id lists are `IDS` / `IDS2` in those files
  and `ROVERS` / `CANNONS` / `SIDES` in `pack.py`; keep them in step with `tools/gen_catalog.py`.
- After packing, run `python3 tools/sync_native_assets.py` so the Android menus get the new sprites.

## Battle backdrops (`backdrops`)

24 rendered backgrounds, 8 planets x 3 times of day, written to `game/assets/backdrops/p{planet}_{tod}.webp`
(tod 0 = day, 1 = sunset, 2 = night; 1400 x 2400, WebP q88, about 2 MB in total).

```sh
art/snap.sh backdrops                 # all 24 scenes (about 3.5 min); or backdrops:p3, backdrops:p3_1, backdrops:t2
python3 art/backdrops.py              # composite all + review sheets (about 50 s); or: python3 art/backdrops.py p3 p5_2
python3 art/pack.py backdrops         # same as the line above
```

**Contract** (the game relies on it): image pixel (0, 0) is world (-160, -480), one pixel per world unit. The ground
line is the row boundary at **y = 2070** (world y 1590): it is perfectly straight, and the ground band below it is sharp.
Above 2070 nothing from the ground band reaches into the central 1080 px (x 160..1240); small side props (cacti,
crystals, gumdrops) only appear outside it. The play space (y 250..1500) stays calm: sky, a small sun or moon around
(1215, 340), soft clouds only in the corners or low on the horizon.

**How a scene is built** (`project/bd.gd`, `project/worlds.gd`, `project/backdrops.gd`):

- One level camera at height `CH` with a lens shift, so the horizon is row `YH` = 1580 and every line parallel to X
  stays horizontal. `bd.at(px, py, d)` turns a backdrop pixel and a depth into a world position, which is how every
  prop and mountain is placed in image space.
- The ground band is a flat plane ending in a lip cylinder. `bd.lip_depth()` solves the lip depth so that its top
  silhouette lands just above row 2070; `backdrops.py` then cuts everything above the row, so the edge sits exactly on
  the boundary. Most planets put the band on a plateau that looks out over a valley (`V` units lower), which keeps
  the area right above the lip a layered vista instead of a wall of near ground.
- Layers: `sky` (3D clouds, plume, ringed planet), `far`, `mid`, `near`, `ground` (+ `gprops`, the side props).
  Each is photographed alone on transparent black. The sky is a separate image-space sky shader (gradient, sun or
  moon, stars, aurora, nebula, wisps); it also feeds the ambient light. `glow.png` is the emission pass for bloom.
- Materials: `bd.SURF` (wrap diffuse, sky-tinted rim, vertex colours, snow or moss on up faces, swirl, strata, window,
  lava-vein and lip patterns), `bd.GROUND` (one procedural surface per planet, with bump), `bd.WATER`, `bd.SKY`.
  Terrain is a heightfield over a screen-aligned trapezoid (`bd.terrain`), so triangle density is even on screen.
- `backdrops.py` composites: each layer is pulled towards the sky colour behind it (haze, plus mist near its base),
  desaturated, and blurred as a premultiplied image for depth of field (sky3d 9 px, far 8, mid 5, near 3.5, ground 0),
  then fog bands go between layers. The 2x ground band is laid on top and cut at 2070, and the bloom is screened over.
  Per-planet compositor overrides live in `PLANETS` at the top of `backdrops.py`.
- Review sheets: `out/backdrops_contact.png` (all 24, red tick = ground line) and `out/backdrops_readability.png`
  (test Gloobs of radius 60..170 px with numbers, plus a rover standing on the ground line).

## Layout

| File | Role |
|---|---|
| `project/snap.gd` | Entry point (SceneTree script): parses the jobs and calls the modules |
| `project/lens.gd` | One SubViewport per shot: transparent, 8x MSAA, exact auto-framing (ortho or perspective), studio light rig, SSAO and soft shadows. It writes `<shot>.png`, a `<shot>.json` sidecar (raw size, pixels-per-unit, anchors projected from `Marker3D` nodes with meta `anchor`), and `<shot>_glow.png` (emission only, used for bloom) |
| `project/kit.gd` | Palette, materials (candy with clearcoat and rim, metals, anodized, glow, analytic glass, jelly, patterned paint, lava, nebula, beam) and a shared studio environment (softbox sky used by both the sky and the glass shader). Meshes: rounded box, lathe, tube/helix/spline, "puff" (any 2D contour inflated into a pillow with an exact SDF), gem, and font glyph contours |
| `project/face.gd` | Robot head with an LED visor: an SDF shader with 12 expressions (Zippy, pilots, pets, avatars) |
| `project/rovers.gd`, `rovers2.gd`, `cannons.gd`, `cannons2.gd`, `sides.gd`, `chars.gd`, `items.gd`, `icons.gd`, `brand.gd`, `shapes.gd` | Models for each deliverable group (`rovers2.gd` / `cannons2.gd` hold vehicles 11–30 and cannons 10–30) |
| `project/backdrops.gd`, `bd.gd`, `worlds.gd` | Backdrop photographer (passes), backdrop kit (camera contract, shaders, terrain, props), the eight planet scenes |
| `pack.py` | The packer (see below) |
| `backdrops.py` | Backdrop compositor and review sheets (also run by `pack.py backdrops`) |
| `peek.py` | Quick preview of raw shots: `python3 art/peek.py out.png rovers/classic_zip_body rover:classic_zip:blaster gloob:boss/king_crown` |
| `snap.sh` | Render wrapper |

Raw renders and logs go to `art/out/`, which is gitignored. Review images are also written there:

- `contact_all.png`: every final sprite on alternating dark and light tiles
- `rovers_assembled.png`: each of the 30 vehicles put together with a cannon using **only** `manifest.json` and the final sprites, so it also checks the anchors
- `appicon_review.png`: the adaptive icon with its 66dp and 72dp circles, the mono layer, and the splash icon with its 160dp circle

## What pack.py does

1. **Un-premultiply.** Godot writes `sRGB(colour x coverage)` with alpha = coverage. `pack.py` undoes this with a gamma-2.2 approximation, so glass and anti-aliased edges keep their true colour.
2. **Trim and resize.** It trims to the content and downscales with LANCZOS to the target size:
   - long side, or the exact width or height (rover body width 420, cannon height 300)
   - a fixed scale for Gloob gear (128 px per unit) and boss gear (256 px per unit)
3. **Bloom.** The blurred emission pass is screened over the sprite and spills out as a soft halo.
4. **Outline.** A soft "sticker" outline (#1A0F3C at 70%, 3 px) goes around the outer silhouette only, so glass stays clear.
5. **Manifest.** Anchors are mapped into the final image and `game/assets/sprites/manifest.json` is updated. The "about" and "conventions" sections in that file describe every field.

## Conventions worth knowing

- **Rover bodies** use an oblique (cabinet) projection: the model is sheared so that depth slides up and to the left. You see the top and the front (left) side, while every wheel face stays a perfect circle and the ground line stays horizontal.
  - Wheels are separate face-on sprites that spin at runtime. `wheel_kind` says what a vehicle stands on:
    `wheel` (spins), `thruster` (Hover Tank, Jet Bike, UFO Saucer, Lunar Lander: a glowing pad that does not spin) or
    `foot` (Snowmobile skis, Mech Walker feet: side-view sprites that do not spin; the walker's feet step while it moves).
  - Vehicles with wheels of different sizes (Tractor, F1 Racer, Hot Rod) carry `wheel_sizes`: one factor per wheel,
    relative to `wheel_scale`. Tracked vehicles draw their road wheels as `wheels`.
  - Draw order: body, then cannon (its pivot at `cannon_mount`), then wheels.
  - Relative scales: the cannon's texture scale is `cannon_scale[id]` times the body scale. The wheel's displayed width is `wheel_scale` times the body width.
- **Cannons** point straight up. The pivot is the mount (bottom centre). The muzzle is at the top; twin spread also has `muzzles` for its three barrels.
- **Side weapons** (`sides/<id>.png`, 150 px tall) are small upright pods with a `pivot` (bottom centre) and a `muzzle`.
  The game draws two pods beside the rover, or one Arc Drone above it.
- **Gear and boss accessories** are modelled around a reference Gloob sphere of radius 1:
  - `attach` is the point that sits on the outline at `angle_deg` (90 = top).
  - `gloob_center` is where the Gloob's centre falls in the image (it can lie outside 0..1).
  - `ref_radius` is 128 or 256. Scale by Gloob radius / ref_radius.
  - `layer` is `back` for `hive_wings`.
- **Coin strip:** 8 frames of 120x120, laid out horizontally, covering 0 to 157.5 degrees. The coin is symmetric, so the loop is seamless.

## App icon and store art (`pack.py appicon feature`)

| Output | Content |
|---|---|
| `app/src/main/res/drawable-*dpi/ic_launcher_fg.png` | Adaptive foreground. 108dp canvas; the important content is inside the 66dp circle |
| `ic_launcher_bg.png` (same folders) | Night-to-magenta starburst background |
| `ic_launcher_mono.png` (same folders) | White silhouette of the Gloob, bolt and cannon, for themed icons |
| `splash_icon.png` (same folders) | Gloob and bolt only. 240dp canvas; content inside the 160dp circle |
| `app/src/main/res/mipmap-anydpi-v26/ic_launcher(_round).xml` | Adaptive-icon definitions using the three layers above |
| `app/src/main/res/mipmap-*dpi/ic_launcher(_round).webp` | Legacy icons at 48dp: the visible 72dp area, with a rounded-square or circle mask |
| `store/icon_512.png` | Store icon |
| `store/feature_1024x500.png` | Feature graphic (the logo is its only text) |

The splash theme (`values/themes.xml`) points at `@drawable/splash_icon`.

## Fonts

The logo letters are inflated from the real outlines of `game/assets/fonts/LilitaOne-Regular.ttf` (OFL); the studio reads that file directly.
