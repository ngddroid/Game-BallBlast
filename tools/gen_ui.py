#!/usr/bin/env python3
"""Renders the papercraft UI textures.

  python3 tools/gen_ui.py      -> game/assets/ui/*.png

- btn_<style>.png / btn_<style>_p.png: 9-slice buttons made of coloured card stock: paper face with fibre grain,
  a lighter cut edge along the top, a darker card "lip" underneath (pressed = lip mostly hidden) and a soft
  lifted shadow. Layout matches the old candy textures (128 px, 14 px shadow margin, 34 px corners), so Godot's
  StyleBoxTexture margins and every screen layout stay the same.
- panel_<theme>.png: cards for each UI theme (cream card stock on light themes, dark paper on dark themes).
- paper_grain.png: seamless fibre texture laid over menu backgrounds.
- hills_<theme>.png: three layered paper hills with real drop shadows for the bottom of menu screens.
"""
import os
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "ui")
SS = 4
W = H = 128
M = 14
R = 34
SHADOW = (59, 34, 53)

# style: [highlight (cut edge), face, lip]
STYLES = {
    "gold": ["#FFE3A0", "#FFC23D", "#C98F12"],     # mustard
    "green": ["#B8EBC6", "#4FB477", "#2E7D4F"],    # leaf
    "blue": ["#C2E3FC", "#5BB4F5", "#2F7FBF"],     # sky
    "pink": ["#FFC1B9", "#FF6B5B", "#C94A3E"],     # coral
    "red": ["#FFB8BD", "#F0525D", "#A8303A"],      # poppy
    "purple": ["#D9C6F2", "#8E63C9", "#5E3D8C"],   # plum
    "grey": ["#F1EADB", "#C9BEA8", "#9A8E78"],     # kraft
    "white": ["#FFFFFF", "#FFF8EC", "#D9CCB3"],    # cream
    "dark": ["#6E6290", "#3B3466", "#231E40"],     # ink paper
    "card": ["#FFFFFF", "#FFF8EC", "#D9CCB3"],
    "sky": ["#FFFFFF", "#FFF3DE", "#E2CFAE"],
}
# UI themes: card colours [highlight, face, lip] and hills [far, mid, near]
THEMES = {
    "sky": {"card": ["#FFFFFF", "#FFF8EC", "#D9CCB3"], "hills": ["#BFE6D2", "#7FCDB5", "#3FAE9C"]},
    "galaxy": {"card": ["#6E6290", "#4A4280", "#2A2452"], "hills": ["#5A5290", "#433B78", "#2C2658"]},
    "candy": {"card": ["#FFFFFF", "#FFF3F7", "#E9BFD0"], "hills": ["#FFC6DC", "#F49AC0", "#D86F9F"]},
    "ocean": {"card": ["#FFFFFF", "#F2FBFF", "#B9DCEA"], "hills": ["#A9DDF2", "#6FC1E4", "#3B9CC9"]},
    "lava": {"card": ["#9A4A4A", "#6E2E35", "#45161D"], "hills": ["#8A3A3A", "#6A2830", "#4A1820"]},
    "mint": {"card": ["#FFFFFF", "#F1FFF8", "#B6E2CF"], "hills": ["#C4F0DC", "#8FDDBC", "#52C39A"]},
}


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def rr(draw, box, r, fill):
    draw.rounded_rectangle([v * SS for v in box], radius=r * SS, fill=fill)


def grain_layer(size, strength=0.06):
    """Fibre grain as (lighten, darken) masks: fine speckle + soft blotches."""
    n = Image.effect_noise(size, 40).filter(ImageFilter.GaussianBlur(0.7))
    blot = Image.effect_noise((max(1, size[0] // 24), max(1, size[1] // 24)), 30).resize(size, Image.BICUBIC)
    n = ImageChops.add(ImageChops.multiply(n, Image.new("L", size, 180)), ImageChops.multiply(blot, Image.new("L", size, 75)))
    k = strength * 255 / 128
    light = n.point(lambda v: int(min(255, max(0, (v - 128) * k * 1.0))))
    dark = n.point(lambda v: int(min(255, max(0, (128 - v) * k * 1.2))))
    return light, dark


def paper(size, color, strength=0.06):
    base = Image.new("RGB", size, hexc(color)[:3])
    light, dark = grain_layer(size, strength)
    base.paste((255, 255, 255), mask=light)
    base.paste((40, 25, 40), mask=dark)
    return base.convert("RGBA")


def render(hi, face, lip, depth=10, pressed=False, shadow_a=85):
    w, h = W * SS, H * SS
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    top_y = M * 0.6 + (depth * 0.7 if pressed else 0)
    bot_y = H - M * 1.4
    left, right = M, W - M
    face_bot = bot_y - depth * (0.3 if pressed else 1.0)
    # soft lifted shadow
    sh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rr(ImageDraw.Draw(sh), (left + 1, top_y + 5, right + 1, bot_y + 5), R, SHADOW + ((shadow_a // 2) if pressed else shadow_a,))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(4 * SS)))
    # card lip (thickness)
    mask = Image.new("L", (w, h), 0)
    rr(ImageDraw.Draw(mask), (left, top_y + 4, right, bot_y), R, 255)
    lipimg = paper((w, h), lip, 0.05)
    img.paste(lipimg, (0, 0), mask)
    # paper face
    fmask = Image.new("L", (w, h), 0)
    rr(ImageDraw.Draw(fmask), (left, top_y, right, face_bot), R, 255)
    img.paste(paper((w, h), face, 0.06), (0, 0), fmask)
    # lighter cut edge along the top: face mask minus itself moved down 2.5 px
    shifted = Image.new("L", (w, h), 0)
    shifted.paste(fmask, (0, int(2.5 * SS)))
    edge = ImageChops.subtract(fmask, shifted).filter(ImageFilter.GaussianBlur(0.6 * SS))
    hl = Image.new("RGBA", (w, h), hexc(hi))
    hl.putalpha(edge.point(lambda v: int(v * 0.85)))
    img = Image.alpha_composite(img, hl)
    # faint darker cut line around the face for crisp separation from the lip
    ring = ImageChops.subtract(fmask.filter(ImageFilter.MaxFilter(5)), fmask)
    ln = Image.new("RGBA", (w, h), hexc(lip))
    ln.putalpha(ring.point(lambda v: int(v * 0.5)))
    img = Image.alpha_composite(img, ln)
    return img.resize((W, H), Image.LANCZOS)


def seamless_grain(size=256):
    big = Image.effect_noise((size * 3, size * 3), 60).filter(ImageFilter.GaussianBlur(0.8))
    blot = Image.effect_noise((size * 3 // 16, size * 3 // 16), 40).resize((size * 3, size * 3), Image.BICUBIC)
    n = ImageChops.add(ImageChops.multiply(big, Image.new("L", big.size, 170)), ImageChops.multiply(blot, Image.new("L", big.size, 85)))
    n = n.crop((size, size, size * 2, size * 2))
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    light = n.point(lambda v: int(max(0, v - 128) * 0.55))
    dark = n.point(lambda v: int(max(0, 128 - v) * 0.45))
    out.paste((255, 255, 255, 255), mask=light)
    d = Image.new("RGBA", (size, size), (40, 25, 40, 255))
    d.putalpha(dark)
    return Image.alpha_composite(out, d)


def hill_path(width, base, amp, seed, step=None):
    """Smooth rolling hills: a few sine waves with random wavelengths and phases."""
    import math
    rnd = random.Random(seed)
    waves = [(rnd.uniform(0.6, 1.4) * 2 * math.pi / width * k, rnd.uniform(0, 6.3), a)
             for k, a in ((1.3, 0.55), (2.7, 0.3), (5.1, 0.15))]
    pts = []
    for i in range(0, 241):
        x = width * i / 240
        y = base - amp * (0.6 + sum(a * math.sin(f * x + ph) for f, ph, a in waves))
        pts.append((x, y))
    return pts


def hills(colors, seed, width=1080, height=620):
    s = 2
    w, h = width * s, height * s
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    layers = [(h * 0.40, 95 * s, colors[0]), (h * 0.58, 80 * s, colors[1]), (h * 0.76, 62 * s, colors[2])]
    for i, (base, amp, col) in enumerate(layers):
        pts = hill_path(w, base, amp, seed + i * 17) + [(w, h), (0, h)]
        m = Image.new("L", (w, h), 0)
        ImageDraw.Draw(m).polygon(pts, fill=255)
        # shadow cast upward onto the layer behind
        sh = Image.new("RGBA", (w, h), SHADOW + (0,))
        shm = Image.new("L", (w, h), 0)
        shm.paste(m, (0, -6 * s))
        sh.putalpha(shm.filter(ImageFilter.GaussianBlur(7 * s)).point(lambda v: int(v * 0.32)))
        img = Image.alpha_composite(img, sh)
        layer = paper((w, h), col, 0.05)
        layer.putalpha(m)
        img = Image.alpha_composite(img, layer)
        # lighter cut edge along the top contour
        down = Image.new("L", (w, h), 0)
        down.paste(m, (0, 3 * s))
        edge = ImageChops.subtract(m, down).filter(ImageFilter.GaussianBlur(0.8 * s))
        hl = Image.new("RGBA", (w, h), (255, 255, 255, 0))
        hl.putalpha(edge.point(lambda v: int(v * 0.45)))
        img = Image.alpha_composite(img, hl)
    return img.resize((width, height), Image.LANCZOS)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, c in STYLES.items():
        render(*c).save(os.path.join(OUT, f"btn_{name}.png"))
        render(*c, pressed=True).save(os.path.join(OUT, f"btn_{name}_p.png"))
    for i, (name, t) in enumerate(THEMES.items()):
        render(*t["card"], depth=8, shadow_a=70).save(os.path.join(OUT, f"panel_{name}.png"))
        hills(t["hills"], 11 + i * 7).save(os.path.join(OUT, f"hills_{name}.png"))
    seamless_grain().save(os.path.join(OUT, "paper_grain.png"))
    # keep the old name working (some screens may still reference it)
    seamless_grain().save(os.path.join(OUT, "pattern_dots.png"))
    print("ui textures:", len([f for f in os.listdir(OUT) if f.endswith(".png")]))


if __name__ == "__main__":
    main()
