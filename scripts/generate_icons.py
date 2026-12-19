"""Generates 4x-supersampled minimal DUO brand icons for Android (mipmap-*), Windows (.ico), and Web."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "branding"
OUT.mkdir(parents=True, exist_ok=True)


def render_duo_icon(size: int = 1024) -> Image.Image:
    scale = 2
    s = size * scale
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Deep OLED squircle background (#0B0B10) with subtle white hairline rim
    pad = int(s * 0.03)
    radius = int(s * 0.24)
    draw.rounded_rectangle(
        [pad, pad, s - pad, s - pad],
        radius=radius,
        fill=(13, 13, 19, 255),
        outline=(255, 255, 255, 24),
        width=max(2, int(s * 0.01)),
    )

    # Ring A (left — vibrant coral-rose #FF5E7E)
    stroke = int(s * 0.072)
    r = int(s * 0.20)
    cy = s // 2
    cx_a = int(s * 0.395)
    cx_b = int(s * 0.605)

    draw.ellipse([cx_a - r, cy - r, cx_a + r, cy + r], outline=(255, 94, 126, 255), width=stroke)
    # Ring B (right — warm peach-violet #FF8A65)
    draw.ellipse([cx_b - r, cy - r, cx_b + r, cy + r], outline=(255, 138, 101, 255), width=stroke)

    # Subtle luminous private center dot
    dot_r = int(s * 0.032)
    draw.ellipse([s // 2 - dot_r, cy - dot_r, s // 2 + dot_r, cy + dot_r], fill=(255, 255, 255, 240))

    return img.resize((size, size), Image.Resampling.LANCZOS)


if __name__ == "__main__":
    master = render_duo_icon(1024)
    master.save(OUT / "duo_icon.png")

    # Windows multi-resolution .ico
    master.save(
        OUT / "duo_icon.ico",
        format="ICO",
        sizes=[(256, 256), (128, 128), (64, 64), (48, 48), (32, 32), (16, 16)],
    )

    # Android mipmap launcher icons
    for name, px in [
        ("mipmap-mdpi", 48),
        ("mipmap-hdpi", 72),
        ("mipmap-xhdpi", 96),
        ("mipmap-xxhdpi", 144),
        ("mipmap-xxxhdpi", 192),
    ]:
        master.resize((px, px), Image.Resampling.LANCZOS).save(OUT / f"{name}.png")

    print("Generated DUO branding icons in:", OUT)
