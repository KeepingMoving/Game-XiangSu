"""Subset the variable Noto Sans SC file at weight 650. Verify every visible character."""
import argparse
import hashlib
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parents[2]/"像素/room404"
SOURCE = "a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da"
FONT = ROOT / "assets/sans.ttf"


def alphabet():
    chars = set()
    for path in ROOT.rglob("*"):
        if path.suffix in (".gd",".json",".tscn"):
            chars.update(path.read_text(encoding="utf-8"))
    return {ord(c) for c in chars if ord(c)>=32}


def verify():
    font = TTFont(FONT)
    missing = alphabet().difference(font.getBestCmap())
    if missing:
        raise ValueError("Missing glyphs " + "".join(map(chr,sorted(missing))))
    print("Room 404 glyph coverage OK",len(alphabet()),"characters",FONT.stat().st_size,"bytes")


def build(source):
    if hashlib.sha256(source.read_bytes()).hexdigest()!=SOURCE:
        raise ValueError("NotoSansSC source revision differs")
    font = TTFont(source, recalcTimestamp=False)
    keeper = subset.Subsetter()
    keeper.populate(unicodes=alphabet() | set(range(32,256)) | set(range(0xff01,0xffef)))
    keeper.subset(font)
    instantiateVariableFont(font, {"wght":650}, inplace=True)
    font.save(FONT)


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--source",type=Path)
    args = parser.parse_args()
    if args.source:
        build(args.source)
    verify()
