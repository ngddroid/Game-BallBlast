"""Logo wordmark, subtitle ribbon, paper Gloobs, app icon / splash / store art."""
import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

from paper import (B, CREAM, CREAM2, CREAM3, D, FONT_DISPLAY, INK, L, P, SHADOW, Sprite, arc_pts, bez, catmull,
                   circle_pts, hx, inter, mix, offset_poly, resample, rot_pts, rpoly, shade, star_pts, sub, union,
                   _downsample)

GLOOB = {  # the game's Gloob card stocks (render/gloob_node.gd)
    'coral': P['coral'], 'sky': P['sky'], 'green': P['green'], 'orange': P['orange'], 'plum': P['plum'],
    'mustard': P['mustard'], 'pink': P['pink'], 'teal': P['teal'],
}


# ------------------------------------------------------------------ paper Gloob (style frame gloobB)
def gloob(sp, cx, cy, r, col='coral', look=(0.0, 0.0), mood='happy', number=None, shadow=0.32):
    pal = GLOOB[col] if isinstance(col, str) else col
    l, b, d = pal
    sp.layer(sp.circle(cx, cy + r * 0.07, r), d, edge=0, shadow=shadow, blur=max(2.6, r * 0.05))
    sp.layer(sp.circle(cx, cy, r * 0.99), b, edge=0.6, edge_w=max(1.3, r * 0.018), shadow=0.2)
    arc = arc_pts(cx, cy, r * 0.74, r * 0.74, 105, 158, 18)
    sp.layer(sp.stroke_poly(arc, r * 0.13), l, edge=0.3, shadow=0.15)
    ex, ey, er = r * 0.29, cy - r * 0.2, r * 0.16
    for sd in (-1, 1):
        sp.layer(sp.circle(cx + sd * ex, ey, er), CREAM, edge=0.3, shadow=0.25)
        sp.ink(sp.circle(cx + sd * ex + look[0] * er * 0.45, ey + er * 0.12 + look[1] * er * 0.4, er * 0.52), INK)
    if mood == 'happy':
        sp.ink(sp.stroke_poly(arc_pts(cx, cy + r * 0.02, r * 0.16, r * 0.12, 200, 340, 14), max(2.0, r * 0.06)), INK)
    elif mood == 'wow':
        sp.ink(sp.ellipse(cx, cy + r * 0.12, r * 0.08, r * 0.1), INK)
    if number is not None:
        fs = r * 0.62
        t = sp.text(cx, cy + r * 0.46, str(number), fs, anchor='mm')
        sp.ink(sp.grow(t, max(1.5, r * 0.05)), shade(d, -0.25))
        sp.layer(t, CREAM, edge=0, shadow=0, grain=0.4)


def bolt(sp, x, y, w=9, h=26, ang=0.0):
    """A paper blaster bolt (cream capsule, ink edge)."""
    g = sp.group()
    g.layer(g.rrect(x - w / 2 - 2, y - h / 2 - 2, x + w / 2 + 2, y + h / 2 + 2, w / 2 + 2), INK, edge=0, shadow=0)
    g.layer(g.rrect(x - w / 2, y - h / 2, x + w / 2, y + h / 2, w / 2), CREAM, edge=0.4, shadow=0)
    sp.place(g, ang=ang, cx=x, cy=y, shadow=0.3)


# ------------------------------------------------------------------ logo
WORD = 'BLOBFALL'
LETTER_COLS = ['teal', 'mustard', 'GLOOB', 'sky', 'plum', 'coral', 'mustard', 'teal']
ROT = [-5, 3, 0, -3, 4, -4, 3, -2]
BOB = [4, -6, -2, 6, -4, 3, -6, 4]


def logo():
    size = 210
    f = ImageFont.truetype(FONT_DISPLAY, size)
    adv = [f.getlength(c) for c in WORD]
    gap = -2
    total = sum(adv) + gap * (len(WORD) - 1)
    cap = f.getbbox('B')[3] - f.getbbox('B')[1]
    W, H = int(total + 140), int(cap + 150)
    sp = Sprite(W, H, name='logo', seed=4242)
    by = 75 + cap
    x = 70
    for i, ch in enumerate(WORD):
        g = sp.group()
        cxl = x + adv[i] / 2
        if LETTER_COLS[i] == 'GLOOB':
            r = cap * 0.56
            gloob(g, cxl, by - cap / 2 - r * 0.04, r, 'coral', look=(0.3, 0.2), mood='happy')
        else:
            pal = P[LETTER_COLS[i]]
            m = g.text(x, by, ch, size, anchor='ls')
            g.layer(g.move(m, 0, 10), pal[2], edge=0, shadow=0.3)
            g.layer(m, pal[1], edge=0.65, edge_w=1.8, shadow=0.25)
            # a cut paper sliver on each letter's upper half (layered card, not gloss)
            sl = inter(m, g.move(m, -7, -9))
            sl = inter(sl, g.rect(x, by - cap - 4, x + adv[i], by - cap * 0.62))
            g.layer(sl, pal[0], edge=0, shadow=0, alpha=0.7)
        sp.place(g, ang=ROT[i], cx=cxl, cy=by - cap / 2, dy=BOB[i], shadow=0.3)
        x += adv[i] + gap
    return sp.finish(border=11, hair=0.3, shadow=0.34, off=(3, 6), blur=5, target=(1000, None))


def logo_sub():
    W, H = 660, 130
    sp = Sprite(W, H, name='logo_sub', seed=777)
    y0, y1 = 28, 92
    for sd in (-1, 1):
        cx = W / 2
        xo = cx + sd * 300
        xi = cx + sd * 248
        tail = [(xo + sd * 22, y0 + 18), (xi, y0 + 18), (xi, y1 + 16), (xo + sd * 22, y1 + 16), (xo - sd * 2, (y0 + y1) / 2 + 17)]
        sp.piece(rpoly(tail, 3), (None, D('coral'), shade(D('coral'), -0.3)), thick=3)
        fold = [(xi, y1 - 2), (xi + sd * 26, y1 - 2), (xi, y1 + 16)]
        sp.layer(sp.poly(fold), shade(D('coral'), -0.35), edge=0, shadow=0.2)
    band = rpoly([(W / 2 - 274, y0), (W / 2 + 274, y0), (W / 2 + 274, y1), (W / 2 - 274, y1)], 10)
    sp.piece(band, 'coral', thick=5)
    sp.ink(sp.stitches([(W / 2 - 262, y0 + 8), (W / 2 + 262, y0 + 8)], 6, 4, 2.0), INK, 0.4)
    sp.ink(sp.stitches([(W / 2 - 262, y1 - 8), (W / 2 + 262, y1 - 8)], 6, 4, 2.0), INK, 0.4)
    t = sp.text(W / 2, (y0 + y1) / 2 + 2, 'ROVER  BLASTER', 50, anchor='mm')
    sp.layer(sp.move(t, 0, 3), D('coral'), edge=0, shadow=0, grain=0.5)
    sp.layer(t, CREAM, edge=0.4, shadow=0.3)
    return sp.finish(border=6, hair=0.28, shadow=0.32, off=(2, 4), blur=3.5, target=(600, None))


# ------------------------------------------------------------------ the valley scene used by icon / splash / store
def hill_pts(base, amp, seed, x0=0.0, x1=108.0, bottom=120.0, wmin=26.0, wmax=40.0):
    import random
    R = random.Random(seed)
    pts = [(x0 - 4, base)]
    x = x0 - 4
    while x < x1 + 4:
        w = wmin + R.random() * (wmax - wmin)
        h = amp * (0.5 + R.random() * 0.7)
        pts += bez((x, pts[-1][1]), (x + w / 2, base - h * 2), (x + w, base - R.random() * amp * 0.25), n=12)[1:]
        x += w
    return pts + [(x1 + 6, bottom), (x0 - 6, bottom)]


def cloud_pts(x, y, k):
    pts = [(x - 40 * k, y)] + bez((x - 40 * k, y), (x - 40 * k, y - 18 * k), (x - 22 * k, y - 18 * k), n=8)[1:] + \
          bez((x - 22 * k, y - 18 * k), (x - 16 * k, y - 34 * k), (x + 2 * k, y - 30 * k), n=8)[1:] + \
          bez((x + 2 * k, y - 30 * k), (x + 16 * k, y - 40 * k), (x + 28 * k, y - 26 * k), n=8)[1:] + \
          bez((x + 28 * k, y - 26 * k), (x + 44 * k, y - 26 * k), (x + 44 * k, y - 10 * k), n=8)[1:] + [(x + 44 * k, y)]
    return pts


def valley_bg(sp, u, sky_top=hx('#FFE7C2'), sky_bot=hx('#FFC9A0')):
    """Sky + sun + clouds + layered paper hills in 108-unit icon space (u = px per unit)."""
    S = 108 * u
    sky = Image.new('RGB', (sp.W, sp.H), sky_top)
    grad = Image.linear_gradient('L').resize((sp.W, sp.H))
    sky = Image.composite(Image.new('RGB', sky.size, sky_bot), sky, grad)
    sp.img = sky.convert('RGBA')
    sp.layer(sp.rect(0, 0, S, S), sky_top, edge=0, shadow=0, grain=0.7, alpha=0.25)
    U = lambda pts: [(x * u, y * u) for x, y in pts]
    sp.layer(sp.circle(80 * u, 30 * u, 15 * u), hx('#FFEFD0'), edge=0, shadow=0, alpha=0.6)
    sp.layer(sp.circle(80 * u, 30 * u, 10.5 * u), hx('#FFF6DE'), edge=0.4, shadow=0.15, blur=2 * u)
    sp.layer(sp.poly(U(cloud_pts(20, 36, 0.32))), CREAM, edge=0.5, shadow=0.22, off=(0.4 * u, 0.8 * u), blur=1.2 * u)
    sp.layer(sp.poly(U(cloud_pts(94, 60, 0.22))), CREAM, edge=0.5, shadow=0.22, off=(0.4 * u, 0.8 * u), blur=1.2 * u)
    for base, amp, col, seed in ((70, 7, '#BFE6D2', 3), (77, 6, '#7FCDB5', 9), (84, 5, '#3FAE9C', 13), (91, 2.5, '#1E7B78', 17)):
        sp.layer(sp.poly(U(hill_pts(base, amp, seed))), hx(col), edge=0.5, edge_w=0.35 * u, shadow=0.28,
                 off=(0, -0.7 * u), blur=1.4 * u)
    for (x, y) in ((14, 74), (96, 77), (24, 82)):
        sp.layer(sp.rect((x - 0.5) * u, (y - 1) * u, (x + 0.5) * u, (y + 3.5) * u), hx('#6B4A3A'), edge=0, shadow=0)
        sp.layer(sp.poly(U([(x, y - 9), (x + 4, y + 0.5), (x - 4, y + 0.5)])), hx('#2F8F7F'), edge=0.4, edge_w=0.3 * u,
                 shadow=0.3, off=(0.4 * u, 0.8 * u), blur=0.9 * u)


ICON_CANNON = (11, -80)


def paper_rover(sp, cx, gy, k, cannon=(9, -92)):
    """The style-frame paper rover (icon/store art only): ground point (cx, gy), k = px per frame unit.
    cannon = (barrel half width, barrel top y) in frame units."""
    X = lambda x, y: (cx + x * k, gy + y * k)
    P_ = lambda pts: [X(x, y) for x, y in pts]
    sh = dict(off=(0.5 * k, 1.2 * k), blur=1.0 * k)
    hw, top = cannon
    sp.layer(sp.poly(P_(rpoly([(-hw, top), (hw, top), (hw, -40), (-hw, -40)], 3))), B('mustard'), edge=0.5, edge_w=0.8 * k, **sh)
    sp.layer(sp.poly(P_([(-hw, top + 15), (hw, top + 15), (hw, top + 21), (-hw, top + 21)])), D('mustard'), edge=0, shadow=0)
    sp.layer(sp.poly(P_(rpoly([(-hw - 3, top - 8), (hw + 3, top - 8), (hw + 3, top + 3), (-hw - 3, top + 3)], 2.5))), INK,
             edge=0.3, edge_w=0.6 * k, **sh)
    dome = [X(-20, -46)] + P_(bez((-20, -46), (-20, -66), (0, -66), n=10)[1:] + bez((0, -66), (20, -66), (20, -46), n=10)[1:])
    sp.layer(sp.poly(dome), L('sky'), edge=0.5, edge_w=0.8 * k, **sh)
    sp.layer(sp.circle(*X(-1, -54), 6.5 * k), CREAM, edge=0.3, edge_w=0.5 * k, shadow=0.2, off=(0.3 * k, 0.6 * k), blur=0.6 * k)
    sp.layer(sp.circle(*X(-1, -53.5), 4.2 * k), INK, edge=0, shadow=0)
    body = P_(rpoly([(-46, -48), (46, -48), (46, -18), (-46, -18)], [8, 8, 2, 2]))
    sp.layer(sp.move(sp.poly(body), 0, 2.5 * k), D('coral'), edge=0, **sh)
    sp.layer(sp.poly(body), B('coral'), edge=0.5, edge_w=0.8 * k, shadow=0.2, off=(0.5 * k, 1.2 * k), blur=1.0 * k)
    sp.layer(sp.poly(P_([(-46, -31), (46, -31), (46, -24), (-46, -24)])), CREAM, edge=0.3, edge_w=0.5 * k, shadow=0.2,
             off=(0.3 * k, 0.6 * k), blur=0.6 * k)
    for x in (-28, 28):
        sp.layer(sp.circle(*X(x, -14), 14 * k), INK, edge=0.3, edge_w=0.8 * k, edge_col=hx('#4A3F66'), **sh)
        sp.layer(sp.circle(*X(x, -14), 6.5 * k), CREAM, edge=0.3, edge_w=0.5 * k, shadow=0.25, off=(0.3 * k, 0.6 * k),
                 blur=0.6 * k)
        sp.layer(sp.circle(*X(x, -14), 2.6 * k), B('mustard'), edge=0, shadow=0)


ICON_FG = dict(gloob=(54.5, 35, 13.5), small=((77.5, 47, 6, 'mustard'), (31, 55, 5.5, 'sky')), rover=(54, 83, 0.34),
               bolt=(54, 52.2))


def icon_fg(sp, u, mono=False):
    gx, gy, gr = ICON_FG['gloob']
    rx, ry, rk = ICON_FG['rover']
    bx, by = ICON_FG['bolt']
    for (x, y, r, c) in ICON_FG['small']:
        gloob(sp, x * u, y * u, r * u, c, look=(0.4 if x < 54 else -0.4, 0.3))
    gloob(sp, gx * u, gy * u, gr * u, 'coral', look=(-0.1, 0.6), mood='wow')
    paper_rover(sp, rx * u, ry * u, rk * u, cannon=ICON_CANNON)
    g = sp.group()
    g.layer(g.rrect((bx - 1.7) * u, (by - 3.4) * u, (bx + 1.7) * u, (by + 3.4) * u, 1.7 * u), INK, edge=0, shadow=0)
    g.layer(g.rrect((bx - 1.1) * u, (by - 2.8) * u, (bx + 1.1) * u, (by + 2.8) * u, 1.1 * u), CREAM, edge=0, shadow=0)
    sp.place(g, shadow=0.3, off=(0.3 * u, 0.6 * u), blur=0.6 * u)
    # little paper burst where the bolt hits
    for i in range(5):
        a = math.radians(200 + i * 34)
        x0, y0 = (gx + math.cos(a) * 5.5) * u, (gy + gr - 0.5 + math.sin(a) * 2.5) * u
        sp.layer(sp.rotate(sp.rrect(x0 - 1.2 * u, y0 - 0.6 * u, x0 + 1.2 * u, y0 + 0.6 * u, 0.3 * u), i * 37, x0, y0),
                 B('mustard') if i % 2 else CREAM, edge=0, shadow=0.25, off=(0.2 * u, 0.4 * u), blur=0.4 * u)


def icon_mono(u):
    """Single-colour silhouette: Gloob with face cut out, bolt, rover."""
    S = int(108 * u)
    sp = Sprite(S, S, ss=2, name='mono')
    gx, gy, gr = ICON_FG['gloob']
    rx, ry, rk = ICON_FG['rover']
    bx, by = ICON_FG['bolt']
    m = sp.circle(gx * u, gy * u, gr * u)
    for sd in (-1, 1):
        m = sub(m, sp.circle((gx + sd * gr * 0.29) * u, (gy - gr * 0.2) * u, gr * 0.17 * u))
    m = sub(m, sp.ellipse(gx * u, (gy + gr * 0.14) * u, gr * 0.09 * u, gr * 0.11 * u))
    for (x, y, r, c) in ICON_FG['small']:
        m = union(m, sp.circle(x * u, y * u, r * u))
    m = union(m, sp.rrect((bx - 1.7) * u, (by - 3.4) * u, (bx + 1.7) * u, (by + 3.4) * u, 1.7 * u))
    X = lambda x, y: ((rx + x * rk) * u, (ry + y * rk) * u)
    k = rk * u
    rv = union(sp.poly([X(*p) for p in rpoly([(-46, -48), (46, -48), (46, -18), (-46, -18)], [8, 8, 2, 2])]),
               sp.poly([X(*p) for p in [(-ICON_CANNON[0], ICON_CANNON[1]), (ICON_CANNON[0], ICON_CANNON[1]), (ICON_CANNON[0], -40),
                                        (-ICON_CANNON[0], -40)]]),
               sp.poly([X(-ICON_CANNON[0] - 3, ICON_CANNON[1] - 8), X(ICON_CANNON[0] + 3, ICON_CANNON[1] - 8),
                        X(ICON_CANNON[0] + 3, ICON_CANNON[1] + 3), X(-ICON_CANNON[0] - 3, ICON_CANNON[1] + 3)]),
               sp.circle(*X(0, -48), 20 * k))
    for x in (-28, 28):
        rv = union(rv, sp.circle(*X(x, -14), 14 * k))
    rv = sub(rv, sp.poly([X(-46, -31), X(46, -31), X(46, -26), X(-46, -26)]))
    for x in (-28, 28):
        ring = sub(sp.circle(*X(x, -14), 15.5 * k), sp.circle(*X(x, -14), 14 * k))
        rv = sub(rv, ring)
        rv = sub(rv, sp.circle(*X(x, -14), 5 * k))
    m = union(m, rv)
    img = Image.new('RGBA', (sp.W, sp.H), (255, 255, 255, 0))
    img.putalpha(m)
    return _downsample(img, (S, S))


def icon_layers(u=10):
    """bg (RGB), fg (RGBA) at 108*u px."""
    S = 108 * u
    bg = Sprite(S, S, ss=2, name='icon_bg', seed=55)
    valley_bg(bg, u)
    bg_img = _downsample(bg.img, (S, S)).convert('RGB')
    fg = Sprite(S, S, ss=2, name='icon_fg', seed=56)
    icon_fg(fg, u)
    r = fg.finish(border=1.0 * u, hair=0.22, shadow=0.3, off=(0.4 * u, 0.9 * u), blur=1.0 * u, keep_canvas=True)
    return bg_img, r.img


def round_mask(size, kind, margin):
    ss = 4
    m = Image.new('L', (size * ss, size * ss), 0)
    d = ImageDraw.Draw(m)
    a, b = margin * ss, (size - margin) * ss
    if kind == 'round':
        d.ellipse((a, a, b, b), fill=255)
    else:
        d.rounded_rectangle((a, a, b, b), radius=(b - a) * 0.22, fill=255)
    return m.resize((size, size), Image.LANCZOS)


# ------------------------------------------------------------------ splash + store icon
def splash(size, u=None):
    """Splash icon on the night window colour: a cream paper badge holding the valley scene.
    Content stays inside the central 2/3 circle that Android 12+ keeps."""
    ss = 2
    sp = Sprite(size, size, ss=ss, name='splash', seed=91)
    R = size * 0.295
    scene_u = (2 * R) / 64.0  # show the central 64 units of the icon scene inside the badge
    S = int(108 * scene_u)
    bg, fg = icon_layers_at(S, scene_u)
    comp = bg.convert('RGBA')
    comp.alpha_composite(fg)
    c = S / 2
    disc = comp.crop((int(c - R), int(c - R), int(c - R) + int(2 * R), int(c - R) + int(2 * R)))
    big = disc.resize((int(2 * R * ss), int(2 * R * ss)), Image.LANCZOS)
    m = sp.circle(size / 2, size / 2, R)
    x0 = int((size / 2 - R) * ss)
    layer = Image.new('RGBA', sp.img.size, (0, 0, 0, 0))
    layer.paste(big, (x0, x0))
    layer.putalpha(ImageChops.multiply(layer.getchannel('A'), m))
    sp.img = Image.alpha_composite(sp.img, layer)
    sp.ink(sub(sp.circle(size / 2, size / 2, R), sp.circle(size / 2, size / 2, R - size * 0.006)), SHADOW, 0.25)
    return sp.finish(border=size * 0.022, hair=0.0, shadow=0.45, off=(0, size * 0.008), blur=size * 0.014,
                     keep_canvas=True).img


_LAYER_CACHE = {}


def icon_layers_at(S, u):
    key = (S, round(u, 4))
    if key not in _LAYER_CACHE:
        bg = Sprite(S, S, ss=2, name='icon_bg', seed=55)
        valley_bg(bg, u)
        bg_img = _downsample(bg.img, (S, S)).convert('RGB')
        fg = Sprite(S, S, ss=2, name='icon_fg', seed=56)
        icon_fg(fg, u)
        r = fg.finish(border=1.0 * u, hair=0.22, shadow=0.3, off=(0.4 * u, 0.9 * u), blur=1.0 * u, keep_canvas=True)
        _LAYER_CACHE[key] = (bg_img, r.img)
    return _LAYER_CACHE[key]


def store_icon(size=512, window=80.0):
    """Full-bleed square: the icon scene seen through a window of `window` units (of 108)."""
    u = size / window
    S = int(round(108 * u))
    bg, fg = icon_layers_at(S, u)
    comp = bg.convert('RGBA')
    comp.alpha_composite(fg)
    o = (S - size) // 2
    return comp.crop((o, o, o + size, o + size)).convert('RGB')


# ------------------------------------------------------------------ feature graphic
def game_rover(spr_dir, manifest, rover='classic_zip', cannon='blaster', width=200):
    """Assemble the in-game rover sprite exactly like render/rover_node.gd (body -> cannon -> wheels).
    Returns (RGBA image, ground point in image px)."""
    mi = manifest['sprites']['rovers/%s_body' % rover]
    ci = manifest['sprites']['cannons/' + cannon]
    body = Image.open(os.path.join(spr_dir, mi['path'])).convert('RGBA')
    can = Image.open(os.path.join(spr_dir, ci['path'])).convert('RGBA')
    wheel = Image.open(os.path.join(spr_dir, mi['wheel_sprite'])).convert('RGBA')
    k = width / body.width
    W, H = width, body.height * k
    gy = mi['pivot'][1]
    cm = mi['cannon_mount']
    pad = int(width * 0.9)
    canvas = Image.new('RGBA', (int(W + pad * 2), int(H + pad * 2)), (0, 0, 0, 0))
    ox, oy = pad, pad  # body top-left
    canvas.alpha_composite(body.resize((int(W), int(H)), Image.LANCZOS), (ox, oy))
    cs = k * mi['cannon_scale'][cannon]
    cw, ch = can.width * cs, can.height * cs
    mx, my = ox + cm[0] * W, oy + cm[1] * H
    cp = ci['pivot']
    canvas.alpha_composite(can.resize((int(cw), int(ch)), Image.LANCZOS), (int(mx - cp[0] * cw), int(my - cp[1] * ch)))
    wd = mi['wheel_scale'] * W
    wimg = wheel.resize((int(wd), int(wd)), Image.LANCZOS)
    for wx, wy in mi['wheels']:
        cx, cy = ox + wx * W, oy + wy * H
        canvas.alpha_composite(wimg, (int(cx - wd / 2), int(cy - wd / 2)))
    mz = ci['muzzle']
    muzzle = (mx + (mz[0] - cp[0]) * cw, my + (mz[1] - cp[1]) * ch)
    ground = (mx, oy + gy * H)
    bb = canvas.getbbox()
    canvas = canvas.crop(bb)
    return canvas, (ground[0] - bb[0], ground[1] - bb[1]), (muzzle[0] - bb[0], muzzle[1] - bb[1])


def sticker(img, ss=2, border=4.0, shadow=0.32):
    """Give an existing RGBA image the cream sticker backing (for compositing into paper scenes)."""
    pad = int(border + 14)
    sp = Sprite(img.width + pad * 2, img.height + pad * 2, ss=ss, name='sticker')
    big = img.resize((img.width * ss, img.height * ss), Image.LANCZOS)
    sp.img.paste(big, (pad * ss, pad * ss))
    r = sp.finish(border=border, hair=0.25, shadow=shadow, keep_canvas=True)
    return r.img, pad


def feature(sprites_dir, manifest, logo_img, sub_img, zippy_img, rover_mode='game'):
    W, H = 1024, 500
    ss = 2
    sp = Sprite(W, H, ss=ss, name='feature', seed=2024)
    sky = Image.new('RGB', (sp.W, sp.H), hx('#FFE9C6'))
    grad = Image.linear_gradient('L').resize((sp.W, sp.H))
    sky = Image.composite(Image.new('RGB', sky.size, hx('#FFC29A')), sky, grad)
    sp.img = sky.convert('RGBA')
    sp.layer(sp.rect(0, 0, W, H), hx('#FFE9C6'), edge=0, shadow=0, grain=0.7, alpha=0.2)
    sp.layer(sp.circle(612, 96, 74), hx('#FFEFD0'), edge=0, shadow=0, alpha=0.55)
    sp.layer(sp.circle(612, 96, 50), hx('#FFF6DE'), edge=0.4, edge_w=2, shadow=0.15, blur=6)
    for (x, y, k) in ((960, 70, 1.1), (1000, 236, 0.85), (380, 262, 0.8)):
        sp.layer(sp.poly(cloud_pts(x, y, k)), CREAM, edge=0.5, edge_w=1.6, shadow=0.22, off=(2, 4), blur=4)
    for base, amp, col, seed in ((336, 62, '#BFE6D2', 31), (368, 52, '#7FCDB5', 37), (402, 40, '#3FAE9C', 41)):
        sp.layer(sp.poly(hill_pts(base, amp, seed, 0, W, H + 20, 150, 260)), hx(col), edge=0.5, edge_w=1.6, shadow=0.28,
                 off=(0, -4), blur=6)
    ground = [(-10, 444)] + bez((-10, 444), (250, 432), (520, 440), n=20)[1:] + bez((520, 440), (800, 448), (1040, 438), n=20)[1:] + \
             [(1040, 520), (-10, 520)]
    sp.layer(sp.poly(ground), hx('#1E7B78'), edge=0.9, edge_w=2.6, edge_col=hx('#5FD0C4'), shadow=0.3, off=(0, -4), blur=6)
    for (x, y, h) in ((40, 392, 46), (980, 400, 40), (300, 410, 34), (1010, 420, 30)):
        sp.layer(sp.rect(x - 2.5, y - 4, x + 2.5, y + 14), hx('#6B4A3A'), edge=0, shadow=0)
        sp.layer(sp.poly([(x, y - h), (x + h * 0.42, y + 2), (x - h * 0.42, y + 2)]), hx('#2F8F7F'), edge=0.4, edge_w=1.4,
                 shadow=0.3, off=(2, 4), blur=4)
    # Gloobs
    for (x, y, r, c, n, look) in ((800, 140, 78, 'coral', 128, (0.0, 0.8)), (950, 300, 46, 'plum', 42, (-0.7, 0.3)),
                                  (598, 250, 32, 'mustard', 9, (0.7, 0.4)), (520, 150, 24, 'sky', 5, (0.6, 0.5)),
                                  (668, 352, 22, 'teal', 3, (0.6, -0.2))):
        gloob(sp, x, y, r, c, look=look, mood='wow' if r > 70 else 'happy', number=n)
    # rover
    rx, gy = 800, 462
    if rover_mode == 'game':
        rimg, gpt, mz = game_rover(sprites_dir, manifest, 'classic_zip', 'blaster', 168)
        st, pad = sticker(rimg, ss=ss, border=4)
        big = st.resize((st.width * ss, st.height * ss), Image.LANCZOS)
        x0, y0 = rx - gpt[0] - pad, gy - gpt[1] - pad
        layer = Image.new('RGBA', sp.img.size, (0, 0, 0, 0))
        layer.paste(big, (int(x0 * ss), int(y0 * ss)))
        sp.img = Image.alpha_composite(sp.img, layer)
        muzzle = (x0 + pad + mz[0], y0 + pad + mz[1])
    else:
        k = 1.55
        paper_rover(sp, rx, gy, k)
        muzzle = (rx, gy - 100 * k)
    # bolts from the muzzle towards the big Gloob
    hit_y = 140 + 78 * 0.96
    n = max(1, int((muzzle[1] - 26 - hit_y) // 40) + 1)
    for i in range(n):
        by = muzzle[1] - 26 - i * 40
        bolt(sp, muzzle[0], by, 11, 30, 0)
    import random
    R = random.Random(9)
    for i in range(12):
        a = R.uniform(0, 2 * math.pi)
        d = R.uniform(18, 52)
        x, y = muzzle[0] + math.cos(a) * d * 1.2, hit_y + 4 + math.sin(a) * d * 0.5
        sp.layer(sp.rotate(sp.rrect(x - 5, y - 2.5, x + 5, y + 2.5, 1), R.uniform(0, 180), x, y),
                 B('coral') if i % 3 == 0 else (CREAM if i % 3 == 1 else B('mustard')), edge=0, shadow=0.3, off=(1, 2), blur=2)
    out = _downsample(sp.img, (W, H))
    # logo + subtitle + Zippy (finished sticker sprites)
    lw = 480
    lg = logo_img.resize((lw, int(logo_img.height * lw / logo_img.width)), Image.LANCZOS)
    out.alpha_composite(lg, (26, 22))
    sw = 300
    sb = sub_img.resize((sw, int(sub_img.height * sw / sub_img.width)), Image.LANCZOS)
    out.alpha_composite(sb, (26 + (lw - sw) // 2, 22 + lg.height - 4))
    zh = 262
    zp = zippy_img.resize((int(zippy_img.width * zh / zippy_img.height), zh), Image.LANCZOS)
    out.alpha_composite(zp, (150 - zp.width // 2, 476 - int(zh * 0.974)))
    return out.convert('RGB')
