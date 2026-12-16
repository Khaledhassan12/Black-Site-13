#!/usr/bin/env python3
"""Builds art/splash/boot_splash.png, the landscape boot splash.

Drawn from the project's own vector marks (art/icon/background.svg and
foreground.svg) and its display face (ui/fonts/Rajdhani-Bold.ttf), so the
splash is the brand, not a picture of it. The background is exactly
#070B12, the same colour as application/boot_splash/bg_color and the
branded splash's own background, so any device that letterboxes instead of
cropping shows bars in the identical colour.

The composition keeps the mark, the wordmark and the studio line inside the
central 4:3 area, so a 16:9 phone, a 20:9 phone and a 4:3 tablet all show
the same thing after the boot splash's Cover stretch crops the overflow.

    tools/make_boot_splash.py            # writes art/splash/boot_splash.png

Needs Pillow and numpy. The generated PNG is committed, so this only runs
when the art changes.
"""

import shutil
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/splash/boot_splash.png"
BG = (7, 11, 18)
W, H = 2400, 1350


def render_svg(svg: Path, size: int) -> Image.Image:
    """Rasterise a project SVG with ImageMagick."""
    tmp = Path("/tmp") / (svg.stem + ".png")
    for tool in ("magick", "convert"):
        if shutil.which(tool):
            subprocess.run([tool, "-background", "none", str(svg),
                            "-resize", f"{size}x{size}", str(tmp)], check=True)
            break
    else:
        raise SystemExit("need ImageMagick (magick or convert)")
    return Image.open(tmp).convert("RGBA")


def space() -> Image.Image:
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    r = np.sqrt(((xx - 0.42 * W) / (0.95 * W)) ** 2 + ((yy - 0.30 * H) / (0.95 * H)) ** 2)
    r = np.clip(r, 0, 1)
    stops = [(0.00, (18, 42, 62)), (0.40, (9, 18, 30)), (0.70, (7, 12, 20)), (1.00, BG)]
    out = np.zeros((H, W, 3), np.float32)
    for i in range(len(stops) - 1):
        t0, c0 = stops[i]
        t1, c1 = stops[i + 1]
        m = (r >= t0) & (r <= t1)
        f = np.zeros_like(r)
        f[m] = (r[m] - t0) / (t1 - t0)
        for k in range(3):
            out[..., k][m] = c0[k] + (c1[k] - c0[k]) * f[m]
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")


def planet(img: Image.Image) -> Image.Image:
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pcx, pcy, pr = W // 2, int(1.80 * H), int(1.00 * H)
    grad = Image.new("RGB", (1, 512))
    for i in range(512):
        t = i / 511
        if t < 0.12:
            a, b, f = (18, 69, 92), (10, 36, 51), t / 0.12
        else:
            a, b, f = (10, 36, 51), (5, 14, 22), (t - 0.12) / 0.88
        grad.putpixel((0, i), tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(3)))
    grad = grad.resize((2 * pr, 2 * pr))
    mask = Image.new("L", (2 * pr, 2 * pr), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, 2 * pr - 1, 2 * pr - 1], fill=255)
    layer.paste(grad, (pcx - pr, pcy - pr), mask)
    ImageDraw.Draw(layer).ellipse([pcx - pr, pcy - pr, pcx + pr, pcy + pr],
                                  outline=(79, 227, 255, 150), width=5)
    return Image.alpha_composite(img, layer)


def stars(img: Image.Image) -> Image.Image:
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for fx, fy, rad, alpha in [(0.12, 0.10, 5, 150), (0.24, 0.06, 3, 110), (0.33, 0.20, 3, 90),
                               (0.58, 0.08, 4, 140), (0.71, 0.16, 3, 100), (0.86, 0.09, 5, 160),
                               (0.93, 0.28, 3, 90), (0.08, 0.42, 3, 80), (0.68, 0.34, 3, 70),
                               (0.81, 0.44, 4, 110), (0.18, 0.30, 2, 70), (0.47, 0.14, 2, 60)]:
        x, y = int(fx * W), int(fy * H)
        d.ellipse([x - rad, y - rad, x + rad, y + rad], fill=(255, 255, 255, alpha))
    return Image.alpha_composite(img, layer)


def spaced(draw: ImageDraw.ImageDraw, xy, text: str, font, fill, tracking: float) -> None:
    x, y = xy
    for ch in text:
        draw.text((x, y), ch, font=font, fill=fill)
        x += draw.textlength(ch, font=font) + tracking


def main() -> int:
    img = stars(planet(space()))

    mark = render_svg(ROOT / "art/icon/foreground.svg", 980)
    mark = mark.crop(mark.getbbox())
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    layer.paste(mark, (int(0.50 * W - mark.width / 2), int(0.115 * H)), mark)
    img = Image.alpha_composite(img, layer)

    d = ImageDraw.Draw(img)
    word_font = ImageFont.truetype(str(ROOT / "ui/fonts/Rajdhani-Bold.ttf"), 150)
    sub_font = ImageFont.truetype(str(ROOT / "ui/fonts/Rajdhani-Medium.ttf"), 46)
    word, tracking = "IONFALL", 26
    wpx = sum(d.textlength(c, font=word_font) for c in word) + tracking * (len(word) - 1)
    wy = int(0.555 * H)
    spaced(d, ((W - wpx) / 2, wy), word, word_font, (232, 244, 255), tracking)
    sub = "B A N Z E M A   P R O D U C T I O N S"
    d.text(((W - d.textlength(sub, font=sub_font)) / 2, wy + 185), sub, font=sub_font, fill=(111, 135, 152))

    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT, optimize=True)
    print(f"wrote {OUT.relative_to(ROOT)} {OUT.stat().st_size} bytes {img.size}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
