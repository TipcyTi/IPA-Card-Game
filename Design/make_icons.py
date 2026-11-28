"""Generate the app icon for IPA Keyboard.

A dark gradient plate with the native keyboard drawn in white: three letter
rows plus a bottom row with shift, space bar and delete keys.
"""

from __future__ import annotations

import pathlib

from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent
SIZE = 1024


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def gradient(size: int) -> Image.Image:
    top = (26, 29, 38)
    bottom = (8, 9, 13)
    image = Image.new("RGB", (size, size), top)
    draw = ImageDraw.Draw(image)
    for y in range(size):
        t = y / (size - 1)
        color = tuple(int(round(lerp(top[i], bottom[i], t))) for i in range(3))
        draw.line([(0, y), (size, y)], fill=color)
    return image


def build() -> Image.Image:
    base = gradient(SIZE).convert("RGBA")

    glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    gdraw.ellipse([80, -300, 960, 540], fill=(92, 122, 255, 96))
    glow = glow.filter(ImageFilter.GaussianBlur(190))
    base.alpha_composite(glow)

    left, right = 96, 928
    inner = right - left
    gap = 14
    row_height = 88
    row_gap = 20
    top = 340
    radius = 16

    plate = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    pdraw = ImageDraw.Draw(plate)
    pdraw.rounded_rectangle(
        [left - 34, top - 34, right + 34, top + 4 * row_height + 3 * row_gap + 34],
        radius=96,
        fill=(255, 255, 255, 22),
        outline=(255, 255, 255, 64),
        width=5,
    )

    def letter_row(count: int, y: float) -> list[tuple[float, float]]:
        width = (inner - gap * (count - 1)) / count
        centers = []
        x = left
        for _ in range(count):
            pdraw.rounded_rectangle(
                [x, y, x + width, y + row_height], radius=radius, fill=(255, 255, 255, 214)
            )
            centers.append((x, width))
            x += width + gap
        return centers

    letter_row(10, top)
    third_y = top + (row_height + row_gap) * 1

    # Second and third rows are inset, like the real keyboard.
    def inset_row(count: int, y: float) -> None:
        width = (inner - gap * (count - 1)) / count
        inset = (inner - (width * count + gap * (count - 1))) / 2
        x = left + inset
        for _ in range(count):
            pdraw.rounded_rectangle(
                [x, y, x + width, y + row_height], radius=radius, fill=(255, 255, 255, 214)
            )
            x += width + gap

    inset_row(9, third_y)

    # Third row: shift + seven letters + delete.
    special = (inner - gap * 8) * 0.115
    letter = (inner - gap * 8 - special * 2) / 7
    x = left
    y = top + (row_height + row_gap) * 2
    pdraw.rounded_rectangle([x, y, x + special, y + row_height], radius=radius, fill=(255, 255, 255, 120))
    x += special + gap
    for _ in range(7):
        pdraw.rounded_rectangle([x, y, x + letter, y + row_height], radius=radius, fill=(255, 255, 255, 214))
        x += letter + gap
    x = right - special
    pdraw.rounded_rectangle([x, y, x + special, y + row_height], radius=radius, fill=(255, 255, 255, 120))

    # Bottom row: 123, globe, space, return.
    y = top + (row_height + row_gap) * 3
    small = special
    pdraw.rounded_rectangle([left, y, left + small, y + row_height], radius=radius, fill=(255, 255, 255, 150))
    x = left + small + gap
    pdraw.rounded_rectangle([x, y, x + small, y + row_height], radius=radius, fill=(255, 255, 255, 150))
    x += small + gap
    space_right = right - special - gap
    pdraw.rounded_rectangle([x, y, space_right, y + row_height], radius=radius, fill=(255, 255, 255, 240))
    pdraw.rounded_rectangle([right - special, y, right, y + row_height], radius=radius, fill=(255, 255, 255, 150))

    base.alpha_composite(plate)

    border = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    bdraw = ImageDraw.Draw(border)
    bdraw.rounded_rectangle([10, 10, SIZE - 11, SIZE - 11], radius=220, outline=(255, 255, 255, 24), width=3)
    base.alpha_composite(border)

    return base.convert("RGB")


def main() -> None:
    icon = build()
    icon.save(ROOT / "icon-1024.png", optimize=True)
    print("wrote", ROOT / "icon-1024.png", icon.size)


if __name__ == "__main__":
    main()
