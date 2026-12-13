"""Blender 5.1.2. Local assets for B052, centimetres. Uses project kit.
blender -b -t 4 --factory-startup --python-exit-code 1 -P tools/bake_life_crater.py -- <art> <crater> [--verify]
"""
import json
import sys
from math import sin, cos, tau
from pathlib import Path

sys.dont_write_bytecode = True
args = sys.argv[sys.argv.index("--")+1:]
src, dst = (Path(x).resolve() for x in args[:2])
helpers = Path(__file__).resolve().parent
sys.path.insert(0, str(helpers))
from bake_life_set import MODELS, assemble
from life_set.kit import Set, HONEY, TIMBER, BLUE, GOLD, GREEN, SCARLET, TEAL, MILK, INK, basket, tufts

def props():
    s = Set("B052", (0, 0, 0), seed=153)
    rng = s.rng
    n = 0
    def part(name, finish="Timber"):
        nonlocal n
        p = s.part(name, finish, (220*(n%5-2), 0, 185*(n//5-1)))
        n += 1
        return p
    p = part("BambooNet")
    basket(p, rng, 0, -58, 0, 86, 58, False)
    for i in range(32):
        a = tau*i/32
        for j in range(6):
            r = 75 + j*2.6 + (i+j)%2*1.8
            p.box(r*sin(a), -53+j*9.2, r*cos(a), 17.5, 7, 2.6, HONEY[(i+j*3)%4+1], yaw=a)
        p.box(89*sin(a), -3, 89*cos(a), 3, 10, 12, TIMBER[1] if i%4==0 else HONEY[3], yaw=a)
    for side in (-1,1):
        p.box(side*53, -32, 64, 7, 46, 7, SCARLET[2], roll=side*.67)
        p.box(side*40, -55, 62, 10, 18, 9, SCARLET[3], roll=side*.17)
        p.box(side*40, -58, 62, 11, 3, 10, GOLD)
    p.end()

    p = part("FlyCell", "Patina")
    p.box(0, 0, 0, 33, 40, 25, "774433")
    p.box(0, -1, 0, 31, 41, 27, "da7928")
    p.box(0, 0, 13.7, 27, 29, 3, "eca939")
    p.box(0, 2, 15, 20, 19, 3, "8a502c")
    p.box(0, 2, 16, 15, 14, 3, "3f322e")
    for side in (-1,1):
        p.box(0, side*18, 0, 38, 6, 30, "475357")
        p.box(0, side*15, 0, 36, 2, 28, "d5c48a")
        p.box(side*11, 23, 0, 8, 6, 12, "b2b094")
        for j in range(5):
            p.box(side*16.5, j*5-10, 0, 2, 2, 17, "874c2b")
        for j in (-1,1):
            p.box(side*14, j*18, 15.75, 3, 3, 2, "bac2b0")
    p.end()
    p = part("Towel", "Cotton")
    p.box(0, -17, 0, 43, 10, 35, MILK[4])
    for side in (-1,1):
        p.box(side*18, -1, 0, 9, 23, 35, MILK[3], roll=side*-.15)
        p.box(side*18, -7, 0, 11, 5, 36, "97c0d6")
        p.box(side*19, -2, 0, 10, 2, 36, BLUE[3])
        p.box(side*12, -13, 18, 15, 13, 7, MILK[4])
    p.box(0, -12, 20, 16, 9, 6, "95b4c3")
    p.box(3, -17, 21, 11, 10, 5, "d3e8e5", roll=.45)
    p.end()
    p = part("HotRadio","Patina")
    p.box(0, 32, 0, 84, 64, 38, "7b4832")
    p.box(0, 32, 20, 77, 55, 5, "e5a450")
    p.box(0, 30, 24, 69, 41, 4, "472d25")
    p.box(0, 42, 27, 62, 10, 3, "cfdfaa")
    for i in range(-10,11):
        p.box(i*2.7,40,29,1,6 if i%3==0 else 3,1, "78432b")
    p.box(9, 42, 29.3, 2, 12, 1, SCARLET[2])
    for i in range(10):
        p.box(i*4.5-31,22,27,2.1,19,2.4,HONEY[(i+1)%3])
    for j in (15,27):
        p.box(j,23,28,10,10,8,"bfd2c5")
        p.box(j+1,24,32,2,6,1,INK, roll=-.33)
    for side in (-1,1):
        p.box(28*side,71,0,5,16,6,INK)
    p.box(0,78,0,61,5,6,INK)
    p.beam((-34,64,-13),(-52,138,-11),2.5,"aaa991")
    p.box(-52,138,-11,4,5,4,"fee49f")
    p.end()
    p = part("ReedShelf")
    for side in (-1,1):
        for j in (-1,1):
            p.box(side*29, 35, j*20, 8, 70, 8, TIMBER[1])
        p.box(0,24,side*19,63,5,5,TIMBER[0])
    for j in range(7):
        p.box((j-3)*10,72,0,9.5,7,58,HONEY[1+j%4])
    p.end()
    p = part("CoolBasin","Enamel")
    p.band(0,11,0,23,22,("dae1cb","e2e9dc"),top=32, bore=21,steps=16)
    p.band(0,21,0,33,4,BLUE[2],bore=28,steps=16)
    p.band(0,19,0,29,1.5,"58c8d0",steps=16)
    for i in range(3):
        p.box(10,21+i*4,10,28,5,22,MILK[4], yaw=.06*i)
        p.box(17,21+i*4,10,4,6,23,BLUE[4])
    for i in range(6):
        p.box(-8-i*2.6,24-i*3.7,21+i*1.6,15,6,7,MILK[3] if i%3 else "85b1c3")
    p.end()
    p = part("Lotus")
    greens = ("4d842e", "6d992d", "80a835", "93b436", "a6be41")
    for x in range(-7,8):
        for z in range(-7,8):
            rad = (x*x+z*z)**.5
            if rad>7.5 or (z>2 and abs(x)<z*.30):
                continue
            h = int(rad**2*.31)
            p.box(11*x,h-3,z*11,11.03,7,11.03,greens[int(rad/2+x*.11)%5])
            if x==0 or z==0 or abs(x)==abs(z):
                p.box(11*x,h+1,z*11,10,1.8,9,"b9d749")
            if rad>6.5 and (x+z)%7==1:
                p.box(11*x,h+3,z*11,4,4,4,"e6fcc2")
    p.end()
    p = part("Worm")
    p.group="DirtRings"
    for i in range(6):
        p.box(0,17+4*sin(i), -13*i, 36-i*3,33-i*2,16, HONEY[2-i%2])
        p.box(0,28+4*sin(i), -13*i, 28-i*3,17-i*2,15,HONEY[3])
    p.group="Face"
    p.box(0,22,15,51,40,35,"d4853a")
    p.box(0,24,24,46,37,23,"efac51")
    p.box(0,16,34,34,19,15,"fee0a6")
    p.box(0,20,41,12,8,8,INK)
    for side in (-1,1):
        p.box(15*side,27,36,7,11,4,INK)
        p.box(15*side-1,30,38,3,3,2,MILK[4])
        p.box(11*side,8,39,7,9,4,MILK[4])
        p.box(19*side,41,12,13,13,10,HONEY[1])
        p.box(19*side,42,17,7,7,4,SCARLET[4])
        p.box(24*side,8,22,11,11,26,HONEY[4])
    p.end()
    p = part("Wheel","Patina")
    p.arc(26,33,0,8,("5f544b","6c6253","796457"),steps=16)
    for i in range(4):
        p.box(0,0,0,4,54,5,HONEY[3],roll=i*tau/8)
    p.box(0,0,3,13,13,9,"9b8c68")
    p.box(0,27,10,7,7,24,SCARLET[2])
    p.box(0,27,21,9,9,2,GOLD)
    p.end()
    p = part("Yam")
    p.box(0,0,0,27,41,25,"a33343",roll=.49)
    p.box(0,0,0,31,28,27,"b4484c",roll=.49)
    p.box(-9,17,0,21,20,17,"c05c53",roll=.49)
    p.box(10,-18,0,18,18,15,"9c3540",roll=.49)
    p.box(-5,27,0,6,9,6,GREEN[2],roll=-.4)
    p.box(1,29,0,17,6,10,GREEN[3],roll=.31)
    for x in (-8,4):
        p.box(x,3+x,14,3,5,1,"e17b5c")
    p.end()
    p = part("VineSection")
    for side in (-1,1):
        p.beam((side*30,0,0),(side*30,100,0),7,GREEN[1])
        for i in range(5):
            p.box(side*(32+4*sin(i)),i*20+8,0,8,22,9,GREEN[2+i%2],roll=-.18*cos(i))
            p.box(side*(42+4*sin(i)),i*20+10,1,20,7,21,GREEN[2+i%3],roll=side*.46)
            p.box(side*45,i*20+14,1,11,7,8,GREEN[4],roll=side*.46)
    for i in range(3):
        p.box(0,18+i*33,0,65,7,7,HONEY[2+i%2])
        for side in (-1,1):
            p.box(side*30,18+i*33,0,6,10,10,"dfcf7c")
    p.box(36,49,9,13,16,10,"eb969b")
    p.box(36,49,14,5,6,2,MILK[4])
    p.end()
    p = part("Spade","Patina")
    p.box(0,0,0,5,104,5,HONEY[2])
    p.box(0,58,0,22,6,6,TIMBER[0])
    for side in (-1,1):
        p.box(side*9,52,0,5,15,6,TIMBER[1],roll=side*-.34)
    p.box(0,-43,0,27,25,5,"677275")
    p.box(0,-56,0,19,6,4,"b1bdc1")
    p.box(0,-60,0,8,5,4,"c7cdc8")
    p.box(0,-28,0,9,14,9,"43494d")
    p.end()
    p = part("WaterBox")
    p.band(0,22,0,20,43,TIMBER,top=24)
    for y in (8,33,44):
        p.band(0,y,0,21+y*.1,4,"4f534e",bore=17)
    p.band(0,43,0,21,2,"5cd6cf")
    for j in (-1,1):
        p.box(j*20,57,0,4,26,5,TIMBER[1])
    p.box(0,69,0,44,5,6,HONEY[3])
    p.end()
    p = part("Wicker")
    basket(p, rng, 0,-26,0,37,27,False)
    for side in (-1,1):
        p.beam((side*34,-6,0),(side*16,63,-4),3,MILK[2])
    p.box(0,63,-4,41,6,6,HONEY[2])
    p.box(0,70,-4,5,12,5,INK)
    p.end()
    p = part("Banner")
    for side in (-1,1):
        p.box(side*74,100,0,11,200,12,TIMBER[2])
        for y in (31,139,193):
            p.box(side*74,y,0,14,8,16,HONEY[2])
        tufts(p,rng,side*80,0,12,8,46,True)
        p.box(side*74,210,0,17,8,18,TIMBER[0])
        p.box(side*74,211,0,9,16,9,SCARLET[2])
    p.box(0,168,0,184,55,11,"653121")
    p.box(0,168,6,170,45,5,"e6b058")
    for i in range(16):
        p.box((i-7.5)*13,205,0,12.5,8,48,BLUE[1+i%3],pitch=.09)
        p.box((i-7.5)*13,200,21,12.5,6,8,BLUE[3])
    p.end()
    p = part("ReedEdge")
    for i in range(13):
        x=rng.randint(-46,46)
        y=rng.randint(-7,12)
        p.box(x,y,-3,rng.randint(9,27),rng.randint(15,25),21,rng.choice(("9b5131","a46548","c45f3d","743d2c")))
        if i%2: tufts(p,rng,x,y+7,-1,4,28,i%3>0)
    for i in (-1,1):
        for j in range(5):
            p.box(i*31+5*sin(j),-j*13,10,6,17,6,GREEN[1])
            p.box(i*31+5*sin(j),-j*13,16,17,8,15,GREEN[2+j%3],roll=i*cos(j)*.5)
    p.end()
    return s

src.mkdir(parents=True,exist_ok=True)
dst.mkdir(parents=True,exist_ok=True)
MODELS["crater_tools"]=(props,"BambooNet",10)
report = assemble("crater_tools",src,dst,"--verify" in args)
(src / "manifest.json").write_text(json.dumps(report,indent=2),"utf8")
