"""B002 and a small street cart. The old counter, door and blue roof stay put."""
from math import cos, pi, sin
from .kit import Set, BLUE, GOLD, HONEY, INK, MILK, ROCK, SCARLET, TEAL, TIMBER, lamp, planter, tufts

GLASS = ("38695f", "338487", "518e72", "ae5f31", "e19032", "d57226", "932b24")
PAPER = ("d44b36", "dda038", "b6946b", "498278", "477aa2", "bbb244")


def bottle(p, x, y, z, colour, size=1):
    p.group = "Soda"
    for h, r, height, tint in [(9, 6, 17, colour), (18, 5, 4, colour),
                               (23, 3, 6, colour), (26, 3.5, 2, SCARLET[1])]:
        p.box(x, y+h*size, z, 2*r*size, height*size, 2*r*size, tint)
    p.box(x, y+10*size, z, 12.5*size, 8*size, 12.5*size, MILK[3])
    p.box(x, y+10*size, z+6.4*size, 6*size, 5*size, 1, SCARLET[3], roll=.40)
    p.box(x-3*size, y+15.5*size, z+6*size, 1.8*size, 4*size, 1, MILK[1])


def packet(p, x, y, z, colour, width=18):
    p.group = "PaperWrappers"
    p.box(x, y+6, z, width, 12, 12, colour)
    p.box(x, y+7, z+6.2, width*.81, 6, 1, MILK[3])
    p.box(x-width*.11, y+6.7, z+6.9, width*.28, 3.7, .8, SCARLET[1])
    p.box(x, y+12, z, width*.84, .7, 8, HONEY[3])


def crate(p, x, y, z, colour=SCARLET):
    p.group = "Crates"
    p.box(x, y+17, z, 55, 31, 39, colour[0])
    for side in (-1, 1):
        for i in (0, 1, 2):
            p.box(x, y+6+i*11, z+side*20, 56, 9, 2.5, colour[1+i%2])
        for j in (-1, 1):
            p.box(x+side*26, y+17, z+j*21, 5, 34, 3, colour[2])
        p.box(x+side*28, y+15, z, 4, 29, 41, colour[1])
    p.box(x, y+17, z+22, 24, 9, 1, colour[3])
    for i in (-1, 0, 1):
        p.box(x+i*5, y+17, z+23, 3, 5, 1, MILK[1])


def freezer(p, x, z):
    p.group = "ChippedEnamel"
    for u in (-46, 46):
        for v in (-25, 25):
            p.box(x+u, 7, z+v, 10, 14, 11, INK)
    p.box(x, 16, z, 118, 11, 70, BLUE[1])
    p.box(x, 54, z, 116, 67, 68, MILK[3])
    p.box(x, 84, z, 119, 9, 72, BLUE[2])
    p.box(x, 90, z, 118, 5, 70, MILK[1])
    p.box(x, 95, z, 120, 6, 73, BLUE[3])
    # Sliding glass lids reflect the sky and canopy.
    for side in (-1, 1):
        u = x + side*27.5
        p.box(u, 99-side, z, 53, 4, 64, BLUE[0])
        p.box(u, 101-side, z, 48, 2, 59, "73a4ba")
        for i in range(4):
            p.box(u-16+i*6, 102.5-side, z-13+i*7, 11, 1, 7, "9ec4c4")
        p.box(u+side*16, 104-side, z+9, 6, 5, 26, MILK[1])
        p.box(x+side*56, 52, z+34, 4, 60, 2, MILK[1])
    p.group = "Snowflake"
    for i in range(6):
        a = i*pi/3
        px, py = x+19*cos(a), 52+19*sin(a)
        p.box(x+12*cos(a), 52+12*sin(a), z+35.2, 24, 3.5, 1.5, BLUE[2], roll=a)
        for j in (-1, 1):
            b = a+j*.83
            p.box(px+4*cos(b)-4*cos(a), py+4*sin(b)-4*sin(a), z+35.2, 8, 3, 1.5, BLUE[2], roll=b)
    for i in range(5):
        p.box(x+32+4*i, 29, z+35.2, 2.5, 10, 1, ROCK[1])
    p.box(x-43, 71, z+35, 22, 8, 2, BLUE[1])
    p.box(x-48, 71, z+36, 4, 4, 2, GOLD)
    for i in (0, 1, 2, 3):
        p.box(x-48+i*7, 26+i%2*5, z+34.5, 4+i, 4, 1, MILK[i%2+1])


def counter(p, rng, x, z, count):
    p.group = "OakCounter"
    width = 74*count
    p.box(x, 8, z, width, 13, 59, TIMBER[0])
    p.box(x, 48, z-27, width, 76, 6, TIMBER[1])
    p.box(x, 46, z, width, 6, 57, TIMBER[1])
    for i in range(count+1):
        p.box(x-width/2+i*74, 45, z, 6, 88, 57, TIMBER[2])
    for j in range(4):
        p.box(x, 88, z-24+j*16, width+10, 9, 15.8, TIMBER[2+j%3])
    p.box(x, 84, z+32, width+9, 4, 5, TIMBER[0])
    for i in range(count):
        u = x-width/2+37+i*74
        crate(p, u, 14, z+2, SCARLET if i%2 else HONEY)
        for j in (-1, 0, 1):
            colour = rng.choice(PAPER)
            for k in range(2):
                packet(p, u+20*j, 49+12.4*k, z+17, colour)
            if i == 0:
                bottle(p, u+j*17, 92, z+9, GLASS[2+j])
            elif i == 1:
                for k in range(3-abs(j)):
                    packet(p, u+j*19, 92+12.4*k, z+13, rng.choice(PAPER))
            else:
                bottle(p, u+j*19, 92, z-15, GLASS[4+j], 1.4)
                packet(p, u+j*20, 92, z+6, rng.choice(PAPER))
    p.group = "NameCard"
    p.box(x-28, 82, z+34, 50, 14, 2, SCARLET[0])
    p.box(x-28, 82, z+35, 44, 11, 1, MILK[2])


def plate(s, p, key, x, y, z, w, h):
    p.group = "Signboard"
    p.box(x, y, z, w, h, 11, TIMBER[0])
    p.box(x, y, z+4, w-6, h-7, 7, MILK[2])
    p.box(x, y, z+7, w-14, h-12, 4, MILK[3])
    for i in (-1, 1):
        for j in (-1, 1):
            p.box(x+i*(w/2-8), y+j*(h/2-8), z+10, 4, 4, 2, TIMBER[1])
    s.marker("Plate_" + key, (x, y, z+10))


def stall():
    s = Set("ColdCart", (-265, 0, 90), .84)
    p, rng = s.part("Awning", "Patina"), s.rng
    p.group = "BlueTin"
    for i in range(24):
        x = (i-11.5)*19
        colour = BLUE[(1, 2, 2, 3, 2, 1)[i % 6]]
        p.box(x, 272, 72, 19.1, 7, 234, colour, pitch=.17)
        p.box(x-7, 276, 72, 3, 4, 234, BLUE[3], pitch=.17)
        p.box(x, 243.5, 187, 19, 20-(i%2)*3, 6, colour)
        p.box(x, 234.5+(i%2)*1.5, 187, 19, 3, 6.5, BLUE[4])
    p.box(0, 252, 187, 460, 6, 8, BLUE[1])
    for i in (-1, 1):
        p.box(139*i, 278, 189, 9, 57, 9, BLUE[1])
    plate(s, p, "Stall", 12, 286, 194, 309, 63)
    p.end()
    p = s.part("StallTimber")
    for side in (-1, 1):
        x = side*196
        for z, y in [(-15, 280), (150, 256)]:
            p.box(x, y/2, z, 11, y, 12, TIMBER[1])
            p.box(x+2, y/2, z+6, 4, y, 2, TIMBER[3])
            p.box(x, 17, z, 18, 34, 18, ROCK[1])
            p.box(x, 35, z, 21, 6, 20, ROCK[3])
            p.beam((x, y-55, z), (x-41*side, y-14, z), 8, TIMBER[1])
        p.box(x, 260, 66, 12, 14, 219, TIMBER[2], pitch=.17)
    p.box(0, 247, 152, 404, 12, 10, TIMBER[1])
    p.box(0, 267, -16, 400, 11, 12, TIMBER[2])
    p.group = "Shutter"
    for i in range(22):
        p.box((i-10.5)*17, 137, -18, 16.8, 249, 6, rng.choice(TIMBER[:3]))
    for z in (-23, -13):
        for y in (25, 112, 221):
            p.box(0, y, z, 377, 10, 6, TIMBER[0])
    p.beam((-175, 29, -26), (177, 222, -26), 11, TIMBER[1])
    for x in (-173, -58, 58, 173):
        p.box(x, 129, 5, 7, 196, 44, TIMBER[0])
    for j in range(5):
        y = 40+j*46
        p.box(0, y, 7, 349, 7, 44, TIMBER[2])
        p.box(0, y, 29, 349, 4, 3, HONEY[1])
        if j == 4:
            continue
        for i in range(3):
            u = (i-1)*115
            for k in range(5):
                x = u+(k-2)*20
                if (i+j)%3 == 2:
                    for h in range(rng.randint(1, 3)):
                        packet(p, x, y+4+h*12.4, 17, PAPER[(i+j+k)%6])
                else:
                    bottle(p, x, y+4, 16, GLASS[(i*3+j+k//3)%7], rng.choice((1, 1.15, 1.2)))
    lamp(s, p, "stall_lamp", 128, 204, 128, 46, True)
    counter(p, rng, 64, 117, 3)
    s.marker("Plate_Soda", (36, 82, 154))
    crate(p, 161, 2, 181, SCARLET)
    planter(p, rng, -214, 0, 157, 21)
    p.end()
    p = s.part("IceChest", "Enamel")
    freezer(p, -120, 121)
    s.marker("Pin_ice", (-120, 108, 154))
    p.end()
    s.solid("CartBack", (0, 128, 2), (401, 256, 53))
    s.solid("CartFront", (0, 47, 119), (394, 95, 70))
    s.solid("CartRoof", (0, 267, 71), (444, 31, 225))
    for i in (-1, 1):
        s.solid("Post" + str(i), (i*196, 120, 150), (13, 240, 14))
    return s


def shop():
    s = Set("ShopB002", (-3900, 0, -1900), pi, 22197)
    p, rng = s.part("Market", "Timber"), s.rng
    counter(p, rng, 106, 172, 3)
    s.marker("Plate_Soda", (78, 82, 209))
    for i in range(4):
        crate(p, 268+i%2*63, 1+i//2*34, 183, SCARLET if i%2 else HONEY)
    for i in range(7):
        bottle(p, 250+14*i, 69, 178, GLASS[i], 1.4)
    for x in (-40, 392):
        p.box(x, 140, 225, 13, 280, 12, TIMBER[1])
        p.box(x, 20, 225, 25, 40, 25, ROCK[2])
        p.box(x, 40, 225, 28, 7, 27, ROCK[3])
        p.beam((x, 209, 225), (x, 294, 142), 11, TIMBER[2])
        p.box(x, 295, 148, 11, 12, 305, TIMBER[1], pitch=.10)
        s.solid("Strut" + str(x), (x, 140, 225), (17, 280, 17))
    p.box(151, 290, 225, 547, 12, 14, TIMBER[2])
    p.box(106, 211, 17, 520, 6, 23, TIMBER[1])
    for i in range(18):
        x = -134+i*28
        for j in range(rng.choice((1, 2))):
            packet(p, x, 215+j*12.4, 13, PAPER[(i//4+j)%6], 25)
    for x in (-140, 195, 368):
        p.box(x, 259, 43, 10, 111, 11, TIMBER[2])
    plate(s, p, "Shop", 100, 334, 321, 396, 66)
    lamp(s, p, "shop_lamp", 73, 239, 131, 71, True)
    planter(p, rng, 388, 0, 210, 27, True)
    tufts(p, rng, 406, 0, 252, 9, 32)
    p.end()
    p = s.part("BlueFreezer", "Enamel")
    freezer(p, -87, 175)
    p.end()
    s.solid("Counter", (111, 47, 176), (523, 93, 73))
    s.solid("ShopShelf", (118, 58, 27), (561, 116, 55))
    s.solid("BlueRoof", (0, 313, 169), (863, 32, 291))
    return s
