#!/usr/bin/env python3
# Orbita – motyw GNOME. © 2026 Webdroonix.
# Generates the wallpapers in the Orbita look (night sky, planets, an orbit):
#   orbita.jpg            desktop, 3840x2160
#   orbita-swieta.jpg     the same with lights, baubles and snow (1 Dec – 6 Jan)
#   orbita-logowanie.jpg  login screen (blurred + darker, so text stays readable)
#   orbita-logo.png       small logo under the GDM login box (planet without a background + "Orbita")
#   orbita-ikona-*.png    Orbita app icon without the dark square (for the GNOME app grid)
#   podglad-*.jpg         small previews for the web page
# and, when a second folder is given, the boot images:
#   <start>/plymouth/*.png   boot splash (planet, moon, glow, progress bar, password box)
#   <start>/grub/*           GRUB menu: background, logo, 9-slice frames
# usage: generuj.py <wallpaper folder> [<start folder>]      needs: pillow, numpy, rsvg-convert
import math
import os
import random
import re
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 3840, 2160
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, 'build')
START = sys.argv[2] if len(sys.argv) > 2 else None
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(2026)
random.seed(2026)

YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)


def rgb(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def blend(img, col, a):
    """img (H,W,3) float, col (3,) or (H,W,3), a (H,W) 0..1"""
    a = a[..., None]
    return img * (1 - a) + col * a


def sky():
    t = (YY / H)[..., None]
    img = rgb('#05060f') * (1 - t) + rgb('#0a0b1e') * t
    # faint aurora band (violet → cyan) across the upper third
    band = np.exp(-((YY - (0.30 * H + 0.10 * H * np.sin(XX / W * math.pi * 1.6))) / (0.11 * H)) ** 2)
    mix = (XX / W)[..., None]
    aur = rgb('#7c3aed') * (1 - mix) + rgb('#22d3ee') * mix
    img = img + aur * (band * 0.10)[..., None]
    return img


def planet(img, cx, cy, r, lit, dark, alpha=1.0, light=(-0.55, -0.65), soft=3.0):
    d = np.sqrt((XX - cx) ** 2 + (YY - cy) ** 2)
    inside = np.clip((r - d) / soft, 0, 1)
    if not inside.any():
        return img
    lx, ly = light
    n = math.hypot(lx, ly)
    s = ((XX - cx) * lx / n + (YY - cy) * ly / n) / r
    s = np.clip((s + 1) / 2, 0, 1) ** 1.3
    col = dark * (1 - s[..., None]) + lit * s[..., None]
    return blend(img, col, inside * alpha)


def glow(img, cx, cy, r, col, k):
    d2 = ((XX - cx) ** 2 + (YY - cy) ** 2) / (r * r)
    return img + col * (np.exp(-d2) * k)[..., None]


def to_image(img):
    # a little noise so gradients don't band on 8-bit screens
    img = img + rng.normal(0, 1.4, img.shape).astype(np.float32)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), 'RGB')


def stars(im, n=1500):
    layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(n):
        x, y = random.random() * W, random.random() * H
        r = random.choice([1, 1, 1, 1.5, 1.5, 2, 2.5])
        a = int(random.uniform(70, 235))
        tint = random.choice([(255, 255, 255), (220, 225, 255), (200, 240, 255), (235, 220, 255)])
        d.ellipse([x - r, y - r, x + r, y + r], fill=tint + (a,))
    # a few brighter stars with a soft cross
    for _ in range(28):
        x, y = random.random() * W, random.random() * H * 0.85
        for L, w, a in ((26, 2, 120), (12, 3, 200)):
            d.line([x - L, y, x + L, y], fill=(230, 235, 255, a), width=w)
            d.line([x, y - L, x, y + L], fill=(230, 235, 255, a), width=w)
        d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(255, 255, 255, 255))
    soft = layer.filter(ImageFilter.GaussianBlur(1.2))
    im.alpha_composite(soft)
    im.alpha_composite(layer.filter(ImageFilter.GaussianBlur(0.4)))


def orbit_planet(im, cx, cy, r, tilt=-16):
    """The Orbita planet: lavender sphere with a cyan→violet ring."""
    R = int(r * 2.35)
    box = (cx - R, cy - R * 0.36, cx + R, cy + R * 0.36)
    size = (W, H)

    def ring(half):
        lay = Image.new('RGBA', size, (0, 0, 0, 0))
        dd = ImageDraw.Draw(lay)
        start, end = (180, 360) if half == 'back' else (0, 180)
        for w, a, col in ((int(r * 0.13), 50, (124, 58, 237)), (int(r * 0.07), 140, (103, 232, 249)), (int(r * 0.03), 255, (220, 250, 255))):
            dd.arc(box, start, end, fill=col + (a,), width=w)
        return lay.rotate(tilt, center=(cx, cy), resample=Image.BICUBIC)

    back, front = ring('back'), ring('front')
    glowl = Image.new('RGBA', size, (0, 0, 0, 0))
    ImageDraw.Draw(glowl).ellipse([cx - r * 1.6, cy - r * 1.6, cx + r * 1.6, cy + r * 1.6], fill=(139, 92, 246, 70))
    im.alpha_composite(glowl.filter(ImageFilter.GaussianBlur(r * 0.6)))
    im.alpha_composite(back)
    arr = np.asarray(im.convert('RGB')).astype(np.float32)
    arr = planet(arr, cx, cy, r, rgb('#e9e3ff'), rgb('#5b21b6'), soft=2.5)
    # thin bands on the planet
    d = np.sqrt((XX - cx) ** 2 + (YY - cy) ** 2) < r - 2
    bands = (np.sin((YY - cy + (XX - cx) * 0.28) / r * 9.0) > 0.55) & d
    arr[bands] = arr[bands] * 0.90 + rgb('#a78bfa') * 0.10
    pim = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).convert('RGBA')
    pim.alpha_composite(front)
    return pim


def base_scene(with_planet=True):
    img = sky()
    # big flat planets like in the Orbita app
    img = glow(img, 0.20 * W, 0.16 * H, 0.42 * H, rgb('#5b2bd6'), 0.22)
    img = planet(img, 0.20 * W, 0.16 * H, 0.40 * H, rgb('#3b2a86'), rgb('#1a1440'), alpha=0.92)
    img = glow(img, 0.86 * W, 0.46 * H, 0.50 * H, rgb('#0e7490'), 0.20)
    img = planet(img, 0.86 * W, 0.46 * H, 0.44 * H, rgb('#11606b'), rgb('#08262e'), alpha=0.90, light=(-0.8, -0.3))
    img = glow(img, 0.60 * W, 1.10 * H, 0.42 * H, rgb('#86198f'), 0.18)
    img = planet(img, 0.60 * W, 1.12 * H, 0.38 * H, rgb('#5b2a70'), rgb('#22102e'), alpha=0.88, light=(-0.3, -0.9))
    im = to_image(img).convert('RGBA')
    stars(im)
    if with_planet:
        im = orbit_planet(im, int(0.66 * W), int(0.60 * H), int(0.085 * H))
    return im


# ------------------------------------------------------------ Christmas
BULBS = [(255, 77, 109), (255, 209, 102), (6, 214, 160), (76, 201, 240), (199, 125, 255), (255, 159, 28)]


def christmas(im):
    im = im.copy()
    glow_l = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    top = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    g, t = ImageDraw.Draw(glow_l), ImageDraw.Draw(top)
    # garland: several sagging arcs across the top
    spans = [(-60, 980), (980, 1960), (1960, 2940), (2940, 3900)]
    k = 0
    for x0, x1 in spans:
        pts = []
        for i in range(61):
            x = x0 + (x1 - x0) * i / 60
            u = (i / 60) * 2 - 1
            y = 70 + 120 * (1 - u * u)
            pts.append((x, y))
        t.line(pts, fill=(22, 83, 45, 255), width=9, joint='curve')
        for i in range(0, 61, 2):  # little needles
            x, y = pts[i]
            t.line([x - 14, y - 9, x + 14, y + 9], fill=(34, 120, 62, 230), width=4)
            t.line([x - 14, y + 9, x + 14, y - 9], fill=(28, 100, 52, 230), width=4)
        for i in range(3, 61, 5):  # bulbs
            x, y = pts[i]
            c = BULBS[k % len(BULBS)]
            k += 1
            g.ellipse([x - 34, y - 6, x + 34, y + 62], fill=c + (150,))
            t.rectangle([x - 7, y + 2, x + 7, y + 12], fill=(120, 130, 140, 255))
            t.ellipse([x - 12, y + 10, x + 12, y + 44], fill=c + (255,))
            t.ellipse([x - 6, y + 15, x + 1, y + 24], fill=(255, 255, 255, 170))
    # hanging baubles
    for x, length, r, c in [(430, 170, 46, BULBS[1]), (1180, 260, 60, BULBS[3]), (1720, 150, 40, BULBS[0]),
                             (2380, 230, 54, BULBS[4]), (3120, 180, 48, BULBS[2]), (3560, 280, 62, BULBS[5])]:
        x0, x1 = next(sp for sp in spans if sp[0] <= x < sp[1])
        u = (x - x0) / (x1 - x0) * 2 - 1
        y0 = 70 + 120 * (1 - u * u)
        cy = y0 + length
        t.line([x, y0, x, cy - r], fill=(220, 220, 230, 200), width=3)
        g.ellipse([x - r * 1.7, cy - r * 1.7, x + r * 1.7, cy + r * 1.7], fill=c + (70,))
        ball = Image.new('RGBA', (int(r * 2 + 4), int(r * 2 + 4)), (0, 0, 0, 0))
        bd = ImageDraw.Draw(ball)
        for i in range(int(r), 0, -1):  # radial shading, light from top-left
            f = i / r
            col = tuple(int(cc * (0.55 + 0.45 * (1 - f)) + 255 * 0.25 * (1 - f) ** 3) for cc in c)
            off = (1 - f) * r * 0.35
            bd.ellipse([2 + r - i - off, 2 + r - i - off, 2 + r + i - off, 2 + r + i - off], fill=col + (255,))
        bd.ellipse([r * 0.45, r * 0.45, r * 0.85, r * 0.75], fill=(255, 255, 255, 150))
        top.alpha_composite(ball, (int(x - r - 2), int(cy - r - 2)))
        t.rectangle([x - r * 0.28, cy - r - 12, x + r * 0.28, cy - r + 4], fill=(205, 175, 90, 255))
    im.alpha_composite(glow_l.filter(ImageFilter.GaussianBlur(26)))
    im.alpha_composite(top)
    # falling snow
    snow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    s = ImageDraw.Draw(snow)
    for _ in range(900):
        x, y = random.random() * W, random.random() * H
        r = random.choice([2, 2, 3, 3, 4, 5])
        s.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, random.randint(110, 230)))
    for _ in range(70):  # snowflakes
        x, y, L = random.random() * W, random.random() * H, random.randint(10, 22)
        for a in range(6):
            ang = a * math.pi / 3
            s.line([x, y, x + L * math.cos(ang), y + L * math.sin(ang)], fill=(255, 255, 255, 200), width=3)
    im.alpha_composite(snow.filter(ImageFilter.GaussianBlur(1.1)))
    # snow drift at the bottom
    drift = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(drift)
    pts = [(0, H)]
    for i in range(0, W + 40, 40):
        pts.append((i, H - 70 - 26 * math.sin(i / 260) - 18 * math.sin(i / 97 + 1)))
    pts.append((W, H))
    dd.polygon(pts, fill=(226, 234, 252, 255))
    pts2 = [(x, y + 26) for x, y in pts[1:-1]]
    dd.line(pts2, fill=(190, 205, 240, 255), width=10)
    im.alpha_composite(drift.filter(ImageFilter.GaussianBlur(2)))
    return im


# ------------------------------------------------------------ the planet without a background
SVG = open(os.path.join(HERE, 'logo.svg'), encoding='utf-8').read()
PLANET_VIEW = (92, 110, 840)    # square crop around the planet + ring + moon (logo.svg coordinates)
MOON_VIEW = (756, 324, 172)     # square crop around the moon and its glow


def svg_part(view, moon=True, planet=True):
    s = SVG
    s = re.sub(r'<rect width="1024" height="1024" fill="url\(#bg\)"/>', '', s)    # dark square
    s = re.sub(r'<circle cx="512" cy="530" r="470" fill="url\(#glow\)"/>', '', s)  # haze
    s = re.sub(r'<g fill="#fff">.*?</g>', '', s, flags=re.S)                     # stars
    if not moon:
        s = re.sub(r'<!-- moon -->.*?(?=</svg>)', '', s, flags=re.S)
    if not planet:
        s = re.sub(r'(</defs>).*?(<!-- moon -->)', r'\1\2', s, flags=re.S)
    x, y, w = view
    return re.sub(r'viewBox="[^"]*" width="\d+" height="\d+"', f'viewBox="{x} {y} {w} {w}" width="{w}" height="{w}"', s, count=1)


def render(svg, size):
    png = subprocess.run(['rsvg-convert', '-w', str(size), '-h', str(size)], input=svg.encode(), capture_output=True, check=True).stdout
    from io import BytesIO
    return Image.open(BytesIO(png)).convert('RGBA')


def planet_icon(size, moon=True):
    return render(svg_part(PLANET_VIEW, moon=moon), size)


def logo():
    ic = planet_icon(128)
    font = ImageFont.truetype(os.path.join(HERE, 'Sora.ttf'), 76)
    try:
        font.set_variation_by_name('Bold')
    except Exception:
        pass
    im = Image.new('RGBA', (440, 128), (0, 0, 0, 0))
    im.alpha_composite(ic, (-6, 0))
    mask = Image.new('L', im.size, 0)
    ImageDraw.Draw(mask).text((134, 14), 'Orbita', font=font, fill=255)
    grad = Image.new('RGBA', im.size)
    gp = np.zeros((im.size[1], im.size[0], 4), np.uint8)
    xs = np.linspace(0, 1, im.size[0])[None, :, None]
    gp[..., :3] = (np.array([233, 227, 255]) * (1 - xs) + np.array([103, 232, 249]) * xs).astype(np.uint8)
    gp[..., 3] = 255
    grad = Image.fromarray(gp, 'RGBA')
    im.paste(grad, (0, 0), mask)
    return im


def windows_boot():
    """Logo na ekran startu Windowsa (BGRT przez HackBGRT): planeta + „Orbita” na czarnym, 24-bit BMP."""
    W2, H2 = 460, 400
    im = Image.new('RGBA', (W2, H2), (0, 0, 0, 255))
    ic = planet_icon(280)
    im.alpha_composite(ic, ((W2 - 280) // 2, 0))
    font = ImageFont.truetype(os.path.join(HERE, 'Sora.ttf'), 72)
    try:
        font.set_variation_by_name('Bold')
    except Exception:
        pass
    mask = Image.new('L', im.size, 0)
    d = ImageDraw.Draw(mask)
    tw = d.textlength('Orbita', font=font)
    d.text(((W2 - tw) / 2, 292), 'Orbita', font=font, fill=255)
    gp = np.zeros((H2, W2, 4), np.uint8)
    xs = np.linspace(0, 1, W2)[None, :, None]
    gp[..., :3] = (np.array([34, 211, 238]) * (1 - xs) + np.array([232, 121, 249]) * xs).astype(np.uint8)
    gp[..., 3] = 255
    im.paste(Image.fromarray(gp, 'RGBA'), (0, 0), mask)
    return im.convert('RGB')


# ------------------------------------------------------------ boot: Plymouth + GRUB
def rounded(w, h, r, fill, border=None, bw=2):
    # drawn 4x bigger and scaled down, so the corners are smooth
    k = 4
    im = Image.new('RGBA', (w * k, h * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if border:
        d.rounded_rectangle([0, 0, w * k - 1, h * k - 1], r * k, fill=border)
        d.rounded_rectangle([bw * k, bw * k, w * k - 1 - bw * k, h * k - 1 - bw * k], max(1, (r - bw) * k), fill=fill)
    else:
        d.rounded_rectangle([0, 0, w * k - 1, h * k - 1], r * k, fill=fill)
    return im.resize((w, h), Image.LANCZOS)


def nine_slice(folder, prefix, c, fill, border, bw=2):
    # GRUB "pixmap style": prefix_nw.png, prefix_n.png … prefix_c.png (corners c x c, edges stretched)
    n = 2 * c + 1
    im = rounded(n, n, c, fill, border, bw)
    parts = {'nw': (0, 0, c, c), 'n': (c, 0, c + 1, c), 'ne': (c + 1, 0, n, c),
             'w': (0, c, c, c + 1), 'c': (c, c, c + 1, c + 1), 'e': (c + 1, c, n, c + 1),
             'sw': (0, c + 1, c, n), 's': (c, c + 1, c + 1, n), 'se': (c + 1, c + 1, n, n)}
    for k, box in parts.items():
        im.crop(box).save(os.path.join(folder, f'{prefix}_{k}.png'))


def gradient_bar(w, h, a=(139, 92, 246), b=(34, 211, 238)):
    xs = np.linspace(0, 1, w)[None, :, None]
    arr = np.zeros((h, w, 4), np.uint8)
    arr[..., :3] = (np.array(a) * (1 - xs) + np.array(b) * xs).astype(np.uint8)
    arr[..., 3] = 255
    bar = Image.fromarray(arr, 'RGBA')
    mask = rounded(w, h, h // 2, (255, 255, 255, 255)).split()[3]
    bar.putalpha(mask)
    return bar


def boot_images(login, plain_logo):
    ply = os.path.join(START, 'plymouth')
    grub = os.path.join(START, 'grub')
    os.makedirs(ply, exist_ok=True)
    os.makedirs(grub, exist_ok=True)
    # Plymouth: background (blurred, dark), planet without the moon (the moon orbits on its own)
    login.resize((1280, 720), Image.LANCZOS).save(os.path.join(ply, 'tlo.png'), optimize=True)
    planet_icon(512, moon=False).save(os.path.join(ply, 'planeta.png'), optimize=True)
    render(svg_part(MOON_VIEW, planet=False), 128).save(os.path.join(ply, 'ksiezyc.png'))
    g = 256
    yy, xx = np.mgrid[0:g, 0:g].astype(np.float32)
    d2 = ((xx - g / 2) ** 2 + (yy - g / 2) ** 2) / (g * 0.30) ** 2
    arr = np.zeros((g, g, 4), np.uint8)
    arr[..., :3] = (124, 92, 255)
    arr[..., 3] = np.clip(np.exp(-d2) * 150, 0, 255).astype(np.uint8)
    Image.fromarray(arr, 'RGBA').save(os.path.join(ply, 'poswiata.png'))
    rounded(400, 8, 4, (255, 255, 255, 34)).save(os.path.join(ply, 'pasek-tlo.png'))
    gradient_bar(400, 8).save(os.path.join(ply, 'pasek.png'))
    rounded(560, 176, 22, (14, 16, 34, 235), (139, 92, 246, 150)).save(os.path.join(ply, 'okno.png'))
    rounded(480, 50, 14, (255, 255, 255, 18), (167, 139, 250, 120)).save(os.path.join(ply, 'pole.png'))
    rounded(14, 14, 7, (233, 227, 255, 255)).save(os.path.join(ply, 'kropka.png'))
    # GRUB: background, logo, menu frame and the highlighted entry
    login.resize((1920, 1080), Image.LANCZOS).save(os.path.join(grub, 'tlo.jpg'), quality=90, progressive=False)
    lw = 330
    plain_logo.resize((lw, int(plain_logo.size[1] * lw / plain_logo.size[0])), Image.LANCZOS).save(os.path.join(grub, 'logo.png'))
    nine_slice(grub, 'menu', 18, (8, 9, 22, 200), (139, 92, 246, 110))
    nine_slice(grub, 'wybrany', 12, (139, 92, 246, 105), (167, 139, 250, 235))


if __name__ == '__main__':
    plain = base_scene()
    plain.convert('RGB').save(os.path.join(OUT, 'orbita.jpg'), quality=93, optimize=True)
    xmas = christmas(plain)
    xmas.convert('RGB').save(os.path.join(OUT, 'orbita-swieta.jpg'), quality=93, optimize=True)
    login = plain.convert('RGB').filter(ImageFilter.GaussianBlur(22))
    login = Image.blend(login, Image.new('RGB', login.size, (5, 6, 15)), 0.30)
    login.save(os.path.join(OUT, 'orbita-logowanie.jpg'), quality=92, optimize=True)
    lg = logo()
    lg.save(os.path.join(OUT, 'orbita-logo.png'))
    windows_boot().save(os.path.join(OUT, 'orbita-rozruch.bmp'))
    for size in (256, 512):
        planet_icon(size).save(os.path.join(OUT, f'orbita-ikona-{size}.png'), optimize=True)
    if START:
        # boot screens have the planet in the middle already – background without the second one
        empty = base_scene(with_planet=False).convert('RGB').filter(ImageFilter.GaussianBlur(22))
        empty = Image.blend(empty, Image.new('RGB', empty.size, (5, 6, 15)), 0.30)
        boot_images(empty, lg)
    for name, im in (('orbita', plain), ('orbita-swieta', xmas)):
        im.convert('RGB').resize((1280, 720), Image.LANCZOS).save(os.path.join(OUT, f'podglad-{name}.jpg'), quality=88)
    print('tapety gotowe:', sorted(os.listdir(OUT)))
