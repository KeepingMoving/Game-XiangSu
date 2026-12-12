"""Make the offline village font from the OFL Noto Sans SC source, using fonttools 4.59.2."""
import hashlib
import sys
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

root = Path(__file__).resolve().parents[1]
src = Path(sys.argv[1])
if hashlib.sha256(src.read_bytes()).hexdigest() != 'a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da':
    raise ValueError("Expected google/fonts NotoSansSC at a85815a42757630ce188fdad368c2dfc444d4773")
work = root / "像素/wu_village"
chars = set(range(32, 127))
for path in [*work.rglob('*.gd'), *work.rglob('*.json'), *work.rglob('*.tscn'),
             *root.glob('doc/design/wu-village-v2.4/吴家村*.md')]:
    chars.update(map(ord, path.read_text(encoding="utf8")))
font = TTFont(src, recalcTimestamp=False)
cutter = subset.Subsetter()
cutter.populate(unicodes=chars)
cutter.subset(font)
if "fvar" in font:
    instantiateVariableFont(font, {"wght": 550}, inplace=True)
font.save(work / "ui/village.ttf")
print(len(font.getBestCmap()), "mapped characters")
