"""Paint the hall inscriptions and public notices from an OFL Noto Sans SC font."""
import argparse
from pathlib import Path
import random

from PIL import Image, ImageDraw, ImageFont


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--font", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    signs = [
        ("hall_plaque", (480, 108), "吴 氏 祠 堂", "", "#3b3730", "#d1af7b", "#8a6c51"),
        ("hall_register", (300, 128), "来 访 登 记", "祠门修缮 · 请在门前留步", "#cbb893", "#604337", "#9c7860"),
        ("square_notice", (256, 112), "切磋请先备案", "吴家村 · 村务公示", "#bda987", "#784a40", "#8e7359"),
        ("kennel_tag", (176, 64), "大黄的家", "", "#8a6b4c", "#efd6a6", "#b0976d"),
    ]
    rng = random.Random(8341)
    for name, (w, h), title, caption, base, ink, rim in signs:
        img = Image.new("RGB", (w, h), base)
        draw = ImageDraw.Draw(img)
        for _ in range(w*h//24):
            x, y = rng.randrange(w), rng.randrange(h)
            delta = rng.choice((-7, -4, 3, 5))
            tone = tuple(max(0, min(255, c+delta)) for c in img.getpixel((x,y)))
            draw.line((x, y, x+rng.randrange(1,11), y), fill=tone, width=1)
        for margin in (3, 7):
            draw.rectangle((margin, margin, w-margin-1, h-margin-1), outline=rim)
        font = ImageFont.truetype(str(args.font), int(h*(.49 if caption else .61)))
        draw.text((w//2, h*(.39 if caption else .48)), title, font=font, fill=ink, anchor="mm",
                  stroke_width=1 if name=="hall_plaque" else 0, stroke_fill=ink)
        if caption:
            font = ImageFont.truetype(str(args.font), int(h*.18))
            draw.text((w//2, h*.78), caption, font=font, fill=ink, anchor="mm")
        img.save(args.output/(name+".png"))


if __name__ == "__main__":
    main()
