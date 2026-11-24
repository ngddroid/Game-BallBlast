"""Papercraft drawing kit for the battle backdrops (Pillow only, no numpy).

A scene is a 1400 x 2400 RGB canvas. Scenery is added as cut-paper layers, back to front:
each layer is drawn flat at 2x into an RGBA sheet (any number of colours), downscaled with
LANCZOS for clean cut edges, then committed with
  1. a soft drop shadow cast onto everything already on the canvas (upward for terrain,
     down-right for props), which is what separates the paper sheets,
  2. the sheet itself,
  3. a thin lighter "cut edge" along its top contour (the card-stock thickness catching light).
A shared paper-fibre grain is added at the very end.
"""
import math
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

W, H = 1400, 2400
GY = 2070            # ground line (world y 1590)
SS = 2               # supersampling factor for drawing
CX0, CX1 = 160, 1240  # the 1080-wide playfield inside the image


# ---------------------------------------------------------------- colour helpers
def C(c):
    if isinstance(c, str):
        s = c.lstrip('#')
        return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(int(v) for v in c[:3])


def mix(a, b, t):
    a, b = C(a), C(b)
    return tuple(max(0, min(255, round(a[i] + (b[i] - a[i]) * t))) for i in range(3))


def mul(a, m):
    a = C(a)
    if not isinstance(m, (tuple, list)):
        m = (m, m, m)
    return tuple(max(0, min(255, round(a[i] * m[i]))) for i in range(3))


def lighten(a, t):
    return mix(a, (255, 255, 255), t)


def darken(a, t):
    return mix(a, (0, 0, 0), t)


# ---------------------------------------------------------------- geometry helpers
def quad(p0, p1, p2, n=14):
    out = []
    for i in range(1, n + 1):
        t = i / n
        u = 1 - t
        out.append((u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0],
                    u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1]))
    return out


def bumps(rng, base, amp, wmin=260, wmax=520, x0=-60, x1=W + 60, bottom=H, settle=0.25, n=16):
    """Style-frame hill: a chain of quadratic bumps (control point at base - h)."""
    pts = [(x0, bottom), (x0, base - rng.random() * amp * settle)]
    x = x0
    while x < x1:
        w = rng.uniform(wmin, wmax)
        h = amp * (0.5 + rng.random() * 0.7)
        end = (x + w, base - rng.random() * amp * settle)
        pts += quad(pts[-1], (x + w / 2, base - h * 2), end, n)
        x += w
    pts.append((x, bottom))
    return pts


def wave(base, amp, period, phase=0.0, x0=-60, x1=W + 60, bottom=H, step=8, amp2=0.0, period2=1.0):
    pts = [(x0, bottom)]
    x = x0
    while x <= x1:
        y = base - amp * math.sin(x / period * 2 * math.pi + phase) - amp2 * math.sin(x / period2 * 2 * math.pi + phase * 1.7)
        pts.append((x, y))
        x += step
    pts.append((x1, bottom))
    return pts


def ridge(rng, base, amp, n_peaks, x0=-80, x1=W + 80, bottom=H, jag=0.35):
    """Jagged paper mountains; returns (polygon, list of peak points)."""
    pts = [(x0, bottom)]
    step = (x1 - x0) / (n_peaks * 2)
    x = x0
    peaks = []
    up = False
    pts.append((x, base - amp * 0.2))
    for i in range(n_peaks * 2):
        x += step * rng.uniform(0.75, 1.25)
        up = not up
        if up:
            y = base - amp * rng.uniform(0.6, 1.0)
            peaks.append((x, y))
        else:
            y = base - amp * rng.uniform(0.0, jag)
        pts.append((x, y))
    pts.append((x1, base - amp * 0.2))
    pts.append((x1, bottom))
    return pts, peaks


def star_pts(cx, cy, r, points=5, inner=0.48, rot=-math.pi / 2):
    out = []
    for i in range(points * 2):
        rr = r if i % 2 == 0 else r * inner
        a = rot + i * math.pi / points
        out.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    return out


def circle_pts(cx, cy, rx, ry=None, n=48, a0=0.0, a1=2 * math.pi):
    ry = rx if ry is None else ry
    return [(cx + math.cos(a0 + (a1 - a0) * i / n) * rx, cy + math.sin(a0 + (a1 - a0) * i / n) * ry) for i in range(n + 1)]


# ---------------------------------------------------------------- a paper sheet
class Layer:
    """One cut-paper sheet covering rows y0..y1 of the image (drawn at SS x)."""

    def __init__(self, y0=0, y1=H):
        self.y0 = int(max(0, y0))
        self.y1 = int(min(H, y1))
        self.im = Image.new('RGBA', (W * SS, (self.y1 - self.y0) * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def P(self, x, y):
        return (x * SS, (y - self.y0) * SS)

    def poly(self, pts, col, a=255):
        if len(pts) >= 3:
            self.d.polygon([self.P(*p) for p in pts], fill=C(col) + (a,))

    def cut(self, pts):
        """Punch a hole (transparent) through the sheet."""
        self.poly(pts, (0, 0, 0), 0)

    def ellipse(self, cx, cy, rx, ry, col, a=255):
        x0, y0 = self.P(cx - rx, cy - ry)
        x1, y1 = self.P(cx + rx, cy + ry)
        self.d.ellipse([x0, y0, x1, y1], fill=C(col) + (a,))

    def circle(self, cx, cy, r, col, a=255):
        self.ellipse(cx, cy, r, r, col, a)

    def rect(self, x0, y0, x1, y1, col, r=0, a=255):
        p0 = self.P(x0, y0)
        p1 = self.P(x1, y1)
        if r > 0:
            self.d.rounded_rectangle([p0, p1], radius=r * SS, fill=C(col) + (a,))
        else:
            self.d.rectangle([p0, p1], fill=C(col) + (a,))

    def line(self, pts, col, w, a=255):
        self.d.line([self.P(*p) for p in pts], fill=C(col) + (a,), width=max(1, round(w * SS)), joint='curve')
        r = w / 2
        for p in (pts[0], pts[-1]):
            self.ellipse(p[0], p[1], r, r, col, a)

    def ribbon(self, pts, w0, w1, col, a=255):
        """A tapered paper strip along a polyline (width w0 -> w1)."""
        left, right = [], []
        n = len(pts)
        for i, p in enumerate(pts):
            q0 = pts[max(0, i - 1)]
            q1 = pts[min(n - 1, i + 1)]
            dx, dy = q1[0] - q0[0], q1[1] - q0[1]
            ln = math.hypot(dx, dy) or 1
            nx, ny = -dy / ln, dx / ln
            w = (w0 + (w1 - w0) * i / max(1, n - 1)) / 2
            left.append((p[0] + nx * w, p[1] + ny * w))
            right.append((p[0] - nx * w, p[1] - ny * w))
        self.poly(left + right[::-1], col, a)


# ---------------------------------------------------------------- the scene canvas
_GRAIN = None


def grain():
    """Paper texture: soft mottling + horizontal fibres + a little tooth, centred on 128."""
    global _GRAIN
    if _GRAIN is not None:
        return _GRAIN
    r = random.Random(4242)

    def noise(w, h):
        return Image.frombytes('L', (w, h), bytes(r.getrandbits(8) for _ in range(w * h)))

    mott = noise(W // 16, H // 16).filter(ImageFilter.GaussianBlur(1.2)).resize((W, H), Image.BICUBIC)
    mott = mott.point(lambda v: 128 + (v - 128) * 2.6)
    fib = noise(W // 10, H // 2).resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(0.7))
    fib = fib.point(lambda v: 128 + (v - 128) * 0.9)
    tooth = noise(W // 2, H // 2).resize((W, H), Image.BILINEAR)
    tooth = tooth.point(lambda v: 128 + (v - 128) * 0.20)
    g = Image.blend(Image.blend(mott, fib, 0.5), tooth, 0.25)
    g = g.point(lambda v: max(0, min(255, round(128 + (v - 128) * 1.0))))
    _GRAIN = g
    return g


class Scene:
    def __init__(self, tod):
        self.tod = tod
        self.img = Image.new('RGB', (W, H), (255, 255, 255))
        # default lighting per time of day
        if tod == 0:
            self.shadow_col, self.shadow_op = C('#5a2a1a'), 0.26
            self.edge_col, self.edge_t = (255, 250, 238), 0.42
            self.prop_dx, self.prop_dy = 7, 12
        elif tod == 1:
            self.shadow_col, self.shadow_op = C('#5a1f35'), 0.30
            self.edge_col, self.edge_t = (255, 214, 170), 0.48
            self.prop_dx, self.prop_dy = 22, 9
        else:
            self.shadow_col, self.shadow_op = C('#07051a'), 0.50
            self.edge_col, self.edge_t = (190, 200, 255), 0.30
            self.prop_dx, self.prop_dy = 6, 12

    # -- sky
    def gradient(self, stops, y0=0, y1=H):
        """Vertical gradient, stops = [(y, colour), ...] in image rows."""
        strip = Image.new('RGB', (1, y1 - y0))
        px = strip.load()
        stops = [(s[0], C(s[1])) for s in stops]
        for y in range(y0, y1):
            if y <= stops[0][0]:
                c = stops[0][1]
            elif y >= stops[-1][0]:
                c = stops[-1][1]
            else:
                for i in range(len(stops) - 1):
                    if stops[i][0] <= y <= stops[i + 1][0]:
                        t = (y - stops[i][0]) / max(1, stops[i + 1][0] - stops[i][0])
                        t = t * t * (3 - 2 * t)
                        c = mix(stops[i][1], stops[i + 1][1], t)
                        break
            px[0, y - y0] = c
        self.img.paste(strip.resize((W, y1 - y0), Image.NEAREST), (0, y0))

    def glow(self, cx, cy, r, col, op):
        """Soft radial light (sun halo, lava glow)."""
        q = 8
        m = Image.new('L', (W // q, H // q), 0)
        d = ImageDraw.Draw(m)
        d.ellipse([(cx - r * 0.55) / q, (cy - r * 0.55) / q, (cx + r * 0.55) / q, (cy + r * 0.55) / q], fill=255)
        m = m.filter(ImageFilter.GaussianBlur(r * 0.45 / q)).resize((W, H), Image.BILINEAR)
        m = m.point(lambda v: round(v * op))
        self.img = Image.composite(Image.new('RGB', (W, H), C(col)), self.img, m)

    def glow_layer(self, L, col, op, blur):
        """Soft light around everything drawn on sheet L (used for lava, neon, windows at night)."""
        q = 4
        a = L.im.getchannel('A').resize((W // q, (L.y1 - L.y0) // q), Image.BILINEAR)
        m = Image.new('L', (W // q, H // q), 0)
        m.paste(a, (0, L.y0 // q))
        m = m.filter(ImageFilter.GaussianBlur(blur / q)).resize((W, H), Image.BILINEAR)
        m = m.point(lambda v: min(255, round(v * op)))
        self.img = Image.composite(Image.new('RGB', (W, H), C(col)), self.img, m)

    # -- commit a sheet
    def commit(self, L, shadow=True, dx=0, dy=-10, blur=13, op=None, scol=None, edge=3, edge_t=None,
               edge_col=None, opacity=1.0, prop=False):
        if prop:
            dx, dy = self.prop_dx, self.prop_dy
            blur = max(blur, 7)
        h = L.y1 - L.y0
        small = L.im.convert('RGBa').resize((W, h), Image.LANCZOS).convert('RGBA')
        a = small.getchannel('A')
        if opacity < 1.0:
            a = a.point(lambda v: round(v * opacity))
        op = self.shadow_op if op is None else op
        if shadow and op > 0:
            q = 4
            sm = a.resize((W // q, max(1, h // q)), Image.BILINEAR)
            sh = Image.new('L', (W // q, H // q), 0)
            sh.paste(sm, (round(dx / q), round((L.y0 + dy) / q)))
            sh = sh.filter(ImageFilter.GaussianBlur(blur / q)).resize((W, H), Image.BILINEAR)
            sh = sh.point(lambda v: round(v * op))
            self.img = Image.composite(Image.new('RGB', (W, H), self.shadow_col if scol is None else C(scol)), self.img, sh)
        rgb = small.convert('RGB')
        region = self.img.crop((0, L.y0, W, L.y1))
        region.paste(rgb, (0, 0), a)
        if edge > 0:
            shifted = Image.new('L', a.size, 0)
            shifted.paste(a, (0, edge))
            e = ImageChops.subtract(a, shifted)
            et = self.edge_t if edge_t is None else edge_t
            ec = self.edge_col if edge_col is None else C(edge_col)
            light = ImageChops.multiply(rgb, Image.new('RGB', rgb.size, ec))
            light = Image.blend(light, Image.new('RGB', rgb.size, ec), et)
            region.paste(light, (0, 0), e.point(lambda v: round(v * 0.9)))
        self.img.paste(region, (0, L.y0))

    # -- finishing
    def finish(self, grain_amt=1.0, ground_y=GY):
        g = grain()
        if grain_amt != 1.0:
            g = g.point(lambda v: round(128 + (v - 128) * grain_amt))
        self.img = ImageChops.add(self.img, g.convert('RGB'), 1.0, -128)
        self._flatten_edges()
        return self.img

    def _flatten_edges(self):
        """The game stretches rows 1..2 upward and rows 2396..2397 downward on tall screens: make the
        top and bottom rows horizontally uniform so the stretch reads as plain paper."""
        img = self.img
        for (y0, y1, ramp_from, ramp_to) in ((0, 40, 40, 0), (H - 36, H, H - 36, H)):
            for y in range(y0, y1):
                row = img.crop((0, y, W, y + 1))
                avg = row.resize((1, 1), Image.BOX).resize((W, 1), Image.NEAREST)
                if ramp_to > ramp_from:      # bottom: towards flat
                    t = (y - ramp_from) / max(1, (ramp_to - ramp_from - 8))
                else:                        # top: flat at row 0 -> real at row 40
                    t = 1 - y / ramp_from
                t = max(0.0, min(1.0, t))
                img.paste(Image.blend(row, avg, t), (0, y))
        self.img = img


def save_webp(img, path, max_kb=140, q=85):
    import io
    while True:
        buf = io.BytesIO()
        img.save(buf, 'WEBP', quality=q, method=6)
        if buf.tell() <= max_kb * 1024 or q <= 60:
            break
        q -= 3
    with open(path, 'wb') as f:
        f.write(buf.getvalue())
    return buf.tell(), q
