"""Daily work at B008, B010, B052 and the clothes line. Centimetres, Y up.
blender -b --factory-startup --python-exit-code 1 -P tools/bake_life_rounds.py -- SOURCE [--verify]
Pass a fresh folder to keep hand-edited BLENDs. --verify works read-only on an existing pair.
"""
from math import sin, cos, tau
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import bake_life_set as bake
from life_set.kit import Set, TIMBER, MILK, HONEY, BLUE, SCARLET, GREEN, GOLD, INK, TEAL


def envelopes(s):
    # Old village tin lunch box reused by the family. Raised blue rain lip and a sparrow.
    p = s.part("TinBox", "Patina")
    p.group = "FlutedEnamel"
    p.box(0, 0, 0, 56, 46, 17, BLUE[0])
    p.box(0, 0, 2, 54, 44, 16, TEAL)
    p.box(0, -5, 11, 45, 26, 2, "366863")
    for x in range(-19, 23, 4):
        p.box(x, -4, 12, 2.8, 20, 1, "408578")
    for side in [-1, 1]:
        for y in [-20, 19]:
            p.box(side*24, y, 10, 3, 3, 2, HONEY[3])
        p.box(side*25, 6, 10, 3, 20, 3, TEAL)
        for j in range(6):
            p.box(side*(27.5-j*5), 24+j*1.75, 2, 6.6, 4, 27, BLUE[2+j%2])
        p.box(side*18, -7, 13, 4, 5, 3, HONEY[4])
    p.box(0, 12, 11, 38, 7, 3, INK)
    p.box(0, 17, 13, 42, 3, 8, BLUE[2])
    p.group = "Sparrow"
    p.box(-2, -7, 13, 15, 8, 2, MILK[4])
    p.box(-4, -3, 13, 7, 9, 2, MILK[3], roll=.6)
    p.box(6, -4, 13, 7, 6, 2, MILK[3])
    p.box(7, -3, 14, 2, 2, 2, INK)
    p.box(11, -4, 13, 4, 2, 2, GOLD)
    p.box(-11, -5, 13, 7, 3, 2, MILK[4], roll=-.5)
    p.end()
    p = s.part("Envelope")
    p.group = "AirMail"
    p.box(0, 0, 0, 32, 19, 1, MILK[4])
    for side in [-1, 1]:
        for j in range(7):
            p.box(-14.6+j*4.8, side*8.3, .8, 2.3, 1, .65, BLUE[2] if j%2 else SCARLET[2])
        p.beam((0, -2, 1), (side*15, 7, 1), .78, HONEY[2])
    p.box(0, -1, 1, 5, 5, 2, SCARLET[2], roll=.6)
    p.box(0, -1, 2, 3, 3, 2, SCARLET[4])
    p.end()
    p = s.part("PostFlag")
    p.box(0, 13, 0, 3, 29, 3, TIMBER[3])
    p.box(6, 26, 0, 13, 10, 4, SCARLET[2])
    p.box(6, 26, 2, 4, 4, 1, MILK[3], roll=.8)
    p.box(0, 0, 0, 6, 6, 5, HONEY[4])
    p.end()


def lesson(s):
    p = s.part("Slate")
    p.group = "Slate"
    p.box(0, 0, 0, 83, 77, 5, TIMBER[0])
    p.box(0, 0, 2.8, 77, 71, 1, "2a4d47")
    for j in range(6):
        p.box(s.rng.randint(-17, 10), -24+j*8, 3.27, s.rng.randint(15, 40), .65, .18, "30544d")
    for side in (-1, 1):
        p.box(side*40, 0, 1.9, 4, 78, 6, TIMBER[3])
        p.box(0, side*37, 1.9, 82, 4, 6, TIMBER[4])
        p.box(side*35, 35*side, 5, 3, 3, 1, GOLD)
    p.group = "ChalkRail"
    p.box(0, -38, 6, 92, 3, 11, HONEY[1])
    p.box(21, -34, 6, 16, 4, 8, BLUE[1])
    p.box(21, -31, 6, 16, 2, 8, TIMBER[4])
    for i in range(3):
        p.box(-24+i*9, -35, 8, 7, 2.6, 2.6, (MILK[4], "e8bd96", "99d1ea")[i])
    p.group = "Easel"
    for side in (-1, 1):
        p.beam((side*35, -133, 0), (side*24, -37, 0), 5.5, TIMBER[2])
        p.beam((side*35, -130, -25), (side*27, -43, 0), 5.5, TIMBER[3])
        p.box(side*35, -132, -12, 7, 4, 31, TIMBER[1])
    p.box(0, -98, 0, 64, 4, 4, TIMBER[2])
    p.end()


def morning(s):
    p = s.part("StormLamp", "Patina")
    p.group = "Brass"
    for i, y in enumerate([3, 7, 31, 35, 39]):
        p.band(0, y, 0, (16,14,15,11,6)[i], 4, (BLUE[0],BLUE[1],HONEY[2],BLUE[1],BLUE[2])[i], steps=12)
    for side in (-1,1):
        p.box(side*14, 19, 0, 3.6, 30, 5, BLUE[2])
        p.beam((side*15, 29, 0), (side*9, 49, 0), 2, TIMBER[0])
        p.beam((side*9, 49, 0), (0, 52, 0), 2, TIMBER[0])
        p.box(side*14, 29, 3, 4, 4, 2, GOLD)
    p.band(0, 19.3, 0, 10.6, 20, "716856", steps=12)
    for j in range(6):
        p.box(11.2*sin(j*tau/6), 19.1, 11.2*cos(j*tau/6), 1.8, 21, 1.8, HONEY[2])
    p.band(0, 19.3, 0, 11.2, 2, HONEY[3], bore=9.6)
    p.end()
    p = s.part("Gingham")
    p.group = "Stitches"
    for i in range(11):
        tint = BLUE[2] if i%2 else BLUE[3]
        p.box((i-5)*8, -31, sin(i*1.1)*1.7, 8.2, 62, 2.7, tint)
        for y in [-8, -53]:
            p.box((i-5)*8, y, sin(i*1.1)*1.7+1.6, 8.1, 4.8, 1, MILK[3-i%2])
        p.box((i-5)*8, -60, sin(i*1.1)*1.7, 8.2, 3, 3.5, MILK[4])
    for i in range(5):
        u, v = 17*sin(tau*i/5), -30+15*cos(tau*i/5)
        p.box(u, v, 3.6, 9, 12, 1, MILK[4], roll=-tau*i/5)
    p.box(0, -30, 3.7, 8, 8, 1.4, HONEY[4], roll=.78)
    for x in [-33,29]:
        p.box(x, 1, 0, 6, 17, 8, TIMBER[3])
        p.box(x, 3, 4, 6, 3, 3, GOLD)
    p.end()
    p = s.part("TiedBag")
    p.group = "OiledPaper"
    p.box(0, 5, 0, 31, 10, 26, HONEY[4])
    p.box(0, 11, 0, 26, 5, 23, MILK[2])
    for j in (-1,1):
        p.box(j*11, 10, 0, 8, 8, 26, MILK[3], roll=.32*j)
    p.box(0, 7, 0, 3, 15, 28, SCARLET[3])
    p.box(0, 7, 0, 33, 15, 3, SCARLET[2])
    for side in [-1,1]:
        p.box(side*4, 18, 0, 9, 2.8, 3, SCARLET[4], roll=.52*side)
    p.end()


def scenery():
    s = Set("FromNeighbours", (0,0,0))
    envelopes(s)
    lesson(s)
    morning(s)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--")+1:]
    if "--verify" not in args and (Path(args[0])/"rounds.blend").exists():
        raise SystemExit("Choose a fresh source directory. The editable source exists.")
    bake.MODELS = {"rounds": (scenery, "TinBox", 2)}
    bake.DEST = bake.DEST.parent.parent / "residents"
    bake.main()
