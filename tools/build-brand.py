"""Puts the name on the key picture: installer/logo.png (launcher, 3840x1090) and docs/social-preview.png (1280x640).

Usage: python tools/build-brand.py docs/key-picture.jpg <bold font> <semibold font>   (needs Pillow; made with Inter, SIL OFL)
"""
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
PINK, CYAN, NIGHT = (255, 56, 140), (110, 232, 240), (28, 16, 62)


def brand(box, size, x, y, cap, out):
    img = Image.open(sys.argv[1]).convert("RGB").crop(box).resize(size, Image.LANCZOS)
    w, h = size
    shade = Image.new("L", (w, 1))  # violet dusk on the side of the name, the figure stays untouched
    for i in range(w):
        t = min(1, max(0, (i / w - 0.2) / 0.36))
        shade.putpixel((i, 0), int(205 * (1 - t * t * (3 - 2 * t))))
    img.paste(Image.new("RGB", size, NIGHT), (0, 0), shade.resize(size))
    big, small = ImageFont.truetype(sys.argv[2], cap), ImageFont.truetype(sys.argv[3], round(cap * 0.23))
    halo = Image.new("RGB", size)
    ImageDraw.Draw(halo).text((x, y), "VCPDFR", font=big, fill=(190, 30, 110))
    img = ImageChops.screen(img, halo.filter(ImageFilter.GaussianBlur(cap * 0.1)))
    d = ImageDraw.Draw(img)
    d.text((x, y), "VCPDFR", font=big, fill="white")
    left, _, right, bottom = d.textbbox((x, y), "VCPDFR", font=big)
    words, ty = "COMMUNITY EDITION", bottom + cap * 0.12
    gap = (right - left - sum(d.textlength(c, font=small) for c in words)) / (len(words) - 1)
    pen = left
    for c in words:
        d.text((pen, ty), c, font=small, fill=CYAN)
        pen += d.textlength(c, font=small) + gap
    line = round(ty + cap * 0.38)
    for i in range(left, right):
        t = (i - left) / (right - left)
        d.line((i, line, i, line + cap * 0.025), fill=tuple(round(a + (b - a) * t) for a, b in zip(PINK, CYAN)))
    img.save(ROOT / out, optimize=True)


brand((0, 40, 3840, 1130), (3840, 1090), 170, 300, 340, "installer/logo.png")
brand((0, 60, 3840, 1980), (1280, 640), 62, 210, 124, "docs/social-preview.png")
