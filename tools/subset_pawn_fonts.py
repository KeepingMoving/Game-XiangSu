"""Build redistributable Noto subsets for the expedition's Chinese interface."""
import argparse
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont


def build_font(source, target, text, weight):
    font = TTFont(source, recalcTimestamp=False)
    cutter = subset.Subsetter()
    cutter.populate(text=text)
    cutter.subset(font)
    if "fvar" in font:
        font = instantiateVariableFont(font, {"wght": weight}, inplace=True)
    target.parent.mkdir(parents=True, exist_ok=True)
    font.save(target)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sans", type=Path)
    parser.add_argument("serif", type=Path)
    args = parser.parse_args()
    pawn = Path(__file__).resolve().parents[1] / "像素" / "pawn"
    text = "".join(chr(i) for i in range(32, 127))
    text += "←↑→↓·％／｜《》，。：；？！「」甲乙丙丁壹贰叁肆两"
    for script in sorted(pawn.rglob("*.gd")):
        text += script.read_text(encoding="utf-8")
    build_font(args.sans, pawn / "ui/type/interface.ttf", text, 550)
    build_font(args.serif, pawn / "ui/type/title.ttf", text, 720)


if __name__ == "__main__":
    main()
