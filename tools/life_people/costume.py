from .geometry import BRASS, CREAM, INK, LEATHER, RED, Part, shade


def flower(part, x, y, z, size, colour, middle=BRASS):
    for u, v in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        part.box(x + u * size, y + v * size, z, size, size, 1.05, colour)
    part.box(x, y, z, size, size, 1.08, middle)


def star(part, x, y, z, size):
    part.box(x, y, z, size, size * 4.0, .6, BRASS)
    part.box(x, y, z - .05, size * 3.1, size, .7, CREAM)


def satchel(chest, post):
    strap, bag_colour = ("5a4f30", "52613b") if post else ("555633", "696f3c")
    chest.group = "Crossbody strap"
    b = chest.box
    # The traveller's left hip stays on screen left when seen from behind.
    for j in range(12):
        x, y = 15-j*2.95, 50-j*3.4
        b(x, y, 15.9, 7, 4.6, 2.4, strap)
        b(x+2.8, y, 17, 1.5, 4.5, .75, shade(strap, 14))
        b(x, y, -16.6, 7, 4.6, 2.7, strap)
    b(15, 50, 0, 7, 3.1, 34, strap)
    b(6, 40, 17, 8.5, 5, 2, "c19c5d")
    b(6, 40, 18, 5.4, 2.8, 1, strap)
    bag = Part("Satchel", chest, (-15, 21, 16.8))
    b = bag.box
    b(0, -12, 5, 33, 26, 13.6, shade(bag_colour, -18))
    b(0, -12, 7, 30, 25, 13, bag_colour)
    b(0, -24, 8, 28, 4, 11, shade(bag_colour, -13))
    for s in (-1, 1):
        b(15*s, -10, 9, 3.5, 20, 10, shade(bag_colour, -8))
        b(13*s, -13, 14, 1, 19, 1.6, shade(bag_colour, 12))
    b(0, -6, 12, 32, 13, 6, shade(bag_colour, 14))
    b(0, -12.5, 12.8, 28, 2, 6, shade(bag_colour, 1))
    b(0, -15, 16, 5.5, 9, 1.7, "69492b")
    b(0, -12.5, 17.1, 7.1, 4, 1.4, "c09956")
    b(0, -11.3, 18, 4.2, 1, .7, "f3c16b")
    if post:
        b(-7, -6, 15.2, 11, 7, 1.3, CREAM)
        b(-3, -5, 16, 2.4, 3, .7, RED)
        b(-8, -7, 16, 6, 1, .7, LEATHER)
        b(4, 2, 5, 16, 6, 3, CREAM)
        b(5, 4, 7, 12, 3, 3, "bfdfda")
    bag.end()


def apron(chest, role):
    b, tone, style = chest.box, role.trim, role.detail
    dark, light = shade(tone, -22), shade(tone, 26)
    b(0, 16, 0, role.width+1.6, 5, 34, dark)
    for s in (-1, 1):
        b(s*13, 39, -16.2, 5, 25, 3, tone, roll=-s*.12)
        b(s*13, 50, 0, 5, 3, 33, tone)
        b(s*9, 34, 16.4, 5, 36, 3, tone, roll=-s*.4)
        b(s*4, 17, 19, 9, 5, 4, light, roll=-s*.32)
        b(s*5, 10, 18, 3, 12, 2, tone, roll=s*.32)
    b(0, 28, -17.2, 31, 18, 3, tone)
    b(0, 8, -17.6, role.width-6, 27, 3, tone)
    b(0, -5, -18.3, role.width-4, 4, 3, light)
    b(0, 33, -18.9, 30, 2, 1, light)
    for s in (-1, 1):
        b(s*12, 34, -19.6, 2.6, 3, 1, BRASS)
    if style in ("flowers", "lotus"):
        for j, (x, y) in enumerate([(-11, 9), (11, 4), (1, 17), (10, 24), (-9, 25), (-1, 3)]):
            flower(chest, x, y, -19.6, (2.4, 3, 2.6)[j % 3], ("ffedda", "ffb58f")[j % 2])
            b(x+4, y+3, -19.6, 3, 1.8, 1, "637965")
    elif style == "abacus":
        b(0, 10, -19, 26, 14, 3, LEATHER)
        b(0, 10, -21, 23, 11, 2, "deae64")
        for j in range(6):
            b(-10+4*j, 10, -22, 1.2, 11, 1, "b17339")
            b(-10+4*j, 8+3*(j % 2), -23, 3, 4, 2, INK if j % 3 else RED)
    elif style == "flour":
        for i in range(9):
            b((i*11 % 27)-13, (i*9 % 27)+3, -19.6, 1+i % 4, 3.9, .8, "d7d0ac")
    else:
        b(0, 9, -19.1, 23, 13, 1.5, dark)
        b(0, 14, -20, 23, 2, 1.3, light)
        for s in (-1, 1):
            b(8*s, 19, -18.9, 2, 15, 1.9, LEATHER, roll=s*.12)


def clothing(chest, role):
    style, w, coat, trim, skin = role.detail, role.width, role.coat, role.trim, role.skin
    b = chest.box
    chest.group = "Belt and shirt"
    b(0, 2, 0, w-1, 14, 30, role.trousers)
    b(0, 8, 0, w, 5, 31, "593e33")
    b(0, 8, -16, 8, 5, 2, "bda56d")
    b(0, 8, -17.1, 5, 3, 1, "694533")
    b(0, 29, 0, w, 39, 30, coat)
    b(0, 48, 0, w-4, 4, 28, shade(coat, 10))
    b(0, 12, 0, w+1, 5, 31, shade(coat, -14))
    b(0, 51, 0, 18, 11, 16, shade(skin, -33))
    b(0, 49.2, 1, 28, 4, 23, shade(coat, -21))
    for s in (-1, 1):
        b(s*(w/2-4), 20, 15.1, 5, 9, .8, shade(coat, -8))
        b(s*(w/2-7), 16, 15.4, 4, 4, .8, shade(coat, -11))
        b(s*(w/2-6), 41, 15.1, 9, 3, 1, shade(coat, 7))
        b(s*(w/2-4), 23, -15.1, 6, 2, 1, shade(coat, -10))
    chest.group = "Collar"
    if style == "vest":
        b(0, 44, -13, 24, 13, 6, shade(skin, -7))
        b(0, 38, -14, 12, 6, 5, skin)
        for s in (-1, 1):
            b(15*s, 45, -14, 10, 11, 5, coat)
            b(11*s, 41, -16.5, 3, 14, 2, trim, roll=-.32*s)
            b(s*17, 25, -15, 1.6, 24, 2, "dfd7ca")
        b(0, 34, -16, 16, 2, 2, trim)
        return
    b(0, 47, -14, 17, 7, 4, shade(skin, -12))
    for s in (-1, 1):
        b(s*9, 45, -15, 11, 7, 3, shade(coat, 17), roll=s*.42)
    b(0, 29, -15.1, 2.5, 31, 1, shade(coat, -14))
    for y in (18, 26, 34, 42):
        b(0, y, -16, 1.7, 1.7, 1, shade(trim, 13))
    chest.group = "Occupation"
    if style in ("satchel", "post"):
        satchel(chest, style == "post")
    elif style in ("flowers", "soup", "lotus", "flour", "abacus"):
        apron(chest, role)
    elif style == "towel":
        for s in (-1, 1):
            b(13*s, 50, 0, 9, 4, 34, CREAM)
            b(13*s, 39, -17, 9, 24, 5, "eadfc6")
            b(13*s, 28, -17, 9, 4, 5.4, trim)
            b(12*s, 31, -19.5, 5, 2, 1, "9eacb0")
        b(0, 42, 15.8, 35, 15, 4, trim)
    elif style in ("stripe", "float"):
        for s in (-1, 1):
            b(s*14, 31, 0, 8, 40, 32, trim)
            b(s*14, 40, -16.3, 8, 2.5, 1.6, CREAM)
            b(s*14, 40, 16.3, 8, 2.5, 1.6, CREAM)
        b(0, 17, 0, w+1, 5, 34, trim)
        b(0, 17, 0, w+1.5, 2, 34.5, CREAM)
    elif style in ("quilt", "peony", "bamboo", "stars"):
        b(7, 30, -16, 2.4, 37, 1.8, trim)
        for y in (18, 28, 38):
            b(7, y, -16.8, 10, 1.8, 1.6, trim)
            b(10, y, -18, 2.5, 3.2, 1.3, CREAM)
        if style == "stars":
            for x, y in ((-13, 39), (-9, 28), (-14, 23), (13, 15)):
                star(chest, x, y, -17, 1.7)
        elif style == "bamboo":
            for i in range(6):
                b(-11, 14+i*4, -16.3, 1.8, 3.5, 1.6, trim)
                b(-11+4*(-1)**i, 17+i*4, -16.7, 7, 2, 1.6, trim, roll=.57*(-1)**i)
        else:
            for i in range(4):
                flower(chest, -12+i%2*6, 16+i*7, -16.1, 2.2, ("f3b8a0", "efa75d")[i%2])
            flower(chest, 5, 36, 15.6, 3.2, trim)
    elif style in ("station", "ticket", "bow"):
        for s in (-1, 1):
            b(s*6, 43, -17.3, 11, 7, 4, trim, roll=s*.24)
            b(s*4, 36, -17.1, 4, 12, 4, shade(trim, -10), roll=s*.27)
        b(0, 42, -20, 5, 6, 3, shade(trim, 17))
        if style != "bow":
            b(-12, 30, -16, 10, 13, 2, trim)
            b(-12, 30, -17.2, 8, 9, 1, CREAM)
            b(-12, 33, -18, 5, 1.5, 1, RED)
        else:
            b(0, 30, 17, 23, 23, 3, "c93631", roll=.785)
            b(0, 30, 19, 15, 15, 2, CREAM, roll=.785)
            b(0, 30, 20, 7, 7, 2, trim, roll=.785)
    else:
        b(-12, 32, -16, 13, 11, 2, shade(coat, -14))
        b(-12, 36, -17.1, 13, 2, 1.2, trim)
        if style == "pen":
            b(-14, 38, -16.7, 2.5, 9, 1.8, RED)
            b(-10, 37, -16.7, 2.5, 7, 1.8, BRASS)
            for y in (16, 25, 34, 43):
                b(0, y, -16.2, 11, 1.5, 2, trim)
        elif style == "book":
            b(12, 24, -17, 14, 21, 4, trim, roll=-.15)
            b(12, 33, -17, 11, 2, 4, CREAM, roll=-.15)
            b(12, 27, -19, 8, 4, 1, CREAM, roll=-.15)
        elif style == "keys":
            for i in range(3):
                b(9+i*4, 12, -18, 3, 13+i*4, 3, BRASS)
                b(10+i*4, 7-i*2, -18, 5, 2, 3.2, BRASS)
            b(13, 21, -18, 14, 4, 4, "ad7f38")
        elif style == "bell":
            b(13, 21, -18, 8, 10, 5, trim)
            b(13, 16, -18, 12, 3, 6, BRASS)
            b(13, 13, -18, 3, 4, 3, LEATHER)
