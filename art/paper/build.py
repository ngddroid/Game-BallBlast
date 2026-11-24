#!/usr/bin/env python3
"""
Papercraft Valley menu/UI art: one command regenerates everything.

    python3 art/paper/build.py              # all groups
    python3 art/paper/build.py icons logo   # some groups

Groups: icons avatars zippy logo appicon store sheets
Writes:
  game/assets/sprites/{icons,avatars,zippy,logo}/*.png   (+ their manifest.json entries only)
  app/src/main/res/drawable-*/ic_launcher_{fg,bg,mono}.png, splash_icon.png
  app/src/main/res/mipmap-*/ic_launcher{,_round}.webp
  store/icon_512.png, store/feature_1024x500.png
  art/paper/previews/*.png  (contact sheets + in-context checks)
Gameplay sprites (rovers, cannons, pets, gear, boss, pickups) stay Godot-rendered and are never touched;
the feature graphic reads the current rover sprites to show the real in-game rover.
Pure Pillow, no numpy, no Godot.
"""
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from PIL import Image, ImageDraw, ImageFont  # noqa: E402

import brand  # noqa: E402
import chars  # noqa: E402
import icons  # noqa: E402
from paper import CREAM, FONT_ROUND, INK, _downsample, hx, save_png  # noqa: E402

ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
SPR = os.path.join(ROOT, 'game', 'assets', 'sprites')
MANIFEST = os.path.join(SPR, 'manifest.json')
RES = os.path.join(ROOT, 'app', 'src', 'main', 'res')
STORE = os.path.join(ROOT, 'store')
PREV = os.path.join(HERE, 'previews')
SCOPE = ('icons/', 'avatars/', 'zippy/', 'logo/')  # the only manifest entries this script owns

DENS = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0}
ZIPPY = ['cheer', 'happy', 'sad', 'wow']

entries = {}   # manifest key -> entry
images = {}    # manifest key -> PIL image (for sheets)


def put(key, img, pivot=(0.5, 0.5)):
    save_png(img, os.path.join(SPR, key + '.png'))
    entries[key] = {'path': key + '.png', 'size': [img.width, img.height], 'pivot': [pivot[0], pivot[1]]}
    images[key] = img


def load_existing(key):
    p = os.path.join(SPR, key + '.png')
    if os.path.exists(p):
        images[key] = Image.open(p).convert('RGBA')
    return images.get(key)


# ------------------------------------------------------------------ groups
def g_icons():
    for n in icons.ICONS:
        put('icons/' + n, icons.render(n).img)


def g_avatars():
    for i in range(8):
        put('avatars/avatar_%d' % (i + 1), chars.render_avatar(i).img)


def g_zippy():
    for m in ZIPPY:
        r = chars.render_zippy(m)
        fx, fy = r.norm('feet')
        put('zippy/zippy_' + m, r.img, (0.5, fy))


def g_logo():
    put('logo/logo', brand.logo().img)
    put('logo/logo_sub', brand.logo_sub().img)


def g_appicon():
    u = 10
    bg, fg = brand.icon_layers(u)
    mono = brand.icon_mono(u)
    S = bg.width
    for d, k in DENS.items():
        n = int(round(108 * k))
        folder = os.path.join(RES, 'drawable-' + d)
        save_png(bg.resize((n, n), Image.LANCZOS), os.path.join(folder, 'ic_launcher_bg.png'))
        save_png(_downsample(fg, (n, n)), os.path.join(folder, 'ic_launcher_fg.png'))
        save_png(_downsample(mono, (n, n)), os.path.join(folder, 'ic_launcher_mono.png'))
    sp = brand.splash(960)
    for d, k in DENS.items():
        n = int(round(240 * k))
        save_png(sp if n == 960 else _downsample(sp, (n, n)), os.path.join(RES, 'drawable-' + d, 'splash_icon.png'))
    # legacy launcher icons: the visible 72 of 108 units, rounded square / circle
    comp = bg.convert('RGBA')
    comp.alpha_composite(fg)
    o = int(S * 18 / 108)
    view = comp.crop((o, o, S - o, S - o))
    for d, k in DENS.items():
        n = int(round(48 * k))
        art = view.resize((n, n), Image.LANCZOS)
        for name, kind, margin in (('ic_launcher', 'square', n / 24), ('ic_launcher_round', 'round', n / 48)):
            out = Image.new('RGBA', (n, n), (0, 0, 0, 0))
            out.paste(art, (0, 0), brand.round_mask(n, kind, margin))
            p = os.path.join(RES, 'mipmap-' + d, name + '.webp')
            out.save(p, 'WEBP', lossless=True, method=6)
    images['_appicon'] = (bg, fg, mono, sp, comp)


def g_store():
    man = json.load(open(MANIFEST))
    save_png(brand.store_icon(512), os.path.join(STORE, 'icon_512.png'))
    lg = load_existing('logo/logo')
    sb = load_existing('logo/logo_sub')
    zp = load_existing('zippy/zippy_cheer')
    f = brand.feature(SPR, man, lg, sb, zp, 'game')
    save_png(f, os.path.join(STORE, 'feature_1024x500.png'))


# ------------------------------------------------------------------ manifest (only our entries change)
def write_manifest():
    if not entries:
        return
    raw = open(MANIFEST).read()
    m = json.loads(raw)
    before = {k: json.dumps(v, indent=1) for k, v in m['sprites'].items() if not k.startswith(SCOPE)}
    top_before = {k: json.dumps(m[k], indent=1) for k in m if k != 'sprites'}
    for k, e in entries.items():
        assert k.startswith(SCOPE), k
        if k not in m['sprites']:
            raise KeyError('unknown manifest key %s' % k)
        m['sprites'][k] = e
    out = json.dumps(m, indent=1)
    chk = json.loads(out)
    for k, v in before.items():
        assert json.dumps(chk['sprites'][k], indent=1) == v, 'changed foreign entry ' + k
    for k, v in top_before.items():
        assert json.dumps(chk[k], indent=1) == v, 'changed top-level key ' + k
    assert list(chk['sprites'].keys()) == list(json.loads(raw)['sprites'].keys())
    with open(MANIFEST, 'w') as fh:
        fh.write(out)
    print('  manifest: updated %d entries, %d others untouched' % (len(entries), len(before)))


# ------------------------------------------------------------------ contact sheets / checks
def _font(sz):
    f = ImageFont.truetype(FONT_ROUND, sz)
    try:
        f.set_variation_by_name('Bold')
    except Exception:
        pass
    return f


def _label(d, xy, s, sz=13, col=INK):
    d.text(xy, s, font=_font(sz), fill=col)


def sheet_icons():
    names = list(icons.ICONS)
    ims = [load_existing('icons/' + n) for n in names]
    cols, cell = 8, 214
    rows = (len(names) + cols - 1) // cols
    W = cols * cell
    band = cell + 22
    H = rows * band * 2 + 140
    sh = Image.new('RGB', (W, H), hx('#FFF8EC'))
    d = ImageDraw.Draw(sh)
    for half, bgc in ((0, hx('#FFF8EC')), (1, hx('#1E7B78'))):
        y0 = half * rows * band
        sh.paste(Image.new('RGB', (W, rows * band), bgc), (0, y0))
        for i, (n, im) in enumerate(zip(names, ims)):
            x, y = (i % cols) * cell, y0 + (i // cols) * band
            sh.paste(im, (x + (cell - im.width) // 2, y + 4 + (cell - im.height) // 2), im)
            _label(d, (x + 6, y + cell), '%s %dx%d' % (n, im.width, im.height), 12, INK if half == 0 else CREAM)
    # small-size legibility strip (48 / 32 / 24 px)
    y = rows * band * 2 + 10
    x = 8
    for sz in (48, 32, 24):
        for im in ims:
            k = sz / max(im.size)
            t = _downsample(im, (max(1, int(im.width * k)), max(1, int(im.height * k))))
            if x + sz > W:
                break
            sh.paste(t, (x, y + (48 - t.height) // 2), t)
            x += sz + 4
        x = 8
        y += 52 if sz == 48 else 40
    sh.save(os.path.join(PREV, 'icons_contact.png'))


def sheet_chars():
    zs = [load_existing('zippy/zippy_' + m) for m in ZIPPY]
    av = [load_existing('avatars/avatar_%d' % (i + 1)) for i in range(8)]
    W = 8 * 250 + 20
    H = 560 + 270 * 2 + 30
    sh = Image.new('RGB', (W, H), hx('#FFF8EC'))
    d = ImageDraw.Draw(sh)
    sh.paste(Image.new('RGB', (W, 290), hx('#1E7B78')), (0, 560 + 270 + 10))
    x = 20
    for m, im in zip(ZIPPY, zs):
        sh.paste(im, (x, 20), im)
        piv = entries.get('zippy/zippy_' + m, {}).get('pivot')
        if piv:  # pivot tick
            px, py = x + piv[0] * im.width, 20 + piv[1] * im.height
            d.line((px - 14, py, px + 14, py), fill=(220, 40, 60), width=2)
        _label(d, (x, 545), 'zippy_%s %dx%d' % (m, im.width, im.height))
        x += im.width + 30
    for row in range(2):
        x = 10
        for i, im in enumerate(av):
            yy = 575 + row * 285
            sh.paste(im, (x, yy), im)
            if row == 0:
                _label(d, (x + 40, yy + 244), 'avatar_%d' % (i + 1))
            x += 250
    sh.save(os.path.join(PREV, 'characters_contact.png'))


def sheet_logo():
    lg, sb = load_existing('logo/logo'), load_existing('logo/logo_sub')
    W = 1060
    bgs = [hx('#FFE7C2'), hx('#1E7B78'), hx('#1A0F3C')]
    hh = lg.height + sb.height + 50
    sh = Image.new('RGB', (W, hh * 3), bgs[0])
    for i, c in enumerate(bgs):
        sh.paste(Image.new('RGB', (W, hh), c), (0, i * hh))
        sh.paste(lg, (30, i * hh + 10), lg)
        sh.paste(sb, ((W - sb.width) // 2, i * hh + lg.height + 20), sb)
    sh.save(os.path.join(PREV, 'logo_contact.png'))


def sheet_appicon():
    bg, fg, mono, sp, comp = images['_appicon']
    S = 432
    tile = lambda im: im.resize((S, S), Image.LANCZOS)
    W = S * 4 + 50
    H = S + 300
    sh = Image.new('RGB', (W, H), (48, 50, 64))
    d = ImageDraw.Draw(sh)
    rev = tile(comp).convert('RGB')
    dd = ImageDraw.Draw(rev)
    c, r = S / 2, S * 33 / 108
    dd.ellipse((c - r, c - r, c + r, c + r), outline=(0, 200, 90), width=2)
    sh.paste(rev, (10, 10))
    fgv = Image.new('RGBA', (S, S), (120, 130, 150, 255))
    fgv.alpha_composite(_downsample(fg, (S, S)))
    sh.paste(fgv.convert('RGB'), (S + 20, 10))
    mv = Image.new('RGBA', (S, S), (40, 50, 70, 255))
    mv.alpha_composite(_downsample(mono, (S, S)))
    sh.paste(mv.convert('RGB'), (2 * S + 30, 10))
    spv = Image.new('RGBA', (S, S), hx('#1A0F3C') + (255,))
    spv.alpha_composite(_downsample(sp, (S, S)))
    ImageDraw.Draw(spv).ellipse((S / 6, S / 6, S * 5 / 6, S * 5 / 6), outline=(0, 200, 90), width=1)
    sh.paste(spv.convert('RGB'), (3 * S + 40, 10))
    labels = ['bg + fg (green = 66 dp safe circle)', 'foreground', 'monochrome', 'splash on night (2/3 circle)']
    for i, t in enumerate(labels):
        _label(d, (14 + i * (S + 10), S + 14), t, 13, CREAM)
    x = 14
    for dens in ('xxxhdpi', 'xxhdpi', 'xhdpi', 'hdpi', 'mdpi'):
        for name in ('ic_launcher', 'ic_launcher_round'):
            im = Image.open(os.path.join(RES, 'mipmap-' + dens, name + '.webp')).convert('RGBA')
            sh.paste(im, (x, S + 50), im)
            x += im.width + 10
    st = Image.open(os.path.join(STORE, 'icon_512.png')).resize((220, 220), Image.LANCZOS) \
        if os.path.exists(os.path.join(STORE, 'icon_512.png')) else None
    if st:
        sh.paste(st, (W - 232, S + 50))
    sh.save(os.path.join(PREV, 'appicon_contact.png'))


def sheet_context():
    """Icons on cream cards, an avatar chip, Zippy dialog, logo over a sky: checks the stickers in UI-like use."""
    W, H = 1080, 760
    im = Image.new('RGB', (W, H), hx('#FFE7C2'))
    d = ImageDraw.Draw(im)
    lg = load_existing('logo/logo')
    if lg:
        k = 760 / lg.width
        t = lg.resize((760, int(lg.height * k)), Image.LANCZOS)
        im.paste(t, ((W - 760) // 2, 20), t)
    d.rounded_rectangle((40, 230, W - 40, 340), 22, fill=hx('#FFF8EC'))
    row = ['shop', 'garage', 'play', 'route', 'quests', 'gift', 'calendar', 'gear', 'trophy']
    for i, n in enumerate(row):
        ic = load_existing('icons/' + n)
        if ic is None:
            continue
        k = 70 / max(ic.size)
        t = _downsample(ic, (int(ic.width * k), int(ic.height * k)))
        im.paste(t, (70 + i * 108 + (70 - t.width) // 2, 250 + (70 - t.height) // 2), t)
    d.rounded_rectangle((40, 370, 520, 720), 26, fill=hx('#FFF8EC'))
    z = load_existing('zippy/zippy_happy')
    if z:
        k = 300 / z.height
        t = z.resize((int(z.width * k), 300), Image.LANCZOS)
        im.paste(t, (70, 400), t)
    d.text((290, 470), 'Nice shot,', font=_font(30), fill=INK)
    d.text((290, 510), 'pilot!', font=_font(30), fill=INK)
    d.rounded_rectangle((560, 370, W - 40, 720), 26, fill=hx('#1E7B78'))
    for i in range(8):
        a = load_existing('avatars/avatar_%d' % (i + 1))
        if a is None:
            continue
        k = 96 / a.height
        t = a.resize((int(a.width * k), 96), Image.LANCZOS)
        x, y = 590 + (i % 4) * 112, 400 + (i // 4) * 150
        d.ellipse((x - 4, y + 10, x + 100, y + 114), fill=hx('#FFC23D'))
        im.paste(t, (x + (96 - t.width) // 2, y + 4), t)
    for i, n in enumerate(['coin', 'gem', 'heart', 'lightning', 'star', 'star_empty']):
        ic = load_existing('icons/' + n)
        k = 40 / max(ic.size)
        t = _downsample(ic, (int(ic.width * k), int(ic.height * k)))
        im.paste(t, (600 + i * 70, 690 - t.height), t)
    im.save(os.path.join(PREV, 'ui_context.png'))


def sheet_store():
    f = Image.open(os.path.join(STORE, 'feature_1024x500.png'))
    ic = Image.open(os.path.join(STORE, 'icon_512.png')).resize((250, 250), Image.LANCZOS)
    sh = Image.new('RGB', (1024 + 280, 520), (48, 50, 64))
    sh.paste(f, (10, 10))
    sh.paste(ic, (1044, 10))
    sh.save(os.path.join(PREV, 'store_contact.png'))


def g_sheets():
    os.makedirs(PREV, exist_ok=True)
    sheet_icons()
    sheet_chars()
    sheet_logo()
    if '_appicon' in images:
        sheet_appicon()
    sheet_context()
    if os.path.exists(os.path.join(STORE, 'feature_1024x500.png')):
        sheet_store()


GROUPS = [('icons', g_icons), ('avatars', g_avatars), ('zippy', g_zippy), ('logo', g_logo), ('appicon', g_appicon),
          ('store', g_store), ('sheets', g_sheets)]


def main(argv):
    want = argv or [g for g, _ in GROUPS]
    t0 = time.time()
    for g, fn in GROUPS:
        if g in want:
            t = time.time()
            if g == 'sheets':
                write_manifest()
            fn()
            print('%-8s %.1fs' % (g, time.time() - t))
    if 'sheets' not in want:
        write_manifest()
    print('done in %.1fs' % (time.time() - t0))


if __name__ == '__main__':
    main(sys.argv[1:])
