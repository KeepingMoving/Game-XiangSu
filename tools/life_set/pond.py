"""Dock dressing respects the mapped water and two existing timber walks."""
from math import cos, pi, sin, tau

from .kit import Set, GOLD, GREEN, HONEY, INK, MILK, ROCK, SCARLET, TIMBER, basket, lamp, planter, tufts
from .grove import bark, tuft
from .voxel import Volume


def pail(p, x, y, z):
    p.group = "TinPail"
    p.band(x, y+17, z, 16, 35, ("8e9192", "aaada4", "acaba0", "979891"), top=21, steps=16)
    p.band(x, y+35, z, 22, 5, "e3dccc", bore=19, steps=16)
    p.band(x, y+3, z, 17, 3, "554d4a", bore=15, steps=16)
    p.band(x, y+35, z, 18, 1, "4c918b")
    for i in (-1, 1):
        p.beam((x+21*i, y+29, z), (x+15*i, y+53, z), 2, INK)
        p.box(x+21*i, y+29, z, 4, 5, 7, "676568")
    p.box(x, y+53, z, 31, 2.4, 2.4, INK)
    p.box(x, y+53, z, 17, 4, 5, TIMBER[1])


def willow(s):
    p, rng = s.part("Willow", "Timber", (478, 0, 99)), s.rng
    wood, canopy = Volume(10), Volume(20)
    wood.limb((0, 0, 0), (-32, 239, -7), 35, 24, bark)
    wood.limb((-32, 239, -7), (-137, 403, 10), 24, 15, bark)
    tips = []
    for i in range(8):
        a = tau*i/8+.25
        tip = (-76+cos(a)*rng.randint(135, 224), rng.randint(356, 466), sin(a)*190)
        wood.limb((-70, 318, 2), tip, 22, 9, bark)
        tuft(canopy, rng, tip, rng.randint(92, 125), 2)
        tips.append(tip)
    tuft(canopy, rng, (-61, 540, 0), 170, 3)
    wood.surface(p)
    p.end()
    p = s.part("WillowLeaves", "Leaves", (478, 0, 99))
    canopy.surface(p)
    p.group = "HangingFronds"
    for x, y, z in tips:
        for i in range(9):
            u, v, w = x+rng.randrange(-66, 67), y, z+rng.randrange(-66, 67)
            for j in range(rng.randrange(5, 13)):
                p.box(u, v, w, rng.randint(5, 13), 21, 7, rng.choice(GREEN[1:4]))
                p.box(u+5, v-4, w, 5, 16, 6, rng.choice(GREEN[2:]), roll=.3)
                u, v = u+rng.choice((-5, 0, 4)), v-20
    p.end()
    s.solid("Willow", (458, 117, 95), (64, 234, 61))


def marsh(p, rng, x, z, count):
    p.group = "Bulrushes"
    for i in range(count):
        u, v = x+rng.randrange(-32, 33), z+rng.randrange(-30, 31)
        h = rng.randrange(47, 142)
        a = rng.uniform(0, tau)
        p.box(u, h*.5, v, 3, h, 3, GREEN[2])
        for j in (-1, 1):
            p.box(u+cos(a)*j*8, h*.4, v-sin(a)*j*8, 6, h*.84, 5, rng.choice(GREEN[1:]),
                  roll=.29*j, yaw=a)
        if i%3 == 0:
            p.box(u, h+12, v, 8, 25, 7, "9e6031")
            p.box(u, h+25, v, 7, 5, 6, HONEY[3])


def pond():
    s = Set("WillowLanding", (-3000, 0, 4200), seed=10619)
    p, rng = s.part("Reeds", "Leaves"), s.rng
    # Leave the dock, fork, float, and the water hand-off clear.
    for x, z, count in [(228, 186, 10), (320, 246, 14), (447, 292, 14), (686, 412, 12),
                        (-429, 99, 8), (-544, 114, 11), (-628, 163, 13),
                        (-804, 332, 11), (-827, 550, 8)]:
        marsh(p, rng, x, z, count)
    for i in range(20):
        a = rng.uniform(0, tau)
        x, z = rng.choice(((374, 376), (824, 670), (-670, 628), (-498, 452)))
        u, v = x+rng.uniform(-95, 102), z+rng.uniform(-85, 159)
        p.box(u, 4, v, 46, 5, 36, rng.choice(GREEN[:3]), yaw=a)
        p.box(u+6, 6, v+7, 40, 4, 36, rng.choice(GREEN[1:4]), yaw=a+.6)
        if i%4 == 2:
            for j in range(5):
                b = j*tau/5
                p.box(u+cos(b)*10, 15, v+sin(b)*10, 10, 15, 10, "e4838b", roll=.6, yaw=-b)
            p.box(u, 20, v, 14, 15, 13, "f7c6b7")
            p.box(u, 28, v, 8, 6, 9, GOLD)
    p.end()
    willow(s)
    p = s.part("Moorings", "Masonry")
    for x, z, n, angle in [(206, 122, 9, -.39), (-260, 32, 9, .09)]:
        for i in range(n):
            u, v = x+(1 if x>0 else -1)*cos(angle)*39*i, z-sin(angle)*39*i
            h = rng.randint(15, 24)
            p.box(u, h/2, v, 38, h, 36, rng.choice(ROCK[1:4]), yaw=angle)
            p.box(u, h, v, 38, 5, 37, rng.choice(ROCK[2:]), yaw=angle)
            if i%3 == 0:
                p.box(u, 33, v, 30, 65, 30, ROCK[2], yaw=angle)
                p.box(u, 66, v, 35, 8, 35, ROCK[3], yaw=angle)
                tufts(p, rng, u, 0, v-28, 6, 27, True)
            else:
                tufts(p, rng, u, 0, v-21, 6, 26, False)
    p.group = "TacklePole"
    p.box(-366, 149, -55, 13, 298, 13, TIMBER[0])
    p.box(-366, 22, -55, 26, 44, 26, ROCK[3])
    p.box(-337, 280, -55, 101, 13, 11, TIMBER[2])
    p.beam((-366, 218, -55), (-312, 280, -55), 7, TIMBER[1])
    lamp(s, p, "pond_lamp", -303, 221, -55, 59)
    basket(p, rng, -327, 1, -51, 29, 45, False)
    p.end()
    s.solid("FishingLamp", (-366, 142, -55), (24, 284, 25))
    s.solid("Creel", (-327, 23, -51), (49, 46, 53))
    p = s.part("Pail", "Enamel")
    pail(p, -244, 0, -25)
    pail(p, 225, 0, 39)
    p.group = "FloatBox"
    p.box(-277, 10, -58, 44, 19, 26, "386660")
    p.box(-277, 21, -58, 45, 5, 27, MILK[2])
    p.box(-277, 24, -58, 40, 2, 22, "43827a")
    for j in (-1, 1):
        p.box(-277+j*13, 19, -44, 5, 9, 3, HONEY[2])
    for i in range(3):
        u = -284+i*7
        p.box(u, 27, -58, 2, 2, 25, MILK[3])
        p.box(u, 28, -54, 4, 4, 7, SCARLET[3])
    p.end()
    s.solid("WestPail", (-246, 18, -25), (42, 36, 42))
    s.solid("EastPail", (225, 18, 39), (42, 36, 42))
    return s


def keeper():
    s = Set("FishHouseB051", (-4800, 0, 3300), -pi/2, 4506)
    p, rng = s.part("DryingNet"), s.rng
    for x in (-273, -57):
        p.box(x, 114, 76, 9, 228, 9, TIMBER[2])
        p.box(x, 12, 76, 17, 24, 17, ROCK[1])
    p.box(-165, 218, 76, 248, 8, 8, HONEY[2])
    p.group = "Nets"
    # Hang a diamond weave from the floats. Leave the existing ring in view.
    def knot(i, j):
        return (-271+i*11+j*1.35, 218-j*11 - i*(10-i)*.13, 80+sin(j*.36)*6)
    for j in range(12):
        for i in range(11):
            if (i+j)%2:
                continue
            for side in (-1, 1):
                if 0 <= i+side <= 10:
                    p.beam(knot(i, j), knot(i+side, j+1), 1.2, MILK[1] if side == 1 else HONEY[2])
        for i in (0, 10):
            p.beam(knot(i, j), knot(i, j+1), 2.3, HONEY[2])
    for i in range(10):
        p.beam(knot(i, 12), knot(i+1, 12), 2.8, HONEY[2])
    for i in range(8):
        p.box(-258+26*i, 221, 81, 12, 9, 10, MILK[3] if i%2 else SCARLET[2])
    basket(p, rng, -225, 0, 76, 32, 51, False)
    basket(p, rng, -162, 0, 90, 27, 38, False)
    planter(p, rng, -88, 0, 43, 22, True)
    s.solid("DryingRack", (-164, 98, 71), (227, 196, 64))
    p.end()
    return s
