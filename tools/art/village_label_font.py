"""Build the small OFL fallback used by the production village's Chinese labels."""
import argparse
from pathlib import Path
import re

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--font", type=Path, required=True)
    args = parser.parse_args()
    game = Path(__file__).resolve().parents[2] / "像素/wu_village"
    old_font = TTFont(game/"ui/wu_village_sans.ttf")
    needed = set()
    for file in sorted(game.rglob("*")):
        if file.suffix not in {".gd", ".tscn"} or "tests" in file.parts or file.name.startswith("test_"):
            continue
        for literal in re.findall(r'"([^"\n]*)"', file.read_text(encoding="utf-8")):
            needed.update(ord(char) for char in literal if ord(char) >= 0x3000)
    extras = needed.difference(old_font.getBestCmap())
    font = TTFont(args.font, recalcTimestamp=False)
    if extras.difference(font.getBestCmap()):
        raise ValueError("The source typeface is missing one or more required glyphs")
    chars = subset.Subsetter()
    chars.populate(unicodes=extras)
    chars.subset(font)
    font = instantiateVariableFont(font, {"wght": 540}, inplace=True)
    names = {1: "Wu Village Labels", 2: "Regular", 3: "WuVillageLabels-0.7",
             4: "Wu Village Labels", 6: "WuVillageLabels", 16: "Wu Village Labels", 17: "Regular"}
    for record in font["name"].names:
        if record.nameID in names:
            record.string = names[record.nameID]
    font.save(game/"production/village_labels.ttf")
    print(f"Production font covers {len(extras)} additional characters")


if __name__ == "__main__":
    main()
