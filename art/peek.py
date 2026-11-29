#!/usr/bin/env python3
"""Quick look at raw lens photos: python3 peek.py out.png raw1 raw2 ... (paths relative to art/out, no .png)."""
import os, sys
from PIL import Image, ImageMath, ImageDraw
BASE = os.path.dirname(os.path.abspath(__file__))

def fix(im):
    r, g, b, a = im.split()
    f = ImageMath.unsafe_eval('(255.0/max(a,1.0))**0.4545', a=a.convert('F'))
    ch = [ImageMath.unsafe_eval('min(float(c)*f,255.0)', c=c, f=f).convert('L') for c in (r, g, b)]
    return Image.merge('RGBA', ch + [a])

import json

def raw(n):
    im = fix(Image.open(os.path.join(BASE, 'out', n + '.png')).convert('RGBA'))
    js = json.load(open(os.path.join(BASE, 'out', n + '.json')))
    return im, js

def assemble(rid, cid):
    body, bj = raw('rovers/%s_body' % rid)
    wn = 'rovers/%s_thruster' % rid if rid in ('hover_tank', 'jet_bike') else 'rovers/%s_wheel' % rid
    wheel, wj = raw(wn)
    can, cj = raw('cannons/' + cid)
    canvas = Image.new('RGBA', (body.width + 400, body.height + 1400), (0, 0, 0, 0))
    ox, oy = 200, 1200
    canvas.alpha_composite(body, (ox, oy))
    mx, my = bj['anchors']['mount']
    k = bj['ppu'] / cj['ppu']
    c2 = can.resize((int(can.width * k), int(can.height * k)), Image.LANCZOS)
    px, py = cj['anchors']['pivot']
    canvas.alpha_composite(c2, (int(ox + mx - px * k), int(oy + my - py * k)))
    kw = bj['ppu'] / wj['ppu']
    w2 = wheel.resize((int(wheel.width * kw), int(wheel.height * kw)), Image.LANCZOS)
    cx, cy = wj['anchors']['center']
    i = 0
    while 'wheel%d' % i in bj['anchors']:
        x, y = bj['anchors']['wheel%d' % i]
        canvas.alpha_composite(w2, (int(ox + x - cx * kw), int(oy + y - cy * kw)))
        i += 1
    return canvas.crop(canvas.getchannel('A').getbbox())

out = sys.argv[1]
names = sys.argv[2:]
H = int(os.environ.get('PEEK_H', '360'))
tiles = []
for n in names:
    if n.startswith('gloob:'):
        rel = n.split(':')[1]
        acc, js = raw(rel)
        R = js['ppu']
        cx, cy = js['anchors']['center']
        m = int(R * 1.1)
        W = max(acc.width, int(cx + R) + 20) + 2 * m
        H = max(acc.height, int(cy + R) + 20) + 2 * m
        im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        d.ellipse([m + cx - R, m + cy - R, m + cx + R, m + cy + R], fill=(255, 92, 170, 255))
        d.ellipse([m + cx - R * 0.45, m + cy - R * 0.3, m + cx - R * 0.15, m + cy + R * 0.1], fill=(255, 255, 255, 255))
        d.ellipse([m + cx + R * 0.15, m + cy - R * 0.3, m + cx + R * 0.45, m + cy + R * 0.1], fill=(255, 255, 255, 255))
        if 'wings' in rel or 'halo' in rel:
            back = Image.new('RGBA', (W, H), (0, 0, 0, 0)); back.alpha_composite(acc, (m, m)); back.alpha_composite(im); im = back
        else:
            im.alpha_composite(acc, (m, m))
        im = im.crop(im.getchannel('A').getbbox())
    elif n.startswith('rover:'):
        _, rid, cid = n.split(':')
        im = assemble(rid, cid)
    else:
        im = fix(Image.open(os.path.join(BASE, 'out', n + '.png')).convert('RGBA'))
    bb = im.getchannel('A').getbbox()
    im = im.crop(bb)
    k = H / im.height
    if im.width * k > H * 1.6:
        k = H * 1.6 / im.width
    im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
    tiles.append(im)
W = sum(t.width + 20 for t in tiles) + 20
sheet = Image.new('RGBA', (W, (H + 20) * 2), (255, 255, 255, 255))
d = ImageDraw.Draw(sheet)
d.rectangle([0, 0, W, H + 20], fill=(42, 26, 92, 255))
d.rectangle([0, H + 20, W, 2 * H + 40], fill=(236, 232, 248, 255))
x = 20
for t in tiles:
    for row in range(2):
        sheet.alpha_composite(t, (x, 10 + row * (H + 20) + (H - t.height)))
    x += t.width + 20
sheet.convert('RGB').save(out)
