"""Small edge-of-field landmarks. No alterations to the crop rows or terrain."""
from math import cos, pi, sin, tau

from .kit import Set, BLUE, GOLD, GREEN, HONEY, INK, MILK, ROCK, SCARLET, TEAL, TIMBER, basket, planter, tufts
from .sharing import climber
from .shop import plate


def school():
    s = Set("SchoolB010", (4200, 0, -7050), seed=1998)
    p = s.part("SchoolPorch")
    plate(s, p, "School", -112, 323, 10, 605, 74)
    # The yard and the umbrella game start 50 cm from this wall.
    p.group = "Sills"
    for x in (-159, 212):
        p.box(x, 77, 26, 204, 13, 44, TIMBER[2])
        p.box(x, 78, 47, 204, 7, 4, HONEY[1])
        for u in (-69, 69):
            p.beam((x+u, 47, 8), (x+u, 72, 38), 7, TIMBER[0])
        for i in range(3):
            planter(p, s.rng, x+54-i*39, 84, 29, 14, i == 0)
    p.group = "Bell"
    p.box(333, 366, 28, 12, 14, 56, TIMBER[1])
    p.beam((333, 322, 6), (333, 366, 47), 8, TIMBER[2])
    p.box(333, 345, 52, 4, 37, 4, INK)
    for j, r in enumerate([10, 17, 20, 22, 23, 29]):
        p.band(333, 329-8*j, 52, r, 9, HONEY[1+j%3], steps=12)
    p.band(333, 283, 52, 33, 6, HONEY[4], steps=12)
    p.band(333, 278, 52, 30, 4, TIMBER[0])
    p.box(333, 273, 52, 8, 17, 8, INK)
    p.box(333, 256, 52, 3, 33, 3, HONEY[3])
    p.box(333, 238, 52, 7, 16, 6, SCARLET[1])
    p.group = "ChalkRail"
    p.box(-491, 84, 31, 238, 7, 32, TIMBER[2])
    for i in range(5):
        p.box(-486+i*18, 89, 38, 13, 3, 3, MILK[3] if i%2 else GOLD, yaw=.11*i)
    p.box(-563, 94, 36, 24, 13, 7, BLUE[2])
    p.box(-563, 99, 36, 24, 5, 9, MILK[2])
    p.end()
    return s


def tower():
    s = Set("WaterB019", (8200, 0, -7800), -pi/2, 804)
    p = s.part("TowerSteps", "Patina")
    p.group = "Ladder"
    for x in (154, 212):
        p.box(x, 441, 37, 6, 870, 6, BLUE[0])
        p.box(x+2, 441, 41, 2, 870, 2, BLUE[3])
        for i in range(7):
            p.box(x, 45+i*88, 17, 8, 9, 35, BLUE[1])
        p.box(x, 56, 37, 7, 76, 7, SCARLET[2])
    for j in range(25):
        p.box(183, 25+j*33, 37, 59, 5, 6, ROCK[2] if j%5 else HONEY[2])
    # The water tank proper is already part of the two-storey building.
    p.group = "RoofLanding"
    for i in range(11):
        p.box(175, 839, 42-i*14, 128, 7, 13, BLUE[1+i%3])
    for x in (113, 236):
        for z in (40, -37, -92):
            p.box(x, 877, z, 5, 78, 5, BLUE[1])
        p.box(x, 917, -26, 7, 6, 141, GOLD)
        p.box(x, 888, -26, 5, 4, 141, BLUE[1])
        p.beam((x, 744, -92), (x, 835, 29), 9, BLUE[0])
    p.group = "FeedPipe"
    for y, x, z, h in [(308, -264, 32, 596), (699, -264, 32, 198)]:
        p.band(x, y, z, 13, h, ("578181", "41706f", "477879", "56807e"), steps=8)
    for i in range(9):
        y = 32+i*94
        p.band(-264, y, 32, 17, 10, BLUE[0], steps=8)
        p.band(-264, y+5, 32, 17, 3, HONEY[2], steps=8)
        if i <= 6:
            p.box(-251, y, 16, 42, 9, 33, BLUE[1])
    p.box(-264, 798, -42, 24, 24, 172, TEAL)
    p.box(-264, 793, 32, 31, 31, 31, BLUE[1])
    p.box(-232, 798, -117, 76, 24, 24, TEAL)
    p.box(-264, 798, -117, 28, 28, 29, BLUE[1])
    p.box(-264, 88, 48, 16, 11, 24, INK)
    p.box(-264, 88, 60, 51, 5, 7, SCARLET[2])
    p.group = "Enamel"
    plate(s, p, "Tower", 0, 554, 9, 229, 64)
    for i in range(12):
        x = (i-5.5)*34
        if abs(x) > 120:
            p.box(x, 735, -94, 4, 169, 5, BLUE[2])
        p.box(x, 815, -86, 6, 7, 7, HONEY[2])
    p.end()
    return s


def cane_stem(p, rng, x, z, height):
    tint = rng.choice(("817941", "958d50", "a3a251", "8d9b5b"))
    a = rng.uniform(0, tau)
    dx, dz = cos(a)*2, sin(a)*2
    h = height/8
    for j in range(8):
        u, v, y = x+dx*j, z+dz*j, j*h
        p.box(u, y+h/2, v, 9, h, 9, tint)
        p.box(u, y+3, v, 11, 4.5, 11, "516c38")
        p.box(u, y+5, v, 10, 2, 10, "c8bc72")
    for j in range(6):
        t = a+j*2.27
        u, v, y = x+dx*7, z+dz*7, height-j*13
        for k in range(3):
            length = rng.randint(16, 27)
            rise = (36, 15, -7)[k] - j*2
            b = u+cos(t)*length, y+rise, v+sin(t)*length
            p.beam((u, y, v), b, 12-k*3, GREEN[2+(j+k)%3], 5)
            u, y, v = b


def cane():
    s = Set("SugarB041", (-7040, 0, -3450), seed=1449)
    p, rng = s.part("Canes", "Leaves"), s.rng
    p.group = "CaneRows"
    for i in range(4):
        for j in range(12):
            cane_stem(p, rng, -57*i+rng.randint(-9, 9), j*48-258, rng.randint(182, 266))
    for i in range(14):
        tufts(p, rng, 18, 0, -259+i*38, 8, 27, i%5 == 1)
    p.end()
    s.solid("CanePatch", (-85, 95, 0), (207, 190, 558))
    p = s.part("MillRail", "Timber")
    for j in range(7):
        z = -279+j*93
        p.box(43, 39, z, 10, 78, 11, TIMBER[2])
        p.box(43, 79, z, 11, 6, 13, HONEY[1])
    for y in (25, 58):
        p.box(43, y, 0, 8, 9, 588, TIMBER[1])
    for j in range(11):
        p.box(47, 42, -240+j*48, 4, 69, 6, HONEY[j%3], pitch=.3)
    s.solid("CaneRail", (43, 40, 0), (11, 80, 573))
    p.group = "PressBundles"
    for j in range(7):
        p.box(-110, 14+j*6, 301+j%3*7, 163-j*3, 8, 8, GREEN[2+j%3])
        p.box(-29+j*1.5, 14+j*6, 301+j%3*7, 4, 8, 8, MILK[2])
    for x in (-161, -56):
        p.box(x, 31, 308, 9, 60, 24, HONEY[1])
    p.end()
    s.solid("CutCane", (-110, 24, 305), (158, 47, 27))
    return s


def potatoes():
    # A drying rack on the west boundary. The old rows start at x = 25.39 m.
    s = Set("YamFence", (2410, 0, 3480), pi/2, 1951)
    p, rng = s.part("ClimbingYams"), s.rng
    p.group = "SplitBamboo"
    for x in range(-318, 319, 106):
        p.box(x, 88, 0, 9, 176, 10, HONEY[1])
        p.box(x, 149, 6, 13, 15, 18, TIMBER[1])
        p.beam((x, 26, -39), (x, 140, 0), 7, HONEY[0])
    for y in (32, 119, 150):
        p.box(0, y, 7, 678, 8, 10, HONEY[2])
    for j in range(21):
        x = -315+j*31
        climber(p, rng, x, 169, 18, rng.randint(3, 7))
        if j%3 == 2:
            for k in (-1, 1):
                y = 74+rng.randint(0, 26)
                p.box(x+k*7, y+21, 26, 4, 46, 3, GREEN[1])
                p.box(x+k*10, y, 28, 17, 31, 15, "8f4545", roll=k*.23)
                p.box(x+k*14, y-18, 28, 10, 15, 12, "aa5550", roll=k*.23)
                p.box(x+k*7, y+12, 35, 6, 10, 3, "c57558")
        tufts(p, rng, x, 0, 15, 8, 31, j%2 == 1)
    for x in (-286, 210):
        basket(p, rng, x, 0, 61, 30, 33, False)
        for j in range(4):
            p.box(x+rng.randint(-14, 14), 36+j*2, 59+rng.randint(-9, 9), 33, 13, 16,
                  rng.choice(("963e41", "ae534a", "bd6956")), yaw=j*1.3, roll=j*.12)
    s.solid("DryingRack", (0, 75, 6), (646, 150, 59))
    p.end()
    return s
