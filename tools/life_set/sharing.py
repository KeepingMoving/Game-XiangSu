"""B022 and B008. The original doors and signs stay visible from the road."""
from math import cos, pi, sin, tau
from .kit import Set, BLUE, GOLD, GREEN, HONEY, INK, MILK, ROCK, SCARLET, TEAL, TIMBER, basket, lamp, planter, tufts


def maize(p, x, y, z, drop):
    p.group = "DryCorn"
    p.box(x, y-drop/2, z, 2, drop, 2, HONEY[1])
    y -= drop
    for i in (-1, 1):
        p.box(x+4*i, y+3, z, 4, 25, 6, HONEY[3], roll=-.31*i)
    p.box(x, y, z, 11, 7, 10, TIMBER[2])
    for i in range(6):
        width = 11 if i == 5 else 16
        p.box(x, y-6-i*5, z, width, 4.6, width, ("ef9c22", "ffbb2b", "efaa14")[i%3])
        for j in (-1, 1):
            p.box(x+j*4, y-6-i*5, z+width/2, 3, 4, 2, GOLD if (i+j)%3 else "fdda5f")
    p.box(x, y-36, z, 7, 5, 7, HONEY[3])


def peppers(p, x, y, z, count):
    p.group = "ChilliRopes"
    p.box(x, y-count*6, z, 2, count*12, 2, TIMBER[2])
    for i in range(count):
        side = 1 if i%2 == 0 else -1
        u = x + side*7
        v = y-6-i*11
        p.box(u-side*5, v, z, 4, 12, 4, GREEN[1], roll=side*.63)
        p.box(u, v-8, z, 8, 18, 8, SCARLET[2+i%3], roll=side*.65)
        p.box(u+side*6, v-18, z-1, 5, 9, 5, SCARLET[2], roll=side*.40)
        p.box(u+side*8, v-24, z, 3, 7, 4, SCARLET[1])


def iron_stove(s):
    # Set back from the right doorpost. Fire emits only through the host's day clock.
    p, rng = s.part("Hearth", "Masonry", (380, 0, 130)), s.rng
    bricks = ("824531", "a45f49", "b46644", "c77149", "b35632")
    p.box(0, 38, -7, 96, 76, 80, "5d4541")
    for row in range(6):
        y = 7+13*row
        for side in (-1, 1):
            for j in range(4):
                tone = rng.choice(bricks)
                p.box(50*side, y, (j-1.5)*25-2, 9, 12, 24, tone)
        for j in range(5):
            if row in (1, 2, 3) and j == 2:
                continue
            p.box((j-2)*19, y, 46, 18, 12, 9, rng.choice(bricks))
            p.box((j-2)*19, y, -49, 18, 12, 7, rng.choice(bricks))
    for side in (-1, 1):
        p.box(side*22, 32, 52, 8, 40, 6, ROCK[1])
    p.box(0, 54, 51, 52, 9, 8, ROCK[0])
    p.box(0, 29, 50, 38, 37, 2, "34232a")
    for i in range(6):
        p.box(rng.randint(-14, 14), rng.randint(16, 27), 53+i*.5,
              8, rng.randrange(9, 23), 4, rng.choice(("a83416", "f67517", "fbb733")), roll=rng.uniform(-.4, .4))
    p.box(0, 8, 50, 58, 15, 33, ROCK[0])
    p.box(0, 81, 0, 117, 8, 114, ROCK[2])
    p.box(0, 85, 0, 120, 4, 119, "493c3b")
    for j in range(4):
        p.box((j-1.5)*29, 84, 58, 28, 9, 6, ROCK[1+j%3])
    p.end()
    s.solid("BrickFirebox", (380, 44, 130), (110, 88, 108))
    s.marker("Pin_fire", (380, 28, 194))
    p = s.part("Kettle", "Steel", (380, 0, 130))
    p.band(0, 90, 0, 45, 7, "29262b", steps=16)
    p.band(0, 101, 0, 29, 20, ("39333a", "45434a", "4d4749", "37313a"), top=47, steps=16)
    p.band(0, 111, 0, 48, 6, "292630", bore=42, steps=16)
    p.band(0, 114, 0, 49, 2.5, "847b73", bore=43, steps=16)
    p.band(0, 110, 0, 43, 3, "ce913e", steps=16)
    for side in (-1, 1):
        for j in (-1, 1):
            p.box(51*side, 112, j*11, 15, 5, 5, INK)
        p.box(58*side, 114, 0, 6, 7, 27, TIMBER[0])
    p.group = "Soup"
    for i in range(19):
        a, r = i*2.4, 35*(i/19)**.5
        u, v = r*cos(a), r*sin(a)
        p.box(u, 112, v, 10, 7, 10, MILK[3+i%2], yaw=a)
        p.box(u, 116, v, 7, 3, 7, MILK[4], yaw=a)
        p.box(u+4, 112, v+6, 6, 2, 2, GREEN[2], yaw=a)
    p.end()
    s.marker("Pin_steam", (380, 121, 130))


def steamer(p, x, y, z, r, count):
    p.group = "BambooSteamers"
    for i in range(count):
        top = y+i*18
        p.band(x, top+7, z, r, 14, HONEY[:3], steps=16)
        p.band(x, top+16, z, r+2, 5, HONEY[4], steps=16)
        p.box(x, top+8, z+r, 9, 11, 3, TIMBER[2])
    top = y+count*18
    p.band(x, top+3, z, r-1, 6, HONEY[2], top=r*.60)
    p.box(x, top+8, z, 17, 7, 6, TIMBER[0])


def stack_logs(p, rng, x, z):
    p.group = "SplitFirewood"
    for i in range(6):
        for j in range(7-i//2):
            u, y = x+(j-3+i//4)*14, 7+i*13
            depth = rng.uniform(40, 54)
            p.box(u, y, z, 13, 12, depth, rng.choice(TIMBER[:3]))
            p.box(u, y, z+depth/2, 10, 9, 3, rng.choice(HONEY[:3]))
            p.box(u+2, y, z+depth/2+2, 2, 6, 1.2, TIMBER[1], roll=.35)


def kitchen():
    s = Set("KitchenB022", (2400, 0, -1900), seed=81032)
    p, rng = s.part("Pantry"), s.rng
    p.group = "Cornice"
    for i in range(30):
        p.box(-417+i*19.3, 277, 99, 19, 7, 110, rng.choice(("484a56", "60606a", "6a6560")), pitch=.12)
        p.box(-417+i*19.3, 281, 98, 7, 7, 115, "7b7873", pitch=.12)
    for x in (-412, 132):
        p.box(x, 130, 105, 13, 260, 16, TIMBER[1])
        p.box(x, 19, 105, 24, 38, 26, ROCK[2])
        p.box(x, 39, 105, 26, 5, 27, ROCK[3])
        p.beam((x, 204, 108), (x, 266, 52), 8, TIMBER[2])
        s.solid("KitchenPost"+str(x), (x, 129, 105), (15, 258, 17))
    p.box(-141, 256, 112, 586, 12, 18, TIMBER[1])
    p.box(-141, 267, 151, 588, 12, 11, TIMBER[0])
    p.box(-141, 259, 151, 584, 5, 13, TIMBER[3])
    p.end()
    p = s.part("Garlands")
    for i in range(8):
        maize(p, -373+i*23, 256, 113, rng.randint(16, 34))
    for x, n in [(-177, 7), (90, 6), (44, 4)]:
        peppers(p, x, 254, 116, n)
    lamp(s, p, "kitchen_lamp", -67, 222, 119, 35, True)
    p.end()
    p = s.part("PrepBoards")
    p.group = "Counter"
    p.box(-142, 94, 77, 526, 11, 42, TIMBER[2])
    p.box(-142, 92, 98, 529, 7, 5, HONEY[1])
    for i in range(26):
        p.box(-388+i*20, 42, 45, 19, 83, 8, rng.choice(TIMBER[:3]))
    p.box(-138, 12, 51, 520, 11, 9, TIMBER[0])
    for x in (-386, -203, -77, 96):
        p.box(x, 46, 77, 9, 91, 35, TIMBER[1])
    steamer(p, -308, 100, 74, 24, 3)
    steamer(p, -244, 100, 74, 21, 2)
    basket(p, rng, -128, 100, 74, 23, 24)
    for i in (-1, 0, 1):
        p.band(-48+32*i, 120, 71, 12, 40, ("815137", "604a35", "984e2f")[i])
        p.band(-48+32*i, 142, 71, 11, 5, HONEY[3])
        p.box(-48+32*i, 120, 83, 13, 13, 2, SCARLET[3], roll=.78)
    p.group = "TeaTowel"
    for i in range(8):
        c = BLUE[3] if i in (1, 3, 6) else MILK[3]
        p.box(39+5*i, 101, 83, 5, 3, 39, c)
        p.box(39+5*i, 81, 102, 5, 42+i%2*3, 3, c)
    stack_logs(p, rng, -298, 88)
    planter(p, rng, -389, 0, 143, 22)
    for i in range(7):
        p.box(-391+i*32, 5, 160, 31, 10, 40, rng.choice(ROCK[1:4]))
    p.end()
    s.solid("Prep", (-144, 53, 56), (541, 106, 94))
    s.solid("PantryRoof", (-141, 268, 96), (573, 21, 130))
    iron_stove(s)
    return s


def climber(p, rng, x, y, z, length):
    p.group = "Vine"
    u, v, w = x, y, z
    for j in range(length):
        dx = rng.randint(-12, 12)
        p.beam((u, v, w), (u+dx, v-12, w+3), 2.5, GREEN[0])
        u, v, w = u+dx, v-12, w+3
        side = 1 if j%2 else -1
        p.box(u+side*8, v+1, w, 20, 13, 8, rng.choice(GREEN[1:]), roll=side*.51)
        p.box(u+side*12, v-2, w+2, 14, 15, 7, rng.choice(GREEN[1:]), roll=side*.51)
        if j%5 == 3:
            p.box(u, v-4, w+5, 8, 8, 7, MILK[3])
            p.box(u, v-4, w+9, 4, 4, 2, GOLD)


def yard():
    s = Set("CourtB008", (-1800, 0, 700), pi/2, 4109)
    p, rng = s.part("Pergola"), s.rng
    p.group = "Posts"
    for x in (12, 284):
        p.box(x, 141, 104, 14, 282, 15, TIMBER[0])
        p.box(x-2, 146, 112, 7, 268, 2, TIMBER[2])
        p.box(x, 24, 104, 24, 48, 24, ROCK[1])
        p.box(x, 47, 104, 28, 5, 26, ROCK[3])
        p.box(x, 52, 104, 22, 5, 22, TIMBER[3])
        p.box(x, 272, 66, 17, 13, 154, TIMBER[1])
        p.beam((x, 208, 104), (x, 269, 30), 10, TIMBER[2])
        p.beam((x, 219, 104), (x+(59 if x == 12 else -59), 272, 104), 9, TIMBER[1])
        s.solid("Trellis"+str(x), (x, 137, 104), (17, 274, 18))
    p.group = "Mortises"
    for z in (31, 105):
        p.box(147, 273, z, 332, 11, 14, TIMBER[2])
        p.box(147, 266, z, 332, 3, 14, TIMBER[0])
    for i in range(11):
        x = i*31-9
        p.box(x, 286, 77, 9, 14, 150, TIMBER[1+i%3], pitch=.04)
        p.box(x, 287, 152, 13, 14, 7, HONEY[0])
    for i in range(7):
        p.box(145, 296, 27+i*18, 323, 5, 12, rng.choice(TIMBER[2:]))
    p.group = "RolledBlind"
    for i in range(17):
        p.box(231, 259-i*3.9, 126, 93, 3.1, 4, rng.choice(HONEY[1:4]))
    for i in range(5):
        p.box(230, 201-i*3, 127, 99, 3, 7+i%3*3, HONEY[1+i%3])
    for x in (199, 256):
        p.box(x, 225, 129, 2, 78, 3, TIMBER[1])
        p.box(x, 194, 133, 5, 9, 4, SCARLET[1])
        p.box(x, 182, 133, 3, 21, 3, SCARLET[2])
        p.box(x, 172, 133, 4, 4, 4, GOLD)
    for i in range(4):
        maize(p, 52+24*i, 270, 106, 18+i%2*6)
    lamp(s, p, "yard_lamp", 147, 218, 102, 50, True)
    p.end()
    s.solid("TrellisRoof", (147, 280, 76), (325, 29, 146))
    p = s.part("VineBower", "Leaves")
    for i in range(38):
        x = rng.choice((rng.randint(-12, 69), rng.randint(155, 296)))
        z = rng.randint(21, 149)
        p.box(x, rng.randint(298, 314), z, rng.randint(16, 42), 21, 28, rng.choice(GREEN[1:]))
    for x, length in [(14, 12), (38, 7), (62, 3), (157, 4), (189, 6), (251, 4), (274, 8), (295, 15)]:
        climber(p, rng, x, 312, 141, length)
    for x in (17, 282):
        for i in range(13):
            p.box(x+4*cos(i*1.12), 62+15*i, 113, 16, 15, 9,
                  rng.choice(GREEN[:4]), roll=.63*(-1)**i)
    p.end()
    p = s.part("Welcome", "Masonry")
    planter(p, rng, -274, 0, 59, 25, True)
    planter(p, rng, -239, 0, 87, 15)
    planter(p, rng, 61, 0, 63, 25)
    planter(p, rng, 248, 0, 67, 18)
    p.group = "Threshold"
    for i in range(7):
        p.box(-154+(i-3)*31, 4, 63, 30, 8, 41, rng.choice(ROCK[2:]))
        p.box(-154+(i-3)*31, 8, 81, 29, 1.5, 4, ROCK[3])
    for i in range(9):
        p.box(151+(i-4)*33, 3, 16, 32, 6, 27, rng.choice(ROCK[1:4]))
    tufts(p, rng, -283, 0, 92, 11, 32, True)
    p.end()
    s.solid("ClayPots", (-265, 22, 66), (59, 45, 66))
    s.solid("Luggage", (163, 25, 52), (225, 51, 44))
    return s
