"""Build the v4 local font with the original project's licensed font source."""
from pathlib import Path
import sys
import typeface
from fontTools.ttLib import TTFont

base = Path(__file__).resolve().parents[2]/"room404-zaohua"
typeface.FONT = base/"room404/assets/sans.ttf"
def points():
    chars = set()
    for folder in ("scripts","autoload","scenes","data","room404"):
        for path in (base/folder).rglob("*"):
            if path.suffix in (".gd",".tscn",".json") and "test" not in path.name:
                chars.update(path.read_text(encoding="utf8"))
    return {ord(c) for c in chars if ord(c)>=32}
typeface.alphabet = points
if len(sys.argv)>1:
    typeface.build(Path(sys.argv[1]))
missing = points()-TTFont(typeface.FONT).getBestCmap().keys()
if missing:
    print("Unmapped symbols", "".join(chr(c) for c in sorted(missing)))
    assert not any(0x3400 <= c <= 0x9fff for c in missing)
print("Chinese glyph coverage verified",len(points()))
