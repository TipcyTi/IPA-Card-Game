"""Generate the 1024pt app icon (monochrome card emblem)."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SIZE = 1024
INK = (10, 10, 11)
CARD = (21, 21, 24)
WHITE = (238, 238, 238)
GREY = (70, 70, 78)
FAINT = (120, 120, 128)

HERE = Path(__file__).resolve()
ROOT = HERE.parent.parent
OUT_ICON = ROOT / "Sources" / "App" / "Assets.xcassets" / "AppIcon.appiconset" / "Icon-1024.png"
OUT_MASTER = ROOT / "Design" / "icon-1024.png"

CARD_W = 360
CARD_H = 500
RADIUS = 44
PAD = 24


def card_layer(fill, outline, width):
    layer = Image.new("RGBA", (CARD_W + PAD * 2, CARD_H + PAD * 2), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle(
        [PAD, PAD, PAD + CARD_W, PAD + CARD_H],
        radius=RADIUS,
        fill=fill,
        outline=outline,
        width=width,
    )
    return layer


def paste_center(base, layer, dx=0, dy=0):
    x = (base.width - layer.width) // 2 + dx
    y = (base.height - layer.height) // 2 + dy
    base.paste(layer, (x, y), layer)


def load_font(size):
    candidates = [
        "C:/Windows/Fonts/msyh.ttc",
        "C:/Windows/Fonts/msyhbd.ttc",
        "C:/Windows/Fonts/simhei.ttf",
    ]
    for path in candidates:
        if Path(path).exists():
            try:
                return ImageFont.truetype(path, size)
            except OSError:
                continue
    return None


def main():
    canvas = Image.new("RGB", (SIZE, SIZE), INK)

    back = card_layer(None, (*GREY, 255), 8).rotate(-12, resample=Image.BICUBIC, expand=True)
    paste_center(canvas, back, dx=-62, dy=8)

    front = card_layer((*CARD, 255), (*WHITE, 255), 12)
    draw = ImageDraw.Draw(front)
    font = load_font(210)
    if font is not None:
        text = "悠"
        box = draw.textbbox((0, 0), text, font=font)
        tw = box[2] - box[0]
        th = box[3] - box[1]
        draw.text(
            (
                front.width / 2 - tw / 2 - box[0],
                front.height / 2 - th / 2 - box[1] - 26,
            ),
            text,
            font=font,
            fill=(*WHITE, 255),
        )
    else:
        cx = front.width / 2
        cy = front.height / 2
        draw.polygon(
            [(cx, cy - 90), (cx + 70, cy), (cx, cy + 90), (cx - 70, cy)],
            outline=(*WHITE, 255),
            width=10,
        )
    cx = front.width / 2
    cy = front.height / 2
    draw.rectangle([cx - 58, cy + 112, cx + 58, cy + 117], fill=(*FAINT, 255))

    front = front.rotate(8, resample=Image.BICUBIC, expand=True)
    paste_center(canvas, front, dx=54, dy=-10)

    canvas = canvas.convert("RGB")
    OUT_ICON.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(OUT_ICON, "PNG")
    canvas.save(OUT_MASTER, "PNG")
    print(f"icon -> {OUT_ICON} ({OUT_ICON.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
