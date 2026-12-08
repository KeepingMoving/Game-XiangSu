"""Prepare the game's cover, paper grain and individual spot illustrations from ImageGen originals."""
import argparse
from pathlib import Path

from PIL import Image, ImageOps

ILLUSTRATIONS = ("ticket", "bottles", "book", "basket", "bell", "tree")


def prepare_art(source: Path, output: Path) -> None:
    output.mkdir(parents=True, exist_ok=True)
    with Image.open(source / "cover.png") as cover:
        cover.convert("RGB").save(output / "cover.webp", quality=88, method=6)
    with Image.open(source / "paper.png") as stock:
        tile = ImageOps.fit(stock.convert("RGB"), (128, 128), method=Image.Resampling.LANCZOS)
        paper = Image.new("RGB", (256, 256))
        paper.paste(tile, (0, 0))
        paper.paste(ImageOps.mirror(tile), (128, 0))
        paper.paste(ImageOps.flip(tile), (0, 128))
        paper.paste(ImageOps.flip(ImageOps.mirror(tile)), (128, 128))
        paper.save(output / "paper.webp", quality=92, method=6)
    with Image.open(source / "illustrations.png") as sheet:
        sheet = sheet.convert("RGBA")
        for index, name in enumerate(ILLUSTRATIONS):
            column, row = index % 3, index // 3
            cell = sheet.crop((column * sheet.width // 3, row * sheet.height // 2,
                              (column + 1) * sheet.width // 3, (row + 1) * sheet.height // 2))
            bounds = cell.getchannel("A").point(lambda a: 255 if a > 128 else 0).getbbox()
            if not bounds:
                raise ValueError(f"Missing illustration: {name}")
            cut = cell.crop(bounds)
            cut.thumbnail((220, 192), Image.Resampling.LANCZOS)
            canvas = Image.new("RGBA", (232, 204))
            canvas.paste(cut, ((232 - cut.width) // 2, (204 - cut.height) // 2))
            canvas.save(output / f"{name}.webp", quality=93, method=6)


def prepare_type(source: Path, output: Path) -> None:
    from fontTools import subset
    from fontTools.ttLib import TTFont
    from fontTools.varLib.instancer import instantiateVariableFont

    with TTFont(source, recalcTimestamp=False) as font:
        glyphs = subset.Subsetter()
        glyphs.populate(text="吴家村生存指南")
        glyphs.subset(font)
        instantiateVariableFont(font, {"wght": 780}, inplace=True)
        names = {1: "Wu Village Cover", 2: "Bold", 3: "Wu Village Cover Bold",
                 4: "Wu Village Cover Bold", 6: "WuVillageCover-Bold",
                 16: "Wu Village Cover", 17: "Bold"}
        for record in font["name"].names:
            if record.nameID in names:
                record.string = names[record.nameID].encode(record.getEncoding())
        font.save(output / "cover_type.ttf")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Directory with cover.png, paper.png and illustrations.png")
    parser.add_argument("output", type=Path, help="Godot field_guide resource directory")
    parser.add_argument("--font-only", action="store_true", help="Build only the seven title glyphs")
    args = parser.parse_args()
    if not args.font_only:
        prepare_art(args.source, args.output)
    prepare_type(args.source / "NotoSerifSC.ttf", args.output)
