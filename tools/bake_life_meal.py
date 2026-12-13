"""Moveable pieces for the B008 residence. Rebuild from repo root with
blender -b --factory-startup --python-exit-code 1 -P tools/bake_life_meal.py -- <external_sources> [--verify]
"""
import sys
from pathlib import Path
from math import sin, cos, tau

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
sys.dont_write_bytecode = True
import bake_life_set as bake
from life_set.kit import Set, TIMBER, HONEY, MILK, BLUE, GOLD, TEAL, SCARLET, GREEN, INK, basket


def porcelain(part, x, y, z, r, h, tint, filling):
    part.band(x, y+2, z, r*.76, 4, tint)
    part.band(x, y+h*.51, z, r*.8, h*.88, MILK[3], top=r)
    part.band(x, y+h*.93, z, r+.5, h*.12, tint, bore=.82*r)
    part.band(x, y+h*.92, z, r*.86, h*.03, filling)
    for j in range(6):
        a = j*tau/6
        part.box(x+r*.95*sin(a), y+h*.6, z+r*.95*cos(a), r*.17, h*.25, 1.1, tint, yaw=a)


def seats(scene):
    top = scene.part('Elm')
    top.group = "Pegs"
    for s in [-1, 1]:
        for k in [-1, 1]:
            top.box(s*64, 39, k*43, 12, 78, 12, TIMBER[1])
            top.box(s*64, 6, k*43, 14, 11, 14, TIMBER[0])
            top.box(s*64, 10, k*43, 15, 4, 15, HONEY[2])
            top.beam((s*65, 41, k*43), (s*37, 79, k*43), 7, TIMBER[2])
        top.box(s*64, 27, 0, 8, 8, 84, TIMBER[1])
        top.box(0, 69, s*44, 128, 15, 6, TIMBER[1])
        top.box(0, 69, s*47.5, 119, 3, 2, HONEY[1])
        top.box(s*71, 68, 0, 3, 17, 95, TIMBER[2])
    top.group = "ElmPlanks"
    for k in range(7):
        top.box(0, 81.5, (k-3)*16, 161, 9, 15.6, TIMBER[3+k%2])
    for s in [-1, 1]:
        top.box(s*81, 81, 0, 5, 10, 112, TIMBER[2])
        top.box(0, 81, s*56, 165, 10, 5, TIMBER[2])
    top.group = "IndigoCloth"
    top.box(-25, 87, 0, 52, 1.5, 117, BLUE[1])
    for s in [-1, 1]:
        top.box(-25, 73, s*58.5, 52, 28, 2, BLUE[1])
        top.box(-25, 60, s*59, 52, 3, 3, MILK[2])
        top.box(-25+s*22, 88, 0, 2, 1, 117, MILK[2])
        for k in range(7):
            top.box(-25+s*15, 88.1, (k-3)*17, 5, 1, 5, MILK[3], yaw=.785)
        for k in range(8):
            top.box(-48+k*6.5, 56, s*58.5, 3, 7, 1, MILK[4])
            top.box(-48+k*6.5, 67, s*59.5, 3, 3, 1, MILK[3], roll=.785)
    top.end()
    tea = scene.part("Teaware", "Enamel")
    porcelain(tea, -23, 88, 29, 11, 19, SCARLET[1], "ab5d22")
    for y in [92, 104]:
        tea.box(-37, y, 29, 10, 3, 4, MILK[4])
    tea.box(-41, 98, 29, 3, 13, 4, MILK[3])
    tea.band(-22, 105, 29, 3.3, 2, GREEN[3])
    tea.group = "EnamelKettle"
    # Keep the sight line between host and opposite seat clear, even from the cup.
    x, z = -46, -22
    tea.band(x, 101, z, 16, 24, TEAL, top=14)
    for y, col in [(91, INK), (94, MILK[4]), (109, MILK[4]), (112, INK)]:
        tea.band(x, y, z, (119-y)*.09+13.9, 2, col)
    tea.band(x, 114, z, 14, 5, TEAL, top=8)
    tea.box(x, 119, z, 9, 6, 8, INK)
    tea.beam((x-10, 101, z), (x-23, 114, z), 8, TEAL)
    tea.box(x-23, 114, z, 9, 3, 9, MILK[4])
    for s in [-1, 1]:
        tea.beam((x+s*14, 106, z), (x+s*10, 130, z), 2, INK)
    tea.box(x, 130, z, 22, 4, 4, HONEY[2])
    tea.group = "EightTreasures"
    porcelain(tea, 39, 86, 4, 27, 12, BLUE[2], MILK[4])
    for i in range(8):
        a = i*tau/8
        x, z = 39+sin(a)*16, 4+cos(a)*16
        tea.box(x, 102, z, 12, 9, 12, MILK[3] if i%2 else GOLD, yaw=a)
        tea.box(x, 107, z, 7, 4, 7, MILK[4] if i%2 else SCARLET[3], yaw=a)
    tea.box(39, 104, 4, 15, 12, 15, "a8391b", yaw=.3)
    tea.box(39, 110, 4, 8, 4, 8, "df602c")
    for s in [-1,1]:
        for k in [-1,1]:
            tea.box(39, 88, s*40+k*1.82, 43, 2.8, 2.8, HONEY[1])
            tea.box(54, 89, s*40+k*1.82, 4, 3, 3, SCARLET[1])
    tea.end()
    for idx, point in enumerate([(-119, 0, 0), (1, 0, -103), (119, 0, 0)]):
        stool = scene.part("Chair" + str(idx), pos=point, yaw=tau/4 if idx != 1 else 0)
        for side in [-1, 1]:
            stool.box(side*23, 21, 0, 8, 42, 33, SCARLET[1], roll=side*.07)
            stool.box(0, 32, side*13, 45, 7, 6, SCARLET[2])
            stool.box(side*24, 2.5, 0, 10, 5, 37, SCARLET[0])
        stool.box(0, 42, 0, 64, 9, 42, SCARLET[2])
        stool.box(0, 47, 0, 58, 2, 38, SCARLET[3])
        stool.box(0, 13, 0, 46, 6, 5, SCARLET[1])
        stool.end()


def warm(scene):
    x, z = -109, -380
    mat = scene.part("Mat", pos=(x, 0, z))
    mat.box(0, 4.5, 0, 138, 9, 108, TIMBER[2])
    mat.box(0, 11, 0, 131, 9, 106, HONEY[3])
    mat.box(0, 17, 0, 122, 12, 100, "b85333")
    mat.box(0, 23.5, 0, 120, 3, 99, "ee8651")
    for i in range(5):
        mat.box(-42+i*21, 25.5, -2, 5, 2, 91, "ffac61")
    for side in [-1, 1]:
        mat.box(side*66, 31, 0, 6, 44, 108, HONEY[1])
        mat.box(side*66, 54, 0, 8, 5, 108, HONEY[4])
        mat.box(side*41, 21, 54, 55, 21, 6, HONEY[2])
        mat.box(side*41, 33, 54, 56, 5, 7, HONEY[4])
        mat.box(side*47, 21, 57.5, 19, 10, 2, MILK[1])
        mat.box(side*47, 23, 59, 13, 2, 1, SCARLET[2])
    mat.box(0, 34, -53, 130, 51, 6, HONEY[2])
    mat.end()
    gate = scene.part("Flap", pos=(x, 13, z+54))
    gate.box(0, 11, 0, 27, 22, 6, HONEY[1])
    gate.box(0, 22, 0, 27, 4, 7, GOLD)
    gate.box(0, 10, 3, 10, 10, 3, SCARLET[2], roll=.785)
    gate.end()
    frame = scene.part("Frame", pos=(x, 0, z))
    for s in [-1, 1]:
        frame.box(s*88, 101, -30, 7, 202, 7, GREEN[1])
        frame.box(s*88, 14, -30, 17, 28, 17, TIMBER[2])
        for i in range(7):
            frame.box(s*88, i*29+24, -30, 9, 3, 9, GREEN[3])
    frame.box(0, 185, -30, 195, 10, 10, HONEY[1])
    frame.beam((87,174,-31), (87,135,53), 3, MILK[2])
    frame.box(87, 132, 54, 10, 15, 10, SCARLET[3])
    frame.box(87, 118, 54, 4, 17, 4, GOLD)
    frame.end()
    shade = scene.part("Curtain", pos=(x, 181, z-30))
    for i in range(21):
        shade.box(0, -4-i*5, 0, 162, 4.35, 4, HONEY[2+i%3])
    for i in [-72,-47,47,72]:
        shade.box(i,-54,1,2.2,107,4.5, TIMBER[0])
    shade.box(0,-108,0,169,7,8, GREEN[1])
    shade.end()
    net = scene.part("Net", pos=(-287,0,-62))
    basket(net, scene.rng, 0, 0, 0, 42, 45, False)
    for i in [-3,-2,-1,0,1,2,3]:
        length = 38*(1-(i*.245)**2)**.5
        for side in [-1,1]:
            net.beam((-length,40,side*i*9),(length,40,side*i*9),1.7, MILK[2])
            net.beam((i*9,41,-length),(i*9,41,length),1.7, MILK[2])
    for s in [-1,1]:
        net.box(s*40,55,0,5,31,5, TIMBER[2],roll=s*.27)
    net.box(0,71,0,75,6,6,HONEY[2])
    net.box(0,71,0,25,7,7,SCARLET[2])
    net.end()


def feast():
    scene = Set("Feast", (0,0,0))
    seats(scene)
    warm(scene)


if __name__ == "__main__":
    bake.MODELS = {"feast": (feast, "Teaware", 7)}
    bake.DEST = bake.DEST.parent.parent / "activities" / "home"
    bake.main()
