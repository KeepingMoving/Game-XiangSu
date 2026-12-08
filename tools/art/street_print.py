"""Bake the street's posted notices, painted wall lettering and repeating mineral grain."""

import argparse
from functools import lru_cache
from pathlib import Path
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont


OUTPUT = Path(__file__).resolve().parents[2] / "像素/wu_village/art_review/materials"


def mineral_grain():
    """Periodic grain with broad patches of compacted dust and a few exposed grains."""
    rng = np.random.default_rng(226)
    y, x = np.mgrid[:256, :256] * (2 * np.pi / 256)
    field = 229 + 5 * np.cos(x + np.sin(2 * y)) + 4 * np.cos(3 * y - x)
    for freq, contrast in [(5, 4.5), (11, 3.0), (29, 2.0)]:
        field += contrast * np.sin(x * freq + 1.8 * np.cos(3 * y) + np.sin(y * (freq + 2)))
    field += rng.normal(0, 5.6, field.shape)
    fleck = rng.random(field.shape)
    field[fleck < .056] -= rng.uniform(10, 30, np.sum(fleck < .056))
    field[fleck > .96] += 14
    Image.fromarray(np.uint8(np.clip(field, 0, 255))).convert("RGB").save(OUTPUT / "mineral_grain.png")


def printed_art(font_path):
    rng = random.Random(52)

    @lru_cache
    def font(size):
        face = ImageFont.truetype(str(font_path), size)
        try:
            face.set_variation_by_axes([620])
        except OSError:
            pass
        return face

    board = Image.new("RGB", (576, 270), "#765c48")
    d = ImageDraw.Draw(board)
    for row in range(6):
        y = 8 + row * 48
        d.line((0, y, 576, y), fill="#584c43", width=2)
        for _ in range(55):
            x, v = rng.randrange(576), y + rng.randint(4, 43)
            d.line((x, v, x + rng.randint(4, 38), v), fill=rng.choice(["#7b614c", "#6a5547"]))
    d.rectangle((5, 4, 571, 54), fill="#803c31", outline="#bb8262", width=2)
    d.text((288, 27), "吴家村村规公示栏", font=font(36), fill="#eed8ae", anchor="mm", stroke_width=0)
    papers = [
        (15, 76, 132, 239, "#cfbb98", "村务登记", ["服务点办理", "离村前请登记"]),
        (143, 66, 329, 254, "#e5cfa7", "生存指南", ["外来人员须知", "遵守村规  凭票离村", "爱护庄稼  文明待客"]),
        (341, 74, 471, 235, "#dbcaad", "重要通知", ["末班车 18:00", "请提前购票"]),
        (479, 100, 563, 213, "#cbb9a7", "告示", ["村委服务点", "每人一票"]),
    ]
    for x, y, right, foot, color, title, lines in papers:
        d.rectangle((x + 2, y + 3, right + 2, foot + 4), fill="#51443c")
        d.polygon([(x, y + 1), (right - 1, y), (right, foot - 5), (right - 6, foot), (x + 1, foot)], fill=color)
        size = 27 if right - x > 160 else 16
        d.text(((x + right) // 2, y + 23), title, font=font(size), fill="#493b36", anchor="mm")
        d.rectangle((x + 10, y + 40, right - 10, y + 42), fill="#9d5a47")
        for n, line in enumerate(lines):
            d.text((x + 9, y + 53 + n * 21), line, font=font(11), fill="#68564c", anchor="lt")
        for n in range(5):
            yy = foot - 32 + n * 4
            d.line((x + 11, yy, right - rng.randint(14, 45), yy), fill="#ac967b")
        d.ellipse((right - 39, foot - 47, right - 10, foot - 18), outline="#a4594e", width=2)
        d.text((right - 24, foot - 34), "村", font=font(13), fill="#a4594e", anchor="mm")
        for edge in (x + 4, right - 5):
            d.rectangle((edge, y + 4, edge + 2, y + 6), fill="#534b43")
    pixels = np.asarray(board, dtype=np.int16)
    noise = np.random.default_rng(640).normal(0, 3.1, pixels.shape[:2])[..., None]
    Image.fromarray(np.uint8(np.clip(pixels + noise, 0, 255))).save(OUTPUT / "notice_print.png")

    mural = Image.new("RGBA", (576, 86))
    ink = ImageDraw.Draw(mural)
    ink.text((286, 42), "建设文明吴家村", font=font(64), fill=(123, 55, 43, 217), anchor="mm", stroke_width=1)
    data = np.asarray(mural).copy()
    damage = np.random.default_rng(51).random(data.shape[:2])
    data[..., 3][damage < .085] = 0
    data[..., 3][(damage >= .085) & (damage < .24)] //= 2
    Image.fromarray(data).save(OUTPUT / "wall_print.png")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--font", type=Path, required=True, help="Full OFL Noto Sans SC font for Chinese print")
    args = parser.parse_args()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    mineral_grain()
    printed_art(args.font)
