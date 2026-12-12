"""Build the three-glyph title from the OFL Noto Serif SC variable font."""
import hashlib
from pathlib import Path
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

src = Path(sys.argv[1])
digest = "050080d9255a86808f2945bffac582b31ef32bc36411ce29563b4961670c66f9"
if hashlib.sha256(src.read_bytes()).hexdigest() != digest:
    raise ValueError("Expected Noto Serif SC variable 200–900")
font = TTFont(src, recalcTimestamp=False)
cutter = subset.Subsetter()
cutter.populate(text="吴家村")
cutter.subset(font)
instantiateVariableFont(font, {"wght": 900}, inplace=True)
font.save(Path(__file__).resolve().parents[1] / "像素/wu_village/arrival/woodcut.ttf")
