#!/usr/bin/env python3
"""Original Cozy Wooden textures. Fredoka (OFL) is used only for the splash wordmark."""

import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THEME = os.path.join(ROOT, "assets", "theme")
BRAND = os.path.join(ROOT, "assets", "brand")
FONT = os.path.join(ROOT, "assets", "fonts", "Fredoka.ttf")

LINEN = (236, 220, 198)
WALNUT = (176, 112, 62)
WALNUT_DARK = (92, 52, 28)
CREAM = (246, 240, 230)
PAWNS = {
    "red": (196, 78, 68),
    "green": (58, 140, 78),
    "yellow": (214, 164, 48),
    "blue": (58, 132, 188),
}


def clamp(v):
    return max(0, min(255, int(v)))


def mix(a, b, t):
    return tuple(clamp(a[i] + (b[i] - a[i]) * t) for i in range(3))


def save(img, name, folder=THEME):
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, name)
    img.save(path, optimize=True)
    print(name, img.size)


def linen():
    w, h = 1080, 1920
    small = Image.effect_noise((180, 320), 28).convert("L").resize((w, h), Image.Resampling.BICUBIC)
    weave = Image.new("L", (w, h))
    pix = weave.load()
    for y in range(h):
        for x in range(w):
            thread = 6 * math.sin(x * 0.45) * math.sin(y * 0.45)
            pix[x, y] = clamp(128 + thread)
    noise = small.load()
    img = Image.new("RGB", (w, h))
    out = img.load()
    wp = weave.load()
    for y in range(h):
        fold = 8 * math.sin(y / 210.0) + 6 * math.sin((y + 80) / 340.0)
        for x in range(w):
            n = (noise[x, y] - 128) * 0.22 + (wp[x, y] - 128) * 0.15 + fold
            # soft side falloff so a stretched cloth still reads as fabric
            edge = min(x, w - 1 - x, 180) / 180.0
            n -= (1.0 - edge) * 10
            out[x, y] = mix(LINEN, (214, 190, 162), 0) 
            base = LINEN
            out[x, y] = tuple(clamp(base[i] + n) for i in range(3))
    save(img, "linen.png")


def shade():
    w, h = 1080, 1920
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pix = img.load()
    cx, cy = w * 0.5, h * 0.42
    for y in range(h):
        for x in range(w):
            nx = (x - cx) / (w * 0.72)
            ny = (y - cy) / (h * 0.72)
            v = nx * nx * 0.65 + ny * ny
            a = clamp((v - 0.15) * 90)
            # a couple of broad folds
            fold = max(0, math.sin(x / 180.0 + y / 420.0) - 0.72) * 40
            pix[x, y] = (92, 62, 36, clamp(a + fold))
    save(img, "linen_shade.png")


def walnut():
    w = h = 512
    img = Image.new("RGB", (w, h))
    pix = img.load()
    for y in range(h):
        for x in range(w):
            g = math.sin(x * 0.085 + math.sin(y * 0.05) * 7.0)
            pore = math.sin(y * 0.42 + math.sin(x * 0.03) * 5.0)
            streak = math.sin((x * 0.2 + y) * 0.15)
            shade = 0.78 + 0.16 * g + 0.08 * pore + 0.05 * streak
            pix[x, y] = tuple(clamp(WALNUT[i] * shade) for i in range(3))
    save(img, "walnut.png")


def pawn(color, name):
    w, h = 256, 360
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pix = img.load()
    cx = 128.0

    def light(dx, dy, base, spec=0.0):
        l = 1.12 - dx * 0.0045 - dy * 0.0012
        rgb = tuple(clamp(base[i] * l) for i in range(3))
        if spec > 0:
            rgb = tuple(clamp(rgb[i] + spec * 70) for i in range(3))
        return rgb + (255,)

    for y in range(h):
        for x in range(w):
            dx = x - cx
            py = float(y)
            # contact shadow
            sx = dx / 78.0
            sy = (py - 318) / 22.0
            if sx * sx + sy * sy <= 1.0 and py > 300:
                a = int(70 * (1 - (sx * sx + sy * sy)))
                pix[x, y] = (60, 36, 18, a)
            # foot
            fx = dx / 70.0
            fy = (py - 292) / 28.0
            if fx * fx * 1.15 + fy * fy <= 1.0 and 268 < py < 318:
                pix[x, y] = light(dx, 8, tuple(int(c * 0.78) for c in color))
            # body
            if 150 < py < 286:
                t = (py - 150) / 136.0
                half = 34 + t * 22
                if abs(dx) <= half:
                    edge = abs(dx) / half
                    col = color
                    if edge > 0.86:
                        col = tuple(int(c * 0.72) for c in color)
                    spec = 0.35 if dx < -8 and edge < 0.45 else 0.0
                    pix[x, y] = light(dx, py - 200, col, spec)
            # head
            hd = math.hypot(dx, py - 108)
            if hd <= 58:
                spec = max(0.0, 1.0 - math.hypot(dx + 18, py - 90) / 22.0)
                col = color
                if hd > 52:
                    col = tuple(int(c * 0.7) for c in color)
                pix[x, y] = light(dx, py - 108, col, spec * 0.9)
    save(img, "pawn_%s.png" % name)


def avatar(index, hair, shirt, name):
    size = 256
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin = (242, 196, 162)
    # hoodie
    d.ellipse((28, 120, 228, 280), fill=shirt)
    # hair back
    if index == 0:
        d.ellipse((40, 28, 216, 190), fill=hair)
    elif index == 1:
        d.ellipse((54, 40, 202, 170), fill=hair)
    elif index == 2:
        d.ellipse((48, 36, 200, 160), fill=hair)
        d.ellipse((70, 20, 150, 90), fill=hair)
    else:
        d.ellipse((46, 34, 210, 176), fill=hair)
        d.ellipse((36, 90, 78, 200), fill=hair)
        d.ellipse((178, 90, 220, 200), fill=hair)
    # face
    d.ellipse((62, 78, 194, 210), fill=skin)
    # fringe
    if index == 0:
        d.chord((58, 62, 198, 150), 200, 340, fill=hair)
    elif index == 1:
        d.ellipse((78, 62, 178, 120), fill=hair)
    elif index == 2:
        d.pieslice((70, 58, 186, 140), 200, 340, fill=hair)
    else:
        d.pieslice((64, 60, 192, 148), 190, 350, fill=hair)
    # eyes
    d.ellipse((92, 128, 112, 148), fill=(255, 255, 255))
    d.ellipse((146, 128, 166, 148), fill=(255, 255, 255))
    d.ellipse((98, 132, 110, 146), fill=(70, 46, 36))
    d.ellipse((152, 132, 164, 146), fill=(70, 46, 36))
    d.ellipse((100, 134, 104, 138), fill=(255, 255, 255))
    d.ellipse((154, 134, 158, 138), fill=(255, 255, 255))
    # smile
    d.arc((100, 150, 156, 190), 20, 160, fill=(168, 92, 78), width=4)
    # cheeks
    blush = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    bd = ImageDraw.Draw(blush)
    bd.ellipse((78, 150, 108, 174), fill=(230, 140, 130, 90))
    bd.ellipse((150, 150, 180, 174), fill=(230, 140, 130, 90))
    img = Image.alpha_composite(img, blush)
    # circle mask
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).ellipse((8, 8, 248, 248), fill=255)
    img.putalpha(mask)
    save(img, "avatar_%s.png" % name)


def icon_and_splash():
    # launcher
    icon = Image.new("RGBA", (192, 192), WALNUT_DARK + (255,))
    d = ImageDraw.Draw(icon)
    d.rounded_rectangle((10, 10, 181, 181), radius=42, fill=WALNUT + (255,))
    pawn_im = Image.open(os.path.join(THEME, "pawn_red.png")).resize((120, 168), Image.Resampling.LANCZOS)
    icon.paste(pawn_im, (36, 14), pawn_im)
    mask = Image.new("L", (192, 192), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 191, 191), radius=42, fill=255)
    icon.putalpha(mask)
    save(icon, "icon_192.png", BRAND)

    bg = Image.new("RGBA", (432, 432), WALNUT + (255,))
    save(bg, "adaptive_bg.png", BRAND)
    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    big = Image.open(os.path.join(THEME, "pawn_red.png")).resize((230, 322), Image.Resampling.LANCZOS)
    fg.paste(big, (101, 48), big)
    save(fg, "adaptive_fg.png", BRAND)

    splash = Image.open(os.path.join(THEME, "linen.png")).resize((1080, 1920), Image.Resampling.LANCZOS).convert("RGBA")
    shade = Image.open(os.path.join(THEME, "linen_shade.png")).resize((1080, 1920), Image.Resampling.LANCZOS)
    splash = Image.alpha_composite(splash, shade)
    d = ImageDraw.Draw(splash)
    d.rounded_rectangle((90, 620, 990, 980), radius=70, fill=WALNUT + (255,))
    d.rounded_rectangle((110, 640, 970, 960), radius=58, fill=(196, 132, 74, 255))
    try:
        font = ImageFont.truetype(FONT, 132)
        d.text((540, 800), "LUDO", font=font, fill=CREAM + (255,), anchor="mm")
    except Exception as exc:
        print("splash text skipped", exc)
    for i, name in enumerate(("red", "green", "yellow", "blue")):
        p = Image.open(os.path.join(THEME, "pawn_%s.png" % name)).resize((70, 98), Image.Resampling.LANCZOS)
        splash.paste(p, (150 + i * 210, 1000), p)
    save(splash.convert("RGB"), "splash.png", BRAND)


def main():
    random.seed(7)
    linen()
    shade()
    walnut()
    for name, col in PAWNS.items():
        pawn(col, name)
    avatar(0, (196, 72, 64), (240, 206, 196), "mia")
    avatar(1, (46, 140, 72), (214, 232, 210), "leo")
    avatar(2, (226, 176, 84), (246, 226, 170), "finn")
    avatar(3, (58, 120, 196), (210, 226, 242), "zoe")
    icon_and_splash()


if __name__ == "__main__":
    main()
