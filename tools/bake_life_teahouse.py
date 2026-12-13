"""Lake walk, B027 eaves and B008 reed screen.
blender -b --factory-startup --python-exit-code 1 -P tools/bake_life_teahouse.py -- <source folder> [--verify]
All movable pieces use their base centre. Authored here in centimetres.
"""
from math import cos, sin, tau
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
import bake_life_set as bake
from life_set.kit import Set, TIMBER, MILK, BLUE, GREEN, SCARLET, TEAL, GOLD, HONEY


def basin(scene):
    pan = scene.part("Enamel", "Patina")
    pan.group = "IvoryInside"
    pan.band(0, 1.5, 0, 28, 3, BLUE[1], steps=20)
    pan.band(0, 3.1, 0, 27, 1.5, MILK[4], steps=20)
    for i in range(6):
        r = 27.5 + i*1.65
        pan.band(0, i*3+4, 0, r, 3.1, MILK[4-i%2], bore=r-2.5, top=r+1.7, steps=20)
    pan.band(0, 20.8, 0, 39.6, 2.5, BLUE[1], bore=35.3, steps=20)
    pan.band(0, 19, 0, 37.7, 2.1, BLUE[2], bore=35.1, steps=20)
    pan.group = "FishAndTeaRose"
    for j in range(8):
        a = j*tau/8
        for i in range(6):
            dx = sin(tau*i/6)*3.9
            dy = cos(tau*i/6)*3.9
            r = 33 + dy*.55
            pan.box(r*sin(a)+dx*cos(a), 11.3+dy, r*cos(a)-dx*sin(a), 3.2, 3.1, 2.6,
                    SCARLET[2+i%2] if j%2 else BLUE[2+i%2], yaw=a)
        pan.box(33.6*sin(a), 11.3, 33.6*cos(a), 3, 4.4, 3, GOLD, yaw=a)
    for i in range(5):
        ang = i*.45
        pan.box(6+cos(ang)*10, 4.07, -5+sin(ang)*10, 2+i, .7, 4, SCARLET[1+i%3], yaw=-ang)
    for d in (1,-1):
        pan.box(d*39, 19.8, 0, 7, 3.3, 13, BLUE[0])
        pan.box(d*40, 20.6, 0, 6, 2.3, 11, BLUE[3])
    pan.end()


def pail(scene, label, tint):
    piece = scene.part(label, "Patina")
    piece.band(0, 1, 0, 8.7, 2, tint)
    piece.band(0, 11.7, 0, 9.2, 20.5, MILK[4], top=10.7)
    piece.band(0, 22, 0, 11.4, 2, tint, bore=9.5)
    piece.band(0, 22, 0, 9.4, .68, "c77732")
    for j in range(5):
        piece.box(sin(j*tau/5)*3, 11+cos(j*tau/5)*3, 9.6, 3, 3, 1.7, tint)
    piece.box(0, 11, 10.1, 3, 3, 2, GOLD)
    piece.beam((9, 17, 0), (16, 18, 0), 3, tint)
    piece.beam((16, 18, 0), (14, 7, 0), 3, tint)
    piece.beam((14, 7, 0), (9, 6, 0), 3, tint)
    piece.end()


def bamboo(scene):
    body = scene.part("Veranda")
    body.group = "GreenBamboo"
    for s in [-1,1]:
        for i in range(3):
            body.box(161*s, 135, -56+i*67, 12, 270, 12, GREEN[1])
            for k in range(8):
                body.box(161*s, 27+k*32, -56+i*67, 13.5, 4, 13.5, GREEN[2+k%2])
        body.box(161*s, 266, 12, 14, 13, 158, TIMBER[1])
        body.beam((162*s, 211, 71), (112*s, 257, 71), 8, HONEY[2])
        body.box(s*108, 264, 11, 9, 10, 145, TIMBER[2])
    body.box(0, 261, 74, 349, 15, 13, TIMBER[2])
    body.box(0, 266, -54, 349, 12, 13, GREEN[1])
    body.group = "BreezyCanopy"
    for i in range(21):
        body.box((i-10)*16.2, 275, 14, 16, 6, 152, HONEY[1+i%3])
        body.box((i-10)*16.2, 273, 90, 14, 9, 5, TIMBER[2+i%3])
        body.box((i-10)*16.2, 274, 93, 11, 6, 3, HONEY[2+i%3])
    for k in range(7):
        body.box(0, 255-k*10, -58, 318, 8.5, 6, HONEY[3-k%2])
    for i in range(13):
        z = (i-6)*10.5+12
        body.box(-165, 154, z, 6, 197, 9.6, HONEY[1+i%4])
    for h in [78, 167, 236]:
        body.box(-161, h, 10, 4, 5, 138, GREEN[0])
    for s in [-1,1]:
        body.box(159*s, 264, 80, 14, 5, 8, MILK[2])
    body.end()
    shade = scene.part("Reeds")
    shade.group = "Lacing"
    for i in range(19):
        shade.box(0, -4-i*5.15, 0, 309, 4.7, 4, HONEY[1+i%4])
    for x in [-141,-117,-80,-21,21,80,117,141]:
        shade.box(x, -51, 2, 1.9, 102, 3.4, TIMBER[1])
    shade.box(0,-101,0,315,7.5,8, GREEN[1])
    shade.end()
    # The blind rolls up at the back. A separate woven loop hangs off the
    # front pulley so the player's grip never shrinks with the reeds.
    knob = scene.part("Pull")
    knob.group = "TwistedLoop"
    for side in (-1, 1):
        knob.beam((0, 34, 0), (8*side, 15, 0), 3.0, SCARLET[2])
        knob.beam((8*side, 15, 0), (0, 2, 0), 3.0, SCARLET[3])
        knob.box(side*4, -3, 0, 7, 9, 8, SCARLET[1])
    knob.group = "LuckKnot"
    for i, (y, width, pigment) in enumerate(((3, 9, GOLD), (0, 14, SCARLET[3]), (-4, 12, SCARLET[4]), (-8, 7, GOLD))):
        knob.box(0, y, 0, width, 4, width, pigment)
    knob.group = "Fringe"
    for i in range(5):
        knob.beam(((i-2)*1.44, -9, 0), ((i-2)*3.27, -25+2.2*abs(i-2), 0), 3.25, SCARLET[2+i%3])
    knob.end()


def bench(scene, label, w, d, h):
    top = scene.part(label)
    for s in (-1,1):
        for j in (-1,1):
            top.beam((s*w*.41,1,j*d*.42),(s*w*.32,h-3,j*d*.32),7,TIMBER[1])
            top.box(s*w*.41,5,j*d*.42,8,6,8,TIMBER[0])
        top.box(s*w*.37,h*.49,0,5,6,d*.75,HONEY[1])
    top.box(0,h*.49,0,w*.76,6,5,TIMBER[2])
    for i in range(4):
        top.box(0,h-3,(i-1.5)*d/4,w,6,d/4-.55,HONEY[1+i%3])
        for s in (-1,1):
            top.box(s*w*.4,h,(i-1.5)*d/4,2,.7,2,TIMBER[1])
    top.end()


def scenery():
    scene = Set("Quiet", (0,0,0))
    basin(scene)
    pail(scene,"RedCup",SCARLET[2])
    pail(scene,"BlueCup",BLUE[2])
    bamboo(scene)
    bench(scene,"Seat",82,43,42)
    bench(scene,"Companion",86,41,41)
    bench(scene,"TeaStand",94,51,48)
    bench(scene,"ShoreRack",98,70,58)
    channel=scene.part("Runoff")
    for x in range(-4,5):
        channel.box(x*34, 0, -30, 34, 6, 26, BLUE[1+abs(x)%2])
        for z in (-43,-17):
            channel.box(x*34, 7, z, 34, 13, 4, BLUE[2+abs(x)%2])
    channel.box(0, -9, -13, 14, 15, 62, GREEN[2],pitch=.16)
    for s in [-1,1]:
        channel.box(8*s, -3, -11, 4, 14, 65, GREEN[1],pitch=.16)
    channel.band(1, -20, 13, 9, 7, HONEY[2],bore=6)
    for x in (-147,147):
        channel.box(x,61,-33,6,132,8,TIMBER[1])
        channel.beam((x,7,-19),(x,57,-74),6,TIMBER[2])
    channel.end()


if __name__ == "__main__":
    bake.MODELS = {"teahouse": (scenery, "Enamel", 5)}
    bake.DEST = bake.DEST.parent.parent / "activities" / "porch"
    bake.main()
