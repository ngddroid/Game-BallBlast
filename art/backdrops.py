#!/usr/bin/env python3
"""
Blobfall backdrop compositor: art/out/backdrops/pP_T/*.png (passes from project/backdrops.gd) ->
game/assets/backdrops/pP_T.webp (1400 x 2400) plus review sheets in art/out.

  python3 art/backdrops.py [pP | pP_T ...] [--sheets-only]      (also: python3 art/pack.py backdrops)

Per image:
  1. sky.png is the base (exact colours).
  2. Each scenery layer (sky3d, far, mid, near) is un-premultiplied, pulled towards the sky colour behind it
     (atmospheric perspective, more towards its base where mist pools), desaturated, then blurred as a
     premultiplied image (depth of field) and laid over the canvas. Optional soft fog bands go between layers.
  3. The ground band (rendered at 2x) is downscaled and laid on top; above row 2070 only the side props
     (gprops pass) survive, so the lip edge is exactly on the 2070 row boundary.
  4. Bloom: the emission pass blurred at two radii and screened over everything.
"""
import json
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageMath

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(BASE, '..'))
RAW = os.path.join(BASE, 'out', 'backdrops')
OUT = os.path.join(BASE, 'out')
DST = os.path.join(ROOT, 'game', 'assets', 'backdrops')
FONT = os.path.join(ROOT, 'game', 'assets', 'fonts', 'LilitaOne-Regular.ttf')
SPR = os.path.join(ROOT, 'game', 'assets', 'sprites')

W, H = 1400, 2400
LIP = 2070
LAYERS = ['sky3d', 'far', 'mid', 'near']
NAMES = ['Candy Moon', 'Coral Lagoon', 'Lava Forge', 'Frost Comet', 'Neon City', 'Jungle Ruins', 'Desert Mirage', 'Nebula Core']
TODS = ['day', 'sunset', 'night']

# blur: gaussian radius (px). haze: pull towards the sky colour. mist: (row where it starts, row where it is
# full, extra haze[, row where it has faded out again]). sat: saturation. bright: brightness. alpha: layer opacity.
DEFAULT = {
    'sky3d': dict(blur=9.0, haze=0.18, sat=0.95, bright=1.0, alpha=0.94, mist=None),
    'far': dict(blur=8.0, haze=0.32, sat=0.85, bright=1.0, alpha=1.0, mist=(1480, 1630, 0.3)),
    'mid': dict(blur=5.0, haze=0.16, sat=0.95, bright=1.0, alpha=1.0, mist=(1600, 1760, 0.2)),
    'near': dict(blur=3.5, haze=0.04, sat=1.0, bright=1.0, alpha=1.0, mist=(1820, 2070, 0.1)),
}
# fog bands laid over the canvas after a layer: (after_layer, centre_row, half_height, alpha)
DEFAULT_FOG = [('far', 1625, 50, 0.3), ('mid', 1740, 50, 0.18)]
GLOW = dict(r1=5.0, a1=0.55, r2=22.0, a2=0.6)

# per planet overrides: {'far': {...}, 'fog': [...], 'glow': {...}, 'grade': {...}}; per time of day under 't0'..'t2'
PLANETS = {
    0: {},
    # the sea lives in the far layer (so the islands sit in it): keep it crisp near the shore, hazy only at the horizon
    1: {'far': dict(blur=3.0, haze=0.04, sat=1.0, mist=(1480, 1590, 0.6, 1720))},
    2: {'sky3d': dict(alpha=0.8)},
    3: {'far': dict(haze=0.16), 'mid': dict(haze=0.1), 'fog': [('far', 1625, 45, 0.2), ('mid', 1740, 45, 0.12)]},
    4: {'far': dict(haze=0.28, blur=6.0), 'mid': dict(haze=0.12)},
    5: {'fog': [('far', 1600, 70, 0.45), ('mid', 1720, 60, 0.3)]},
    6: {'far': dict(haze=0.22), 'mid': dict(haze=0.1), 'near': dict(haze=0.02), 'fog': [('far', 1615, 40, 0.25)]},
    7: {'fog': [], 'far': dict(haze=0.25, mist=None), 'mid': dict(haze=0.1, mist=None), 'near': dict(mist=None)},
}


def settings(p, t):
    cfg = {k: dict(v) for k, v in DEFAULT.items()}
    fog = list(DEFAULT_FOG)
    glow = dict(GLOW)
    grade = dict(sat=1.0, contrast=1.0, bright=1.0)
    for src in (PLANETS.get(p, {}), PLANETS.get(p, {}).get('t%d' % t, {})):
        for k, v in src.items():
            if k in cfg:
                cfg[k].update(v)
            elif k == 'fog':
                fog = list(v)
            elif k == 'glow':
                glow.update(v)
            elif k == 'grade':
                grade.update(v)
    return cfg, fog, glow, grade


# ------------------------------------------------------------------ image helpers
def unpremultiply(im):
    """Godot writes sRGB(colour * coverage) with alpha = coverage; undo it (gamma-2.2 approximation)."""
    r, g, b, a = im.split()
    f = ImageMath.unsafe_eval('(255.0/max(a,1.0))**0.4545', a=a.convert('F'))
    ch = [ImageMath.unsafe_eval('min(float(c)*f,255.0)', c=c, f=f).convert('L') for c in (r, g, b)]
    return Image.merge('RGBA', ch + [a])


def row_mask(fn, w=W, h=H):
    """'L' mask whose value depends on the row only: fn(y) -> 0..1."""
    col = Image.new('L', (1, h))
    col.putdata([max(0, min(255, int(round(fn(y) * 255)))) for y in range(h)])
    return col.resize((w, h), Image.NEAREST)


def smooth(a, b, x):
    if b == a:
        return 1.0 if x >= b else 0.0
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def soft_noise(w, h, cells_x, cells_y, seed):
    rnd = random.Random(seed)
    small = Image.new('L', (cells_x, cells_y))
    small.putdata([rnd.randint(0, 255) for _ in range(cells_x * cells_y)])
    return small.resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(max(w / cells_x, h / cells_y) * 0.35))


def blur_premul(im, r):
    if r <= 0:
        return im
    pm = im.convert('RGBa').filter(ImageFilter.GaussianBlur(r))
    return pm.convert('RGBA')


# ------------------------------------------------------------------ composite one backdrop
def composite(p, t):
    d = os.path.join(RAW, 'p%d_%d' % (p, t))
    meta = json.load(open(os.path.join(d, 'meta.json')))
    cfg, fog, glow, grade = settings(p, t)
    sky = Image.open(os.path.join(d, 'sky.png')).convert('RGB')
    canvas = sky.convert('RGBA')
    for name in LAYERS:
        c = cfg[name]
        lay = unpremultiply(Image.open(os.path.join(d, name + '.png')).convert('RGBA'))
        rgb = lay.convert('RGB')
        alpha = lay.getchannel('A')
        mist = c.get('mist')
        base_h = c['haze']
        if mist:
            y0, y1, extra = mist[:3]
            y2 = mist[3] if len(mist) > 3 else None
            hm = row_mask(lambda y: base_h + extra * smooth(y0, y1, y) * (1.0 - smooth(y1, y2, y) if y2 else 1.0))
        else:
            hm = Image.new('L', (W, H), int(base_h * 255))
        rgb = Image.composite(sky, rgb, hm)
        if c['sat'] != 1.0:
            rgb = ImageEnhance.Color(rgb).enhance(c['sat'])
        if c['bright'] != 1.0:
            rgb = ImageEnhance.Brightness(rgb).enhance(c['bright'])
        if c['alpha'] < 1.0:
            alpha = alpha.point(lambda v, k=c['alpha']: int(v * k))
        rgb.putalpha(alpha)
        canvas.alpha_composite(blur_premul(rgb, c['blur']))
        for (after, cy, hh, a) in fog:
            if after != name:
                continue
            band = row_mask(lambda y: a * pow(2.718, -((y - cy) / hh) ** 2))
            n = soft_noise(W, H, 9, 40, p * 10 + t + cy)
            band = ImageChops.multiply(band, n.point(lambda v: int(80 + v * 0.69)))
            canvas = Image.composite(sky.convert('RGBA'), canvas, band)
    # ground band
    gy0 = int(meta['ground_y0'])
    gh = H - gy0
    ground = unpremultiply(Image.open(os.path.join(d, 'ground.png')).convert('RGBA')).resize((W, gh), Image.LANCZOS)
    props = Image.open(os.path.join(d, 'gprops.png')).convert('RGBA').getchannel('A').resize((W, gh), Image.LANCZOS)
    cut = LIP - gy0
    ga = ground.getchannel('A')
    keep = Image.new('L', (W, gh), 0)
    keep.paste(255, (0, cut, W, gh))
    above = ImageChops.multiply(ga, props)
    keep.paste(above.crop((0, 0, W, cut)), (0, 0))
    ground.putalpha(keep)
    canvas.alpha_composite(ground, (0, gy0))
    out = canvas.convert('RGB')
    # bloom
    gp = os.path.join(d, 'glow.png')
    if os.path.exists(gp):
        g = Image.open(gp).convert('RGB')
        if g.getbbox():
            b1 = g.filter(ImageFilter.GaussianBlur(glow['r1'])).point(lambda v: int(min(255, v * glow['a1'])))
            b2 = g.filter(ImageFilter.GaussianBlur(glow['r2'])).point(lambda v: int(min(255, v * glow['a2'])))
            out = ImageChops.screen(out, ImageChops.add(b1, b2))
    if grade['sat'] != 1.0:
        out = ImageEnhance.Color(out).enhance(grade['sat'])
    if grade['contrast'] != 1.0:
        out = ImageEnhance.Contrast(out).enhance(grade['contrast'])
    if grade['bright'] != 1.0:
        out = ImageEnhance.Brightness(out).enhance(grade['bright'])
    return out


def save(img, p, t):
    os.makedirs(DST, exist_ok=True)
    path = os.path.join(DST, 'p%d_%d.webp' % (p, t))
    img.save(path, 'WEBP', quality=88, method=6)
    return path


# ------------------------------------------------------------------ review sheets
def _font(size):
    try:
        return ImageFont.truetype(FONT, size)
    except Exception:
        return ImageFont.load_default()


def contact():
    tw, th = 360, 617
    pad, top = 14, 46
    out = Image.new('RGB', (pad + 3 * (tw + pad) + 200, top + 8 * (th + pad + 8)), (22, 14, 44))
    dr = ImageDraw.Draw(out)
    f1, f2 = _font(30), _font(22)
    for t in range(3):
        dr.text((200 + pad + t * (tw + pad), 8), TODS[t].upper(), font=f1, fill=(255, 201, 60))
    for p in range(8):
        y = top + p * (th + pad + 8)
        dr.text((pad, y + 10), '%d' % p, font=f1, fill=(255, 201, 60))
        dr.text((pad, y + 48), NAMES[p], font=f2, fill=(220, 210, 255))
        for t in range(3):
            fp = os.path.join(DST, 'p%d_%d.webp' % (p, t))
            if not os.path.exists(fp):
                continue
            im = Image.open(fp).convert('RGB').resize((tw, th), Image.LANCZOS)
            x = 200 + pad + t * (tw + pad)
            out.paste(im, (x, y))
            ly = round(LIP * th / H)
            dr.line([(x - 6, y + ly), (x - 1, y + ly)], fill=(255, 80, 80), width=2)
    out.save(os.path.join(OUT, 'backdrops_contact.png'), optimize=True)
    print('contact sheet', out.size)


def _gloob(img, cx, cy, r, color, num):
    """Test object: glossy jelly ball with a white number, roughly how a Gloob reads in game."""
    S = 2
    size = int(r * 2 * S + 16 * S)
    g = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    dr = ImageDraw.Draw(g)
    c = size / 2
    R = r * S
    out_c = (26, 15, 60, 255)
    dr.ellipse([c - R - 4 * S, c - R - 4 * S, c + R + 4 * S, c + R + 4 * S], fill=out_c)
    dark = tuple(int(v * 0.72) for v in color)
    dr.ellipse([c - R, c - R, c + R, c + R], fill=dark + (255,))
    for k in range(24, 0, -1):
        rr = R * k / 24 * 0.98
        mix = 1 - k / 24
        col = tuple(int(dark[i] + (color[i] - dark[i]) * min(1, mix * 1.8)) for i in range(3))
        ox = -R * 0.18 * mix
        oy = -R * 0.22 * mix
        dr.ellipse([c + ox - rr, c + oy - rr, c + ox + rr, c + oy + rr], fill=col + (255,))
    hr = R * 0.32
    dr.ellipse([c - R * 0.55 - hr * 0.6, c - R * 0.62 - hr * 0.35, c - R * 0.55 + hr * 0.6, c - R * 0.62 + hr * 0.35], fill=(255, 255, 255, 170))
    f = _font(int(r * S * 0.9))
    tw = dr.textlength(num, font=f)
    dr.text((c - tw / 2, c - r * S * 0.55), num, font=f, fill=(255, 255, 255, 255), stroke_width=int(4 * S), stroke_fill=out_c)
    g = g.resize((size // S, size // S), Image.LANCZOS)
    img.alpha_composite(g, (int(cx - g.width / 2), int(cy - g.height / 2)))


def _rover(img):
    try:
        man = json.load(open(os.path.join(SPR, 'manifest.json')))['sprites']
        e = man['rovers/classic_zip_body']
        body = Image.open(os.path.join(SPR, e['path'])).convert('RGBA')
    except Exception:
        return
    width = 230
    k = width / body.width
    b = body.resize((width, round(body.height * k)), Image.LANCZOS)
    gy = e.get('ground_y', e['pivot'][1])
    x0 = 160 + 540 - width / 2
    y0 = LIP - gy * b.height
    wheel_e = man.get('rovers/classic_zip_wheel')
    img.alpha_composite(b, (int(x0), int(y0)))
    if wheel_e and 'wheels' in e:
        wim = Image.open(os.path.join(SPR, wheel_e['path'])).convert('RGBA')
        ww = round(e.get('wheel_scale', 0.25) * width)
        wim = wim.resize((ww, round(wim.height * ww / wim.width)), Image.LANCZOS)
        for wx, wy in e['wheels']:
            img.alpha_composite(wim, (int(x0 + wx * width - wim.width / 2), int(y0 + wy * b.height - wim.height / 2)))


def readability():
    picks = [(0, 0), (1, 1), (2, 2), (3, 0), (4, 2), (5, 1), (6, 0), (7, 2)]
    tw, th = 467, 800
    pad = 12
    out = Image.new('RGB', (pad + 4 * (tw + pad), pad + 2 * (th + pad) + 40), (22, 14, 44))
    dr = ImageDraw.Draw(out)
    f2 = _font(22)
    balls = [(330, 620, 170, (255, 63, 164), '48'), (860, 430, 120, (63, 224, 255), '17'), (1040, 1180, 90, (255, 201, 60), '9'),
             (520, 1260, 60, (92, 242, 168), '3'), (250, 1700, 110, (185, 120, 255), '25'), (760, 900, 75, (255, 122, 89), '6')]
    for i, (p, t) in enumerate(picks):
        fp = os.path.join(DST, 'p%d_%d.webp' % (p, t))
        if not os.path.exists(fp):
            continue
        im = Image.open(fp).convert('RGBA')
        for (x, y, r, c, n) in balls:
            _gloob(im, x, y, r, c, n)
        _rover(im)
        sm = im.convert('RGB').resize((tw, th), Image.LANCZOS)
        x = pad + (i % 4) * (tw + pad)
        y = pad + (i // 4) * (th + pad + 20)
        out.paste(sm, (x, y))
        dr.text((x + 4, y + th + 1), '%d %s - %s' % (p, NAMES[p], TODS[t]), font=f2, fill=(220, 210, 255))
    out.save(os.path.join(OUT, 'backdrops_readability.png'), optimize=True)
    print('readability sheet', out.size)


def run(args=()):
    args = list(args)
    sheets_only = '--sheets-only' in args
    sel = [a for a in args if a.startswith('p')]
    if not sheets_only:
        for p in range(8):
            for t in range(3):
                pid = 'p%d_%d' % (p, t)
                if sel and not any(pid == s or pid.startswith(s + '_') for s in sel):
                    continue
                if not os.path.exists(os.path.join(RAW, pid, 'meta.json')):
                    continue
                path = save(composite(p, t), p, t)
                print('backdrop', pid, os.path.getsize(path) // 1024, 'KB')
    contact()
    readability()
    total = sum(os.path.getsize(os.path.join(DST, f)) for f in os.listdir(DST) if f.endswith('.webp')) if os.path.isdir(DST) else 0
    print('backdrops folder: %.2f MB' % (total / 1e6))


if __name__ == '__main__':
    run(sys.argv[1:])
