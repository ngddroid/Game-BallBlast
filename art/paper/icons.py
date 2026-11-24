"""39 paper sticker icons (long side 192 px): coloured card body, card-thickness underlay, ink details."""
import math

from paper import (resample, B, CREAM, CREAM2, CREAM3, D, INK, L, P, Sprite, arc_pts, bez, catmull, circle_pts, hx, inter,
                   mirror_pts, mix, move_pts, offset_poly, rot_pts, rpoly, scale_pts, shade, star_pts, sub, union)

ST = 0.45  # stitch ink opacity
EMPTY = (hx('#F1E7D3'), hx('#E2D4B8'), hx('#C7B693'))
GEMPINK = (hx('#FFD3E3'), hx('#F27BAA'), hx('#B94A78'))


def sparkle(sp, cx, cy, r, col=None, under=False):
    pts = star_pts(cx, cy, r, r * 0.34, 4, 90)
    sp.piece(rpoly(pts, r * 0.12), P['mustard'] if col is None else col, thick=0, shadow=0.22)


def plus_pts(cx, cy, a, w):
    return [(cx + x, cy + y) for x, y in
            [(w, -a), (w, -w), (a, -w), (a, w), (w, w), (w, a), (-w, a), (-w, w), (-a, w), (-a, -w), (-w, -w), (-w, -a)]]


def heart_pts(cx, cy, k, n=160):
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((cx + x * k, cy - y * k))
    return pts


def cog_pts(cx, cy, ro, ri, n=8, tw=0.42, rot=0.0):
    pts = []
    step = 2 * math.pi / n
    for i in range(n):
        a = rot + i * step
        for da, r in ((-step / 2 + 0.001, ri), (-tw * step / 2 - 0.06, ri), (-tw * step / 2, ro), (tw * step / 2, ro),
                      (tw * step / 2 + 0.06, ri)):
            pts.append((cx + math.cos(a + da) * r, cy + math.sin(a + da) * r))
    return pts


# ------------------------------------------------------------------ simple shapes
def back_arrow(sp):
    pts = [(14, 100), (82, 34), (82, 70), (186, 70), (186, 130), (82, 130), (82, 166)]
    pts = rpoly(pts, [8, 10, 6, 12, 12, 6, 10])
    sp.piece(pts, 'sky', thick=6, stitch=9, stitch_alpha=ST)


def check(sp):
    pts = [(14, 104), (48, 70), (80, 102), (150, 32), (186, 66), (80, 168)]
    sp.piece(rpoly(pts, [10, 10, 5, 10, 10, 10]), 'teal', thick=6, stitch=9, stitch_alpha=ST)


def close(sp):
    pts = rot_pts(plus_pts(100, 100, 84, 24), 45, 100, 100)
    sp.piece(rpoly(pts, [16, 4, 16] * 4), 'coral', thick=6, stitch=9, stitch_alpha=ST)


def plus(sp):
    pts = plus_pts(100, 100, 84, 26)
    sp.piece(rpoly(pts, [16, 4, 16] * 4), 'teal', thick=6, stitch=9, stitch_alpha=ST)


def play(sp):
    pts = rpoly([(40, 16), (182, 100), (40, 184)], 24)
    sp.piece(pts, 'coral', thick=6, stitch=10, stitch_alpha=ST)


def heart(sp):
    pts = heart_pts(100, 94, 5.4)
    sp.piece(pts, 'coral', thick=6, stitch=9, stitch_alpha=ST)
    inner = scale_pts(heart_pts(100, 94, 5.4), 0.42, 74, 66)
    sp.piece(inner, (None, L('coral'), None), thick=0, shadow=0.18)


def star(sp):
    pts = rpoly(star_pts(100, 104, 96, 46, 5, 90), 9)
    sp.piece(pts, 'mustard', thick=6, stitch=10, stitch_alpha=ST)
    sp.piece(rpoly(star_pts(100, 106, 40, 19, 5, 90), 4), (None, L('mustard'), None), thick=0, shadow=0.2)


def star_empty(sp):
    pts = rpoly(star_pts(100, 104, 96, 46, 5, 90), 9)
    sp.piece(pts, EMPTY, thick=6, stitch=10, stitch_alpha=0.3)


def coin(sp):
    sp.piece(circle_pts(100, 96, 86), 'mustard', thick=9, shadow=0.3)
    sp.layer(sub(sp.circle(100, 96, 62), sp.circle(100, 96, 55)), hx('#FFF1C4'), edge=0.3, shadow=0.18)
    sp.ink(sp.stitches(circle_pts(100, 96, 75, 120), 5, 4, 1.8, closed=True), INK, 0.35)
    sp.piece(rpoly(star_pts(100, 98, 36, 16, 5, 90), 4), (None, L('mustard'), None), thick=0, shadow=0.25)


def gem(sp):
    outline = [(56, 34), (144, 34), (186, 80), (100, 176), (14, 80)]
    pal = GEMPINK
    sp.piece(rpoly(outline, [6, 6, 6, 8, 6]), pal, thick=6, shadow=0.3)
    top = rpoly([(56, 34), (144, 34), (186, 80), (14, 80)], [6, 6, 4, 4])
    sp.layer(sp.poly(top), mix(pal[1], (255, 255, 255), 0.35), edge=0.5, shadow=0.16)
    sp.layer(sp.poly(rpoly([(80, 34), (120, 34), (132, 80), (68, 80)], 3)), pal[0], edge=0.4, shadow=0.14)
    sp.layer(sp.poly(rpoly([(68, 80), (132, 80), (100, 172)], 4)), shade(pal[1], 0.12), edge=0.35, shadow=0.16)
    sp.ink(sp.stitches([(30, 80), (170, 80)], 5, 4, 1.6), INK, 0.3)


def lightning(sp):
    pts = [(128, 6), (34, 112), (90, 112), (66, 194), (166, 78), (110, 78), (138, 6)]
    sp.piece(rpoly(pts, [6, 6, 3, 6, 6, 3, 4]), 'mustard', thick=6, stitch=8, stitch_alpha=ST)


def info(sp):
    sp.piece(circle_pts(100, 98, 88), 'sky', thick=7, stitch=10, stitch_alpha=ST)
    sp.layer(sp.circle(100, 56, 14), CREAM, edge=0.3, shadow=0.3)
    sp.layer(sp.poly(rpoly([(86, 82), (114, 82), (114, 144), (122, 144), (122, 160), (78, 160), (78, 144), (86, 144)],
                           [5, 5, 2, 3, 3, 3, 2, 5])), CREAM, edge=0.3, shadow=0.3)


def music(sp):
    m = union(sp.rotate(sp.ellipse(56, 158, 32, 24), 22, 56, 158), sp.rotate(sp.ellipse(146, 136, 32, 24), 22, 146, 136),
              sp.poly([(76, 152), (90, 152), (90, 46), (76, 46)]),
              sp.poly([(166, 130), (180, 130), (180, 24), (166, 24)]),
              sp.poly(rpoly([(76, 40), (180, 14), (180, 46), (76, 72)], 5)))
    sp.piece(sp.smooth(m, 0.6), 'pink', thick=6)
    sp.ink(sp.stitches([(84, 56), (172, 34)], 5, 4, 1.7), INK, ST)


def sound(sp):
    sp.piece(rpoly([(16, 70), (56, 70), (104, 26), (104, 174), (56, 130), (16, 130)], [8, 4, 8, 8, 4, 8]), 'plum',
             thick=6, stitch=8, stitch_alpha=ST)
    for r in (40, 70):
        a = sp.stroke_poly(arc_pts(110, 100, r, r, -48, 48, 30), 17)
        sp.piece(a, 'teal', thick=5)


def vibration(sp):
    sp.piece(rpoly([(68, 12), (132, 12), (132, 188), (68, 188)], 16), 'plum', thick=6)
    sp.layer(sp.rrect(78, 30, 122, 156, 6), L('sky'), edge=0.4, shadow=0.25)
    sp.layer(sp.circle(100, 171, 6), CREAM, edge=0.2, shadow=0.2)
    for sd in (-1, 1):
        for k, x0 in enumerate((48, 22)):
            xs = [100 + sd * (100 - x0 - (8 if i % 2 else 0)) for i in range(6)]
            pts = [(xs[i], 52 + i * 19 + k * 6) for i in range(6)]
            sp.piece(sp.stroke_poly(pts[:6 - k], 9), 'coral', thick=4)


# ------------------------------------------------------------------ objects
def clock(sp):
    for sd in (-1, 1):
        bell = sp.rotate(sp.poly(arc_pts(100 + sd * 50, 52, 30, 26, 0, 180, 24)), -sd * 32, 100 + sd * 50, 52)
        sp.piece(bell, 'mustard', thick=4)
        sp.piece(sp.stroke_poly([(100 + sd * 44, 164), (100 + sd * 58, 186)], 13), 'coral', thick=3)
    sp.piece(sp.stroke_poly([(84, 30), (116, 30)], 10), 'plum', thick=3)
    sp.piece(circle_pts(100, 110, 76), 'coral', thick=7)
    sp.layer(sp.circle(100, 110, 58), CREAM, edge=0.5, shadow=0.3)
    for k in range(12):
        a = math.radians(k * 30)
        r = 4.2 if k % 3 == 0 else 2.6
        sp.ink(sp.circle(100 + math.cos(a) * 46, 110 + math.sin(a) * 46, r), INK, 0.8)
    sp.ink(sp.line([(100, 110), (100, 74)], 7), INK)
    sp.ink(sp.line([(100, 110), (128, 120)], 7), INK)
    sp.layer(sp.circle(100, 110, 8), B('mustard'), edge=0.3, shadow=0.3)


def calendar(sp):
    page = rpoly([(26, 38), (174, 38), (174, 186), (26, 186)], 14)
    sp.piece(page, (None, CREAM, CREAM3), thick=6)
    band = inter(sp.poly(page), sp.rect(20, 30, 180, 80))
    sp.layer(band, B('coral'), edge=0.5, shadow=0.25)
    sp.ink(sp.stitches([(36, 72), (164, 72)], 5, 4, 1.7), INK, ST)
    for x in (62, 138):
        sp.layer(sp.circle(x, 56, 7), D('coral'), edge=0, shadow=0, grain=0.5)
        sp.piece(sp.rrect(x - 7, 16, x + 7, 58, 7), 'plum', thick=0, shadow=0.35)
    for r in range(3):
        for c in range(3):
            x, y = 46 + c * 40, 94 + r * 30
            if (r, c) == (1, 2):
                sp.piece(rpoly(star_pts(x + 14, y + 11, 18, 8, 5, 90), 2), 'mustard', thick=3)
            else:
                sp.layer(sp.rrect(x, y, x + 28, y + 22, 5), CREAM2, edge=0.3, shadow=0.2)


def crown(sp):
    pts = [(22, 150), (14, 54), (60, 94), (100, 28), (140, 94), (186, 54), (178, 150)]
    sp.piece(rpoly(pts, [8, 6, 6, 6, 6, 6, 8]), 'mustard', thick=6, stitch=9, stitch_alpha=0.0)
    sp.layer(sp.rrect(22, 118, 178, 152, 8), D('mustard'), edge=0.4, shadow=0.25)
    sp.ink(sp.stitches([(30, 124), (170, 124)], 5, 4, 1.7), INK, ST)
    sp.ink(sp.stitches([(30, 146), (170, 146)], 5, 4, 1.7), INK, ST)
    for x, c in ((52, 'teal'), (100, 'coral'), (148, 'teal')):
        sp.piece(circle_pts(x, 135, 9), c, thick=2)
    for (x, y) in ((14, 54), (100, 28), (186, 54)):
        sp.piece(circle_pts(x, y, 10), 'coral', thick=3)


def trophy(sp):
    for sd in (-1, 1):
        h = sp.stroke_poly([(100 + sd * 60 + sd * 28 * math.cos(math.radians(a)), 64 - 30 * math.sin(math.radians(a)))
                            for a in range(100, -101, -10)], 13)
        sp.piece(h, 'mustard', thick=4)
    cup = [(46, 20), (154, 20), (150, 62)] + bez((150, 62), (146, 124), (100, 126))[1:] + bez((100, 126), (54, 124), (50, 62))[1:]
    sp.piece(cup, 'mustard', thick=6, stitch=9, stitch_alpha=ST)
    sp.layer(sp.rrect(88, 120, 112, 150, 4), D('mustard'), edge=0.3, shadow=0.3)
    sp.piece(rpoly([(56, 146), (144, 146), (150, 180), (50, 180)], 8), 'plum', thick=5)
    sp.ink(sp.stitches([(62, 163), (138, 163)], 5, 4, 1.7), INK, ST)
    sp.piece(rpoly(star_pts(100, 66, 28, 12, 5, 90), 3), 'coral', thick=3)


def flame(sp):
    outer = [(104, 6), (128, 44), (150, 66), (160, 50), (172, 92), (170, 138), (146, 178), (100, 194), (54, 178), (30, 140),
             (28, 98), (40, 62), (50, 84), (70, 46)]
    mid = [(106, 52), (128, 92), (138, 76), (148, 120), (140, 158), (100, 184), (60, 160), (52, 122), (62, 92), (76, 108), (86, 74)]
    core = [(102, 104), (118, 128), (124, 152), (100, 176), (78, 156), (82, 130)]
    sp.piece(catmull(outer, True, 8), 'coral', thick=6)
    sp.piece(catmull(mid, True, 8), 'orange', thick=0, shadow=0.25)
    sp.piece(catmull(core, True, 8), (None, hx('#FFE7A6'), None), thick=0, shadow=0.22)


def gear(sp):
    pts = cog_pts(100, 100, 92, 70, 8, 0.46, math.radians(22.5))
    sp.piece(rpoly(pts, 3), 'plum', thick=6)
    sp.ink(sp.stitches(circle_pts(100, 100, 60, 100), 5, 4, 1.8, closed=True), INK, ST)
    sp.layer(sp.circle(100, 100, 40), CREAM, edge=0.5, shadow=0.3)
    sp.layer(sp.circle(100, 100, 16), B('mustard'), edge=0.4, shadow=0.35)
    sp.ink(sp.circle(100, 100, 5), INK, 0.85)


def lock(sp):
    sp.piece(union(sp.stroke_poly(arc_pts(100, 80, 40, 44, 0, 180, 30), 22), sp.rect(49, 78, 71, 110), sp.rect(129, 78, 151, 110)),
             'plum', thick=5)
    body = rpoly([(30, 92), (170, 92), (170, 188), (30, 188)], 22)
    sp.piece(body, 'mustard', thick=7, stitch=10, stitch_alpha=ST)
    sp.ink(union(sp.circle(100, 130, 14), sp.poly([(92, 134), (108, 134), (112, 164), (88, 164)])), INK)


def gift(sp):
    sp.piece(rpoly([(32, 86), (168, 86), (168, 186), (32, 186)], 10), 'coral', thick=6)
    sp.layer(sp.rect(88, 90, 112, 186), B('mustard'), edge=0.4, shadow=0.25)
    sp.piece(rpoly([(20, 62), (180, 62), (180, 98), (20, 98)], 10), (None, L('coral'), D('coral')), thick=5)
    sp.layer(sp.rect(86, 62, 114, 98), L('mustard'), edge=0.4, shadow=0.25)
    sp.ink(sp.stitches([(30, 80), (84, 80)], 5, 4, 1.7), INK, ST)
    sp.ink(sp.stitches([(116, 80), (170, 80)], 5, 4, 1.7), INK, ST)
    for sd in (-1, 1):
        loop = catmull([(100, 58), (100 + sd * 26, 22), (100 + sd * 60, 18), (100 + sd * 64, 42), (100 + sd * 40, 60)], True, 8)
        sp.piece(loop, 'mustard', thick=4)
        sp.layer(sp.poly(catmull([(100 + sd * 12, 52), (100 + sd * 30, 32), (100 + sd * 48, 32), (100 + sd * 44, 46)], True, 6)),
                 D('mustard'), edge=0, shadow=0, grain=0.6)
    sp.piece(circle_pts(100, 58, 14), 'mustard', thick=3)


def palette(sp):
    outline = catmull([(30, 74), (70, 30), (140, 26), (186, 62), (184, 110), (150, 134), (118, 130), (100, 154),
                       (60, 160), (22, 130)], True, 10)
    m = sub(sp.poly(outline), sp.circle(132, 104, 14))
    sp.piece(m, 'kraft', thick=6)
    sp.ink(sp.stitches(offset_poly(outline, 9), 5, 4, 1.7, closed=True), INK, 0.35)
    for (x, y), c in zip(((56, 76), (90, 52), (130, 50), (162, 76), (66, 120)), ('coral', 'mustard', 'teal', 'sky', 'plum')):
        sp.piece(catmull(circle_pts(x, y, 15, 7), True, 6), c, thick=3, shadow=0.3)
    br = rot_pts([(92, 150), (104, 150), (104, 92), (92, 92)], -40, 98, 120)
    sp.piece(rpoly(br, 4), 'plum', thick=3)
    tip = rot_pts([(92, 92), (104, 92), (98, 68)], -40, 98, 120)
    sp.piece(sp.smooth(union(sp.poly(rot_pts([(91, 96), (105, 96), (105, 86), (91, 86)], -40, 98, 120)), sp.poly(tip))),
             'coral', thick=0, shadow=0.25)


def paw(sp):
    pad = catmull([(100, 96), (140, 112), (160, 150), (138, 180), (100, 172), (62, 180), (40, 150), (60, 112)], True, 10)
    sp.piece(pad, 'pink', thick=6, stitch=9, stitch_alpha=ST)
    for (x, y, rx, ry, a) in ((28, 92, 20, 26, 20), (70, 46, 21, 28, 8), (130, 46, 21, 28, -8), (172, 92, 20, 26, -20)):
        m = sp.rotate(sp.ellipse(x, y, rx, ry), a, x, y)
        sp.piece(m, 'pink', thick=5)


def quests(sp):
    sp.piece(rpoly([(42, 30), (158, 30), (158, 172), (42, 172)], 4), (None, CREAM, CREAM3), thick=0)
    for y in (24, 164):
        sp.piece(rpoly([(28, y), (172, y), (172, y + 24), (28, y + 24)], 12), (None, EMPTY[1], EMPTY[2]), thick=4)
        sp.ink(sp.stitches([(40, y + 12), (160, y + 12)], 5, 4, 1.6), INK, 0.3)
    for i, y in enumerate((70, 92, 114)):
        sp.ink(sp.line([(62, y), (138 - (i % 2) * 22, y)], 6), INK, 0.55)
    pts = [(78, 136), (98, 118), (116, 136), (156, 96), (178, 118), (116, 178)]
    sp.piece(rpoly(pts, [7, 7, 3, 7, 7, 7]), 'teal', thick=5)


def rocket(sp):
    ang = -38
    c = (100, 100)
    body = catmull([(100, 6), (124, 36), (134, 86), (128, 138), (72, 138), (66, 86), (76, 36)], True, 10)
    fins_l = rpoly([(70, 96), (40, 136), (40, 168), (72, 140)], 6)
    fins_r = mirror_pts(fins_l, 100)
    flame = catmull([(84, 140), (116, 140), (112, 168), (100, 196), (88, 168)], True, 8)
    core = catmull([(92, 140), (108, 140), (104, 162), (100, 178), (96, 162)], True, 8)
    R = lambda p: rot_pts(p, ang, *c)
    sp.piece(R(flame), 'mustard', thick=0, shadow=0.25)
    sp.piece(R(core), (None, hx('#FFF1C4'), None), thick=0, shadow=0.2)
    sp.piece(R(fins_l), 'coral', thick=4)
    sp.piece(R(fins_r), 'coral', thick=4)
    sp.piece(R(body), 'sky', thick=6, stitch=8, stitch_alpha=0.0)
    nose = inter(sp.poly(R(body)), sp.poly(R([(40, 0), (160, 0), (160, 40), (40, 40)])))
    sp.layer(nose, B('coral'), edge=0.4, shadow=0.25)
    sp.ink(sp.stitches(R([(70, 40), (130, 40)]), 5, 4, 1.7), INK, ST)
    wx, wy = R([(100, 80)])[0]
    sp.layer(sp.circle(wx, wy, 19), CREAM, edge=0.3, shadow=0.3)
    sp.layer(sp.circle(wx, wy, 12), L('sky'), edge=0.3, shadow=0.25)
    sp.ink(sp.stitches(circle_pts(wx, wy, 16, 60), 3, 3, 1.4, closed=True), INK, 0.4)
    sp.piece(R(rpoly([(86, 128), (114, 128), (114, 140), (86, 140)], 3)), 'plum', thick=0, shadow=0.25)


def route(sp):
    ring = circle_pts(0, 0, 72, 120, 17)
    ca, sa = math.cos(math.radians(-18)), math.sin(math.radians(-18))
    ring = [(128 + x * ca - y * sa, 68 + x * sa + y * ca) for x, y in ring]
    ringm = sp.stroke_poly(ring + [ring[0]], 11)
    sp.piece(inter(ringm, sp.rect(0, 0, 200, 68)), 'mustard', thick=0, shadow=0.25)
    sp.piece(circle_pts(128, 68, 46), 'plum', thick=6)
    sp.layer(sp.poly(catmull([(96, 52), (126, 42), (162, 54), (158, 62), (124, 54), (100, 62)], True, 6)), L('plum'),
             edge=0.3, shadow=0.15)
    sp.ink(sp.circle(146, 88, 5), D('plum'), 0.9)
    sp.ink(sp.circle(110, 84, 3.5), D('plum'), 0.9)
    sp.piece(inter(ringm, sp.rect(0, 68, 200, 200)), 'mustard', thick=0, shadow=0.3)
    path = bez((40, 176), (116, 186), (98, 146), (60, 132), n=24) + bez((60, 132), (34, 122), (46, 104), (70, 112), n=12)[1:]
    pts = [p for p in path]
    dots = resample(pts, 13)[1:]
    sp.layer(sp.dots(dots, 4.6), INK, edge=0, shadow=0.22, grain=0.3)
    sp.piece(sp.line([(28, 190), (28, 122)], 7), 'ink', thick=0, shadow=0.3)
    sp.piece(rpoly([(31, 122), (72, 134), (31, 150)], 4), 'coral', thick=3)


def shop(sp):
    sp.piece(rpoly([(34, 104), (166, 104), (166, 186), (34, 186)], 8), 'plum', thick=6)
    sp.layer(sp.rrect(26, 100, 174, 118, 6), CREAM, edge=0.4, shadow=0.3)
    sp.ink(sp.stitches([(46, 152), (154, 152)], 5, 4, 1.7), INK, ST)
    for x in (40, 160):
        sp.layer(sp.rect(x - 5, 60, x + 5, 104), D('plum'), edge=0.2, shadow=0.25)
    # goods on the counter
    sp.piece(circle_pts(70, 86, 14), 'mustard', thick=3)
    sp.piece(rpoly([(110, 76), (138, 76), (146, 86), (124, 104), (102, 86)], 3), GEMPINK, thick=3)
    # scalloped striped awning
    top = 20
    scal = [(16, 50)]
    for i in range(6):
        x0 = 16 + i * 28
        scal += arc_pts(x0 + 14, 54, 14, 14, 180, 360, 10)[1:]
    aw = rpoly([(26, top), (174, top), (184, 52), (16, 52)], [8, 8, 3, 3])
    awm = union(sp.poly(aw), sp.poly(scal + [(184, 50), (184, 40), (16, 40)]))
    sp.layer(sp.move(awm, 0, 5), D('coral'), edge=0, shadow=0.3)
    sp.layer(awm, CREAM, edge=0.5, shadow=0.2)
    stripes = union(*[sp.poly([(16 + i * 28, 10), (44 + i * 28, 10), (44 + i * 28, 80), (16 + i * 28, 80)]) for i in range(0, 6, 2)])
    sp.layer(inter(awm, stripes), B('coral'), edge=0.3, shadow=0.0)
    sp.ink(sp.stitches([(28, 32), (172, 32)], 5, 4, 1.7), INK, ST)


def target(sp):
    for r, c, t in ((88, 'coral', 7), (66, 'cream', 0), (44, 'coral', 0), (22, 'cream', 0)):
        pal = (None, CREAM, CREAM3) if c == 'cream' else c
        sp.piece(circle_pts(98, 102, r), pal, thick=t, shadow=0.3)
    sp.ink(sp.circle(98, 102, 6), INK, 0.85)
    shaft = sp.stroke_poly([(98, 102), (170, 30)], 9)
    sp.piece(shaft, 'plum', thick=0, shadow=0.35)
    for sd in (-1, 1):
        f = [(158, 42), (176, 24), (190, 26), (172, 46)] if sd > 0 else [(158, 42), (154, 22), (162, 10), (172, 30)]
        sp.piece(rpoly(f, 3), 'mustard', thick=0, shadow=0.3)


def _comet(H, T, rh, k=1.0):
    ux, uy = T[0] - H[0], T[1] - H[1]
    ln = math.hypot(ux, uy)
    ux, uy = ux / ln, uy / ln
    vx, vy = -uy, ux
    P_ = lambda a, b: (H[0] + ux * a + vx * b, H[1] + uy * a + vy * b)
    pts = [P_(-rh, 0), P_(-rh * 0.7, rh * 0.72), P_(0, rh), P_(ln * 0.35, rh * 0.62 * k), P_(ln, 0),
           P_(ln * 0.35, -rh * 0.62 * k), P_(0, -rh), P_(-rh * 0.7, -rh * 0.72)]
    return catmull(pts, True, 10)


def trail(sp):
    H, T = (140, 66), (14, 166)
    # speed streaks beside the tail
    ux, uy = (T[0] - H[0]), (T[1] - H[1])
    ln = math.hypot(ux, uy)
    ux, uy = ux / ln, uy / ln
    vx, vy = -uy, ux
    for off, a0, a1, w in ((52, 30, 112, 9), (-50, 26, 96, 9)):
        p0 = (H[0] + ux * a0 + vx * off, H[1] + uy * a0 + vy * off)
        p1 = (H[0] + ux * a1 + vx * off, H[1] + uy * a1 + vy * off)
        sp.piece(sp.line([p0, p1], w), 'teal', thick=3)
    sp.piece(_comet(H, T, 40), 'sky', thick=5)
    sp.piece(_comet((H[0] + 2, H[1] + 2), (44, 144), 28), (None, L('sky'), None), thick=0, shadow=0.22)
    sp.piece(circle_pts(H[0] - 2, H[1] - 2, 26), (None, CREAM, CREAM3), thick=4)
    sp.layer(sp.circle(H[0] - 2, H[1] - 2, 14), L('mustard'), edge=0.3, shadow=0.25)
    sparkle(sp, 62, 34, 15)
    sparkle(sp, 188, 128, 12)


def garage(sp):
    # wrench (sky) from bottom-left to top-right
    ang = 45
    wr = union(sp.rrect(88, 60, 112, 190, 12), sp.circle(100, 50, 34))
    wr = sub(wr, sp.rrect(88, 6, 112, 52, 6))
    wr = sp.rotate(wr, -ang, 100, 100)
    sp.piece(sp.smooth(wr), 'sky', thick=6)
    sp.ink(sp.circle(*rot_pts([(100, 168)], -ang, 100, 100)[0], 6), INK, 0.8)
    # screwdriver (coral handle, cream shaft) the other way
    sd = rot_pts
    shaft = sd([(94, 30), (106, 30), (106, 110), (94, 110)], ang, 100, 100)
    tip = sd([(94, 30), (106, 30), (103, 14), (97, 14)], ang, 100, 100)
    handle = sd(rpoly([(84, 108), (116, 108), (116, 190), (84, 190)], 12), ang, 100, 100)
    sp.piece(union(sp.poly(shaft), sp.poly(tip)), (None, EMPTY[0], EMPTY[2]), thick=4)
    sp.piece(handle, 'coral', thick=5)
    for yy in (130, 150, 170):
        sp.ink(sp.line(sd([(92, yy), (108, yy)], ang, 100, 100), 4), INK, 0.4)


def factory(sp):
    for (x, y, r) in ((168, 22, 13), (150, 14, 10), (184, 8, 9)):
        sp.piece(circle_pts(x, y, r), EMPTY, thick=0, shadow=0.25)
    sp.piece(rpoly([(150, 30), (176, 30), (176, 110), (150, 110)], 4), 'plum', thick=4)
    sp.layer(sp.rect(150, 44, 176, 54), B('mustard'), edge=0.3, shadow=0.2)
    teeth = []
    for i in range(3):
        x = 22 + i * 43
        teeth.append(rpoly([(x, 108), (x, 62), (x + 43, 96), (x + 43, 108)], [3, 5, 3, 3]))
    for t in teeth:
        sp.piece(t, 'coral', thick=5)
    wall = rpoly([(22, 104), (178, 104), (178, 188), (22, 188)], [3, 3, 8, 8])
    sp.piece(wall, (None, CREAM, CREAM3), thick=6)
    sp.ink(sp.stitches([(30, 116), (170, 116)], 5, 4, 1.7), INK, ST)
    sp.piece(rpoly([(40, 140), (74, 140), (74, 188), (40, 188)], [9, 9, 2, 2]), 'teal', thick=0)
    sp.ink(sp.circle(67, 166, 3.2), INK, 0.8)
    for x in (98, 134):
        sp.layer(sp.rrect(x - 14, 128, x + 14, 150, 4), L('sky'), edge=0.3, shadow=0.25)
        sp.ink(sp.line([(x, 130), (x, 148)], 2.2), INK, 0.35)
    sp.piece(circle_pts(150, 170, 13), 'mustard', thick=3)
    sp.piece(rpoly(star_pts(150, 171, 8, 3.5, 5, 90), 1), (None, L('mustard'), None), thick=0, shadow=0.2)


# ------------------------------------------------------------------ chests
CHESTS = {
    'wood': {'body': 'kraft', 'band': (None, hx('#B07A45'), hx('#8A5A2E')), 'latch': 'mustard', 'jewel': 'coral'},
    'gold': {'body': 'mustard', 'band': 'coral', 'latch': 'cream', 'jewel': 'coral'},
    'boss': {'body': 'plum', 'band': 'mustard', 'latch': 'coral', 'jewel': 'mustard'},
}


def _pal(x):
    if x == 'cream':
        return (None, CREAM, CREAM3)
    return x


def chest(sp, kind, open_=False):
    c = CHESTS[kind]
    body_pal = P[c['body']]
    y0 = 60 if not open_ else 100
    oy = 0 if not open_ else 4
    if open_:
        # lid swung open: its inside face, standing behind the body
        lid = rpoly([(26, 30), (174, 30), (186, 110), (14, 110)], [14, 14, 4, 4])
        sp.piece(lid, (None, body_pal[2], shade(body_pal[2], -0.25)), thick=5)
        sp.layer(sp.poly(rpoly([(40, 44), (160, 44), (168, 100), (32, 100)], 8)), shade(body_pal[2], -0.18), edge=0.2,
                 shadow=0.25)
        for x in (60, 140):
            sp.layer(sp.poly([(x - 10, 32), (x + 10, 32), (x + 12, 110), (x - 12, 110)]), B(_pal(c['band'])) if isinstance(c['band'], str) else c['band'][1],
                     edge=0.3, shadow=0.2)
        # treasure heap
        sp.layer(sp.poly(catmull([(24, 116), (56, 94), (100, 86), (146, 94), (176, 116)], False, 8) + [(176, 124), (24, 124)]),
                 B('mustard'), edge=0.5, shadow=0.3)
        for (x, y) in ((50, 104), (82, 92), (124, 92), (152, 104), (100, 100), (66, 112), (136, 112)):
            sp.piece(circle_pts(x, y, 11), 'mustard', thick=2, shadow=0.25)
            sp.ink(sp.circle(x, y, 4), D('mustard'), 0.8)
        sp.piece(rpoly([(88, 70), (114, 70), (122, 80), (101, 98), (80, 80)], 3), GEMPINK, thick=3)
        sparkle(sp, 34, 66, 14, P['mustard'])
        sparkle(sp, 166, 56, 16, P['mustard'])
        sparkle(sp, 128, 30, 10, P['coral'])
    body = rpoly([(18, y0 + 52), (182, y0 + 52), (182, y0 + 122), (18, y0 + 122)], [4, 4, 12, 12])
    sp.piece(body, _pal(c['body']), thick=7)
    if not open_:
        lid = [(18, y0 + 52)] + bez((18, y0 + 52), (18, y0 - 6), (100, y0 - 8), n=16)[1:] + \
              bez((100, y0 - 8), (182, y0 - 6), (182, y0 + 52), n=16)[1:]
        sp.piece(lid, _pal(c['body']), thick=6)
        sp.ink(sp.stitches(offset_poly(lid, 8)[2:-2], 5, 4, 1.7), INK, ST)
    else:
        sp.layer(sp.rrect(14, y0 + 40, 186, y0 + 58, 6), body_pal[2], edge=0.3, shadow=0.3)
    if kind == 'wood':
        for yy in (y0 + 76, y0 + 100):
            sp.ink(sp.line([(26, yy), (174, yy)], 2.6), INK, 0.35)
        if not open_:
            sp.ink(sp.line([(26, y0 + 26), (174, y0 + 26)], 2.6), INK, 0.35)
    else:
        sp.ink(sp.stitches([(28, y0 + 112), (172, y0 + 112)], 5, 4, 1.7), INK, ST)
    band = c['band']
    for x in (50, 150):
        top = y0 + 52 if open_ else y0 + 6
        bm = sp.rect(x - 11, top, x + 11, y0 + 124)
        if not open_:
            bm = inter(bm, union(sp.poly(lid), sp.poly(body)))
        else:
            bm = inter(bm, sp.poly(body))
        sp.layer(bm, B(band) if isinstance(band, str) else band[1], edge=0.4, shadow=0.25)
        for yy in ((y0 + 70, y0 + 106) if open_ else (y0 + 30, y0 + 70, y0 + 106)):
            sp.ink(sp.circle(x, yy, 3.2), INK, 0.7)
    # latch plate
    ly = y0 + 52
    sp.piece(rpoly([(80, ly - 16), (120, ly - 16), (120, ly + 30), (80, ly + 30)], 8), _pal(c['latch']), thick=4)
    if kind == 'boss':
        sp.piece(rpoly(star_pts(100, ly + 8, 15, 7, 5, 90), 2), 'mustard', thick=2)
    elif kind == 'gold':
        sp.piece(circle_pts(100, ly + 6, 10), 'coral', thick=2)
    else:
        sp.ink(union(sp.circle(100, ly + 4, 6), sp.poly([(96, ly + 6), (104, ly + 6), (106, ly + 20), (94, ly + 20)])), INK)


def make_chest(kind, open_):
    return lambda sp: chest(sp, kind, open_)


ICONS = {
    'back_arrow': back_arrow, 'calendar': calendar, 'check': check,
    'chest_boss': make_chest('boss', False), 'chest_boss_open': make_chest('boss', True),
    'chest_gold': make_chest('gold', False), 'chest_gold_open': make_chest('gold', True),
    'chest_wood': make_chest('wood', False), 'chest_wood_open': make_chest('wood', True),
    'clock': clock, 'close': close, 'coin': coin, 'crown': crown, 'factory': factory, 'flame': flame, 'garage': garage,
    'gear': gear, 'gem': gem, 'gift': gift, 'heart': heart, 'info': info, 'lightning': lightning, 'lock': lock,
    'music': music, 'palette': palette, 'paw': paw, 'play': play, 'plus': plus, 'quests': quests, 'rocket': rocket,
    'route': route, 'shop': shop, 'sound': sound, 'star': star, 'star_empty': star_empty, 'target': target,
    'trail': trail, 'trophy': trophy, 'vibration': vibration,
}


CANVAS = {'chest_boss_open': (200, 240), 'chest_gold_open': (200, 240), 'chest_wood_open': (200, 240)}


def render(name):
    w, h = CANVAS.get(name, (200, 200))
    sp = Sprite(w, h, name='icon_' + name, seed=sum(map(ord, name)) * 7 + 3)
    ICONS[name](sp)
    return sp.finish(border=4.5, target=192)
