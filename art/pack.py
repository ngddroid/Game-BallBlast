#!/usr/bin/env python3
"""
Blobfall packer: lens photos (art/out/**.png + .json sidecars) -> game sprites, manifest, app icons, store art.

  python3 art/pack.py [group ...]      groups: rovers zippy pets pickups gear boss icons avatars logo appicon feature
                                       backdrops sheet (no argument = everything, in that order)

Every sprite: un-premultiply the Godot render, trim to content, LANCZOS downscale from the 2x+ supersampled
render, soft bloom from the emission-only glow pass, then a soft dark "sticker" outline (#1A0F3C @ 70 %, 3 px).
Anchors projected by the lens are converted to normalized image coordinates (0..1, origin top-left) and written
to game/assets/sprites/manifest.json.
"""
import json
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageMath

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(BASE, '..'))
RAW = os.path.join(BASE, 'out')
SPR = os.path.join(ROOT, 'game', 'assets', 'sprites')
RES = os.path.join(ROOT, 'app', 'src', 'main', 'res')
STORE = os.path.join(ROOT, 'store')
MANIFEST = os.path.join(SPR, 'manifest.json')
FONT = os.path.join(ROOT, 'game', 'assets', 'fonts', 'LilitaOne-Regular.ttf')

NIGHT = (0x1A, 0x0F, 0x3C)
OUTLINE_ALPHA = 0.70
OUTLINE_PX = 3
PAD = 7  # transparent margin around the outline

ROVERS = ['classic_zip', 'monster_wheels', 'hover_tank', 'candy_cart', 'steam_crawler', 'star_shuttle', 'moon_buggy', 'tread_tank', 'blaze_rig', 'jet_bike',
          'police_cruiser', 'ambulance', 'f1_racer', 'tractor', 'ice_cream_van', 'school_bus', 'bulldozer', 'mars_rover', 'snowmobile', 'ufo_saucer', 'garbage_truck', 'cement_mixer', 'taxi_cab', 'hot_rod', 'pirate_cart', 'dragon_wagon', 'lunar_lander', 'mech_walker', 'pumpkin_coach', 'tuk_tuk']
HOVER = ('hover_tank', 'jet_bike', 'ufo_saucer', 'lunar_lander')
FOOT = ('snowmobile', 'mech_walker')
SIDES = ['wing_blasters', 'seeker_missiles', 'arc_drone', 'side_lasers']
CANNONS = ['blaster', 'twin_spread', 'pulse_laser', 'ricochet', 'rocket_pod', 'gatling', 'tesla_coil', 'plasma_orb', 'frost_shard',
           'scatter_gun', 'burst_rifle', 'wave_gun', 'flame_jet', 'boomerang', 'star_thrower', 'acid_spitter', 'bubble_mortar', 'spiral_blaster', 'star_sniper', 'rail_gun', 'swarm_launcher', 'prism_beam', 'thunder_cannon', 'shrapnel_cannon', 'cryo_storm', 'inferno', 'void_launcher', 'sun_lance', 'meteor_gun', 'rainbow_ray']

manifest = {}


# ------------------------------------------------------------------ raw photo handling
def unpremultiply(im):
    """Godot writes sRGB(colour * coverage) with alpha = coverage; undo it (gamma-2.2 approximation)."""
    r, g, b, a = im.split()
    f = ImageMath.unsafe_eval('(255.0/max(a,1.0))**0.4545', a=a.convert('F'))
    ch = [ImageMath.unsafe_eval('min(float(c)*f,255.0)', c=c, f=f).convert('L') for c in (r, g, b)]
    return Image.merge('RGBA', ch + [a])


def load(rel):
    im = unpremultiply(Image.open(os.path.join(RAW, rel + '.png')).convert('RGBA'))
    js = json.load(open(os.path.join(RAW, rel + '.json')))
    gp = os.path.join(RAW, rel + '_glow.png')
    glow = Image.open(gp).convert('RGB') if os.path.exists(gp) else None
    return im, js, glow


def dilate(a, r):
    out = a.copy()
    rr = r + 0.35
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if (dx or dy) and dx * dx + dy * dy <= rr * rr:
                out = ImageChops.lighter(out, ImageChops.offset(a, dx, dy))
    return out


def outline(img, px=OUTLINE_PX, alpha=OUTLINE_ALPHA, color=NIGHT):
    if px <= 0:
        return img
    a = img.getchannel('A')
    dil = dilate(a, px)
    interior = a.point(lambda v: 255 if v > 10 else 0).filter(ImageFilter.MinFilter(3))
    ring = ImageChops.subtract(dil, interior).filter(ImageFilter.GaussianBlur(0.6))
    ring = ring.point(lambda v: int(v * alpha))
    layer = Image.new('RGBA', img.size, color + (0,))
    layer.putalpha(ring)
    layer.alpha_composite(img)
    return layer


def bloom(img, glow, radius, strength=1.0):
    """Screen the blurred emission over the sprite and let it spill outside as a soft halo."""
    if glow is None:
        return img
    g = glow.filter(ImageFilter.GaussianBlur(radius))
    g2 = glow.filter(ImageFilter.GaussianBlur(radius * 2.6))
    g = ImageChops.add(g.point(lambda v: min(255, int(v * 0.9 * strength))), g2.point(lambda v: min(255, int(v * 0.8 * strength))))
    rgb = img.convert('RGB')
    a = img.getchannel('A')
    lit = ImageChops.screen(rgb, g.point(lambda v: int(v * 0.55)))
    rgb = Image.composite(lit, rgb, a)
    sprite = Image.merge('RGBA', list(rgb.split()) + [a])
    lum = ImageChops.lighter(ImageChops.lighter(g.getchannel(0), g.getchannel(1)), g.getchannel(2))
    halo_col = g.point(lambda v: min(255, int(v * 2.2 + 20)))
    halo = Image.merge('RGBA', list(halo_col.split()) + [lum.point(lambda v: min(255, int(v * 1.1)))])
    base = Image.new('RGBA', img.size, (0, 0, 0, 0))
    base.alpha_composite(halo)
    base.alpha_composite(sprite)
    return base


class Xf:
    """Raw-photo pixel -> final-image pixel mapping."""

    def __init__(self, x0, y0, s, ox, oy, w, h):
        self.x0, self.y0, self.s, self.ox, self.oy, self.w, self.h = x0, y0, s, ox, oy, w, h

    def px(self, p):
        return ((p[0] - self.x0) * self.s + self.ox, (p[1] - self.y0) * self.s + self.oy)

    def norm(self, p):
        x, y = self.px(p)
        return [round(x / self.w, 4), round(y / self.h, 4)]


def finish(rel, width=None, height=None, long=None, scale=None, center=None, square=False, glow_strength=1.0,
           outline_px=OUTLINE_PX, pad=PAD, min_pad=None):
    """Trim + downscale + bloom + outline. Exactly one of width/height/long/scale.
    center: anchor name kept at the exact image centre (wheels, coin frames). Returns (image, Xf, sidecar)."""
    im, js, glow = load(rel)
    a = im.getchannel('A').point(lambda v: 255 if v > 3 else 0)
    x0, y0, x1, y1 = a.getbbox()
    if center:
        cx, cy = js['anchors'][center]
        hw = max(cx - x0, x1 - cx)
        hh = max(cy - y0, y1 - cy)
        if square:
            hw = hh = max(hw, hh)
        x0, x1, y0, y1 = cx - hw, cx + hw, cy - hh, cy + hh
    cw, ch = x1 - x0, y1 - y0
    if scale is not None:
        s = scale
    elif width is not None:
        s = (width - 2 * pad) / cw
    elif height is not None:
        s = (height - 2 * pad) / ch
    else:
        s = (long - 2 * pad) / max(cw, ch)
    W = round(cw * s) + 2 * pad
    H = round(ch * s) + 2 * pad
    if width is not None:
        W = width
    if height is not None:
        H = height
    if long is not None:
        if cw >= ch:
            W = long
        else:
            H = long
    if square and long is not None:
        W = H = long
    box = (x0, y0, x1, y1)
    content = im.crop(box).resize((max(1, round(cw * s)), max(1, round(ch * s))), Image.LANCZOS)
    ox = (W - content.width) // 2
    oy = (H - content.height) // 2
    canvas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    canvas.alpha_composite(content, (ox, oy))
    if glow is not None and glow_strength > 0:
        gc = glow.crop(box).resize(content.size, Image.LANCZOS)
        gcan = Image.new('RGB', (W, H), (0, 0, 0))
        gcan.paste(gc, (ox, oy))
        canvas = bloom(canvas, gcan, max(1.5, max(W, H) * 0.011), glow_strength)
    canvas = outline(canvas, outline_px)
    xf = Xf(x0, y0, content.width / cw, ox, oy, W, H)
    return canvas, xf, js


def save(img, rel):
    path = os.path.join(SPR, rel + '.png')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    return path


def entry(rel, img, pivot=(0.5, 0.5), **extra):
    e = {'path': rel + '.png', 'size': [img.width, img.height], 'pivot': [round(pivot[0], 4), round(pivot[1], 4)]}
    e.update(extra)
    manifest[rel] = e
    return e


def final_ppu(js, xf):
    return round(js['ppu'] * xf.s, 4) if js.get('ppu') else None


# ------------------------------------------------------------------ 1 + 2. rovers and cannons
def rovers():
    cannon_ppu = {}
    for cid in CANNONS:
        img, xf, js = finish('cannons/' + cid, height=300)
        rel = 'cannons/' + cid
        save(img, rel)
        an = js['anchors']
        ex = {'muzzle': xf.norm(an['muzzle']), 'ppu': final_ppu(js, xf)}
        if 'muzzle_l' in an:
            ex['muzzles'] = [xf.norm(an['muzzle_l']), xf.norm(an['muzzle']), xf.norm(an['muzzle_r'])]
        entry(rel, img, xf.norm(an['pivot']), **ex)
        cannon_ppu[cid] = final_ppu(js, xf)
    for rid in ROVERS:
        img, xf, js = finish('rovers/%s_body' % rid, width=420)
        rel = 'rovers/%s_body' % rid
        save(img, rel)
        wname = 'thruster' if rid in HOVER else ('foot' if rid in FOOT else 'wheel')
        wimg, wxf, wjs = finish('rovers/%s_%s' % (rid, wname), long=150, center='center', square=True)
        wrel = 'rovers/%s_%s' % (rid, wname)
        save(wimg, wrel)
        an = js['anchors']
        bppu = final_ppu(js, xf)
        wppu = final_ppu(wjs, wxf)
        wheels, diam = [], []
        i = 0
        while 'wheel%d' % i in an:
            c = xf.px(an['wheel%d' % i])
            t = xf.px(an['wheel%d_top' % i])
            wheels.append(xf.norm(an['wheel%d' % i]))
            diam.append(2 * math.hypot(t[0] - c[0], t[1] - c[1]))
            i += 1
        ground = xf.norm(an['ground'])[1]
        # wheels of different sizes on one vehicle (tractor, racer, hot rod): size of each wheel relative to the
        # wheel sprite's own radius, written only when they differ
        sizes = []
        if wname == 'wheel':
            wc = wxf.px(wjs['anchors']['center'])
            wr = wxf.px(wjs['anchors']['rim'])
            r_model = math.hypot(wr[0] - wc[0], wr[1] - wc[1]) * bppu / wppu
            sizes = [round((d / 2) / r_model, 3) for d in diam]
        extra_sizes = {}
        if sizes and max(sizes) / min(sizes) > 1.05:
            top = max(sizes)
            extra_sizes = {'wheel_sizes': [round(x / top, 3) for x in sizes]}
        entry(wrel, wimg, wxf.norm(wjs['anchors']['center']), ppu=wppu,
              spin=(wname == 'wheel'))
        entry(rel, img, (0.5, ground),
              ppu=bppu,
              wheels=wheels,
              wheel_sprite=wrel + '.png',
              wheel_kind=wname,
              wheel_scale=round((wimg.width / wppu) / (img.width / bppu), 4),
              wheel_texture_scale=round(bppu / wppu, 4),
              wheel_diameter=round(sum(diam) / len(diam) / img.width, 4),
              cannon_mount=xf.norm(an['mount']),
              cannon_scale={cid: round(bppu / p, 4) for cid, p in cannon_ppu.items()},
              ground_y=ground, **extra_sizes)


# ------------------------------------------------------------------ side weapons (pods beside the rover)
def sides():
    for sid in SIDES:
        img, xf, js = finish('sides/' + sid, height=150)
        rel = 'sides/' + sid
        save(img, rel)
        an = js['anchors']
        entry(rel, img, xf.norm(an['pivot']), muzzle=xf.norm(an['muzzle']), ppu=final_ppu(js, xf))


# ------------------------------------------------------------------ manifest + contact sheet
def write_manifest():
    old = {}
    if os.path.exists(MANIFEST):
        try:
            old = json.load(open(MANIFEST)).get('sprites', {})
        except Exception:
            old = {}
    old.update(manifest)
    doc = {
        'about': 'Blobfall sprite manifest (generated by art/pack.py). Coordinates are normalized image coordinates '
                 '(0..1, origin top-left, y down). size = [w, h] px. pivot = suggested origin. ppu = final pixels per '
                 'studio world unit, so sprites with ppu can be combined at true relative scale.',
        'conventions': {
            'rover_body': 'wheels = near wheel centres; draw order body -> cannon -> wheels. Wheel/thruster sprite: '
                          'draw centred on each wheels[i], displayed width = wheel_scale * body displayed width '
                          '(= texture scale body_scale * wheel_texture_scale). spin=false for hover thrusters. '
                          'cannon_mount = where the cannon pivot (bottom centre) goes; cannon texture scale = '
                          'body_scale * cannon_scale[cannon_id]. ground_y = wheel/hover ground contact line. '
                          'pivot = (0.5, ground_y).',
            'cannon': 'points up; pivot = mount (bottom centre); muzzle = projectile spawn; muzzles = per barrel.',
            'gear_boss': 'attach = point on the Gloob outline at angle_deg (90 = top, 0 = right, CCW); gloob_center = '
                         'where the Gloob centre falls in this image (may be outside 0..1); designed for a Gloob '
                         'radius of ref_radius px, scale by (radius / ref_radius); layer = front|back.',
            'coin_strip': 'frames laid out horizontally, frame_size px each, loop in order.',
        },
        'outline': {'color': '#1A0F3C', 'alpha': OUTLINE_ALPHA, 'px': OUTLINE_PX},
        'sprites': dict(sorted(old.items())),
    }
    os.makedirs(SPR, exist_ok=True)
    with open(MANIFEST, 'w') as f:
        json.dump(doc, f, indent=1)


def sheet():
    order = ['rovers', 'cannons', 'zippy', 'pets', 'pickups', 'gear', 'boss', 'icons', 'avatars', 'logo']
    rows = []
    try:
        font = ImageFont.truetype(FONT, 28)
        small = ImageFont.truetype(FONT, 14)
    except Exception:
        font = small = ImageFont.load_default()
    W = 2400
    for folder in order:
        d = os.path.join(SPR, folder)
        if not os.path.isdir(d):
            continue
        files = sorted(f for f in os.listdir(d) if f.endswith('.png'))
        if not files:
            continue
        cell = 230 if folder not in ('rovers', 'logo') else 460
        if folder == 'icons':
            cell = 200
        tiles = []
        for f in files:
            im = Image.open(os.path.join(d, f)).convert('RGBA')
            k = min(1.0, (cell - 20) / max(im.width, im.height))
            if k < 1.0:
                im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
            tiles.append((f[:-4], im))
        per = max(1, W // cell)
        nrow = (len(tiles) + per - 1) // per
        block = Image.new('RGBA', (W, 50 + nrow * (cell + 18)), (24, 16, 48, 255))
        dr = ImageDraw.Draw(block)
        dr.text((16, 10), folder.upper(), font=font, fill=(255, 201, 60, 255))
        for i, (name, im) in enumerate(tiles):
            x = (i % per) * cell
            y = 50 + (i // per) * (cell + 18)
            dark = ((i % per) + (i // per)) % 2 == 0
            dr.rectangle([x + 2, y, x + cell - 2, y + cell], fill=(43, 23, 102, 255) if dark else (240, 236, 250, 255))
            block.alpha_composite(im, (x + (cell - im.width) // 2, y + (cell - im.height) // 2))
            dr.text((x + 6, y + cell + 1), name[:30], font=small, fill=(220, 210, 255, 255))
        rows.append(block)
    if not rows:
        return
    out = Image.new('RGBA', (W, sum(r.height for r in rows)), (24, 16, 48, 255))
    y = 0
    for r in rows:
        out.alpha_composite(r, (0, y))
        y += r.height
    out.convert('RGB').save(os.path.join(RAW, 'contact_all.png'), optimize=True)
    print('contact sheet', out.size)


def assembled():
    """Compose every rover with a cannon using ONLY the manifest + final sprites (validates the anchors)."""
    m = json.load(open(MANIFEST))['sprites']
    tiles = []
    for i, rid in enumerate(ROVERS):
        b = m['rovers/%s_body' % rid]
        cid = CANNONS[i % len(CANNONS)]
        c = m['cannons/' + cid]
        body = Image.open(os.path.join(SPR, b['path'])).convert('RGBA')
        can = Image.open(os.path.join(SPR, c['path'])).convert('RGBA')
        wheel = Image.open(os.path.join(SPR, b['wheel_sprite'])).convert('RGBA')
        k = b['cannon_scale'][cid]
        can = can.resize((round(can.width * k), round(can.height * k)), Image.LANCZOS)
        ww = round(b['wheel_scale'] * body.width)
        wheel = wheel.resize((ww, ww), Image.LANCZOS)
        W, H = body.width + 80, round(body.height * 1.45) + can.height + 60
        t = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        bx, by = 40, H - round(body.height * 1.45) - 10
        t.alpha_composite(body, (bx, by))
        mx, my = b['cannon_mount']
        px, py = c['pivot']
        t.alpha_composite(can, (round(bx + mx * body.width - px * can.width), round(by + my * body.height - py * can.height)))
        for (wx, wy) in b['wheels']:
            t.alpha_composite(wheel, (round(bx + wx * body.width - ww / 2), round(by + wy * body.height - ww / 2)))
        d = ImageDraw.Draw(t)
        gy = by + b['ground_y'] * body.height
        d.line([(0, gy), (W, gy)], fill=(255, 201, 60, 160), width=1)
        tiles.append(t)
    W = sum(t.width for t in tiles)
    H = max(t.height for t in tiles)
    out = Image.new('RGBA', (W, H * 2), (255, 255, 255, 255))
    d = ImageDraw.Draw(out)
    d.rectangle([0, 0, W, H], fill=(43, 23, 102, 255))
    d.rectangle([0, H, W, 2 * H], fill=(240, 236, 250, 255))
    x = 0
    for t in tiles:
        out.alpha_composite(t, (x, H - t.height))
        out.alpha_composite(t, (x, 2 * H - t.height))
        x += t.width
    out.convert('RGB').save(os.path.join(RAW, 'rovers_assembled.png'))


def simple(folder, names, prefix='', pivot=None, **kw):
    for n in names:
        img, xf, js = finish('%s/%s%s' % (folder, prefix, n), **kw)
        rel = '%s/%s%s' % (folder, prefix, n)
        save(img, rel)
        pv = pivot(img) if callable(pivot) else (0.5, 0.5)
        entry(rel, img, pv)


def zippy():
    simple('zippy', ['happy', 'wow', 'sad', 'cheer'], 'zippy_', pivot=lambda im: (0.5, (im.height - PAD) / im.height), long=520)


def pets():
    simple('pets', ['spark', 'orbi', 'buzz', 'shelly'], long=260)


def avatars():
    simple('avatars', [str(i) for i in range(1, 9)], 'avatar_', long=240)


CAPS = ['pu_rapid', 'pu_spread', 'pu_freeze', 'pu_shield', 'pu_magnet', 'pu_bomb']


def pickups():
    simple('pickups', ['coin', 'gem', 'heart'], long=120)
    simple('pickups', CAPS, long=140)
    # spinning coin strip: identical scale and centre for every frame
    f0, xf0, _ = finish('pickups/coin_f0', long=120, center='center', square=True)
    strip = Image.new('RGBA', (120 * 8, 120), (0, 0, 0, 0))
    for i in range(8):
        im, xf, js = finish('pickups/coin_f%d' % i, scale=xf0.s, center='center', square=True)
        strip.alpha_composite(im, (i * 120 + (120 - im.width) // 2, (120 - im.height) // 2))
    save(strip, 'pickups/coin_strip')
    entry('pickups/coin_strip', strip, (0.5, 0.5), frames=8, frame_size=[120, 120], fps_hint=14,
          note='frames 0..7 = 0..157.5 deg around the vertical axis; the coin is symmetric so the loop is seamless')


# angle on the outline (deg, 90 = top) and draw layer relative to the Gloob
GEAR_META = {'crown_small': (90, 'front'), 'fuse': (90, 'front'), 'coil': (90, 'front'), 'horseshoe_hat': (90, 'front'),
             'plus_badge': (52, 'front'), 'fins': (0, 'front'), 'ice_cap': (90, 'front'), 'shield_plate': (90, 'front')}
BOSS_META = {'king_crown': (90, 'front'), 'magma_horns': (90, 'front'), 'frost_crown': (90, 'front'),
             'mecha_helmet': (90, 'front'), 'twin_band_a': (90, 'front'), 'twin_band_b': (90, 'front'),
             'hive_tiara': (90, 'front'), 'hive_wings': (90, 'back'), 'void_horns': (90, 'front'), 'nebula_halo': (90, 'front')}
NOTES = {'fins': 'both fins in one image: place by gloob_center (attach = right fin root)',
         'shield_plate': 'one plate centred on the top of the outline; rotate around gloob_center to add more',
         'twin_band_a': 'pink band for twin A', 'twin_band_b': 'cyan band for twin B',
         'hive_wings': 'draw behind the Gloob, together with hive_tiara'}


def accessories(folder, meta, ref):
    for n, (ang, layer) in meta.items():
        img, xf, js = finish('%s/%s' % (folder, n), scale=None if False else ref / js_ppu('%s/%s' % (folder, n)))
        rel = '%s/%s' % (folder, n)
        save(img, rel)
        an = js['anchors']
        att = xf.norm(an['attach'])
        e = entry(rel, img, att, attach=att, angle_deg=ang, gloob_center=xf.norm(an['center']), ref_radius=ref, layer=layer)
        if n in NOTES:
            e['note'] = NOTES[n]
        if max(img.size) > 420 and folder == 'boss':
            print('  WARNING', rel, img.size, '> 420')


def js_ppu(rel):
    return json.load(open(os.path.join(RAW, rel + '.json')))['ppu']


def gear():
    accessories('gear', GEAR_META, 128)


def boss():
    accessories('boss', BOSS_META, 256)


ICONS = ["coin", "gem", "star", "star_empty", "heart", "chest_wood", "chest_wood_open", "chest_gold", "chest_gold_open",
         "chest_boss", "chest_boss_open", "gear", "lock", "trophy", "shop", "garage", "play", "route", "quests", "gift",
         "factory", "calendar", "lightning", "clock", "palette", "paw", "rocket", "music", "sound", "vibration", "info",
         "check", "close", "back_arrow", "plus", "trail", "target", "crown", "flame"]


def icons():
    simple('icons', ICONS, long=192)


def logo():
    for n, w in (('logo', 1000), ('logo_sub', 600)):
        img, xf, js = finish('logo/' + n, width=w)
        save(img, 'logo/' + n)
        entry('logo/' + n, img, (0.5, 0.5))


# ------------------------------------------------------------------ app icon, splash, store art
DPIS = [('mdpi', 1.0), ('hdpi', 1.5), ('xhdpi', 2.0), ('xxhdpi', 3.0), ('xxxhdpi', 4.0)]


def prepared(rel, glow_strength=1.0):
    """Raw photo -> trimmed RGBA with bloom applied at raw resolution."""
    im, js, glow = load(rel)
    bb = im.getchannel('A').point(lambda v: 255 if v > 3 else 0).getbbox()
    im = im.crop(bb)
    if glow is not None and glow_strength > 0:
        pad = 40
        big = Image.new('RGBA', (im.width + 2 * pad, im.height + 2 * pad), (0, 0, 0, 0))
        big.alpha_composite(im, (pad, pad))
        g = Image.new('RGB', big.size, (0, 0, 0))
        g.paste(glow.crop(bb), (pad, pad))
        im = bloom(big, g, max(3, max(big.size) * 0.008), glow_strength)
        im = im.crop(im.getchannel('A').point(lambda v: 255 if v > 3 else 0).getbbox())
    return im


def fit_circle(img, radius, size):
    """Scale + centre so every visible pixel lies inside a circle of `radius` around the canvas centre."""
    a = img.getchannel('A')
    k = 4
    small = a.resize((max(1, img.width // k), max(1, img.height // k)), Image.BOX)
    px = small.load()
    pts = [((x + 0.5) * k, (y + 0.5) * k) for y in range(small.height) for x in range(small.width) if px[x, y] > 60]
    # centre: midpoint of the extreme points (good enough for compact compositions), refined a few times
    cx, cy = img.width / 2, img.height / 2
    for _ in range(30):
        far = max(pts, key=lambda p: (p[0] - cx) ** 2 + (p[1] - cy) ** 2)
        cx += (far[0] - cx) * 0.04
        cy += (far[1] - cy) * 0.04
    maxd = max(math.hypot(p[0] - cx, p[1] - cy) for p in pts)
    s = radius / maxd
    im2 = img.resize((max(1, round(img.width * s)), max(1, round(img.height * s))), Image.LANCZOS)
    canvas = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(im2, (round(size / 2 - cx * s), round(size / 2 - cy * s)))
    return canvas


def lut_rgb(gray, stops):
    """Map an L image through colour stops [(t, (r,g,b)), ...]."""
    tables = [[], [], []]
    for v in range(256):
        t = v / 255
        for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
            if t0 <= t <= t1:
                q = (t - t0) / max(1e-6, t1 - t0)
                for ch in range(3):
                    tables[ch].append(round(c0[ch] + (c1[ch] - c0[ch]) * q))
                break
        else:
            for ch in range(3):
                tables[ch].append(stops[-1][1][ch])
    return Image.merge('RGB', [gray.point(tables[ch]) for ch in range(3)])


def radial(size, center, radius):
    """L image: 0 at centre -> 255 at `radius` (clamped)."""
    # Pillow's gradient reaches 255 at the corners (r = 181); rescale so 255 is at r = 128, the square's inscribed circle
    g = Image.radial_gradient('L').point(lambda v: min(255, round(v * 255 / 181)))
    k = radius / 128.0
    big = g.resize((max(1, round(256 * k)), max(1, round(256 * k))), Image.BILINEAR)
    out = Image.new('L', size, 255)
    out.paste(big, (round(center[0] - big.width / 2), round(center[1] - big.height / 2)))
    return out


def starburst(S):
    c = (S * 0.5, S * 0.46)
    base = lut_rgb(radial((S, S), c, S * 0.78), [(0.0, (255, 74, 170)), (0.22, (214, 52, 172)), (0.5, (110, 36, 178)), (0.78, (52, 22, 112)), (1.0, (26, 15, 60))])
    rays = Image.new('L', (S, S), 0)
    d = ImageDraw.Draw(rays)
    n = 16
    for i in range(n):
        a0 = 360.0 * i / n + 4
        d.pieslice([c[0] - S * 1.5, c[1] - S * 1.5, c[0] + S * 1.5, c[1] + S * 1.5], a0, a0 + 360.0 / n / 2, fill=255)
    fall = radial((S, S), c, S * 0.7).point(lambda v: int(max(0, 255 - v) * 0.16))
    rays = ImageChops.multiply(rays, fall).filter(ImageFilter.GaussianBlur(S * 0.004))
    img = Image.composite(Image.new('RGB', (S, S), (255, 255, 255)), base, rays).convert('RGBA')
    sd = ImageDraw.Draw(img)
    import random
    rnd = random.Random(5)
    for i in range(46):
        x, y = rnd.random() * S, rnd.random() * S
        r = S * (0.002 + rnd.random() * 0.004)
        sd.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, 150 + rnd.randint(0, 100)))
    return img


def composed_icon(S=1024):
    bg = starburst(S)
    fg = fit_circle(prepared('brand/icon_fg'), S * 0.325, S)
    fg = outline(fg, round(S * 0.007))
    full = bg.copy()
    full.alpha_composite(fg)
    return bg, fg, full


def appicon():
    S = 1024
    bg, fg, full = composed_icon(S)
    mono_raw, _, _ = load('brand/icon_mono')
    lum = mono_raw.convert('L').point(lambda v: max(0, min(255, int((v - 50) * 255 / 150))))
    ma = ImageChops.multiply(mono_raw.getchannel('A'), lum)
    mono = Image.merge('RGBA', [Image.new('L', mono_raw.size, 255)] * 3 + [ma])
    mono = mono.crop(ma.point(lambda v: 255 if v > 3 else 0).getbbox())
    mono = fit_circle(mono, S * 0.30, S)
    splash = fit_circle(prepared('brand/splash'), 960 * (160 / 240) / 2 * 0.98, 960)
    splash = outline(splash, 6)
    for name, k in DPIS:
        dd = os.path.join(RES, 'drawable-' + name)
        os.makedirs(dd, exist_ok=True)
        px = round(108 * k)
        fg.resize((px, px), Image.LANCZOS).save(os.path.join(dd, 'ic_launcher_fg.png'), optimize=True)
        bg.convert('RGB').resize((px, px), Image.LANCZOS).save(os.path.join(dd, 'ic_launcher_bg.png'), optimize=True)
        mono.resize((px, px), Image.LANCZOS).save(os.path.join(dd, 'ic_launcher_mono.png'), optimize=True)
        sp = round(240 * k)
        splash.resize((sp, sp), Image.LANCZOS).save(os.path.join(dd, 'splash_icon.png'), optimize=True)
    # legacy launcher icons: the 72dp visible part of the adaptive icon
    m = round(S * 18 / 108)
    visible = full.crop((m, m, S - m, S - m))
    for name, k in DPIS:
        md = os.path.join(RES, 'mipmap-' + name)
        os.makedirs(md, exist_ok=True)
        px = round(48 * k)
        sq = visible.resize((px * 4, px * 4), Image.LANCZOS)
        mask = Image.new('L', sq.size, 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, sq.width - 1, sq.height - 1], radius=round(sq.width * 0.2), fill=255)
        a = sq.copy()
        a.putalpha(mask)
        a.resize((px, px), Image.LANCZOS).save(os.path.join(md, 'ic_launcher.webp'), 'WEBP', quality=95, method=6)
        mask = Image.new('L', sq.size, 0)
        ImageDraw.Draw(mask).ellipse([0, 0, sq.width - 1, sq.height - 1], fill=255)
        b = sq.copy()
        b.putalpha(mask)
        b.resize((px, px), Image.LANCZOS).save(os.path.join(md, 'ic_launcher_round.webp'), 'WEBP', quality=95, method=6)
    xml = ('<?xml version="1.0" encoding="utf-8"?>\n'
           '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
           '    <background android:drawable="@drawable/ic_launcher_bg" />\n'
           '    <foreground android:drawable="@drawable/ic_launcher_fg" />\n'
           '    <monochrome android:drawable="@drawable/ic_launcher_mono" />\n'
           '</adaptive-icon>\n')
    ad = os.path.join(RES, 'mipmap-anydpi-v26')
    os.makedirs(ad, exist_ok=True)
    for n in ('ic_launcher.xml', 'ic_launcher_round.xml'):
        with open(os.path.join(ad, n), 'w') as f:
            f.write(xml)
    os.makedirs(STORE, exist_ok=True)
    visible.convert('RGB').resize((512, 512), Image.LANCZOS).save(os.path.join(STORE, 'icon_512.png'), optimize=True)
    # review sheet: adaptive layers with the safe-zone circles, masks and the legacy icons
    rev = Image.new('RGBA', (S * 3 + 80, S + 40), (40, 40, 48, 255))
    rv = full.copy()
    dr = ImageDraw.Draw(rv)
    for dp, col in ((66, (0, 255, 0, 255)), (72, (255, 255, 0, 255))):
        r = S * dp / 108 / 2
        dr.ellipse([S / 2 - r, S / 2 - r, S / 2 + r, S / 2 + r], outline=col, width=3)
    rev.alpha_composite(rv, (20, 20))
    mono_v = Image.new('RGBA', (S, S), (60, 70, 90, 255))
    mono_v.alpha_composite(mono)
    rev.alpha_composite(mono_v, (S + 40, 20))
    sp_v = Image.new('RGBA', (960, 960), (26, 15, 60, 255))
    sp_v.alpha_composite(splash)
    ImageDraw.Draw(sp_v).ellipse([160, 160, 800, 800], outline=(0, 255, 0, 255), width=3)
    rev.alpha_composite(sp_v.resize((S, S)), (2 * S + 60, 20))
    rev.convert('RGB').save(os.path.join(RAW, 'appicon_review.png'))


def feature():
    W, H = 2048, 1000
    sky = lut_rgb(Image.linear_gradient('L').resize((W, H)), [(0.0, (26, 15, 60)), (0.45, (43, 23, 102)), (0.75, (91, 35, 181)), (1.0, (190, 60, 170))])
    glow = radial((W, H), (W * 0.58, H * 0.86), H * 0.9).point(lambda v: int(max(0, 255 - v) * 0.55))
    sky = Image.composite(Image.new('RGB', (W, H), (255, 80, 170)), sky, glow).convert('RGBA')
    d = ImageDraw.Draw(sky)
    import random
    rnd = random.Random(11)
    for i in range(140):
        x, y = rnd.random() * W, rnd.random() * H * 0.7
        r = 1.2 + rnd.random() * 2.6
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, 120 + rnd.randint(0, 135)))
    ground, _, _ = load('brand/feature_ground')
    sky.alpha_composite(ground.resize((W, H), Image.LANCZOS))

    def place(img, h=None, w=None, x=0, y=0, anchor='bl', ol=6):
        k = (h / img.height) if h else (w / img.width)
        im = img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS)
        im = outline(im, ol) if ol else im
        if anchor == 'bl':
            sky.alpha_composite(im, (round(x), round(y - im.height)))
        elif anchor == 'br':
            sky.alpha_composite(im, (round(x - im.width), round(y - im.height)))
        else:
            sky.alpha_composite(im, (round(x), round(y)))
    pad_im = lambda im: im
    place(prepared('brand/feature_gloobs'), h=H * 0.58, x=W * 0.5, y=H * 0.05, anchor='tl')
    place(prepared('brand/feature_rover'), h=H * 0.74, x=W * 0.975, y=H * 0.95, anchor='br')
    z = Image.open(os.path.join(SPR, 'zippy', 'zippy_cheer.png')).convert('RGBA')
    place(z, h=H * 0.56, x=W * 0.11, y=H * 0.965, anchor='bl', ol=0)
    lg = Image.open(os.path.join(SPR, 'logo', 'logo.png')).convert('RGBA')
    place(lg, w=W * 0.43, x=W * 0.03, y=H * 0.07, anchor='tl', ol=0)
    os.makedirs(STORE, exist_ok=True)
    sky.convert('RGB').resize((1024, 500), Image.LANCZOS).save(os.path.join(STORE, 'feature_1024x500.png'), optimize=True)


def backdrops():
    """Battle backdrops: see art/backdrops.py (composites out/backdrops/* into game/assets/backdrops/*.webp)."""
    sys.path.insert(0, BASE)
    import backdrops as bd
    bd.run()


GROUPS = {'icons': icons, 'rovers': rovers, 'sides': sides, 'zippy': zippy, 'pets': pets, 'pickups': pickups, 'gear': gear, 'boss': boss,
          'avatars': avatars, 'logo': logo, 'appicon': appicon, 'feature': feature, 'backdrops': backdrops}
SPRITE_FREE = {'backdrops', 'sheet'}  # groups that do not touch the sprite manifest


if __name__ == '__main__':
    jobs = sys.argv[1:] or list(GROUPS) + ['sheet']
    for j in jobs:
        if j == 'sheet':
            continue
        GROUPS[j]()
        print('packed', j)
    if any(j not in SPRITE_FREE for j in jobs):
        write_manifest()
    if 'sheet' in jobs or not sys.argv[1:]:
        sheet()
    if 'rovers' in jobs:
        assembled()
