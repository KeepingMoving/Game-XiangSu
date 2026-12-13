"""Twenty-two original silhouettes in PDF v7 order. Props are separate from their owners."""
from typing import NamedTuple

from .geometry import BRASS, CREAM, INK, LEATHER, RED, Part, pivot, shade
from .costume import clothing, flower, star


class Role(NamedTuple):
    key: str
    scale: float
    width: int
    skin: str
    hair: str
    cut: str
    coat: str
    trim: str
    trousers: str
    detail: str
    hat: str = ""
    glasses: bool = False


ROLES = [
    # key, stature, chest cm, skin, hair, cut, cloth, trim, trousers, accessory, headwear, glasses
    Role("visitor",    1.00, 42, "efa771", "30262b", "crop",    "a69a8a", "716153", "333644", "satchel"),
    Role("youfu",      1.00, 48, "e99a66", "eee4cd", "silver",  "f6eee0", "c0b5a8", "353646", "vest", "", True),
    Role("jianguo",    1.03, 47, "c87d50", "4d3931", "temple",  "546985", "d6d2b5", "4b443c", "towel", "straw"),
    Role("guilan",      .93, 43, "e9a77d", "a09894", "bun",     "87516c", "e0bb8d", "43394a", "quilt", "", True),
    Role("xiumei",      .97, 46, "efa475", "382a2c", "bun",     "ab434f", "87a4ac", "463738", "flowers"),
    Role("chuncheng",  1.01, 48, "d68a58", "393639", "temple",  "577568", "b4793e", "433e39", "abacus", "flat", True),
    Role("manman",     1.04, 42, "dd8d62", "352b2f", "crop",    "668094", "ecb263", "2e4253", "ticket", "driver"),
    Role("xiaoman",     .91, 38, "ffb688", "443036", "pairs",   "e8ac39", "d34a3a", "48526c", "bow"),
    Role("chuansheng", 1.01, 41, "d98a56", "31272d", "crop",    "376552", "c69d5c", "334637", "post", "post"),
    Role("dachuan",    1.03, 45, "ce8963", "77757a", "temple",  "345067", "d67539", "283745", "float", "flat"),
    Role("shuangxi",   1.00, 44, "d9854f", "3d3136", "tail",    "337581", "f1e1b2", "383946", "soup", "band"),
    Role("lanzhou",     .96, 42, "efa885", "5a4846", "opera",   "962e49", "e6b45a", "4f3043", "peony"),
    Role("ouhua",       .94, 39, "ffbc92", "4d3137", "braids",  "e88382", "a2bf93", "5c4b59", "lotus", "wrap"),
    Role("shitou",     1.04, 51, "ba7047", "382c2d", "crop",    "c7b597", "577175", "34343f", "flour", "band"),
    Role("qingzhi",     .99, 40, "efac7b", "373238", "tail",    "779969", "eddb9d", "414d47", "bamboo", "", True),
    Role("xiangshang", 1.03, 48, "b8704c", "4c3d36", "temple",  "414c5a", "e49e3b", "333640", "stripe", "helmet"),
    Role("xiaodeng",    .92, 39, "f7ad76", "43333c", "bob",     "415382", "f2ba56", "36324e", "stars", "knit"),
    Role("wangyue",     .99, 41, "f5b184", "332737", "bun",     "324964", "b93144", "2a384e", "station", "station"),
    Role("youyu",      1.00, 47, "d48756", "533929", "temple",  "ab754a", "eec674", "51403b", "keys", "driver"),
    Role("qing",        .98, 39, "f8b98c", "3d2931", "bob",     "e5dac3", "597e88", "433946", "book", "", True),
    Role("xiang",      1.01, 44, "ce8154", "776961", "silver",  "636849", "d89b47", "43463a", "bell", "flat"),
    Role("changshun",  1.00, 49, "db9163", "9d9994", "temple",  "364d6a", "768397", "353646", "pen", "", True),
]


def hat(part, role):
    b, kind, trim = part.box, role.hat, role.trim
    part.group = "Headwear"
    if kind == "straw":
        # Stepped squares form a woven, octagonal silhouette with a dark underside.
        for i, (diameter, y, depth) in enumerate([(91, 33, 3), (82, 36, 3), (71, 39, 3),
                                                   (55, 42, 3), (46, 46, 5), (38, 50, 4), (30, 53, 3)]):
            w = diameter / 2
            for j in range(-4, 5):
                length = diameter - max(abs(j)-1, 0) * w / 3.7
                z = j * diameter / 9
                b(0, y, z, length, depth, diameter / 9, ("c4853c", "dea04d", "e9b258")[(j+i) % 3])
                if j % 2 == 0:
                    for x in (-.39, .16):
                        b(x * length, y + depth / 2, z, 4, .8, diameter / 9, "f1c06d")
        for s in (-1, 1):
            b(s * 21, 30, 3, 2, 8, 2, LEATHER)
            b(s * 22, 20, 8, 1.8, 20, 2, LEATHER, pitch=-.25)
    elif kind in ("driver", "station", "post", "flat"):
        colour = {"driver": "514549", "post": "285246", "station": "2c3b56", "flat": "615550"}[kind]
        b(0, 37, 0, 47, 8, 43, colour)
        b(0, 42, -1, 45, 5, 42, shade(colour, 11))
        b(0, 45, -2, 39, 3, 34, shade(colour, 16))
        b(0, 34, -23, 42, 2.6, 13, shade(colour, -16))
        b(0, 34.5, -30, 31, 2, 3, shade(colour, -10))
        if kind != "flat":
            b(0, 37, -21.5, 46, 2.5, 2, trim)
            b(0, 39, -23, 5, 5, 2, BRASS)
            b(0, 39, -24, 2, 2, 1, CREAM)
    elif kind == "helmet":
        for y, w, d in [(32, 55, 53), (35, 48, 46), (39, 46, 44), (43, 42, 40), (47, 34, 31)]:
            b(0, y, 0, w, 4, d, shade(trim, (y-38)*2))
        b(0, 49, 0, 5, 2, 28, "edd480")
        b(0, 38, -23, 16, 14, 6, INK)
        b(0, 38, -26, 11, 10, 3, "acb5a6")
        b(0, 38, -28, 8, 7, 2, "ffeda3")
        b(-1, 39, -29, 4, 4, 1, "fffbe6")
    elif kind in ("band", "wrap"):
        cloth = CREAM if kind == "band" else "f7b7a3"
        b(0, 34, 0, 48, 6, 45, cloth)
        b(0, 37, -13, 44, 1.5, 18, shade(cloth, -24))
        b(15, 34, 23, 8, 8, 9, shade(cloth, -10))
        b(19, 28, 23, 8, 16, 5, cloth, roll=.41)
        if kind == "wrap":
            b(0, 40, 0, 46, 9, 43, cloth)
            b(0, 45, 0, 37, 3, 41, shade(cloth, 12))
            flower(part, 11, 36, -22.8, 3, RED)
    elif kind == "knit":
        for y, w in ((34, 49), (40, 46), (45, 41), (48, 34)):
            b(0, y, 1, w, 6, w-2, shade("b35143", y-40))
        for u in range(-5, 6):
            b(u*4, 34, -22.6, 2.5, 6, 1.5, "d46b4d")
        b(0, 54, 3, 13, 9, 13, BRASS)
        b(0, 59, 3, 9, 3, 9, CREAM)
        star(part, -14, 35, -24, 2.5)


def hair(part, role):
    b, colour, shape = part.box, role.hair, role.cut
    light, mid, dark = shade(colour, 17), shade(colour, 8), shade(colour, -11)
    part.group = "Hair"
    b(0, 31, 10, 44, 20, 21, colour)
    b(0, 20, 16, 42, 14, 10, dark)
    b(0, 10, 17, 37, 7, 8.4, dark)
    for j, h in enumerate((12, 16, 15, 18, 20, 21, 16)):
        b(-18+j*6, 22-h/4, 21.1, 6, h, 1.4, (dark, colour, dark, mid, colour)[j % 5])
    if shape in ("silver", "temple"):
        b(0, 36, 4, 44, 8, 32, colour)
        b(-4, 41, 4, 33, 3, 25, mid)
        for side in (-1, 1):
            b(side*19, 31, -7.8, 8, 14, 22, mid)
            b(side*21, 23, -12, 4, 9, 9, light)
            b(side*15.4, 37, -13, 9, 7, 12, colour)
            b(side*18, 32, -18, 6, 7, 4, light)
        if shape == "silver":
            b(-4, 39, -14, 32, 4, 11, mid)
            b(-4, 41.5, -10, 22, 3, 9, light)
            b(8, 36, -18, 8, 5, 5, colour)
    else:
        b(0, 35, 0, 44.5, 11, 42, colour)
        b(-2, 41, 1, 39, 5, 36, mid)
        b(-5, 44, 3, 26, 2, 28, colour)
        for s in (-1, 1):
            b(s*20.8, 28, 0, 4.6, 14, 35, colour)
            b(s*20.4, 20, -12, 4.4, 9, 8, dark)
            b(s*21, 31, -9, 5.2, 6, 11, mid)
        fringe = {
            "crop": (9, 8, 6, 4, 5, 9, 13), "tail": (14, 10, 7, 4, 9, 10, 15),
            "bob": (13, 10, 11, 9, 12, 11, 13), "opera": (12, 10, 9, 12, 8, 10, 12),
        }.get(shape, (11, 7, 5, 7, 5, 9, 12))
        for i, h in enumerate(fringe):
            b(-18 + i*6, 39-h/2, -19, 6, h, 5.1, (colour, mid, colour, colour)[i % 4])
        b(9, 39.5, -20, 12, 2, 3.5, light)
        b(-14, 40, 16, 8, 3, 10, light)
    part.group = "Hairpins"
    if shape in ("bun", "opera", "pairs"):
        for s in ((-1, 1) if shape == "pairs" else (0,)):
            x, y, z = (s*20, 40, 9) if s else (0, 43 if shape == "opera" else 33, 24)
            b(x, y, z, 19, 19, 17, dark)
            b(x, y+1, z, 22, 13, 19, colour)
            b(x, y+8, z, 14, 6, 15, mid)
            b(x-2, y+6, z+9.5, 11, 3, 1.6, light)
            b(x, y-4, z, 23, 3, 20, "cc4c3b" if s else role.trim)
        if shape == "opera":
            for s in (-1, 1):
                flower(part, s*19, 37, -20, 4.5, "e45368")
                b(s*23, 23, -17, 1.4, 20, 2, BRASS)
                b(s*23, 13, -17, 3, 5, 3, CREAM)
            star(part, 0, 39, -22, 3)
        elif not s:
            b(2, 36, 25, 32, 2, 2, BRASS, roll=.28)
            b(17, 40, 25, 5, 5, 5, "b54541")
    elif shape == "bob":
        for s in (-1, 1):
            b(s*21, 16, 3, 5, 24, 30, colour)
            b(s*22, 4, 6, 6, 6, 22, mid)
        b(0, 8, 17, 42, 16, 10, colour)
        b(-20, 27, -15, 7, 3, 3, role.trim)
    elif shape in ("tail", "braids"):
        for s in ((-1, 1) if shape == "braids" else (0,)):
            x = 17*s
            b(x, 22, 22, 12, 6, 11, role.trim)
            for k in range(7):
                b(x+(-1)**k*1.3, 17-k*4.8, 24, 11-k*.4, 6, 10, (mid, dark)[k % 2])
            b(x, -11, 24, 11, 4, 11, role.trim)


def face(chest, role, index):
    part = Part("Head", chest, (0, 54, -1.0))
    b, skin = part.box, role.skin
    b(0, 20, 0, 39, 36, 36, skin)
    b(0, 10.5, -2, 40, 15, 33.5, shade(skin, 7))
    b(0, 2, -2, 34, 4, 32, shade(skin, -11))
    b(0, 11.5, -19.5, 5, 4, 4, shade(skin, -19))
    b(-.5, 13, -21, 4, 2, 2, shade(skin, -2))
    for s in (-1, 1):
        b(20.5*s, 15, 0, 5, 9, 8, shade(skin, -8))
        b(23*s, 15, 0, 1, 5, 4, shade(skin, -32))
        b(14*s, 12, -19, 6, 2.4, 1.2, ("d87e64", "dd7754", "cd7354")[index % 3])
    hair(part, role)
    hat(part, role)
    part.group = "Expression"
    eyes = Part("Eyes", part, (0, 17.5, -19))
    for s in (-1, 1):
        x = (8.7 + index % 3 * .5) * s
        brow = "ebe6d4" if index == 1 else role.hair
        b(x, 24.5, -19.2, 9.5, 3.3 if index in (1, 2, 13, 21) else 2.2, 2.5, brow,
          roll=s * (-.12 if index in (1, 4, 8, 19) else .06))
        if index == 1:
            eyes.box(x, .5, -1, 6, 1.7, 2, INK)
            eyes.box(x+3.2*s, -.5, -1, 1.9, 2.3, 2, INK)
        else:
            eyes.box(x, 0, -.15, 5.4, 6, 1.5, "fff0d2")
            eyes.box(x-.5, 0, -1.1, 4.6, 6.6, 1.7, "321e22")
            eyes.box(x-1.4, 1.7, -2, 1.9, 2.1, 1.1, "fffadb")
        if role.glasses:
            rim = "866956" if index in (1, 3) else "3f2e2c"
            for sign in (-1, 1):
                b(x, 17.4+sign*4.8, -22.1, 14, 1.18, 1.1, rim)
                b(x+sign*6.5, 17.4, -22.1, 1.2, 9, 1.1, rim)
            b(18*s, 19, -13, 1.4, 1.2, 18, rim)
            b(16.7*s, 19, -22.1, 3, 1.2, 1.1, rim)
            b(x-4, 20.9, -22.2, 2.7, 1.5, 1.2, CREAM)
    if role.glasses:
        b(0, 19, -22.1, 7, 1.35, 1.3, rim)
    if index in (2, 5, 9, 15, 18, 21):
        moustache = "84736b" if index == 2 else role.hair
        for s in (-1, 1):
            b(s*4, 9.2, -20, 8, 3.6, 4, moustache)
            b(s*8, 8, -20, 3.2, 4, 3.8, moustache)
        if index in (5, 21):
            b(0, 1, -17, 10, 6, 6, moustache)
            b(-1, -2, -17, 6, 3, 5, shade(moustache, 17))
    mouth = Part("Mouth", part, (0, 6.5, -19.6))
    if index in (1, 4, 7, 11, 16):
        mouth.box(0, 0, 0, 9, 3.5, 1.8, "72322b")
        mouth.box(0, -.6, -1.1, 6, 1.4, .6, "e96961")
        for s in (-1, 1):
            mouth.box(s*5, 1.7, 0, 2.3, 2.3, 1.6, "72322b")
    else:
        mouth.box(0, -.4, 0, 8, 1.8, 1.8, "80352c")
        mouth.box(4, .7, 0, 2, 1.9, 1.5, "80352c")
    mouth.end()
    eyes.end()
    part.end()


def arm(chest, role, s, suffix):
    skin, coat = role.skin, role.coat
    upper = Part("UpperArm"+suffix, chest, (s*(role.width/2+7), 43, 0))
    b = upper.box
    if role.detail == "vest":
        b(0, -9, 0, 14, 30, 18, skin)
        b(0, -20, 0, 14.3, 7, 18.4, shade(skin, -7))
        b(-4*s, 2, 0, 7, 10, 20, coat)
    else:
        b(0, -6, 0, 16, 25, 22, coat)
        b(0, 6, 0, 13, 3, 19, shade(coat, 10))
        b(0, -17, 0, 16.5, 6, 22.4, shade(coat, -32))
        b(0, -13, 0, 16.8, 4, 22.7, shade(coat, -16))
        b(0, -23, 0, 13.8, 10, 16, shade(skin, -9))
        if role.detail in ("towel", "flowers", "post", "ticket", "stripe", "float"):
            b(0, -18, 0, 17, 3, 22.6, role.trim)
    upper.end()
    lower = Part("Elbow"+suffix, upper, (0, -28, 0))
    lower.box(0, -7, 0, 13.5, 23, 15, skin)
    lower.box(0, -17, 0, 12.6, 11, 14, shade(skin, 6))
    if role.detail in ("peony", "quilt", "pen", "book", "stripe", "float", "station", "keys", "stars"):
        lower.box(0, -6, 0, 15, 24, 18, shade(coat, -7))
        lower.box(0, -16, 0, 15.6, 5, 18.3, role.trim)
    elif role.detail in ("satchel", "post", "bell") and s == -1:
        lower.box(0, -17, 0, 14, 4.4, 15, "593831")
        lower.box(-7, -17, 0, 2, 6, 7, BRASS)
        lower.box(-8, -17, 0, 1.4, 4, 5, CREAM)
    lower.end()
    hand = Part("Hand"+suffix, lower, (0, -28, 0))
    hand.box(0, 0, 0, 13.5, 13.6, 15.2, skin)
    hand.box(0, -5, -.5, 13, 5, 14, shade(skin, -8))
    hand.box(-4*s, 1, -7, 6.2, 8, 4.5, shade(skin, 13))
    hand.box(-s, -7, 2, 9.5, 1.5, 7, shade(skin, -4))
    hand.end()


def leg(root, role, s, suffix):
    fabric = role.trousers
    thigh = Part("Thigh"+suffix, root, (s*11, 73, 0))
    thigh.box(0, -12, 0, 19.6, 34, 23, fabric)
    thigh.box(0, -27, 0, 19, 12, 22, shade(fabric, -4))
    thigh.box(9.8*s, -10, 1, 1, 13, 17, shade(fabric, 8))
    thigh.box(7*s, -20, -11.5, 5, 3.5, .8, shade(fabric, 7))
    thigh.end()
    shin = Part("Knee"+suffix, thigh, (0, -30.5, 0))
    shin.box(0, -12.5, 0, 18, 31, 21, shade(fabric, 3))
    shin.box(0, -23, 0, 18.8, 7, 21.7, shade(fabric, 18))
    shin.box(0, -27, 0, 16.5, 6, 18, "c8b59a" if role.detail == "towel" else shade(fabric, -9))
    if role.detail == "stripe":
        shin.box(0, -18, 0, 19, 4, 22, BRASS)
    shin.end()
    shoe = Part("Foot"+suffix, shin, (0, -30.5, 0))
    leather = "54382e" if role.detail in ("satchel", "towel", "abacus") else "332a2b"
    shoe.box(0, -3, 0, 18, 12, 20, leather)
    shoe.box(0, -6, -11, 18.5, 8, 16, shade(leather, 5))
    shoe.box(0, -6.5, -19, 15.8, 6, 4, shade(leather, 15))
    shoe.box(0, -10.5, -5.5, 19, 3, 31, shade(leather, -11))
    shoe.box(0, -2, -12, 12, 2, 3, shade(leather, 20))
    if role.detail == "stars":
        shoe.box(0, -8, -5, 19.2, 2, 31.5, "f5d978")
        star(shoe, 0, -4, -21, 1.8)
    shoe.end()


def person(index):
    role = ROLES[index]
    root = pivot("Rig", None, (0, 0, 0))
    root.scale = (role.scale,) * 3
    chest = Part("Chest", root, (0, 73, 0))
    clothing(chest, role)
    chest.end()
    face(chest, role, index)
    for side, suffix in ((-1, "L"), (1, "R")):
        arm(chest, role, side, suffix)
        leg(root, role, side, suffix)
