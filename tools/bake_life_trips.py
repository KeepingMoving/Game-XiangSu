"""Original movable parts for the six coach activities. Centimetres in Y-up game space.
blender -b --factory-startup --python-exit-code 1 -P tools/bake_life_trips.py -- SOURCE [--verify]
The BLEND is an exploded view. Its local origins are also gameplay pivots.
"""
from pathlib import Path
from math import tau, sin, cos
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import bake_life_set as bake
from life_set.kit import Set, TIMBER, MILK, HONEY, BLUE, SCARLET, GREEN, GOLD, INK, TEAL, ROCK


def kitchen(s):
    p = s.part("Steamer", pos=(-160, 0, 0))
    p.group = "WovenBamboo"
    p.band(0, 1, 0, 30, 2, HONEY[0])
    p.band(0, 11, 0, 29, 18, HONEY[2:5], bore=26)
    for j in range(5):
        p.band(0, 2+j*4.65, 0, 30, 2, HONEY[1 if j%2 else 3], bore=26)
    for j in range(6):
        a = j*tau/6
        p.box(sin(a)*29, 10, cos(a)*29, 4, 19, 2.5, SCARLET[2], yaw=a)
        p.box(sin(a)*30, 14, cos(a)*30, 1.7, 3, 1, GOLD, yaw=a)
    p.group = "Pleats"
    for x, z in [(-10, -10), (10, -10), (0, 10)]:
        for h, r in [(15,9),(20,10),(25,7),(28,2.5)]:
            p.band(x, h, z, r, 5, MILK[4] if h>15 else MILK[3], steps=8)
        for i in range(5):
            a = i*tau/5
            p.box(x+4*sin(a), 27, z+4*cos(a), 2, 3, 5, MILK[3], yaw=a)
        p.box(x, 30.8, z, 3, 1, 3, SCARLET[2])
    p.end()
    p = s.part("Brazier", pos=(-60, 0, 0))
    p.group = "Kiln"
    for i in range(5):
        p.band(0, 6+i*12, 0, 32-i%2, 11.6, ("ac4935","99402e","c4583a"), steps=8)
    p.box(0, 23, 29, 32, 29, 6, INK)
    for i in range(4):
        p.box(-10+i*7, 20, 33, 6, 13+i%3*4, 2, SCARLET[4])
        p.box(-10+i*7, 18, 34, 5, 9, 2, GOLD)
    for j in [-1, 1]:
        p.box(j*19, 23, 29, 6, 31, 8, TIMBER[3])
    p.box(0, 40, 27, 47, 6, 13, TIMBER[1])
    p.group = "Flue"
    p.band(0, 61, 0, 39, 7, ROCK[1:3])
    p.band(0, 67, 0, 35, 6, BLUE[0], top=40)
    p.band(0, 71, 0, 41, 4, BLUE[2])
    p.end()
    p = s.part("SteamLid", "Patina", (52, 0, 0))
    p.band(0, 1.5, 0, 41, 3, MILK[1])
    p.band(0, 6, 0, 39, 6, (TEAL,"478a80","568c8b"), top=30)
    p.band(0, 10, 0, 30, 2, BLUE[0], bore=25)
    for x in range(-21,22,6):
        p.box(x, 10, 0, 4, 3, 44-abs(x)*.8, TIMBER[4])
    p.box(0, 5, 43, 8, 5, 19, SCARLET[2])
    for d in (-1,1):
        p.box(d*6, 5, 44, 5, 6, 19, GOLD, yaw=-d*.81)
        p.box(d*36, 8, 0, 22, 5, 10, TIMBER[2])
        p.box(d*41, 8, 0, 12, 7, 12, TIMBER[0])
    p.end()
    p = s.part("BambooTray", pos=(181, 0, 0))
    for j in range(11):
        p.box((j-5)*8, 3, 0, 7.8, 6, 84, HONEY[1+j%3])
    for d in (-1,1):
        p.box(d*32, 5, 0, 3, 5, 86, SCARLET[1])
        p.box(0, 5, d*39, 89, 4, 4, TIMBER[2])
        p.box(d*41, 8, 0, 5, 8, 32, TIMBER[0])
    p.end()


def egg(s):
    p = s.part("Paddle", pos=(-166, 0, 135))
    p.group = "LaminatedBoard"
    for j in range(6):
        p.box((j-2.5)*11, 11, 0, 11.3, 22, 7, HONEY[(j%3)+1])
        if j in [0,5]:
            p.box((j-2.5)*11, 11, 0, 5, 23, 8, SCARLET[2])
    p.box(0, 19, 0, 65, 3, 8, MILK[3])
    p.box(0, 12, 4, 40, 5, 2, TEAL)
    p.band(0,-3,0,11,6,BLUE[1], steps=8)
    p.box(37, 13, 0, 13, 8, 8, TIMBER[0])
    p.box(45, 13, 0, 8, 11, 11, GOLD)
    p.end()
    p = s.part("Bowl", "Patina", (-52, 0, 135))
    for y, r, h, base, color in [
        (2, 18, 4, 0, BLUE[1]),(6, 26, 6, 0, MILK[3]),(12, 32, 8, 24, MILK[4]),
        (17, 33, 3, 28, BLUE[1]),(20, 35, 4, 29, MILK[4]),(23,36,3,29,BLUE[2])]:
        p.band(0,y,0,r,h,color,bore=base)
    for j in range(12):
        a = tau*j/12
        p.box(32*cos(a),12,32*sin(a),4,6,4,BLUE[2],roll=.77)
    p.end()
    p = s.part("Chime", "Patina", (43,0,135))
    for y, r, h, color in [(0,12,3,HONEY[1]), (3,10,3,GOLD),(10,8,12,HONEY[3]),(17,7,3,GOLD),(21,2,6,SCARLET[2])]:
        p.band(0,y,0,r,h,color,steps=8)
    p.box(0,-3,0,6,7,6,TIMBER[0])
    p.box(0,-11,0,5,11,3,SCARLET[2],roll=-.19)
    p.end()

def cat(s):
    # The little cat flap opens fully when its rope is pulled. Blue calico stencil.
    p = s.part("Lintel", pos=(-142,0,298))
    p.group = "Tenons"
    for side in (-1,1):
        p.box(side*59, 76, 0, 11, 152, 17, TIMBER[1])
        p.box(side*59, 9, 0, 17, 18, 22, ROCK[2])
        p.box(side*59, 125, 0, 16, 14, 27, TIMBER[2])
        p.beam((side*56,111,0),(side*34,136,0),6,TIMBER[3])
        p.box(side*56, 131, 0, 31, 6, 39, SCARLET[1])
        p.box(side*59, 119, 10, 7, 8, 5, GOLD)
    p.box(0,144,0,149,14,30,SCARLET[1])
    for j in range(15):
        p.box((j-7)*10,152,0,10.5,5,46,BLUE[(j%2)+1])
        p.box((j-7)*10,155,0,4,4,48,BLUE[(j%2)+2])
    p.box(-64,102,0,5,17,7,TEAL)
    p.box(-64,110,0,10,10,6,HONEY[3])
    p.end()
    p = s.part("Calico", pos=(0,143,298))
    p.group = "PrintedDots"
    for i in range(10):
        x = (i-4.5)*10
        z = 2*(i%2)
        p.box(x,-63,z,10.3,126,4,BLUE[1+i%3])
        for y in [-19,-105,-111]:
            p.box(x,y,z,10.4,3,5,MILK[4])
        for j in range(6):
            y = -30-j*12
            if (i+j)%2==0:
                p.box(x,y,z,3.5,3.5,6,"b8d4cd",roll=.785)
    for d in [-1,1]:
        p.box(d*10,-64,4,16,19,3,MILK[4])
        p.box(d*13,-53,4,10,11,4,MILK[4])
        p.box(d*9,-65,7,5,6,2,INK)
        p.box(d*6,-72,6,7,3,2,HONEY[2])
    p.box(0,-64,4,13,20,4,MILK[4])
    p.box(0,-69,7,5,4,2,SCARLET[3])
    p.end()
    p = s.part("ReedMat", pos=(140,0,299))
    p.group = "Straw"
    for i in range(17):
        p.box((i-8)*6,2,0,6.1,4,82,HONEY[2+i%3])
        for d in [-1,1]:
            p.box((i-8)*6,4,d*35,6.1,3,6,SCARLET[1+i%2])
    for d in [-1,1]:
        p.box(d*52,4,0,6,8,84,TEAL)
        for j in range(9):
            p.box((j-4)*12,2,d*45,4,4,12,HONEY[3])
    p.end()


def lane(s):
    p = s.part("Smells", pos=(-196,0,464))
    p.group = "Stool"
    p.box(0,44,0,112,8,42,TIMBER[3])
    for x in [-47,47]:
        for z in [-12,12]:
            p.box(x,21,z,7,43,7,TIMBER[1])
    p.box(0,24,0,94,6,6,TIMBER[2])
    p.group = "Apron"
    for i in range(6):
        p.box(-46+i*7,51,7,7.2,7,34,BLUE[1+i%3])
        p.box(-46+i*7,43,23,7.2,21,4,BLUE[2+i%2])
        p.box(-46+i*7,37,25,7.2,3,2,MILK[3])
    for j in [-1,1]:
        p.beam((-32,55,4),(-31+j*12,55,14),3,MILK[4])
    p.group = "Leaves"
    for i in range(6):
        p.box(27,49+i*2.7,1,8,4,51,GREEN[1+i%4],yaw=.52+i*.33,roll=.13)
    p.box(26,58,1,6,21,32,SCARLET[2])
    p.end()
    p = s.part("DyeTub", pos=(-70,0,464))
    p.group = "Lacquer"
    p.band(0,19,0,29,38,TIMBER[1:4],bore=26)
    for y in [5,29,38]:
        p.band(0,y,0,31,4,BLUE[1],bore=25)
    p.band(0,31,0,25,4,"ee8c83")
    for i in range(5):
        x=(i-2)*5
        p.box(x,36,20,5.1,8,26,("bb534c","e66c5c","f09778")[i%3])
        p.box(x,27,32,5.2,25,5,("d35e56","ff987f")[i%2])
        p.box(x,19,35,5.1,4,2,MILK[4])
    p.box(-13,38,1,5,47,5,TIMBER[1],roll=.38)
    p.end()
    p = s.part("Radio", "Patina", (53,0,464))
    p.group = "Valves"
    p.box(0,46,0,118,88,32,TEAL)
    p.box(0,93,0,124,8,42,TIMBER[3])
    p.box(0,52,16,108,50,3,BLUE[0])
    p.box(0,15,16,108,12,3,BLUE[1])
    for x in [-36,0,36]:
        p.box(x,49,18,30,35,4,HONEY[2])
        p.box(x,50,20,27,31,4,MILK[4])
        p.box(x,67,21,9,5,4,SCARLET[2])
        p.box(x,16,19,17,5,6,HONEY[3])
    p.group = "Horn"
    for j in range(5):
        p.box(0,99+j*3,0,80-j*6,4,30-j*3,TIMBER[j%4])
    p.box(0,125,0,8,23,8,BLUE[0])
    for i, w in enumerate([13,15,19,29,41]):
        p.box(0,138,5+i*6,w,w,7,BLUE[1+i%3])
    p.box(0,138,32,35,35,3,BLUE[0])
    p.box(0,138,35,12,12,7,GOLD)
    p.box(0,106,22,27,13,15,SCARLET[2])
    p.box(0,114,22,21,4,13,SCARLET[4])
    p.end()
    p = s.part("TrayTable", pos=(197,0,464))
    for d in [-1,1]:
        for z in [-23,23]:
            p.box(d*42,31,z,7,62,7,TIMBER[1])
            p.box(d*42,6,z,8,12,8,SCARLET[2])
        p.box(0,49,d*23,88,12,7,TIMBER[3])
    for i in range(5):
        p.box(0,63,(i-2)*13,103,6,13.2,TIMBER[2+i%3])
    p.box(0,67,4,55,2,61,BLUE[2])
    for x in [-16,16]:
        p.band(x,71,0,8,7,MILK[4],top=12)
        p.band(x,75,0,12,2,BLUE[2],bore=8)
        p.band(x,76,0,8,3,HONEY[3])
        p.box(x,81,6,2,3,24,MILK[4],pitch=-.43)
    p.end()


def scenery():
    s = Set("Excursion", (0,0,0))
    kitchen(s)
    egg(s)
    cat(s)
    lane(s)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--")+1:]
    if "--verify" not in args and (Path(args[0]) / "trips.blend").exists():
        raise SystemExit("Please select a fresh directory to preserve existing edits.")
    bake.MODELS = {"trips": (scenery, "Steamer", 5)}
    bake.DEST = bake.DEST.parent.parent / "activities" / "tour"
    bake.main()
