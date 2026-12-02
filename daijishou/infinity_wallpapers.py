#!/usr/bin/env python3
"""Wallpapers for the Infinity Engine and Daggerfall port cards, drawn here in the wallpaper pack's layout.

usage: infinity_wallpapers.py <pack out dir>

Adds bgee477m.png, bg2ee477m.png, iwdee477m.png, pstee477m.png and daggerfall477m.png to the cut-down pack that
wallpapers.py wrote, and lists them in its index.json. The scenes are original: dusk over a
walled harbour town, a night castle, frozen peaks under an aurora, a rust-red sky of
spires and gateways, and a cliff castle in a storm, each beside a dark panel with an emblem and the game's name, split by
a diagonal line.
"""
import json
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1900, 900
# the diagonal between the dark panel and the scene, top to bottom
TOP_X, BOTTOM_X = 640, 1440


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def sky(colors):
    """A vertical gradient through the given colours."""
    img = Image.new("RGB", (W, H))
    px = img.load()
    stops = len(colors) - 1
    for y in range(H):
        t = y / (H - 1) * stops
        i = min(int(t), stops - 1)
        c = lerp(colors[i], colors[i + 1], t - i)
        for x in range(W):
            px[x, y] = c
    return img


def stars(draw, rng, count, top, bottom, color=(255, 255, 255)):
    for _ in range(count):
        x, y = rng.randrange(W), rng.randrange(top, bottom)
        r = rng.choice((1, 1, 1, 2))
        a = rng.randrange(90, 255)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=color + (a,))


def ridge(draw, rng, base, amp, rough, color, step=12):
    """A jagged skyline from the left edge to the right, filled down to the bottom."""
    pts, y = [(0, H)], base
    for x in range(0, W + step, step):
        y += rng.uniform(-rough, rough)
        y = max(base - amp, min(base + amp, y))
        pts.append((x, y))
    pts.append((W, H))
    draw.polygon(pts, fill=color)


def town(draw, rng, base, color, light):
    """Walls, roofs and towers of a harbour town, with lit windows."""
    x = 700
    while x < W:
        w = rng.randrange(40, 110)
        h = rng.randrange(60, 200)
        draw.rectangle((x, base - h, x + w, H), fill=color)
        if rng.random() < 0.6:
            draw.polygon([(x - 6, base - h), (x + w / 2, base - h - rng.randrange(30, 70)), (x + w + 6, base - h)],
                         fill=color)
        if rng.random() < 0.25:
            tw = rng.randrange(24, 40)
            th = h + rng.randrange(80, 180)
            draw.rectangle((x + w / 2 - tw / 2, base - th, x + w / 2 + tw / 2, H), fill=color)
            draw.polygon([(x + w / 2 - tw / 2 - 8, base - th), (x + w / 2, base - th - 60),
                          (x + w / 2 + tw / 2 + 8, base - th)], fill=color)
        for _ in range(rng.randrange(1, 5)):
            wx, wy = rng.randrange(x + 6, x + w - 6), rng.randrange(base - h + 15, base - 10)
            draw.rectangle((wx, wy, wx + 5, wy + 8), fill=light)
        x += w + rng.randrange(-10, 8)


def harbour(img, rng):
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse((1380, 380, 1560, 560), fill=(255, 214, 150, 255))
    for i in range(6):
        y = 610 + i * 22
        d.line((900, y, W, y + rng.randrange(-4, 4)), fill=(255, 200, 140, 60), width=3)
    ridge(d, rng, 520, 70, 14, (92, 58, 78))
    town(d, rng, 640, (38, 24, 36), (255, 196, 110))
    d.rectangle((0, 700, W, H), fill=(26, 20, 34))
    for x in range(760, W, 160):
        mx = x + rng.randrange(-40, 40)
        d.polygon([(mx, 700), (mx + 90, 700), (mx + 75, 725), (mx + 15, 725)], fill=(20, 14, 22))
        d.line((mx + 45, 700, mx + 45, 610), fill=(20, 14, 22), width=4)
        d.polygon([(mx + 47, 615), (mx + 47, 690), (mx + 95, 690)], fill=(48, 34, 46))


def castle(img, rng):
    d = ImageDraw.Draw(img, "RGBA")
    stars(d, rng, 260, 0, 520)
    d.ellipse((1560, 90, 1700, 230), fill=(236, 230, 255, 255))
    d.ellipse((1590, 80, 1730, 220), fill=(54, 30, 70, 255))
    ridge(d, rng, 600, 60, 12, (44, 22, 52))
    c = (18, 10, 24)
    d.polygon([(1000, 640), (1080, 380), (1600, 380), (1720, 640)], fill=c)
    for cx, top, w in ((1100, 250, 60), (1240, 160, 70), (1380, 210, 64), (1520, 280, 56), (1650, 330, 48)):
        d.rectangle((cx - w / 2, top, cx + w / 2, 640), fill=c)
        d.polygon([(cx - w / 2 - 10, top), (cx, top - 110), (cx + w / 2 + 10, top)], fill=c)
        for k in range(3):
            wy = top + 40 + k * 70
            d.rectangle((cx - 5, wy, cx + 5, wy + 18), fill=(255, 150, 90, 230))
    ridge(d, rng, 720, 30, 10, (12, 6, 16))


def peaks(img, rng):
    d = ImageDraw.Draw(img, "RGBA")
    stars(d, rng, 200, 0, 420, (220, 240, 255))
    for k, (col, y0) in enumerate((((90, 255, 200), 150), ((120, 200, 255), 210))):
        band = Image.new("RGBA", (W, H))
        bd = ImageDraw.Draw(band)
        pts = [(x, y0 + 60 * math.sin(x / 210 + k) + 30 * math.sin(x / 77)) for x in range(600, W + 20, 20)]
        for i in range(len(pts) - 1):
            bd.line((pts[i], pts[i + 1]), fill=col + (120,), width=46)
        img.paste(Image.alpha_composite(img.convert("RGBA"), band.filter(ImageFilter.GaussianBlur(28))).convert("RGB"))
    d = ImageDraw.Draw(img, "RGBA")

    def mountain(x, top, w, base, shade, snow):
        d.polygon([(x - w, base), (x, top), (x + w, base)], fill=shade)
        sw = w * 0.28
        d.polygon([(x - sw, top + (base - top) * 0.28), (x, top), (x + sw, top + (base - top) * 0.28),
                   (x + sw * 0.4, top + (base - top) * 0.22), (x, top + (base - top) * 0.32),
                   (x - sw * 0.5, top + (base - top) * 0.24)], fill=snow)

    for x, top, w in ((900, 330, 330), (1250, 260, 380), (1650, 300, 360), (1900, 360, 300)):
        mountain(x, top, w, 760, (64, 92, 132), (226, 238, 255))
    for x, top, w in ((1050, 470, 300), (1450, 430, 340), (1800, 480, 280)):
        mountain(x, top, w, 820, (40, 62, 96), (200, 222, 248))
    d.rectangle((0, 780, W, H), fill=(214, 228, 246))
    for _ in range(500):
        x, y = rng.randrange(W), rng.randrange(H)
        r = rng.choice((1, 1, 2, 3))
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, rng.randrange(80, 220)))


def gateways(img, rng):
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(140):
        x, y = rng.randrange(W), rng.randrange(0, 600)
        r = rng.randrange(1, 3)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 220, 170, rng.randrange(40, 140)))
    ridge(d, rng, 640, 50, 10, (70, 30, 24))
    c = (30, 14, 14)
    x = 720
    while x < W:
        w = rng.randrange(26, 60)
        top = rng.randrange(180, 520)
        lean = rng.randrange(-25, 25)
        d.polygon([(x, 760), (x + lean, top + 30), (x + lean + w / 2, top - rng.randrange(20, 90)),
                   (x + lean + w, top + 30), (x + w, 760)], fill=c)
        x += w + rng.randrange(20, 90)
    for gx, gy, gw, gh in ((1150, 430, 120, 200), (1520, 360, 150, 260)):
        d.rectangle((gx - gw / 2 - 18, gy - 18, gx + gw / 2 + 18, gy + gh), fill=c)
        glow = Image.new("RGBA", (W, H))
        gd = ImageDraw.Draw(glow)
        gd.ellipse((gx - gw / 2, gy, gx + gw / 2, gy + gh * 1.6), fill=(120, 255, 200, 200))
        img.paste(Image.alpha_composite(img.convert("RGBA"), glow.filter(ImageFilter.GaussianBlur(10))).convert("RGB"))
        d = ImageDraw.Draw(img, "RGBA")
        d.rectangle((gx - gw / 2 - 18, gy + gh, gx + gw / 2 + 18, H), fill=c)
    d.rectangle((0, 760, W, H), fill=(22, 10, 10))


def font(size, bold=True):
    """DejaVu Serif where the system has it, Pillow's own font otherwise."""
    name = "DejaVuSerif-Bold.ttf" if bold else "DejaVuSerif.ttf"
    for d in ("/usr/share/fonts/truetype/dejavu", "/usr/share/fonts/dejavu"):
        if os.path.exists(os.path.join(d, name)):
            return ImageFont.truetype(os.path.join(d, name), size)
    return ImageFont.load_default(size)


def title(dd, lines, subtitle, accent):
    """The game's name in plain serif capitals under the emblem, shrunk to fit the panel."""
    left, y, width = 110, 560, 620
    size = 92
    while size > 44 and max(dd.textlength(t, font=font(size)) for t in lines) > width:
        size -= 4
    for t in lines:
        dd.text((left + 4, y + 4), t, font=font(size), fill=(0, 0, 0, 160))
        dd.text((left, y), t, font=font(size), fill=(240, 236, 228, 255))
        y += int(size * 1.08)
    dd.line((left, y + 14, left + 220, y + 14), fill=accent + (255,), width=4)
    dd.text((left, y + 30), subtitle, font=font(38, False), fill=accent + (255,))


def panel(img, rng, emblem, accent, lines, subtitle):
    """The dark left side: a faint engraved pattern, the emblem and the name, and the light diagonal edge."""
    dark = Image.new("RGB", (W, H), (26, 26, 28))
    dd = ImageDraw.Draw(dark, "RGBA")
    for _ in range(90):
        x, y = rng.randrange(0, 1500), rng.randrange(H)
        s = rng.randrange(20, 70)
        dd.rectangle((x, y, x + s, y + s * rng.choice((1, 2))), outline=(255, 255, 255, 10), width=2)
        dd.line((x + s, y + s / 2, x + s + rng.randrange(30, 120), y + s / 2), fill=(255, 255, 255, 9), width=2)
    mark = Image.new("RGBA", (500, 500))
    emblem(ImageDraw.Draw(mark), 250, 250, accent)
    mark = mark.resize((340, 340), Image.LANCZOS)
    dark.paste(mark, (110, 160), mark)
    title(dd, lines, subtitle, accent)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon([(0, 0), (TOP_X, 0), (BOTTOM_X, H), (0, H)], fill=255)
    fade = mask.filter(ImageFilter.GaussianBlur(60))
    shaded = Image.composite(dark, img, fade)
    out = Image.composite(dark, shaded, mask)
    od = ImageDraw.Draw(out, "RGBA")
    od.line((TOP_X, 0, BOTTOM_X, H), fill=(230, 230, 240, 170), width=3)
    return out


def sword(d, cx, cy, accent):
    d.polygon([(cx, cy - 190), (cx + 16, cy - 160), (cx + 16, cy + 70), (cx - 16, cy + 70), (cx - 16, cy - 160)],
              fill=(214, 214, 224, 255))
    d.rectangle((cx - 80, cy + 70, cx + 80, cy + 88), fill=accent + (255,))
    d.rectangle((cx - 10, cy + 88, cx + 10, cy + 160), fill=(110, 70, 40, 255))
    d.ellipse((cx - 20, cy + 156, cx + 20, cy + 196), fill=accent + (255,))


def tower(d, cx, cy, accent):
    d.rectangle((cx - 50, cy - 110, cx + 50, cy + 170), fill=(214, 214, 224, 255))
    for k in range(-50, 51, 34):
        d.rectangle((cx + k - 14 if k > -50 else cx + k, cy - 150, cx + k + 14 if k < 50 else cx + k, cy - 110),
                    fill=(214, 214, 224, 255))
    d.polygon([(cx - 22, cy + 170), (cx - 22, cy + 90), (cx, cy + 66), (cx + 22, cy + 90), (cx + 22, cy + 170)],
              fill=(26, 26, 28, 255))
    d.rectangle((cx - 8, cy - 70, cx + 8, cy - 30), fill=accent + (255,))


def snowflake(d, cx, cy, accent):
    for k in range(6):
        a = math.pi / 3 * k
        ex, ey = cx + 170 * math.cos(a), cy + 170 * math.sin(a)
        d.line((cx, cy, ex, ey), fill=(220, 236, 255, 255), width=14)
        for f in (0.5, 0.75):
            bx, by = cx + 170 * f * math.cos(a), cy + 170 * f * math.sin(a)
            for s in (-1, 1):
                b = a + s * math.pi / 4
                d.line((bx, by, bx + 50 * math.cos(b), by + 50 * math.sin(b)), fill=(220, 236, 255, 255), width=10)
    d.ellipse((cx - 22, cy - 22, cx + 22, cy + 22), fill=accent + (255,))


def gate(d, cx, cy, accent):
    d.rectangle((cx - 110, cy - 150, cx + 110, cy + 170), fill=(214, 214, 224, 255))
    d.rectangle((cx - 72, cy - 110, cx + 72, cy + 170), fill=(26, 26, 28, 255))
    d.ellipse((cx - 72, cy - 60, cx + 72, cy + 170), fill=accent + (200,))
    d.polygon([(cx - 130, cy - 150), (cx, cy - 230), (cx + 130, cy - 150)], fill=(214, 214, 224, 255))


def storm(img, rng):
    """A castle on a sea cliff in a storm, with rain and a lightning fork."""
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(9):
        cx, cy = rng.randrange(700, W), rng.randrange(-60, 260)
        d.ellipse((cx - 260, cy - 70, cx + 260, cy + 90), fill=(30, 34, 44, 120))
    x, y = 1420, 0
    bolt = [(x, y)]
    while y < 430:
        x += rng.randrange(-40, 40)
        y += rng.randrange(30, 60)
        bolt.append((x, y))
    d.line(bolt, fill=(220, 230, 255, 230), width=5)
    d.rectangle((0, 640, W, H), fill=(24, 32, 40))
    for i in range(12):
        yy = 650 + i * 20
        d.line((800, yy, W, yy + rng.randrange(-3, 3)), fill=(150, 170, 190, 40), width=2)
    c = (14, 16, 20)
    d.polygon([(980, H), (1040, 560), (1180, 470), (1500, 450), (1640, 520), (1700, H)], fill=c)
    d.rectangle((1220, 300, 1560, 470), fill=c)
    for tx, top, w in ((1220, 200, 70), (1380, 140, 90), (1540, 230, 60)):
        d.rectangle((tx - w / 2, top, tx + w / 2, 470), fill=c)
        for k in range(-1, 2):
            d.rectangle((tx + k * w / 3 - 8, top - 22, tx + k * w / 3 + 8, top), fill=c)
        d.rectangle((tx - 5, top + 50, tx + 5, top + 70), fill=(255, 190, 110, 230))
    for _ in range(700):
        rx, ry = rng.randrange(-200, W), rng.randrange(H)
        d.line((rx, ry, rx + 10, ry + 34), fill=(190, 200, 220, 70), width=1)


def crown(d, cx, cy, accent):
    d.polygon([(cx - 150, cy + 90), (cx - 150, cy - 60), (cx - 75, cy + 10), (cx, cy - 120), (cx + 75, cy + 10),
               (cx + 150, cy - 60), (cx + 150, cy + 90)], fill=(214, 214, 224, 255))
    d.rectangle((cx - 150, cy + 100, cx + 150, cy + 140), fill=(214, 214, 224, 255))
    for k in (-75, 0, 75):
        d.ellipse((cx + k - 16, cy + 104, cx + k + 16, cy + 136), fill=accent + (255,))


GAMES = [
    ("bgee477m", ["BALDUR'S GATE"], 1, [(40, 30, 70), (170, 80, 90), (255, 170, 110), (255, 210, 150)], harbour, sword, (214, 160, 60)),
    ("bg2ee477m", ["BALDUR'S GATE II"], 2, [(14, 8, 30), (54, 30, 70), (120, 50, 70), (60, 24, 40)], castle, tower, (200, 60, 60)),
    ("iwdee477m", ["ICEWIND DALE"], 3, [(6, 14, 40), (20, 50, 90), (70, 120, 170), (170, 200, 230)], peaks, snowflake, (110, 200, 255)),
    ("pstee477m", ["PLANESCAPE:", "TORMENT"], 4, [(40, 12, 10), (120, 44, 26), (200, 110, 60), (90, 36, 24)], gateways, gate, (110, 230, 180)),
    ("daggerfall477m", ["DAGGERFALL"], 5, [(10, 12, 18), (34, 40, 52), (66, 74, 88), (40, 46, 56)], storm, crown, (180, 140, 255),
     "Daggerfall Unity"),
]


def main():
    out = sys.argv[1]
    index_path = os.path.join(out, "index.json")
    index = json.load(open(index_path, encoding="utf-8"))
    names = {w["filename"] for w in index["wallpaperList"]}
    for uid, lines, seed, colors, scene, emblem, accent, *subtitle in GAMES:
        rng = random.Random(seed)
        img = sky(colors)
        scene(img, rng)
        img = panel(img, rng, emblem, accent, lines, subtitle[0] if subtitle else "Enhanced Edition")
        name = uid + ".png"
        img.save(os.path.join(out, name), optimize=True)
        if name not in names:
            index["wallpaperList"].append({"matchPlatformShortname": uid, "matchPlatformUniqueId": uid,
                                           "filename": name})
    with open(index_path, "w", encoding="utf-8") as f:
        json.dump(index, f, indent=2, ensure_ascii=False)


if __name__ == "__main__":
    main()
