#!/usr/bin/env python3
"""Builds the app icon from a render of the Boilerback's front.

    xvfb-run -a godot --rendering-driver opengl3 --path . --resolution 1024x1024 \
        -s tools/render_icon.gd -- /tmp/front.png
    python3 tools/make_icon.py /tmp/front.png

Writes icon/icon.png (1024, the project icon), icon/icon_192.png (Android
launcher) and the Android adaptive layers icon/icon_foreground.png and
icon/icon_background.png (432 each). Backdrop: a dusk desert, a low sun behind
the car, dunes, a thin neon horizon.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "icon"
S = 1024

NAVY = (24, 28, 48)
DUSK = (92, 46, 58)
ORANGE = (226, 128, 62)
SUN = (255, 205, 120)
DUNE_FAR = (120, 66, 48)
DUNE_NEAR = (52, 34, 30)
CYAN = (0, 229, 255)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def backdrop(size=S, sun_r=0.27):
    img = Image.new("RGB", (size, size))
    px = img.load()
    horizon = 0.66
    for y in range(size):
        t = y / size
        if t < horizon:
            u = t / horizon
            c = lerp(NAVY, DUSK, min(u * 1.4, 1.0)) if u < 0.7 else lerp(DUSK, ORANGE, (u - 0.7) / 0.3)
        else:
            c = DUNE_NEAR
        for x in range(size):
            px[x, y] = c
    # The sun, low behind the car, with a soft glow.
    glow = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(glow)
    cx, cy, r = size * 0.5, size * 0.52, size * sun_r
    d.ellipse([cx - r * 1.5, cy - r * 1.5, cx + r * 1.5, cy + r * 1.5], fill=150)
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.08))
    img.paste(Image.new("RGB", (size, size), SUN), (0, 0), glow)
    disc = Image.new("L", (size, size), 0)
    ImageDraw.Draw(disc).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    sun = Image.new("RGB", (size, size))
    sp = sun.load()
    for y in range(int(cy - r), int(cy + r) + 1):
        c = lerp((255, 226, 150), (240, 120, 70), (y - (cy - r)) / (2 * r))
        for x in range(int(cx - r), int(cx + r) + 1):
            if 0 <= x < size and 0 <= y < size:
                sp[x, y] = c
    img.paste(sun, (0, 0), disc)
    # Sun bands (retro stripes across the lower half of the disc).
    d = ImageDraw.Draw(img)
    for i, h in enumerate([0.012, 0.016, 0.02, 0.025]):
        y = cy + r * (0.25 + 0.17 * i)
        band = Image.new("L", (size, size), 0)
        ImageDraw.Draw(band).rectangle([0, y, size, y + size * h], fill=255)
        band = Image.composite(band, Image.new("L", (size, size), 0), disc)
        img.paste(lerp(ORANGE, DUSK, 0.4 + 0.1 * i), (0, 0), band)
    # Dunes: a far ridge over the horizon, a near one in front.
    d = ImageDraw.Draw(img)
    far = [(0, size)]
    for x in range(0, size + 8, 8):
        far.append((x, size * (0.66 - 0.035 * math.sin(x / size * math.pi * 2.2 + 0.6) - 0.02 * math.sin(x / size * 9))))
    far.append((size, size))
    d.polygon(far, fill=DUNE_FAR)
    near = [(0, size)]
    for x in range(0, size + 8, 8):
        near.append((x, size * (0.78 - 0.05 * math.sin(x / size * math.pi * 1.4 + 2.0))))
    near.append((size, size))
    d.polygon(near, fill=DUNE_NEAR)
    # Thin neon horizon line where sky meets the far dunes.
    line = Image.new("L", (size, size), 0)
    ImageDraw.Draw(line).line(far[1:-1], fill=255, width=max(2, size // 300))
    line_glow = line.filter(ImageFilter.GaussianBlur(size * 0.006))
    img.paste(CYAN, (0, 0), line_glow.point(lambda v: min(255, v * 3)))
    img.paste(CYAN, (0, 0), line.point(lambda v: v // 2))
    return img


def car_layer(render, size, width_frac, bottom_frac):
    """The render, cropped to the car, scaled to width_frac of size, its bottom
    at bottom_frac; with a shadow under it and a dark outline for small sizes."""
    car = render.crop(render.getbbox())
    w = int(size * width_frac)
    h = int(car.height * w / car.width)
    car = car.resize((w, h), Image.LANCZOS)
    x = (size - w) // 2
    y = int(size * bottom_frac) - h
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    # Ground shadow.
    sh = Image.new("L", (size, size), 0)
    ImageDraw.Draw(sh).ellipse([x + w * 0.02, y + h * 0.86, x + w * 0.98, y + h * 1.04], fill=190)
    sh = sh.filter(ImageFilter.GaussianBlur(size * 0.02))
    layer.paste((10, 6, 6, 255), (0, 0), sh)
    # Outline: the car's silhouette, grown and blurred a little.
    alpha = Image.new("L", (size, size), 0)
    alpha.paste(car.split()[3], (x, y))
    outline = alpha.filter(ImageFilter.MaxFilter(max(3, (size // 140) | 1))).filter(ImageFilter.GaussianBlur(size * 0.003))
    layer.paste((14, 10, 12, 255), (0, 0), outline)
    layer.alpha_composite(car, (x, y))
    return layer


def main():
    render = Image.open(sys.argv[1]).convert("RGBA")
    OUT.mkdir(exist_ok=True)
    icon = backdrop(S).convert("RGBA")
    icon.alpha_composite(car_layer(render, S, 0.86, 0.9))
    icon.save(OUT / "icon.png")
    icon.resize((192, 192), Image.LANCZOS).save(OUT / "icon_192.png")
    # Android adaptive icon: the launcher masks it (circle, squircle...) and
    # only the middle ~66% is safe, so the car is smaller on its own layer.
    backdrop(432, 0.19).save(OUT / "icon_background.png")
    car_layer(render, 432, 0.5, 0.74).save(OUT / "icon_foreground.png")
    print("written to", OUT)


if __name__ == "__main__":
    main()
