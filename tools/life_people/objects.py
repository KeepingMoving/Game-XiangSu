"""Pose-independent fittings. All handles use the same Godot-forward convention as the people."""
from math import cos, pi, sin, tau
from random import Random

from .geometry import BRASS, CREAM, INK, LEATHER, RED, Part, pivot, shade
from .costume import flower


def stool():
    seat = Part("Stool", None, (0, 40, 0), "Pine")
    b = seat.box
    for i, tone in enumerate(("92542e", "ac683e", "985531")):
        b(0, -3, (i-1)*14, 54, 6, 13.8, tone)
        for s in (-1, 1):
            b(s*21, -.3, (i-1)*14, 1.6, 1, 1.6, "54372c")
            b(s*17, -3, (i-1)*14 + 3, 15, 6.1, 2, shade(tone, 7))
    for s in (-1, 1):
        for t in (-1, 1):
            b(s*21, -23, t*15, 6, 34, 6, "7c4225")
            b(s*21, -37, t*15, 6.2, 5, 6.3, "60321e")
        b(s*21, -27, 0, 4, 5, 30, "995632")
        b(0, -24, s*15, 42, 5, 5, "834526")
        b(0, -9, s*16, 47, 6, 5, "69381f")
    seat.end()


def coil():
    core = pivot("Core", None, (-46, 269, -10))
    steel = Part("CoilSteel", core, finish="Steel")
    rng = Random(704)
    steel.group = "Bore"
    steel.arc(56, 120, 0, 112, ["4a4c54", "545862", "50535e", "494c57"])
    steel.arc(56, 56.8, -1, 113, "6e7077")
    steel.group = "Wound edges"
    # Concentric shoulders expose a real opening; use lower contrast at the far rim.
    for layer in range(9):
        radius = 56 + layer * 7.1
        base = ("696975", "5f6069", "626570", "5a5f67")[layer % 4]
        tones = [shade(base, rng.choice([-7, -4, 1, 3, 7])) for _ in range(32)]
        steel.arc(radius+.5, radius+6.7, -56, 2+layer%3*.45, tones)
        steel.arc(radius+.5, radius+6.7, 56, 1.5, shade(base, -4))
        steel.arc(radius+6.1, radius+6.7, -57.35, .7, shade(base, 22))
        for i in range(4):
            angle = rng.randint(0, 63) * tau/64
            steel.arc(radius+2, radius+5, -57.9, .4, rng.choice(["987564", "8e7163", "545361"]),
                      angle, angle + tau / 64, 1)
    steel.group = "Compression straps"
    for z in (-38, 38):
        steel.arc(119.5, 121, z, 6.4, "44424b")
        steel.arc(120.6, 121.7, z, 4.8, "786652")
    for a in (0.24, pi+.24):
        for end in (-1, 1):
            steel.box(88*cos(a), 88*sin(a), end*58.5, 65, 5.9, 2.4, "604e46", roll=a)
            steel.box(88*cos(a), 88*sin(a), end*59.5, 65, 3.8, 1.4, "997452", roll=a)
            steel.box(107*cos(a), 107*sin(a), end*60.4, 8, 8, 2.2, "493f3e", roll=a)
            steel.box(107*cos(a), 107*sin(a), end*62, 4, 4, 1.5, "c6a26c", roll=a)
        for r in (56., 120.):
            steel.box(r*cos(a), r*sin(a), 0, 2.4, 5.9, 118, "83654e", roll=a)
    steel.end()
    pivot("Rim", core, (0, -109, -58))
    pivot("Nest", core, (0, -52, -14))
    pillow = Part("Pillow", core, (0, -52, -14))
    b = pillow.box
    b(0, -5, 0, 72, 6, 78, "9c413a")
    b(0, -2, 0, 66, 4, 73, "f1b785")
    for i in range(9):
        for j in range(2):
            b((i-4)*7.2, -2-j*3, -37, 7.2, 3, 4, ["e97b6d", "ffdaa6", "eab487"][(i+j)%3])
    pillow.end()
    curtain = Part("Curtain", core, (-48, 7, -44))
    b = curtain.box
    for i in range(8):
        x = i*5
        h = 43 - 2*i
        b(x, 14+i*3, i%2*2, 6.5, h, 6, ("ddb698", "f8e0bb", "eec89a")[i%3], roll=-.42)
        if i in (2, 5, 7):
            flower(curtain, x, 14+i*3, -3.3, 2.6, "b34d42")
    for i in range(6):
        b(i*3, -17, i%2*2, 4, 26-i*2, 7, ("f5d49c", "dba978")[i%2], roll=.25)
    b(7, -5, 0, 18, 5, 11, RED)
    b(12, -9, -6, 5, 13, 5, "cf493b", roll=.28)
    curtain.end()


def newspaper():
    paper = Part("Newspaper", None, (43, 93, -48), "Newsprint")
    paper.obj.rotation_euler.x = -.35
    b = paper.box
    for side in (-1, 1):
        b(side*13.4, 0, 0, 26.8, 46, 1, "ece0c0")
        b(side*13.4, -.6, .15, 27, 45, 1, "e7d6ae")
        for j in range(10):
            b(side*13.4, 18-j*3.7, .7, 21-j%4, 1, .3, "998470")
    b(0, 0, 0, 1.5, 46, 2, "b4a386")
    for side in (-1, 1):
        for i in range(3):
            b(side*(5.1+i*8), 1, -.57, 6.4, 2, .32, INK)
            for j in range(11):
                b(side*(5.1+i*8), -2-j*1.8, -.56, 6.4-j%3*.5, .8, .27, "725d50")
    b(13, 10, -.6, 20, 11, .31, "9c7761")
    b(17, 11, -.79, 7, 6, .24, "5f5449")
    b(8, 9, -.8, 8, 5, .24, "766050")
    b(13, 16, -.8, 22, .8, .27, RED)
    b(13, 19, -.8, 21, 3, .27, INK)
    page = Part("Page", paper, (0, 0, -1.25), "Newsprint")
    for p, side in ((page, 1), (paper, -1)):
        b = p.box
        depth = -.35 if side > 0 else -.8
        if side > 0:
            b(13.4, 0, 0, 26.8, 46, .44, "f6e9cb")
        for j in range(8):
            w = (1.8, 2.8, 2, 2.5)[j%4]
            b(side*(3+j*3), 18, depth, w, 5-j%3, .33, RED)
        b(side*13.4, 14, depth, 24, .85, .34, "9d3a29")
        b(side*13.4, 11, depth, 23, 2, .34, INK)
        for i in range(3):
            for j in range(15):
                if i in (1, 2) and 2 <= j <= 7:
                    continue
                b(side*(5.1+i*8), 7.5-j*1.9, depth, 6.3-(i+j)%3*.5, .8, .32, "795f4b")
        b(side*17.5, -1.1, depth, 14, 10, .35, "816552")
        b(side*17.5, -4.6, depth-.2, 13.8, 3, .35, "584741")
        b(side*15, -.4, depth-.2, 5, 5, .35, "ba9972")
    # On turning the sheet the new column faces the player.
    page.group = "Reverse column"
    for j in range(6):
        page.box(3.5+j*3.9, 18, .28, 3, 4.2-j%2, .23, RED)
    page.box(13.4, 14, .31, 23, 1, .2, "955135")
    page.box(13.4, 10, .31, 22, 4, .2, INK)
    for i in range(3):
        for j in range(13):
            page.box(5.1+i*8, 5-j*2, .32, 6.3-(i+j)%4*.62, .78, .24, "755847")
    paper.end()
    page.end()


def reading():
    stool()
    coil()
    newspaper()
    # The absent host's wood rack keeps the same interaction positions.
    rack = Part("Rack", finish="Pine")
    b = rack.box
    for s in (-1, 1):
        b(-46+s*15, 76, -10, 6, 152, 6, "76462f")
        b(-46+s*15, 5, -10, 10, 10, 78, "674329")
        b(-46+s*15, 146, -10, 8, 7, 55, "b77a45")
    for y in (22, 80, 144):
        b(-46, y, -10, 35, 6, 6, "a76640")
    b(40, 35, -39, 4, 70, 4, "774b2c")
    b(40, 2, -39, 30, 4, 28, LEATHER)
    b(40, 70, -40, 37, 4, 8, "945a36")
    rack.end()


def tools():
    rod = Part("Rod", offset=(-210, 110, 0))
    b = rod.box
    b(0, -5, 14, 4, 5, 38, "71462a", pitch=.35)
    y, z = 0, 0
    for i in range(9):
        a = .63 - i*.066
        length, radius = 22, 3.6-i*.27
        dy, dz = length*sin(a), -length*cos(a)
        b(0, y+dy/2, z+dz/2, radius, radius, length+1, ("d49a3a", "ca862e")[i%2], pitch=a)
        b(0, y+dy, z+dz, radius+.6, radius+.6, 2.5, "604729", pitch=a)
        y, z = y+dy, z+dz
    pivot("RodTip", rod, (0, y, z))
    b(0, y-69, z, .50, 138, .50, "efe0ad")
    b(0, y-138, z, 3.6, 7, 3.6, "c5422e")
    b(0, y-141, z, 3.6, 3, 3.6, CREAM)
    rod.end()

    ladle = Part("Ladle", offset=(-135, 110, 0), finish="Enamel")
    b = ladle.box
    b(0, 1, -14, 3, 3, 61, "c58a48")
    b(0, 1, 10, 4, 4, 15, "96532f")
    b(0, -1, -48, 15, 4, 14, "91999b")
    b(0, 2, -48, 20, 4, 17, "c8d1ce")
    b(0, 4, -48, 15, 1, 14, "e0a540")
    ladle.end()

    broom = Part("Broom", offset=(-60, 92, 0))
    b = broom.box
    b(0, -5, 0, 3.5, 128, 3.5, "996035")
    for i in range(-5, 6):
        b(2.6*i, -76, 0, 3.5, 29, 7+i%2*3, ("c28539", "dfab59", "b8793d")[i%3], roll=i*.115)
    b(0, -65, 0, 18, 5, 11, RED)
    b(0, -71, 0, 24, 3, 11, "784627")
    broom.end()

    scale = Part("ScaleBeam", offset=(15, 110, 0))
    b = scale.box
    b(0, -12, 0, 68, 3, 4, "784324")
    b(0, -6, 0, 3, 16, 3, BRASS)
    for i in range(10):
        b(-30+i*6, -12, -2, 1, 3, 1, CREAM)
    for side in (-1, 1):
        for s in (-1, 1):
            b(side*26+s*4, -25, 0, 1, 29, 1, LEATHER, roll=s*.28)
        b(side*26, -39, 0, 21, 2, 21, BRASS)
        b(side*26, -41, 0, 16, 3, 16, "a67536")
    b(26, -33, 0, 8, 9, 8, "524f4a")
    scale.end()

    wrench = Part("Wrench", offset=(80, 110, 0), finish="Steel")
    b = wrench.box
    b(0, 2, -5, 5, 3, 40, "919b9f")
    b(0, 2, 6, 6, 4, 18, "a7432c")
    b(0, 2, -23, 14, 4, 6, "a9b6b9")
    for s in (-1, 1):
        b(6*s, 2, -28, 4, 4, 8, "b2c0c1")
    wrench.end()

    linen = Part("Linen", offset=(145, 110, 0))
    b = linen.box
    for i in range(8):
        b((i-3.5)*6, -14, i%2*2, 6, 32, 4, ("81b0b3", "aed3ce")[i%2])
        b((i-3.5)*6, -25, i%2*2, 6, 3, 4.3, CREAM)
    for x in (-13, 5, 16):
        flower(linen, x, -10, -2.4, 3, "fce9bf")
    linen.end()

    parcel = Part("Parcel", offset=(215, 110, 0))
    b = parcel.box
    b(0, 0, 0, 44, 29, 32, "ce9154")
    b(0, 13, 0, 45, 5, 33, "daa668")
    b(0, 1, 0, 4, 30, 34, LEATHER)
    b(0, 1, 0, 46, 30, 4, LEATHER)
    b(12, 1, -16, 14, 9, 1, CREAM)
    b(15, 3, -17, 4, 3, 1, RED)
    for i in range(2):
        b(11, -i*2, -17, 9, .7, 1, INK)
    parcel.end()


def tableware():
    cup = Part("Cup", offset=(-175, 90, 110), finish="Enamel")
    b = cup.box
    b(0, 0, -12, 16, 17, 16, "ece2c9")
    b(0, 8, -12, 17, 2, 17, "23556d")
    b(0, 9, -12, 14, 1, 14, "976140")
    b(0, 0, 1, 3, 13, 3, "ebe3cc")
    for s in (-1, 1):
        b(0, s*5, -2, 3, 3, 8, "e2d9bd")
        b(s*5, -3, -20, 4, 2.5, 1, "5c9259")
    flower(cup, 0, 0, -20, 3.2, RED)
    cup.end()

    tray = Part("Tray", offset=(-95, 90, 110))
    b = tray.box
    b(0, 0, 0, 59, 3, 40, "9f5b32")
    for s in (-1, 1):
        b(s*28, 3, 0, 3, 5, 40, "b87740")
        b(0, 3, s*19, 58, 5, 2, "c7864c")
    for i, side in enumerate((-1, 1)):
        x = side*13
        b(x, 4, 0, 17, 5, 16, "e8dac3")
        b(x, 8, 0, 22, 4, 20, "fff2d8")
        b(x, 10, 0, 22.5, 1, 20.5, ("396da1", "b74937")[i])
        b(x, 11, 0, 19, 1.3, 17, "d89f49")
        for j in range(3):
            b(x-5+j*5, 12, -4+j*3, 5, 2, 4, ("feeed2", "568337", "c95234")[j])
        flower(tray, x, 7.6, -10, 1.7, ("396da1", "b74937")[i])
    tray.end()

    chalk = Part("Chalk", offset=(-20, 90, 110))
    chalk.box(0, 0, -7, 2.6, 2.6, 18, "fff7d6")
    chalk.box(0, 0, -16, 2, 2, 2, "f7db8a")
    chalk.end()

    kite = Part("Kite", offset=(55, 90, 110))
    b = kite.box
    b(0, 0, 0, 15, 6, 7, LEATHER)
    b(0, 0, 0, 8, 9, 10, CREAM)
    b(0, 43, -33, .8, 110, .9, CREAM, pitch=-.645)
    b(0, 94, -72, 41, 41, 3, "bc4142", roll=pi/4)
    b(0, 94, -72, 31, 31, 4, "f09e36", roll=pi/4)
    b(0, 94, -72, 20, 20, 5, "2c8790", roll=pi/4)
    for s in (-1, 1):
        b(s*20, 93, -72, 18, 9, 5, CREAM)
        b(s*34, 91, -72, 11, 8, 4, "cb3c38")
        b(s*32, 83, -72, 4, 18, 3, "edb342", roll=-s*.34)
    kite.end()

    can = Part("Can", offset=(155, 90, 110), finish="Enamel")
    b = can.box
    b(0, 0, 0, 4, 4, 31, "396f62")
    for s in (-1, 1):
        b(0, -8, s*14, 4, 16, 4, "438275")
    b(0, -26, 0, 27, 26, 32, "568e7d")
    b(0, -14, 0, 28, 3, 33, "8ab59b")
    b(0, -36, 0, 28, 3, 33, "3e6c64")
    b(0, -24, -27, 6, 7, 35, "497e71", pitch=-.54)
    b(0, -14, -42, 11, 11, 5, BRASS, pitch=-.54)
    can.end()


def trades():
    """What people are carrying depends on both their occupation and their job."""
    steel = Part("SmallCoil", offset=(-190, 88, 200), finish="Steel")
    steel.arc(8, 19, -9, 16, ["747981", "636777"], steps=20)
    for end in (-1, 1):
        for i in range(4):
            steel.arc(8.3+i*2.7, 10.6+i*2.7, -9+8.1*end, .8, "a19c96", steps=20)
        steel.box(end*13, 0, -9, 12, 2.8, 19, "9e693d")
    steel.end()

    basket = Part("Creel", offset=(-120, 88, 200))
    b = basket.box
    for j in range(8):
        w = 37-abs(j-4)*2
        b(0, -11+3*j, 0, w, 3, w-4, ("996036", "b7793a")[j%2])
        for s in (-1, 1):
            for i in range(4):
                b(s*(w/2), -11+3*j, -10.5+i*7, 1.5, 3, 3, ("c88544", "d39649")[(j+i)%2])
                b(-10.5+i*7, -11+3*j, s*(w/2-2), 3, 3, 1.5, ("d7944b", "ba8140")[(j+i)%2])
    b(0, 12, 0, 33, 3, 29, "794725")
    b(0, 14, 0, 27, 2, 22, "553828")
    for s in (-1, 1):
        b(19*s, 3, 0, 6, 12, 4, LEATHER)
        b(18*s, 10, 0, 8, 3, 4, "975b34")
        b(10+s*4, 19, 0, 7, 14, 4, "669e9b", roll=-s*.65)
    basket.end()

    quilt = Part("Quilt", offset=(-50, 88, 200))
    b = quilt.box
    for i, colour in enumerate(("d97963", "ffdfa5", "cd5c4d")):
        b(0, 8*i-8, 0, 43-i, 8, 33, colour)
        b(0, 8*i-6, -16.5, 38, 1.8, 1, shade(colour, -34))
    for x in (-12, 0, 12):
        flower(quilt, x, 8, -17.3, 2.7, "ffcc7e")
    for x in (-8, 8):
        b(x, 0, 0, 3, 25, 35, "738c9b")
    quilt.end()

    parcel = Part("Letter", offset=(15, 88, 200))
    b = parcel.box
    b(0, 3, -6, 21, 14, 1.5, CREAM)
    b(7, 7, -7, 4, 4, 1, RED)
    for j in range(3):
        b(-1, 4-3*j, -7, 12, .8, .7, "76614c")
    parcel.end()

    fan = Part("Fan", offset=(90, 88, 200))
    b = fan.box
    for i in range(-5, 6):
        a = i*.24
        b(-23*sin(a), 23*cos(a), -i*.31, 8, 16, 1.1, ("ae3042", "e16b61")[i%2], roll=a)
        b(-30*sin(a), 30*cos(a), -i*.31-.5, 8, 2, 1.2, BRASS, roll=a)
        b(-13*sin(a), 13*cos(a), -i*.31-1, 1.2, 27, 1, "c38542", roll=a)
    b(0, 0, 0, 4, 8, 6, LEATHER)
    fan.end()

    ball = Part("Ball", offset=(157, 88, 200))
    b = ball.box
    for i, w in enumerate((12, 19, 25, 28, 29, 28, 25, 19, 12)):
        b(0, 4*(i-4), -14, w, 4, w, "f5e5bb" if i not in (0, 4, 8) else "396073")
    b(0, 0, -28, 8, 10, 2, "395569")
    ball.end()

    rods = Part("Bamboo", offset=(-188, 104, 290))
    b = rods.box
    for j in range(-2, 3):
        b(0, j*4, 0, 82+4*j, 4.2, 5, ("a5a354", "82934d")[j%2])
        for i in range(-2, 3):
            b(i*15+j, j*4, 0, 2, 4.6, 5.6, "b4af76")
    for s in (-1, 1):
        b(s*13, 0, 0, 3, 23, 7, "825833")
    rods.end()

    light = Part("Lantern", offset=(-105, 104, 290))
    b = light.box
    b(0, 0, 0, 19, 3, 3, LEATHER)
    for s in (-1, 1):
        b(8*s, -7, 0, 3, 16, 3, LEATHER)
        b(0, -25+s*10, 0, 25, 4, 23, "7a4333")
        for z in (-9, 9):
            b(10*s, -25, z, 2, 20, 2, "b77631")
    b(0, -25, 0, 20, 19, 18, "ffce53")
    b(0, -26, -9, 9, 9, 2, "fff5ad", roll=pi/4)
    light.end()

    ticket = Part("Ticket", offset=(-45, 104, 290))
    b = ticket.box
    b(0, 3, -6, 19, 11, 2, "f3dca9")
    b(-6, 3, -7, 4, 11, 1, "c44b3b")
    b(2, 6, -7, 10, 2, 1, "b54f36")
    b(2, 2, -7, 9, 2, 1, "6a4735")
    ticket.end()

    bench = Part("LowBench", offset=(29, 104, 290), finish="Pine")
    b = bench.box
    b(0, 0, 0, 45, 6, 30, "a36236")
    for s in (-1, 1):
        for z in (-10, 10):
            b(s*17, -15, z, 5, 27, 5, "764125")
        b(s*17, -20, 0, 4, 5, 23, "a06030")
    bench.end()


def equipment():
    tools()
    tableware()
    trades()
