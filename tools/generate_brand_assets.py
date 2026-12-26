#!/usr/bin/env python3
"""Draws the app icon and in-app brand mark without external image assets."""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "AihuishouMulti" / "Resources" / "Assets.xcassets"

OUTPUT_SIZE = 1024
SCALE = 2
CANVAS = OUTPUT_SIZE * SCALE


def px(value: float) -> int:
    return int(round(value * SCALE))


def box(x0: float, y0: float, x1: float, y1: float) -> tuple[int, int, int, int]:
    return (px(x0), px(y0), px(x1), px(y1))


def make_background() -> Image.Image:
    yy, xx = np.mgrid[0:CANVAS, 0:CANVAS].astype(np.float32)
    xx /= CANVAS - 1
    yy /= CANVAS - 1

    # Warm sunrise gradient with a soft light bloom in the upper left.
    t = np.clip(0.52 * xx + 0.48 * yy, 0.0, 1.0)
    c0 = np.array([255, 216, 102], dtype=np.float32)
    c1 = np.array([255, 169, 66], dtype=np.float32)
    c2 = np.array([243, 95, 35], dtype=np.float32)
    first = np.clip(t / 0.52, 0.0, 1.0)[..., None]
    second = np.clip((t - 0.52) / 0.48, 0.0, 1.0)[..., None]
    rgb = np.where(
        t[..., None] <= 0.52,
        c0 * (1 - first) + c1 * first,
        c1 * (1 - second) + c2 * second,
    )

    bloom = np.exp(-(((xx - 0.18) ** 2) / 0.13 + ((yy - 0.12) ** 2) / 0.13))
    bloom = (bloom * 0.34)[..., None]
    rgb = rgb * (1 - bloom) + np.array([255, 249, 220], dtype=np.float32) * bloom

    radius = np.sqrt((xx - 0.5) ** 2 + (yy - 0.5) ** 2)
    vignette = np.clip((radius - 0.43) / 0.42, 0.0, 1.0) ** 1.6 * 0.22
    rgb *= (1 - vignette[..., None])

    rgb = np.clip(rgb, 0, 255).astype(np.uint8)
    return Image.fromarray(rgb, mode="RGB").convert("RGBA")


def rounded_card(
    size: int,
    rect: tuple[float, float, float, float],
    radius: float,
    fill: tuple[int, int, int, int],
    angle: float = 0.0,
    center: tuple[float, float] | None = None,
    outline: tuple[int, int, int, int] | None = None,
    outline_width: float = 0.0,
    shadow: bool = False,
) -> Image.Image:
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle(
        box(*rect),
        radius=px(radius),
        fill=fill,
        outline=outline,
        width=px(outline_width) if outline else 0,
    )
    if angle:
        pivot = center if center is not None else ((rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2)
        layer = layer.rotate(
            angle,
            resample=Image.Resampling.BICUBIC,
            center=(px(pivot[0]), px(pivot[1])),
        )
    if not shadow:
        return layer

    # A soft shadow beneath the card makes the stack read clearly at 60 px.
    alpha = layer.getchannel("A").filter(ImageFilter.GaussianBlur(px(26)))
    alpha = alpha.point(lambda value: int(value * 0.42))
    shadow_layer = Image.new("RGBA", (size, size), (28, 18, 10, 0))
    shadow_layer.putalpha(alpha)
    shifted = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    shifted.paste(shadow_layer, (0, px(28)))
    shifted.alpha_composite(layer)
    return shifted


def gradient_rounded_rect(
    size: int,
    rect: tuple[float, float, float, float],
    radius: float,
    top: tuple[int, int, int],
    bottom: tuple[int, int, int],
) -> Image.Image:
    x0, y0, x1, y1 = box(*rect)
    height = y1 - y0
    ramp = np.linspace(0.0, 1.0, height, dtype=np.float32)[:, None, None]
    top_rgb = np.array(top, dtype=np.float32)[None, None, :]
    bottom_rgb = np.array(bottom, dtype=np.float32)[None, None, :]
    colors = top_rgb * (1 - ramp) + bottom_rgb * ramp
    colors = np.repeat(colors, x1 - x0, axis=1).astype(np.uint8)

    gradient = Image.fromarray(colors, mode="RGB").convert("RGBA")
    mask = Image.new("L", (x1 - x0, height), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, x1 - x0 - 1, height - 1),
        radius=px(radius),
        fill=255,
    )
    gradient.putalpha(mask)

    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    layer.alpha_composite(gradient, (x0, y0))
    return layer


def build_icon() -> Image.Image:
    image = make_background()

    # Two rear windows fan out from behind the front window.
    back_left = rounded_card(
        CANVAS,
        (258, 298, 678, 684),
        100,
        (255, 247, 222, 150),
        angle=12.0,
        center=(466, 488),
        outline=(255, 255, 255, 58),
        outline_width=5,
    )
    back_right = rounded_card(
        CANVAS,
        (358, 300, 778, 686),
        100,
        (255, 250, 237, 232),
        angle=-11.0,
        center=(568, 492),
        outline=(255, 255, 255, 200),
        outline_width=4,
    )

    image.alpha_composite(back_left)
    image.alpha_composite(back_right)

    front_rect = (278, 308, 746, 732)
    front_shadow = rounded_card(
        CANVAS,
        front_rect,
        108,
        (26, 37, 30, 255),
        shadow=True,
    )
    image.alpha_composite(front_shadow)
    front = rounded_card(
        CANVAS,
        front_rect,
        108,
        (24, 35, 29, 255),
        outline=(255, 255, 255, 30),
        outline_width=5,
    )
    image.alpha_composite(front)

    # Draw translucent details on their own layer; ImageDraw does not blend
    # RGBA fills into an existing RGBA image, it overwrites them.
    chrome = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(chrome)
    # Browser chrome dots.
    for cx, color in (
        (335, (255, 213, 98, 255)),
        (379, (255, 148, 72, 255)),
        (423, (255, 244, 216, 255)),
    ):
        r = 10.5
        draw.ellipse(box(cx - r, 357 - r, cx + r, 357 + r), fill=color)

    # Thin browser header rule.
    draw.rounded_rectangle(box(334, 401, 690, 409), radius=4, fill=(255, 255, 255, 34))

    # Gold padlock = isolated login data inside each window.
    shackle_color = (255, 247, 228, 255)
    draw.arc(box(434, 418, 590, 574), start=180, end=360, fill=shackle_color, width=px(33))
    draw.rounded_rectangle(box(434, 496, 467, 560), radius=16.5, fill=shackle_color)
    draw.rounded_rectangle(box(557, 496, 590, 560), radius=16.5, fill=shackle_color)
    image.alpha_composite(chrome)

    lock_body = gradient_rounded_rect(
        CANVAS,
        (406, 523, 618, 675),
        47,
        (255, 225, 139),
        (255, 181, 62),
    )
    image.alpha_composite(lock_body)

    # Tiny highlight on the lock body and the keyhole sit above the gold.
    lock_detail = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    detail_draw = ImageDraw.Draw(lock_detail)
    detail_draw.rounded_rectangle(box(424, 539, 600, 546), radius=3.5, fill=(255, 255, 255, 66))
    detail_draw.ellipse(box(493, 566, 531, 604), fill=(24, 35, 29, 255))
    detail_draw.rounded_rectangle(box(504, 587, 520, 638), radius=8, fill=(24, 35, 29, 255))
    image.alpha_composite(lock_detail)

    return image.resize((OUTPUT_SIZE, OUTPUT_SIZE), Image.Resampling.LANCZOS).convert("RGB")


def main() -> None:
    icon = build_icon()

    app_icon_dir = ASSETS / "AppIcon.appiconset"
    app_icon_dir.mkdir(parents=True, exist_ok=True)
    icon.save(app_icon_dir / "AppIcon-1024.png", format="PNG", optimize=True)

    brand_dir = ASSETS / "BrandMark.imageset"
    brand_dir.mkdir(parents=True, exist_ok=True)
    for scale, name in ((1, "BrandMark.png"), (2, "BrandMark@2x.png"), (3, "BrandMark@3x.png")):
        size = 120 * scale
        mark = icon.resize((size, size), Image.Resampling.LANCZOS)
        mark.save(brand_dir / name, format="PNG", optimize=True)

    print(f"Icon written to {app_icon_dir / 'AppIcon-1024.png'} ({icon.size[0]}x{icon.size[1]}, {icon.mode})")


if __name__ == "__main__":
    main()
