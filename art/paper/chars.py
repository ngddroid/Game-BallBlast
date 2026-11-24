"""Zippy the pilot (4 moods) and 8 avatar portraits, built from paper pieces."""
import math

from paper import (B, CREAM, CREAM2, CREAM3, D, INK, L, P, Sprite, arc_pts, bez, catmull, circle_pts, hx, inter,
                   mirror_pts, mix, move_pts, offset_poly, rot_pts, rpoly, scale_pts, shade, star_pts, sub, union)

HELMET_CREAM = (hx('#FFFFFF'), hx('#FFF8EC'), hx('#D9CCB3'))
VISOR = hx('#2B2340')
EYE = {
    'teal': hx('#7FE0D4'), 'mustard': hx('#FFD77A'), 'green': hx('#9EE0A8'), 'pink': hx('#FFB3CF'),
    'sky': hx('#9FD6FF'), 'coral': hx('#FF8A7D'), 'peach': hx('#FFD3BC'),
}


def _pal(p):
    return P[p] if isinstance(p, str) else p


# ------------------------------------------------------------------ face pieces (drawn on the ink visor)
def eye_arc(sp, x, y, w, col, up=True, th=None):
    """A ^ (happy) or v (sad) arc eye."""
    th = th or w * 0.32
    a0, a1 = (20, 160) if up else (200, 340)
    pts = arc_pts(x, y + (w * 0.3 if up else -w * 0.3), w * 0.62, w * 0.55, a0, a1, 16)
    sp.layer(sp.stroke_poly(pts, th), col, edge=0.35, shadow=0, grain=0.5)


def face(sp, cx, cy, s, kind, col):
    """Visor face centred at (cx, cy); s = visor half-width."""
    ex = s * 0.42
    ey = cy - s * 0.08
    w = s * 0.34
    mouth_y = cy + s * 0.30
    if kind in ('happy', 'cheer', 'closed'):
        for sd in (-1, 1):
            eye_arc(sp, cx + sd * ex, ey, w, col, up=True)
    elif kind == 'sad':
        for sd in (-1, 1):
            sp.layer(sp.circle(cx + sd * ex, ey + w * 0.3, w * 0.38), col, edge=0.35, shadow=0, grain=0.5)
            # worried brows: inner ends raised
            sp.layer(sp.stroke_poly([(cx + sd * ex - sd * w * 0.55, ey - w * 0.5), (cx + sd * ex + sd * w * 0.6, ey - w * 0.2)],
                                    w * 0.2), col, edge=0.3, shadow=0, grain=0.5)
    elif kind == 'wow':
        for sd in (-1, 1):
            sp.layer(sp.circle(cx + sd * ex, ey, w * 0.62), col, edge=0.35, shadow=0, grain=0.5)
            sp.ink(sp.circle(cx + sd * ex + w * 0.1, ey + w * 0.08, w * 0.3), VISOR)
            sp.layer(sp.circle(cx + sd * ex - w * 0.2, ey - w * 0.22, w * 0.14), CREAM, edge=0, shadow=0, grain=0.3)
    elif kind == 'wink':
        eye_arc(sp, cx - ex, ey, w, col, up=True)
        sp.layer(sp.circle(cx + ex, ey + w * 0.12, w * 0.44), col, edge=0.35, shadow=0, grain=0.5)
    elif kind == 'dots':
        for sd in (-1, 1):
            sp.layer(sp.circle(cx + sd * ex, ey + w * 0.1, w * 0.44), col, edge=0.35, shadow=0, grain=0.5)
    elif kind == 'flat':
        for sd in (-1, 1):
            sp.layer(sp.stroke_poly([(cx + sd * ex - w * 0.55, ey + w * 0.2), (cx + sd * ex + w * 0.55, ey + w * 0.2)], w * 0.3),
                     col, edge=0.3, shadow=0, grain=0.5)
    elif kind == 'square':
        for sd in (-1, 1):
            sp.layer(sp.rrect(cx + sd * ex - w * 0.42, ey - w * 0.3, cx + sd * ex + w * 0.42, ey + w * 0.54, w * 0.14), col,
                     edge=0.35, shadow=0, grain=0.5)
    elif kind == 'stars':
        for sd in (-1, 1):
            sp.layer(sp.poly(rpoly(star_pts(cx + sd * ex, ey + w * 0.1, w * 0.7, w * 0.32, 5, 90), w * 0.06)), col,
                     edge=0.35, shadow=0, grain=0.5)
    elif kind == 'ovals':
        for sd in (-1, 1):
            sp.layer(sp.ellipse(cx + sd * ex, ey + w * 0.08, w * 0.34, w * 0.52), col, edge=0.35, shadow=0, grain=0.5)
    # mouths
    if kind in ('happy', 'dots', 'square', 'stars', 'ovals', 'wink'):
        sp.layer(sp.stroke_poly(arc_pts(cx, mouth_y - s * 0.16, s * 0.2, s * 0.16, 205, 335, 16), w * 0.24), col,
                 edge=0.3, shadow=0, grain=0.5)
    elif kind == 'cheer':
        m = sp.poly([(cx - s * 0.24, mouth_y - s * 0.05)] + arc_pts(cx, mouth_y - s * 0.05, s * 0.24, s * 0.2, 180, 360, 20)[1:])
        sp.layer(m, col, edge=0.35, shadow=0, grain=0.5)
        sp.layer(inter(sp.ellipse(cx, mouth_y + s * 0.13, s * 0.12, s * 0.07), m), EYE['coral'], edge=0, shadow=0, grain=0.4)
    elif kind == 'sad':
        sp.layer(sp.stroke_poly(arc_pts(cx, mouth_y + s * 0.12, s * 0.17, s * 0.12, 30, 150, 16), w * 0.22), col, edge=0.3,
                 shadow=0, grain=0.5)
    elif kind == 'wow':
        sp.layer(sp.ellipse(cx, mouth_y + s * 0.02, s * 0.09, s * 0.11), col, edge=0.3, shadow=0, grain=0.5)
    elif kind == 'flat':
        sp.layer(sp.stroke_poly([(cx - s * 0.1, mouth_y + s * 0.02), (cx + s * 0.12, mouth_y - s * 0.02)], w * 0.2), col,
                 edge=0.3, shadow=0, grain=0.5)
    elif kind == 'closed':
        sp.layer(sp.stroke_poly(arc_pts(cx, mouth_y - s * 0.12, s * 0.13, s * 0.12, 210, 330, 12), w * 0.22), col, edge=0.3,
                 shadow=0, grain=0.5)


# ------------------------------------------------------------------ head
def antenna(sp, cx, top, r, kind, ball, tilt=0.0):
    """Antenna(s) rising from the helmet top (top = helmet top y)."""
    if kind == 'two':
        for sd in (-1, 1):
            base = (cx + sd * r * 0.42, top + r * 0.12)
            tip = (cx + sd * r * 0.78, top - r * 0.42)
            sp.layer(sp.line([base, tip], r * 0.07), INK, edge=0, shadow=0.25, grain=0.3)
            sp.piece(circle_pts(tip[0], tip[1], r * 0.12), ball, thick=r * 0.03)
        return
    if kind == 'horn':
        cone = [(cx - r * 0.16, top + r * 0.1), (cx + r * 0.16, top + r * 0.1), (cx + r * 0.02, top - r * 0.5)]
        sp.piece(rpoly(cone, [3, 3, 4]), ball, thick=r * 0.03)
        for k in range(3):
            y = top + r * (0.0 - k * 0.15)
            hw = r * (0.13 - k * 0.04)
            sp.clip_ink(sp.line([(cx - hw - 4, y + 4), (cx + hw + 4, y - 6)], r * 0.045), sp.poly(cone), CREAM, 0.9)
        return
    tip = (cx + tilt, top - r * 0.42)
    if kind == 'spring':
        pts = []
        n = 7
        for k in range(n + 1):
            y = top + r * 0.05 - (top + r * 0.05 - tip[1] - r * 0.06) * k / n
            pts.append((cx + tilt * k / n + (r * 0.08 if k % 2 else -r * 0.08) * (0 < k < n), y))
        sp.layer(sp.stroke_poly(pts, r * 0.055), INK, edge=0, shadow=0.25, grain=0.3)
    else:
        sp.layer(sp.line([(cx, top + r * 0.1), tip], r * 0.075), INK, edge=0, shadow=0.25, grain=0.3)
    sp.piece(circle_pts(tip[0], tip[1], r * 0.15), ball, thick=r * 0.035)


def head(sp, cx, cy, r, helmet=HELMET_CREAM, ears='mustard', eye='teal', expr='happy', ant='single', ball='coral',
         rim=None, tilt=0.0):
    helmet = _pal(helmet)
    antenna(sp, cx, cy - r, r, ant, _pal(ball), tilt=tilt)
    # ear discs
    for sd in (-1, 1):
        ex = cx + sd * r * 0.98
        sp.piece(circle_pts(ex, cy + r * 0.06, r * 0.22), _pal(ears), thick=r * 0.04)
        sp.ink(sp.circle(ex, cy + r * 0.06, r * 0.06), INK, 0.75)
    hp = circle_pts(cx, cy, r, 140, r * 0.94)
    sp.piece(hp, helmet, thick=r * 0.06, stitch=r * 0.075, stitch_alpha=0.32, sdash=(5.5, 4.5))
    # visor rim + visor
    vx0, vx1 = cx - r * 0.76, cx + r * 0.76
    vy0, vy1 = cy - r * 0.42, cy + r * 0.54
    if rim:
        sp.layer(sp.rrect(vx0 - r * 0.07, vy0 - r * 0.07, vx1 + r * 0.07, vy1 + r * 0.07, r * 0.5), B(rim) if isinstance(rim, str) else rim,
                 edge=0.4, shadow=0.25)
    sp.layer(sp.rrect(vx0, vy0, vx1, vy1, r * 0.44), VISOR, edge=0.25, edge_col=hx('#4A3F66'), shadow=0.35)
    # paper glint strip on the visor (a cut sliver, not gloss)
    sp.layer(sp.poly(catmull([(vx0 + r * 0.16, vy0 + r * 0.3), (vx0 + r * 0.26, vy0 + r * 0.12), (vx0 + r * 0.46, vy0 + r * 0.06),
                              (vx0 + r * 0.42, vy0 + r * 0.12), (vx0 + r * 0.26, vy0 + r * 0.2)], True, 6)),
             hx('#4A3F66'), edge=0, shadow=0, grain=0.4)
    face(sp, cx, (vy0 + vy1) / 2 + r * 0.02, r * 0.76, expr, EYE[eye])
    # blush
    if expr in ('happy', 'cheer', 'wink', 'stars', 'closed', 'dots', 'ovals', 'square'):
        for sd in (-1, 1):
            sp.layer(sp.ellipse(cx + sd * r * 0.56, vy1 - r * 0.14, r * 0.1, r * 0.06), hx('#FF8A7D'), edge=0, shadow=0,
                     grain=0.4, alpha=0.85)


# ------------------------------------------------------------------ Zippy
def limb(sp, pts, w, pal):
    sp.piece(sp.stroke_poly(catmull(pts, False, 8), w), pal, thick=w * 0.12)


def hand(sp, x, y, r, open_=False):
    sp.piece(circle_pts(x, y, r), HELMET_CREAM, thick=r * 0.15)
    if open_:
        for a in (60, 110, 160):
            fx, fy = x + math.cos(math.radians(a)) * r * 1.05, y - math.sin(math.radians(a)) * r * 1.05
            sp.piece(circle_pts(fx, fy, r * 0.42), HELMET_CREAM, thick=r * 0.1)


POSES = {
    #        left arm (shoulder -> elbow -> hand), right arm, open hands, head tilt
    'cheer': {'l': [(-58, 330), (-112, 270), (-140, 196)], 'r': [(58, 330), (112, 270), (140, 196)], 'open': True,
              'tilt': 0, 'expr': 'cheer', 'legs': 'jump'},
    'happy': {'l': [(-58, 334), (-84, 380), (-74, 430)], 'r': [(58, 330), (110, 290), (124, 220)], 'open': True,
              'tilt': -4, 'expr': 'happy', 'legs': 'stand'},
    'sad': {'l': [(-56, 336), (-74, 384), (-62, 436)], 'r': [(56, 336), (74, 384), (62, 436)], 'open': False,
            'tilt': 7, 'expr': 'sad', 'legs': 'stand'},
    'wow': {'l': [(-58, 332), (-112, 316), (-128, 250)], 'r': [(58, 332), (112, 316), (128, 250)], 'open': True,
            'tilt': 0, 'expr': 'wow', 'legs': 'stand'},
}


def zippy(mood):
    po = POSES[mood]
    W, H = 470, 600
    cx = W / 2
    sp = Sprite(W, H, name='zippy_' + mood, seed=17 + len(mood))
    sp.oy = 40
    X = lambda pts: [(cx + x, y) for x, y in pts]
    plum = P['plum']
    # legs + boots
    hip_y = 420
    if po['legs'] == 'jump':
        legs = [[(-26, hip_y), (-40, 454), (-50, 482)], [(26, hip_y), (40, 454), (50, 482)]]
    else:
        legs = [[(-28, hip_y), (-32, 452), (-34, 484)], [(28, hip_y), (32, 452), (34, 484)]]
    for lg in legs:
        limb(sp, X(lg), 30, plum)
    for lg in legs:
        bx, by = cx + lg[-1][0], lg[-1][1]
        sd = 1 if lg[-1][0] > 0 else -1
        boot = rpoly([(bx - 26 + sd * 4, by - 14), (bx + 26 + sd * 4, by - 14), (bx + 30 + sd * 10, by + 22), (bx - 30 + sd * 4, by + 22)],
                     [12, 12, 10, 10])
        sp.piece(boot, 'coral', thick=5)
        sp.layer(sp.rrect(bx - 30 + sd * 4, by + 12, bx + 30 + sd * 10, by + 22, 5), CREAM, edge=0.3, shadow=0.2)
    sp.anchor('feet', cx, 507)
    # arms behind the torso
    for k in ('l', 'r'):
        limb(sp, X(po[k]), 28, plum)
    # torso
    torso = rpoly([(cx - 66, 300), (cx + 66, 300), (cx + 74, 420), (cx - 74, 420)], [26, 26, 22, 22])
    sp.piece(torso, 'teal', thick=6, stitch=8, stitch_alpha=0.35)
    sp.layer(sp.rrect(cx - 74, 398, cx + 74, 424, 10), B('mustard'), edge=0.4, shadow=0.3)
    sp.ink(sp.stitches([(cx - 64, 411), (cx + 64, 411)], 5, 4, 1.8), INK, 0.4)
    sp.piece(rpoly([(cx - 40, 322), (cx + 40, 322), (cx + 40, 384), (cx - 40, 384)], 12), HELMET_CREAM, thick=4)
    hp = [(cx + x * 1.45, 356 - y * 1.45) for x, y in
          [(16 * math.sin(t) ** 3, 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
           for t in [2 * math.pi * i / 80 for i in range(80)]]]
    sp.piece(hp, 'coral', thick=3)
    for i, c in enumerate(('mustard', 'sky', 'coral')):
        sp.piece(circle_pts(cx - 16 + i * 16, 376, 4.5), c, thick=1.5, shadow=0.2)
    # hands
    for k in ('l', 'r'):
        hx_, hy_ = cx + po[k][-1][0], po[k][-1][1]
        hand(sp, hx_, hy_, 22, open_=po['open'] and k in ('l', 'r') and (mood != 'happy' or k == 'r'))
    # neck + head
    sp.layer(sp.rrect(cx - 30, 280, cx + 30, 306, 8), D('plum'), edge=0.3, shadow=0.3)
    hc = (cx, 170)
    g = sp.group()
    head(g, hc[0], hc[1], 116, HELMET_CREAM, 'mustard', 'teal', po['expr'], 'single', 'coral')
    sp.place(g, ang=-po['tilt'], cx=cx, cy=290, shadow=0.3)
    if mood == 'cheer':
        for (x, y, r, c) in ((-170, 120, 16, 'mustard'), (172, 96, 13, 'teal'), (-150, 34, 11, 'coral'), (160, 26, 10, 'mustard')):
            sp.piece(rpoly(star_pts(cx + x, y, r, r * 0.4, 5, 90), 2), c, thick=2.5)
    if mood == 'wow':
        for sd in (-1, 1):
            for k, (dx, dy, ln) in enumerate(((150, 60, 26), (166, 104, 22))):
                a = sp.line([(cx + sd * dx, dy), (cx + sd * (dx + ln * 0.5), dy - ln)], 8)
                sp.piece(a, 'mustard', thick=2)
    if mood == 'sad':
        sp.piece(catmull([(cx + 64, 200), (cx + 73, 220), (cx + 64, 229), (cx + 55, 220)], True, 8), (None, hx('#9FD6FF'), D('sky')),
                 thick=2)
    return sp, cx


def render_zippy(mood):
    sp, cx = zippy(mood)
    return sp.finish(border=4.5, target=(None, 520), center_x=cx + sp.ox)


# ------------------------------------------------------------------ avatars
AVATARS = [
    dict(helmet=HELMET_CREAM, ears='coral', eye='teal', expr='happy', ant='single', ball='coral'),
    dict(helmet='coral', ears='mustard', eye='mustard', expr='wink', ant='spring', ball='mustard'),
    dict(helmet='sky', ears='plum', eye='green', expr='dots', ant='two', ball='peach'),
    dict(helmet='mustard', ears='teal', eye='coral', expr='flat', ant='horn', ball='coral'),
    dict(helmet='mint', ears='mustard', eye='teal', expr='square', ant='single', ball='sky'),
    dict(helmet='peach', ears='coral', eye='mustard', expr='stars', ant='spring', ball='coral'),
    dict(helmet='plum', ears='teal', eye='pink', expr='closed', ant='two', ball='mustard'),
    dict(helmet='paper', ears='sky', eye='teal', expr='ovals', ant='single', ball='teal', rim='coral'),
]


def render_avatar(i):
    a = AVATARS[i]
    W, H = 260, 280
    sp = Sprite(W, H, name='avatar_%d' % (i + 1), seed=101 + i * 13)
    cx, cy, r = W / 2, 160, 92
    head(sp, cx, cy, r, a['helmet'], a['ears'], a['eye'], a['expr'], a['ant'], a['ball'], rim=a.get('rim'))
    return sp.finish(border=4.5, target=(None, 240), center_x=cx)
