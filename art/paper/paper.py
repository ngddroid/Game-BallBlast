"""
Papercraft Valley sprite kit (pure Pillow, no numpy).

Every sprite is built from flat paper layers on a supersampled canvas (SS x the final size):
  layer = solid card colour + faint paper-fibre grain + thin lighter cut edge (top/left)
          + soft ink drop shadow cast onto whatever paper is already underneath.
Ink details (stitches, rivets, dots) are flat ink. finish() adds the cream sticker backing,
a faint ink die-cut hairline and the outer soft shadow, trims, and downsamples with LANCZOS.

All drawing coordinates are FINAL pixels (floats); the kit scales them by SS internally.
"""
import math
import os
import random
import zlib

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT_DISPLAY = os.path.join(HERE, 'fonts', 'LilitaOne-Regular.ttf')
FONT_ROUND = os.path.join(HERE, 'fonts', 'Nunito.ttf')

SS = 4

# ------------------------------------------------------------------ palette
def hx(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


INK = hx('#2B2340')
SHADOW = hx('#3B2235')
CREAM = hx('#FFF8EC')
CREAM2 = hx('#EFE4CF')
CREAM3 = hx('#D9CCB3')
WHITE = hx('#FFFFFF')

# (light, base, dark) card stocks
P = {
    'coral': (hx('#FF8A7D'), hx('#FF6B5B'), hx('#C94A3E')),
    'teal': (hx('#5FD0C4'), hx('#1FA39A'), hx('#137A73')),
    'mustard': (hx('#FFD77A'), hx('#FFC23D'), hx('#C98F12')),
    'plum': (hx('#B38BE0'), hx('#8E63C9'), hx('#5E3D8C')),
    'sky': (hx('#9FD6FF'), hx('#5BB4F5'), hx('#2F7FBF')),
    'leaf': (hx('#7FCDB5'), hx('#3FAE9C'), hx('#1E7B78')),
    'mint': (hx('#BFE6D2'), hx('#7FCDB5'), hx('#3FAE9C')),
    'peach': (hx('#FFD3BC'), hx('#FFB48E'), hx('#E08A63')),
    'cream': (hx('#FFFFFF'), hx('#FFF8EC'), hx('#EFE4CF')),
    'paper': (hx('#FFF8EC'), hx('#EFE4CF'), hx('#D9CCB3')),
    'ink': (hx('#4A3F66'), hx('#2B2340'), hx('#1C1630')),
    'green': (hx('#9EE0A8'), hx('#4FB477'), hx('#2E7D4F')),
    'orange': (hx('#FFC08A'), hx('#FF9F43'), hx('#C46A1A')),
    'pink': (hx('#FFB3CF'), hx('#F27BAA'), hx('#B94A78')),
    'kraft': (hx('#E8BE86'), hx('#D29A5C'), hx('#A06A35')),
}


def L(name):
    return P[name][0]


def B(name):
    return P[name][1]


def D(name):
    return P[name][2]


def mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def shade(c, k):
    """k > 0 lightens towards white, k < 0 darkens towards black."""
    return mix(c, (255, 255, 255), k) if k >= 0 else mix(c, (0, 0, 0), -k)


# ------------------------------------------------------------------ grain texture (deterministic)
_GRAIN = {}


def _noise(w, h, rnd):
    return Image.frombytes('L', (w, h), rnd.randbytes(w * h))


def grain_tex(ss):
    """A large paper-fibre texture (mean ~128) at supersampled resolution, cached per SS."""
    if ss in _GRAIN:
        return _GRAIN[ss]
    rnd = random.Random(1234 + ss)
    n = 1100 * ss
    fw = n // ss
    # fine tooth: ~1 final px blobs
    fine = _noise(fw, fw, rnd).filter(ImageFilter.GaussianBlur(0.55)).resize((n, n), Image.BICUBIC)
    fine = fine.point(lambda v: max(0, min(255, int(128 + (v - 128) * 3.2))))
    # cloudy mottling, the uneven pulp density of card stock
    mot = _noise(fw // 10 + 2, fw // 10 + 2, rnd).filter(ImageFilter.GaussianBlur(0.8)).resize((n, n), Image.BICUBIC)
    mot = mot.point(lambda v: max(0, min(255, int(128 + (v - 128) * 3.0))))
    # fibres: short curved strands, a little lighter or darker than the sheet
    fib = Image.new('L', (n, n), 128)
    d = ImageDraw.Draw(fib)
    for _ in range(int(fw * fw / 26)):
        x, y = rnd.uniform(0, n), rnd.uniform(0, n)
        a = rnd.uniform(0, math.pi)
        ln = rnd.uniform(2.5, 9.0) * ss
        bend = rnd.uniform(-0.5, 0.5)
        pts = []
        for k in range(5):
            t = k / 4
            aa = a + bend * (t - 0.5)
            pts.append((x + math.cos(aa) * ln * t, y + math.sin(aa) * ln * t))
        v = 128 + rnd.choice((-1, 1)) * rnd.randint(28, 60)
        d.line(pts, fill=v, width=max(1, int(ss * rnd.uniform(0.25, 0.5))))
    fib = fib.filter(ImageFilter.GaussianBlur(ss * 0.3))
    g = ImageChops.add(fine, mot, scale=2.0)
    g = ImageChops.add(g, fib, scale=2.0)
    g = g.point(lambda v: max(0, min(255, int(128 + (v - 128) * 1.5))))
    _GRAIN[ss] = g
    return g


# ------------------------------------------------------------------ mask helpers (SS-pixel images)
def shift(m, dx, dy):
    out = Image.new(m.mode, m.size, 0)
    out.paste(m, (int(round(dx)), int(round(dy))))
    return out


def plus_max(m):
    o = m
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        o = ImageChops.lighter(o, shift(m, dx, dy))
    return o


def plus_min(m):
    o = m
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        o = ImageChops.darker(o, shift(m, dx, dy))
    return o


def dilate(m, r):
    """Near-round dilation by r SS-pixels (alternating 3x3 square and plus passes)."""
    for i in range(int(round(r))):
        m = m.filter(ImageFilter.MaxFilter(3)) if i % 2 == 0 else plus_max(m)
    return m


def erode(m, r):
    for i in range(int(round(r))):
        m = m.filter(ImageFilter.MinFilter(3)) if i % 2 == 0 else plus_min(m)
    return m


def resharpen(m, blur):
    """Blur then threshold: rounds corners and smooths jaggies of a binary mask."""
    m = m.filter(ImageFilter.GaussianBlur(blur))
    return m.point(lambda v: max(0, min(255, (v - 128) * 3 + 128)))


def union(*ms):
    ms = [m for m in ms if m is not None]
    o = ms[0]
    for m in ms[1:]:
        o = ImageChops.lighter(o, m)
    return o


def sub(a, *bs):
    for b in bs:
        a = ImageChops.subtract(a, b)
    return a


def inter(a, b):
    return ImageChops.darker(a, b)


def scale_mask(m, k):
    return m.point(lambda v: int(v * k))


def catmull(pts, closed=True, n=10):
    """Catmull-Rom spline through pts -> dense polyline."""
    out = []
    N = len(pts)
    rng_ = range(N) if closed else range(N - 1)
    for i in rng_:
        p0 = pts[(i - 1) % N] if closed or i > 0 else pts[0]
        p1 = pts[i]
        p2 = pts[(i + 1) % N]
        p3 = pts[(i + 2) % N] if closed or i + 2 < N else pts[-1]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 +
                       (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 +
                       (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    if not closed:
        out.append(pts[-1])
    return out


def bez(p0, p1, p2, p3=None, n=16):
    """Quadratic (p3 None) or cubic bezier -> points."""
    out = []
    for k in range(n + 1):
        t = k / n
        if p3 is None:
            x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0]
            y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]
        else:
            x = (1 - t) ** 3 * p0[0] + 3 * (1 - t) ** 2 * t * p1[0] + 3 * (1 - t) * t * t * p2[0] + t ** 3 * p3[0]
            y = (1 - t) ** 3 * p0[1] + 3 * (1 - t) ** 2 * t * p1[1] + 3 * (1 - t) * t * t * p2[1] + t ** 3 * p3[1]
        out.append((x, y))
    return out


def arc_pts(cx, cy, rx, ry, a0, a1, n=48):
    """Angles in degrees, 0 = right, 90 = up (screen y flipped)."""
    out = []
    for k in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * k / n)
        out.append((cx + math.cos(a) * rx, cy - math.sin(a) * ry))
    return out


def rrect_path(x0, y0, x1, y1, r, n=8):
    r = min(r, (x1 - x0) / 2, (y1 - y0) / 2)
    pts = []
    for (cx, cy, a0) in ((x1 - r, y0 + r, 0), (x0 + r, y0 + r, 90), (x0 + r, y1 - r, 180), (x1 - r, y1 - r, 270)):
        pts += arc_pts(cx, cy, r, r, a0, a0 + 90, n)
    return pts


def poly_len(pts):
    return sum(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1))


def resample(pts, step):
    """Evenly spaced points along a polyline."""
    out = [pts[0]]
    acc = 0.0
    for i in range(len(pts) - 1):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        seg = math.hypot(x1 - x0, y1 - y0)
        if seg == 0:
            continue
        t = step - acc
        while t <= seg:
            out.append((x0 + (x1 - x0) * t / seg, y0 + (y1 - y0) * t / seg))
            t += step
        acc = seg - (t - step)
    return out


def star_pts(cx, cy, ro, ri, n=5, rot=90.0):
    pts = []
    for k in range(n * 2):
        a = math.radians(rot + k * 180.0 / n)
        r = ro if k % 2 == 0 else ri
        pts.append((cx + math.cos(a) * r, cy - math.sin(a) * r))
    return pts


def rot_pts(pts, ang, cx, cy):
    """Rotate points by ang degrees (counter-clockwise on screen) around (cx, cy)."""
    a = math.radians(ang)
    ca, sa = math.cos(a), math.sin(a)
    return [(cx + (x - cx) * ca + (y - cy) * sa, cy - (x - cx) * sa + (y - cy) * ca) for x, y in pts]


def _area(pts):
    return sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1]
               for i in range(len(pts))) / 2.0


def offset_poly(pts, d, closed=True):
    """Offset a polyline/polygon by d px (d > 0 = inwards for closed shapes). Miter-limited."""
    n = len(pts)
    sign = 1.0 if (not closed or _area(pts) > 0) else -1.0
    out = []
    for i in range(n):
        if closed:
            a, p, b = pts[i - 1], pts[i], pts[(i + 1) % n]
        else:
            a = pts[i - 1] if i > 0 else pts[i]
            p = pts[i]
            b = pts[i + 1] if i < n - 1 else pts[i]
        def nrm(u, v):
            dx, dy = v[0] - u[0], v[1] - u[1]
            ln = math.hypot(dx, dy) or 1.0
            return (-dy / ln * sign, dx / ln * sign)
        n1 = nrm(a, p) if a != p else nrm(p, b)
        n2 = nrm(p, b) if b != p else n1
        bx, by = n1[0] + n2[0], n1[1] + n2[1]
        bl = math.hypot(bx, by) or 1.0
        bx, by = bx / bl, by / bl
        c = max(bx * n1[0] + by * n1[1], 0.35)
        out.append((p[0] + bx * d / c, p[1] + by * d / c))
    return out


def rpoly(pts, r, n=8):
    """Polygon with every corner filleted (radius ~r) -> dense point list."""
    N = len(pts)
    out = []
    rs = r if isinstance(r, (list, tuple)) else [r] * N
    for i in range(N):
        a, p, b = pts[i - 1], pts[i], pts[(i + 1) % N]
        ua = (a[0] - p[0], a[1] - p[1])
        ub = (b[0] - p[0], b[1] - p[1])
        la, lb = math.hypot(*ua) or 1, math.hypot(*ub) or 1
        ua = (ua[0] / la, ua[1] / la)
        ub = (ub[0] / lb, ub[1] / lb)
        cosang = max(-0.999, min(0.999, ua[0] * ub[0] + ua[1] * ub[1]))
        ang = math.acos(cosang)
        t = rs[i] / max(math.tan(ang / 2), 0.05)
        t = min(t, la * 0.48, lb * 0.48)
        p0 = (p[0] + ua[0] * t, p[1] + ua[1] * t)
        p2 = (p[0] + ub[0] * t, p[1] + ub[1] * t)
        out += bez(p0, p, p2, n=n)
    return out


def circle_pts(cx, cy, r, n=96, ry=None):
    ry = r if ry is None else ry
    return [(cx + math.cos(2 * math.pi * k / n) * r, cy + math.sin(2 * math.pi * k / n) * ry) for k in range(n)]


def move_pts(pts, dx, dy):
    return [(x + dx, y + dy) for x, y in pts]


def scale_pts(pts, k, cx, cy, ky=None):
    ky = k if ky is None else ky
    return [(cx + (x - cx) * k, cy + (y - cy) * ky) for x, y in pts]


def mirror_pts(pts, cx):
    return [(2 * cx - x, y) for x, y in pts]


# ------------------------------------------------------------------ the sprite canvas
class Sprite:
    def __init__(self, w, h, ss=SS, seed=0, name=''):
        self.w, self.h, self.ss = w, h, ss
        self.W, self.H = int(round(w * ss)), int(round(h * ss))
        self.img = Image.new('RGBA', (self.W, self.H), (0, 0, 0, 0))
        self.rnd = random.Random(seed or zlib.crc32(name.encode()) & 0xFFFF)
        self.anchors = {}
        self.name = name
        self.ox = 0.0  # drawing origin offset (final px), lets a design be moved inside a bigger canvas
        self.oy = 0.0

    # --- mask primitives (final-pixel coordinates) -----------------------
    def blank(self):
        return Image.new('L', (self.W, self.H), 0)

    def _p(self, pts):
        s, ox, oy = self.ss, self.ox, self.oy
        return [((x + ox) * s, (y + oy) * s) for x, y in pts]

    def circle(self, cx, cy, r):
        m = self.blank()
        s = self.ss
        cx, cy = cx + self.ox, cy + self.oy
        ImageDraw.Draw(m).ellipse((s * (cx - r), s * (cy - r), s * (cx + r), s * (cy + r)), fill=255)
        return m

    def ellipse(self, cx, cy, rx, ry):
        m = self.blank()
        s = self.ss
        cx, cy = cx + self.ox, cy + self.oy
        ImageDraw.Draw(m).ellipse((s * (cx - rx), s * (cy - ry), s * (cx + rx), s * (cy + ry)), fill=255)
        return m

    def rect(self, x0, y0, x1, y1):
        m = self.blank()
        s = self.ss
        x0, x1, y0, y1 = x0 + self.ox, x1 + self.ox, y0 + self.oy, y1 + self.oy
        ImageDraw.Draw(m).rectangle((s * x0, s * y0, s * x1 - 1, s * y1 - 1), fill=255)
        return m

    def rrect(self, x0, y0, x1, y1, r):
        m = self.blank()
        s = self.ss
        x0, x1, y0, y1 = x0 + self.ox, x1 + self.ox, y0 + self.oy, y1 + self.oy
        r = max(0, min(r, (x1 - x0) / 2, (y1 - y0) / 2))
        ImageDraw.Draw(m).rounded_rectangle((s * x0, s * y0, s * x1, s * y1), radius=s * r, fill=255)
        return m

    def poly(self, pts):
        m = self.blank()
        ImageDraw.Draw(m).polygon(self._p(pts), fill=255)
        return m

    def spline(self, pts, closed=True, n=10):
        return self.poly(catmull(pts, closed, n))

    def line(self, pts, w, cap=True):
        m = self.blank()
        s = self.ss
        P_ = self._p(pts)
        d = ImageDraw.Draw(m)
        d.line(P_, fill=255, width=max(1, int(round(w * s))), joint='curve')
        if cap:
            r = w * s / 2
            for (x, y) in (P_[0], P_[-1]):
                d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        return m

    def stroke_poly(self, pts, w):
        """Thick polyline with round joins everywhere (robust for curves)."""
        m = self.blank()
        s = self.ss
        d = ImageDraw.Draw(m)
        P_ = self._p(pts)
        r = w * s / 2
        d.line(P_, fill=255, width=max(1, int(round(w * s))))
        for (x, y) in P_:
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        return m

    def ring(self, cx, cy, r, w):
        return sub(self.circle(cx, cy, r + w / 2), self.circle(cx, cy, r - w / 2))

    def star(self, cx, cy, ro, ri, n=5, rot=90.0, round_=0.0):
        m = self.poly(star_pts(cx, cy, ro, ri, n, rot))
        if round_:
            m = self.rounded(m, round_)
        return m

    def text(self, x, y, s_, size, font=FONT_DISPLAY, anchor='mm', variation=None):
        m = self.blank()
        f = ImageFont.truetype(font, int(round(size * self.ss)))
        if variation:
            try:
                f.set_variation_by_name(variation)
            except Exception:
                pass
        ImageDraw.Draw(m).text(((x + self.ox) * self.ss, (y + self.oy) * self.ss), s_, font=f, fill=255, anchor=anchor)
        return m

    def rotate(self, m, ang, cx, cy):
        """Rotate a mask ang degrees counter-clockwise around final-px point (cx, cy)."""
        return m.rotate(ang, resample=Image.BICUBIC, center=((cx + self.ox) * self.ss, (cy + self.oy) * self.ss))

    def move(self, m, dx, dy):
        return shift(m, dx * self.ss, dy * self.ss)

    def grow(self, m, px):
        return dilate(m, px * self.ss) if px > 0 else erode(m, -px * self.ss)

    def rounded(self, m, r):
        """Round convex corners by r final px (morphological opening + smoothing)."""
        rr = r * self.ss
        return resharpen(dilate(erode(m, rr), rr), self.ss * 0.5)

    def smooth(self, m, r=0.6):
        return resharpen(m, r * self.ss)

    def mirror(self, m, cx):
        """Mirror a mask horizontally around x = cx (final px)."""
        f = m.transpose(Image.FLIP_LEFT_RIGHT)
        return shift(f, 2 * (cx + self.ox) * self.ss - self.W, 0)

    def edge_band(self, m, w, dx=1.0, dy=1.0):
        """Pixels of m whose (dx, dy)-offset neighbour at distance w is outside: the top/left rim."""
        s = self.ss
        return ImageChops.subtract(m, shift(m, dx * w * s, dy * w * s))

    # --- painting --------------------------------------------------------
    def _bbox(self, m, margin):
        bb = m.getbbox()
        if not bb:
            return None
        x0, y0, x1, y1 = bb
        mg = int(margin)
        return (max(0, x0 - mg), max(0, y0 - mg), min(self.W, x1 + mg), min(self.H, y1 + mg))

    def _fill(self, size, col, grain, tone, box):
        w, h = size
        if grain <= 0:
            base = Image.new('RGB', size, col)
        else:
            g = grain_tex(self.ss)
            gx = self.rnd.randint(0, g.width - w - 1) if g.width > w + 1 else 0
            gy = self.rnd.randint(0, g.height - h - 1) if g.height > h + 1 else 0
            gm = g.crop((gx, gy, gx + w, gy + h))
            if gm.size != size:
                gm = gm.resize(size)
            k = 0.042 * grain
            lt = Image.new('RGB', size, shade(col, k))
            dk = Image.new('RGB', size, shade(col, -k * 0.9))
            base = Image.composite(lt, dk, gm)
        if tone:
            # gentle vertical tonal shift across the layer's own height (top lighter)
            x0, y0, x1, y1 = box
            grad = Image.linear_gradient('L').resize((w, h))
            lt = Image.new('RGB', size, shade(col, abs(tone)))
            dk = Image.new('RGB', size, shade(col, -abs(tone)))
            tb = Image.composite(dk, lt, grad)
            base = Image.blend(base, tb, 0.5)
        return base

    def layer(self, m, col, edge=0.55, edge_w=1.3, edge_col=None, grain=1.0, shadow=0.30, off=(1.6, 3.2),
              blur=2.6, ring_edge=False, tone=0.0, alpha=1.0, under=False):
        """Composite one paper layer (mask m, colour col) onto the sprite."""
        if isinstance(col, str):
            col = hx(col)
        s = self.ss
        box = self._bbox(m, (blur * 2.5 + max(abs(off[0]), abs(off[1])) + 2) * s)
        if box is None:
            return
        mc = m.crop(box)
        canvas = self.img.crop(box)
        size = mc.size
        if shadow > 0 and not under:
            sm = shift(mc, off[0] * s, off[1] * s).filter(ImageFilter.GaussianBlur(blur * s * 0.5))
            sm = ImageChops.multiply(sm, canvas.getchannel('A'))
            sm = sm.point(lambda v: int(v * shadow))
            sl = Image.new('RGBA', size, SHADOW + (0,))
            sl.putalpha(sm)
            canvas = Image.alpha_composite(canvas, sl)
        fill = self._fill(size, col, grain, tone, box)
        if edge > 0:
            if ring_edge:
                e = ImageChops.subtract(mc, erode(mc, edge_w * s))
            else:
                e = ImageChops.subtract(mc, shift(mc, edge_w * s * 0.7, edge_w * s))
            e = e.filter(ImageFilter.GaussianBlur(s * 0.25))
            ec = edge_col or mix(col, (255, 252, 240), 0.55)
            fill = Image.composite(Image.new('RGB', size, ec), fill, e.point(lambda v: int(v * edge)))
        lay = fill.convert('RGBA')
        a = mc if alpha >= 1 else mc.point(lambda v: int(v * alpha))
        lay.putalpha(a)
        if under:
            canvas = Image.alpha_composite(lay, canvas)
        else:
            canvas = Image.alpha_composite(canvas, lay)
        self.img.paste(canvas, box[:2])

    def ink(self, m, col=INK, alpha=1.0):
        """Flat ink detail (stitches, rivets, dots). No grain, no shadow."""
        if isinstance(col, str):
            col = hx(col)
        box = self._bbox(m, 2)
        if box is None:
            return
        mc = m.crop(box)
        if alpha < 1:
            mc = mc.point(lambda v: int(v * alpha))
        lay = Image.new('RGBA', mc.size, col + (0,))
        lay.putalpha(mc)
        canvas = Image.alpha_composite(self.img.crop(box), lay)
        self.img.paste(canvas, box[:2])

    def clip_ink(self, m, clip, col=INK, alpha=1.0):
        self.ink(inter(m, clip), col, alpha)

    # --- ink helpers -------------------------------------------------------
    def stitches(self, pts, dash=5.0, gap=4.0, w=1.8, closed=False):
        """Dashed sewing stitches along a polyline (final px)."""
        if closed:
            pts = list(pts) + [pts[0]]
        m = self.blank()
        d = ImageDraw.Draw(m)
        s = self.ss
        pts = [(x + self.ox, y + self.oy) for x, y in pts]
        dense = resample(pts, 0.5)
        period = dash + gap
        acc = 0.0
        seg = []
        for i in range(1, len(dense)):
            (x0, y0), (x1, y1) = dense[i - 1], dense[i]
            acc += math.hypot(x1 - x0, y1 - y0)
            if (acc % period) < dash:
                seg.append((x1 * s, y1 * s))
            else:
                if len(seg) > 1:
                    d.line(seg, fill=255, width=max(1, int(w * s)))
                    r = w * s / 2
                    for (x, y) in (seg[0], seg[-1]):
                        d.ellipse((x - r, y - r, x + r, y + r), fill=255)
                seg = []
        if len(seg) > 1:
            d.line(seg, fill=255, width=max(1, int(w * s)))
        return m

    def dots(self, pts, r):
        m = self.blank()
        d = ImageDraw.Draw(m)
        s = self.ss
        for x, y in pts:
            x, y = x + self.ox, y + self.oy
            d.ellipse((s * (x - r), s * (y - r), s * (x + r), s * (y + r)), fill=255)
        return m

    def anchor(self, name, x, y):
        self.anchors[name] = (x + self.ox, y + self.oy)

    def piece(self, shape, pal, thick=5.0, stitch=None, stitch_alpha=0.5, edge=0.55, shadow=0.30, tone=0.0,
              base=None, dark=None, sdash=(5.0, 4.0), sw=1.8):
        """A chunky card piece: darker card-thickness copy below, main sheet on top, optional stitches.
        shape = point list (polygon) or a mask; pal = palette name or (light, base, dark)."""
        if isinstance(pal, str):
            pal = P[pal]
        b = base or pal[1]
        dk = dark or pal[2]
        m = self.poly(shape) if isinstance(shape, list) else shape
        if thick:
            self.layer(self.move(m, 0, thick), dk, edge=0, shadow=shadow)
        self.layer(m, b, edge=edge, shadow=(shadow * 0.6 if thick else shadow), tone=tone)
        if stitch and isinstance(shape, list) and stitch_alpha > 0:
            st = self.stitches(offset_poly(shape, stitch), sdash[0], sdash[1], sw, closed=True)
            self.ink(inter(st, self.grow(m, -stitch * 0.5)), INK, stitch_alpha)
        return m

    def group(self):
        """A blank sub-sprite with the same canvas, to be placed (e.g. rotated) as one paper piece."""
        g = Sprite(self.w, self.h, self.ss, seed=self.rnd.randint(1, 1 << 30), name=self.name + '_g')
        g.ox, g.oy = self.ox, self.oy
        return g

    def place(self, g, ang=0.0, cx=0.0, cy=0.0, dx=0.0, dy=0.0, shadow=0.30, off=(1.6, 3.2), blur=2.6):
        """Composite a group (rotated ang deg CCW around (cx, cy), then moved) with a cast shadow."""
        s = self.ss
        cx, cy = cx + self.ox, cy + self.oy
        im = g.img
        if ang or dx or dy:
            im = im.rotate(ang, resample=Image.BICUBIC, center=(cx * s, cy * s), translate=(dx * s, dy * s))
        a = im.getchannel('A')
        if shadow > 0:
            sm = shift(a, off[0] * s, off[1] * s).filter(ImageFilter.GaussianBlur(blur * s * 0.5))
            sm = ImageChops.multiply(sm, self.img.getchannel('A')).point(lambda v: int(v * shadow))
            sl = Image.new('RGBA', im.size, SHADOW + (0,))
            sl.putalpha(sm)
            self.img = Image.alpha_composite(self.img, sl)
        self.img = Image.alpha_composite(self.img, im)

    # --- finishing ---------------------------------------------------------
    def finish(self, border=4.0, bcol=CREAM, hair=0.20, shadow=0.30, off=(2.0, 4.0), blur=3.2,
               sym=False, target=None, pad=0, keep_canvas=False, backing=True, center_x=None):
        """Sticker backing + hairline + outer shadow, trim, downsample. Returns Result."""
        s = self.ss
        art = self.img
        a = art.getchannel('A').point(lambda v: 255 if v > 24 else 0)
        out = Image.new('RGBA', art.size, (0, 0, 0, 0))
        if backing and border > 0:
            back = resharpen(dilate(a, border * s), s * 0.6)
        else:
            back = art.getchannel('A')
        if shadow > 0:
            o = (0, 0) if sym else off
            sm = shift(back, o[0] * s, o[1] * s).filter(ImageFilter.GaussianBlur(blur * s * 0.5))
            if sym:
                sm = ImageChops.lighter(sm, shift(back, 0, 0.8 * s).filter(ImageFilter.GaussianBlur(blur * s * 0.5)))
            sm = sm.point(lambda v: int(v * shadow))
            sl = Image.new('RGBA', art.size, SHADOW + (0,))
            sl.putalpha(sm)
            out = Image.alpha_composite(out, sl)
        if backing and border > 0:
            if hair > 0:
                hm = sub(dilate(back, max(1, 0.9 * s)), back)
                hm = hm.filter(ImageFilter.GaussianBlur(s * 0.2)).point(lambda v: int(v * hair))
                hl = Image.new('RGBA', art.size, INK + (0,))
                hl.putalpha(hm)
                out = Image.alpha_composite(out, hl)
            fill = self._fill(art.size, bcol, 0.8, 0, (0, 0) + art.size).convert('RGBA')
            # lit cut edge on the backing too
            e = ImageChops.subtract(back, shift(back, 0.9 * s, 1.2 * s)).filter(ImageFilter.GaussianBlur(s * 0.25))
            fill = Image.composite(Image.new('RGBA', art.size, (255, 255, 255, 255)), fill, e.point(lambda v: int(v * 0.6)))
            fill.putalpha(back)
            out = Image.alpha_composite(out, fill)
        out = Image.alpha_composite(out, art)
        return Result(self, out, target, pad, keep_canvas, center_x)


class Result:
    """Trimmed, downsampled sprite + anchor conversion."""

    def __init__(self, sp, big, target, pad, keep_canvas, center_x=None):
        s = sp.ss
        if keep_canvas:
            x0, y0, x1, y1 = 0, 0, big.width, big.height
        else:
            bb = big.getchannel('A').point(lambda v: 255 if v > 3 else 0).getbbox()
            x0, y0, x1, y1 = bb
            if center_x is not None:  # symmetric about center_x so pivot x = 0.5
                c = center_x * s
                half = max(c - x0, x1 - c)
                x0, x1 = c - half, c + half
                if x0 < 0 or x1 > big.width:
                    raise ValueError('%s: canvas too narrow for a centred crop' % sp.name)
                x0, x1 = int(x0), int(math.ceil(x1))
            x0 = max(0, (x0 // s - pad) * s)
            y0 = max(0, (y0 // s - pad) * s)
            x1 = min(big.width, (-(-x1 // s) + pad) * s)
            y1 = min(big.height, (-(-y1 // s) + pad) * s)
            if center_x is not None:  # keep it symmetric after snapping
                c = center_x * s
                half = max(c - x0, x1 - c)
                half = -(-half // s) * s
                x0, x1 = int(c - half), int(c + half)
        crop = big.crop((x0, y0, x1, y1))
        fw, fh = (x1 - x0) // s, (y1 - y0) // s
        if isinstance(target, (int, float)):  # long side
            target = (int(target), None) if fw >= fh else (None, int(target))
        if target:
            tw, th = target
            if tw and th:
                fw, fh = tw, th
            elif tw:
                fh = max(1, int(round(fh * tw / fw)))
                fw = tw
            else:
                fw = max(1, int(round(fw * th / fh)))
                fh = th
        self.scale = fw / ((x1 - x0) / s)  # final px per design px
        self.img = _downsample(crop, (fw, fh))
        self.origin = (x0 / s, y0 / s)
        self.design_size = ((x1 - x0) / s, (y1 - y0) / s)
        self.anchors = sp.anchors
        self.size = (fw, fh)

    def norm(self, p):
        if isinstance(p, str):
            p = self.anchors[p]
        return [round((p[0] - self.origin[0]) / self.design_size[0], 4),
                round((p[1] - self.origin[1]) / self.design_size[1], 4)]

    def px(self, p):
        """Design px -> final image px."""
        if isinstance(p, str):
            p = self.anchors[p]
        return ((p[0] - self.origin[0]) * self.scale, (p[1] - self.origin[1]) * self.scale)


def _downsample(im, size):
    """Premultiplied LANCZOS downscale (no dark fringes on soft alpha)."""
    r, g, b, a = im.split()
    pr = ImageChops.multiply(r, a)
    pg = ImageChops.multiply(g, a)
    pb = ImageChops.multiply(b, a)
    small = [c.resize(size, Image.LANCZOS) for c in (pr, pg, pb, a)]
    sa = small[3]
    out = [_unpremul(c, sa) for c in small[:3]]
    return Image.merge('RGBA', out + [sa])


def _unpremul(c, a):
    from PIL import ImageMath
    return ImageMath.unsafe_eval('convert(min(float(c) * 255.0 / max(float(a), 1.0), 255.0), "L")', c=c, a=a)


def save_png(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
