"""Bake the P1 walk-in variant. Reuse every street address and exterior.
blender -b --factory-startup --python-exit-code 1 -P tools/bake_life_hamlet.py -- <work>
"""
import json
import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import bake_old_hamlet as old
from bake_old_hamlet import (WOOD, OAK, LIGHT, INK, STONE, JADE, BLUE, PAPER,
                              RED, GOLD, PINK, SILVER, SLATE, TEAL, RUST)

TARGET = old.WORLD.parent / "life/scenery/rooms"
FITTINGS = {}
COLOUR = ["2a7d81", "bb5343", "476990", "619573", "cf8a3d", "85485b"]
# Every interior has one back exhibit, a low side station and its own wall panel.
ROOMS = {
    "hall": {1, 20, 29, 54},
    "stall": {2, 30, 42, 48, 49},
    "sleep": {3, 4, 5, 8, 33, 37, 46},
    "tailor": {6, 27, 56},
    "office": {7, 17, 28, 53},
    "care": {9, 31, 32},
    "class": {10, 36, 38},
    "work": {11, 15, 24, 40, 52},
    "tea": {12, 22, 25, 39, 41, 44, 55},
    "water": {13, 19, 43, 47, 50, 51},
    "pets": {14, 45},
    "store": {16, 23, 35},
    "sound": {18, 21, 26, 34},
}
assert sorted(n for ids in ROOMS.values() for n in ids) == list(range(1, 57))


class OpenHouse(old.Building):
    def __init__(self, data):
        super().__init__(data)
        self.air = data["planned_access"] == "院落"
        self.kind = next(k for k, ids in ROOMS.items() if self.id in ids)
        self.accent = COLOUR[self.id % len(COLOUR)]
        self.boxes = []
        self.canopy = self.d * .39 if self.air else self.d
        self.stain = "356d65" if self.air else "953f2a"
        self.door_pass = False

    def box(self, x, y, z, w, h, d, paint, **options):
        if self.door_pass:
            if abs(x - self.door) < .91:
                if .14 < y < 2.36:
                    return
                if y < .14:
                    y, h = .012, .024
                elif y > 3:
                    paint = self.stain
        super().box(x, y, z, w, h, d, paint, **options)

    def entrance(self):
        self.door_pass = True
        super().entrance()
        self.door_pass = False
        b = self.box
        for side in (-1, 1):
            # Two timber leaves are folded against the jamb on the inside.
            x = self.door + .892 * side
            b(x, 1.17, -.65, .067, 2.30, .84, self.timber)
            for j in range(5):
                b(x - side * .039, 1.17, -.31 - j * .165, .028, 2.22, .155,
                  RED if self.id in old.HERITAGE else ("9e5337" if j % 2 else "9b4d31"))
            for y in [.24, 1.16, 2.14]:
                b(x - side * .06, y, -.65, .045, .087, .84, WOOD)
                b(x - side * .088, y, -.93, .025, .059, .058, GOLD)
            b(x - side * .08, 1.29, -.92, .067, .13, .083, GOLD)
        b(self.door, 2.36, -.13, 1.84, .083, .48, WOOD)
        b(self.door, .031, .10, 1.38, .011, .12, "b7714d" if not self.air else "58968d")

    def roof(self):
        if not self.air:
            super().roof()
        else:
            d = self.d
            self.d = self.canopy
            self.frame(0, -(d - self.d) / 2, "Roof")
            super().roof()
            self.d = d
            self.frame()
            # Rear canopy and narrow wall caps leave an actual open-air court.
            y = self.height + .19
            for side in (-1, 1):
                self.box(side * (self.w / 2 - .12), y, 0, .62, .18, d + .44, self.stain)
                self.box(side * (self.w / 2 - .12), y + .12, 0, .23, .12, d + .44, "608778")
            self.box(0, y, d/2, self.w+.74, .20, .88, self.stain)
            self.box(0, y+.16, d/2, self.w+.73, .13, .25, "659c8d")
        self.frame(0, 0, "Inside")
        self.inside()
        self.frame()

    def skyline(self):
        if not self.air:
            super().skyline()
            return
        b, y = self.box, self.height
        z = -(self.d - self.canopy) / 2
        if self.id == 52:
            for j in range(6):
                w = 3.02 - .34 * j
                b(0, y+.25+j*.34, z, w, .35, w, SILVER if j else TEAL)
            b(0, y+1.84, z+1.10, .65, .61, 2.66, TEAL, pitch=-.45)
            b(0, y+2.35, z+2.27, .90, .91, .48, INK, pitch=-.45)
            b(0, y+2.47, z+2.51, .77, .72, .08, BLUE, pitch=-.45)
        elif self.id in (12, 44):
            self.chimney(self.w*.25, y+.12, z, 2.36, .58)
        elif self.id in (28, 36):
            b(0, y+1.7, z, .081, 3.6, .081, SLATE)
            b(.62, y+3.04, z, 1.22, .69, .082, JADE if self.id == 28 else RED)
            b(.56, y+3.07, z+.05, .67, .075, .03, GOLD)

    def solid(self, x, z, w, height, depth):
        self.boxes.append([round(t, 4) for t in (x, height/2, z, w, height, depth)])

    def inside(self):
        b, w, d, t = self.box, self.w, self.d, self.accent
        side = -1 if self.door > 0 else 1
        x, back = side*(w / 2 - .93), -d/2
        z = -.18
        yy = 3.04 if self.id not in old.HERITAGE else 3.26
        if self.air:
            floor = ("918474", "a99a83", "b2a68f", "b1a188", "ae9e89")
        elif self.kind == "hall":
            floor = ("92543b", "854c38", "8c533b", "91543e", "94583c")
        else:
            floor = ("b27a53", "bd8057", "af724b", "bf865e", "b67b53")
        b(0, .008, 0, w-.19, .016, d-.19, STONE if self.air else WOOD)
        if self.air:
            for i in range(w):
                for j in range(d):
                    b(i-w*.5+.5, .018, j-d*.5+.5, .978, .011, .98, self.rng.choice(floor), faces=(0,))
        else:
            for i in range(d*3):
                b(0, .018, (i+.5)/3-d*.5, w-.14, .012, .325, self.rng.choice(floor), faces=(0,))
        # Wood wainscoting, recessed niches and interior windows.
        for wall in range(1,4):
            width, depth = (d, w) if wall%2 else (w, d)
            self.frame(wall, depth*.5, "Inside")
            b(0, 1.69, -.251, width-.47, 2.26, .03, "e0b989" if self.air else "f3d4a4")
            b(0, .36, -.266, width-.47, .72, .062, "896247" if not self.air else "695c56")
            b(0, .74, -.28, width-.50, .09, .11, LIGHT)
            b(0, 2.77, -.31, width-.22, .12, .19, self.timber)
            for j in range(1, width):
                b(j-width*.5, .39, -.301, .056, .64, .04, WOOD)
            for k in (-1,1):
                b(k*(width*.5-.36), 1.52, -.32, .15, 3.04, .15, self.timber)
            if wall != 2:
                for col in (-1, 1):
                    p = (width * .5 - 1.55) * col
                    b(p, 1.80, -.297, 1.63, 1.52, .08, self.timber)
                    b(p, 1.80, -.35, 1.48, 1.39, .05, "94b9ad" if col==1 else "b1ccb9")
                    for u in (-.49,0,.49):
                        for v in (-.34,.34):
                            b(p+u, 1.8+v, -.39, .44, .615, .035, "b8d7c2" if v<0 else "f8dda6")
                    b(p, 1.06, -.43, 1.76, .094, .42, WOOD)
        self.frame(0, 0, "Inside")
        roof_z = -d/2 + self.canopy/2
        b(0, yy+.14, roof_z, w-.22, .13, self.canopy, "ad7751")
        for k in range(int(self.canopy/1.7)+1):
            b(0, yy-.048, back+.52+k*1.52, w-.46, .21, .19, WOOD)
        # Lamps stand out in the occupied room. No per-house dynamic lights.
        for sx in [-1,1]:
            self.lamp(sx*(w/2-1.27), 2.52, back+1.04, self.stain if self.kind=="hall" else "ffcc65")
        # Always leave a continuous corridor from the opening to the wall.
        self.backdrop(w, back)
        self.workbench(x, z, side)
        if w >= 8:
            self.cabinet(-x, back+1.0)
        if self.air:
            self.tree(side*(w/2-.82),d/2-1.08)
        else:
            b(0, .036, -.16, min(3.18, w*.43), .02, 1.93, t)
            for k in (-1,1):
                b(0, .05, -.16+.82*k, min(3.17,w*.43), .009, .053, GOLD)
        FITTINGS[self.data["id"]] = {
            "body":self.boxes, "kind":self.kind, "lamp":[0,2.5,round(roof_z+.14,3)],
            "top":yy, "length":round(self.canopy,4), "focus":[x-side*.49,1.13,z],
        }

    def tree(self,x,z):
        b = self.box
        self.solid(x,z,.81,1.66,.81)
        b(x,.34,z,.7,.65,.7,RUST)
        b(x,.67,z,.84,.15,.84,"b56742")
        b(x,1.1,z,.17,1.1,.19,WOOD)
        for k in range(10):
            a = k * 2.4
            b(x+.36*math.sin(a),1.62+.18*(k%4),z+.32*math.cos(a),.58,.49,.60,
              self.rng.choice(["76963d","809b40","4e763f","97ab4e"]))
        for i in (0,1,2):
            b(x-.29+.3*i,1.65+.19*(i%2),z+.56,.17,.18,.17,GOLD)

    def cabinet(self,x,z):
        b=self.box
        self.solid(x,z,1.1,1.7,.63)
        b(x,.82,z,1.04,1.58,.60,self.timber)
        for i in (0,1,2):
            for j in (-1,1):
                b(x+j*.244,.34+i*.49,z+.322,.455,.43,.055,OAK)
                b(x+j*.244,.35+i*.49,z+.36,.137,.049,.068,GOLD)
        b(x,1.65,z,1.12,.10,.65,LIGHT)
        self.vase(x,1.69,z)

    def vase(self,x,y,z):
        b=self.box
        b(x,y+.16,z,.23,.30,.22,self.accent)
        b(x,y+.29,z,.21,.065,.19,GOLD)
        b(x,y+.41,z,.11,.25,.13,JADE)
        for k in range(3):
            b(x+.13*(k-1),y+.44+(k%2)*.11,z,.136,.14,.14,[GOLD,RED,PINK][k])

    def backdrop(self,w,z):
        b = self.box
        k = self.kind
        # A case using the full central bay and one or two flanking features.
        span = min(w - 2.76, 4.36)
        x = 0
        if k in ("hall", "class", "office", "tailor", "work"):
            width = span - .25
            b(0,1.83,z+.32,width,1.63,.17,self.timber)
            b(0,1.83,z+.43,width-.13,1.47,.055,
              {"hall":"933728","class":"265551","office":"41716f","work":"604335","tailor":"cf7d4d"}[k])
            if k == "hall":
                for j in (-1,0,1):
                    u = .63 * j
                    b(u,1.85,z+.50,.41,1.16,.09,WOOD)
                    b(u,1.85,z+.555,.36,1.08,.045,"db9a56")
                    for n in range(5):
                        b(u,1.49+.19*n,z+.59,.142,.1,.025,RUST,roll=.78)
                for i in (-1,1):
                    self.lamp(i*(width*.5+.51),2.18,z+.76,RED)
                    b(i*(width*.5+.51),1.34,z+.38,.45,1.8,.095,RED)
                    for j in range(4):
                        b(i*(width*.5+.51),.89+.24*j,z+.45,.15,.15,.045,GOLD,roll=.75)
            if k=="class":
                self.ring(-.89,1.94,.48+z,GOLD,PAPER)
                for j in range(4):
                    b(-.29,1.49+.22*j,z+.48,.46,.034,.026,PAPER)
                for j in range(6):
                    b(.73,1.97-.078*j,z+.485,1.06,.022,.026,PAPER,roll=.52-.13*j)
                b(.6,1.12,z+.52,.49,.051,.13,GOLD)
                b(-.36,1.12,z+.52,.13,.049,.12,PAPER)
            if k == "office":
                for i in (-1,0,1):
                    u = i*.81
                    b(u,1.95,z+.51,.65,.91,.04,PAPER if i else "f2aaaa",roll=.03*i)
                    for j in range(5):
                        b(u,2.22-.14*j,z+.54,.47-.03*(j%2),.06,.03,WOOD)
                    b(u,2.4,z+.56,.085,.095,.052,RED)
            if k == "tailor":
                for n in range(9):
                    u = (n-4)*(width-.25)/9
                    b(u,1.88,z+.57,.21,1.11,.23,COLOUR[n%6])
                    b(u,1.42,z+.57,.22,.08,.24,PAPER)
            if k == "work":
                for i in range(5):
                    u = (i-2)*(width-.42)/5
                    b(u,1.81,z+.58,.074,.8,.08,LIGHT,roll=.12*(-1)**i)
                    b(u,2.21,z+.6,.32,.14,.09,SILVER)
        elif k in ("stall","care","store","tea","sound"):
            b(0,1.34,z+.366,span,2.36,.17,WOOD)
            for j in range(4):
                b(0,.48+j*.53,z+.595,span,.092,.44,LIGHT)
            count = round(span/.37)
            for j in range(3):
                for i in range(count-1):
                    u=(i-(count-2)/2)*.36
                    y=.54+j*.53
                    if k=="care":
                        b(u,y+.218,z+.59,.335,.403,.36,OAK if i%2 else RUST)
                        b(u,y+.249,z+.79,.20,.11,.038,PAPER)
                        b(u,y+.132,z+.81,.077,.058,.039,GOLD)
                    elif k=="sound":
                        b(u,y+.201,z+.60,.32,.38,.26,SLATE)
                        b(u,y+.203,z+.74,.23,.23,.026,INK,roll=.8)
                        b(u,y+.203,z+.76,.071,.071,.032,GOLD)
                    else:
                        color=self.rng.choice(COLOUR+[SUNNY,PAPER])
                        b(u,y+.168,z+.57,.246,.322,.266,color)
                        b(u,y+.164,z+.57,.253,.092,.273,PAPER)
                        b(u,y+.364,z+.57,.133,.088,.145,RED if k=="tea" else GOLD)
        elif k == "water":
            b(0,1.91,z+.39,span,1.31,.12,TEAL)
            for i in range(3):
                self.ring((i-1)*1.13,1.91,z+.58,RED,PAPER)
                b((i-1)*1.13,1.91,z+.42,.072,1.3,.12,WOOD)
        elif k == "sleep":
            b(0,1.96,z+.38,1.28,1.47,.12,WOOD)
            b(0,1.96,z+.46,1.1,1.32,.06,"edcc84")
            b(.21,2.33,z+.51,.25,.24,.055,"dc572c")
            for j in range(4):
                b(-.26+j*.18,1.74+j*.056,z+.55+j*.01,.29,.29,.031,TEAL if j%2 else JADE,roll=.78)
            for j in (0,1):
                b(0,1.52+.08*j,z+.62,.92,.056,.04,TEAL)
        else:
            for i in (-1,0,1):
                b(i*.65,1.61,z+.49,.60,.55,.41,COLOUR[i+2])
                b(i*.65,1.61,z+.714,.41,.32,.08,INK)
                b(i*.65,1.89,z+.49,.68,.088,.47,LIGHT)
                b(i*.65,1.36,z+.62,.57,.061,.35,GOLD)
        # Full length counter, vase and lamp paired with each exhibit.
        self.solid(0,z+.82,span,1.02,.87)
        for s in (-1,1):
            b(s*(span/2-.21),.44,z+.84,.17,.88,.63,self.timber)
        b(0,.68,z+.92,span-.42,.25,.41,WOOD)
        b(0,.9,z+.84,span,.13,.82,OAK)
        b(0,.98,z+.84,span,.06,.82,LIGHT)
        if k=="hall":
            b(0,1.026,z+.79,span*.56,.031,.76,RED)
            for i in (-1,1):
                u=i*span*.32
                b(u,1.13,z+.83,.18,.21,.19,GOLD)
                b(u,1.35,z+.83,.088,.31,.097,RED)
                b(u,1.56,z+.83,.056,.12,.06,SUNNY)
            b(0,1.13,z+.93,.46,.21,.32,"87683a")
            for j in (-1,0,1):
                b(j*.088,1.36,z+.93,.022,.33,.027,WOOD)
        elif k not in ("care","stall","store","sound","tea"):
            self.vase(-span*.34,1.01,z+.79)
            for j in range(3):
                b(span*.32,1.055+j*.088,z+.79,.44,.079,.32,PAPER if j==1 else self.accent,roll=.02)

    def workbench(self,x,z,side):
        b, k, paint = self.box,self.kind,self.accent
        if k=="sleep":
            self.solid(x,z,1.36,.73,2.42)
            b(x,.29,z,1.36,.51,2.42,WOOD)
            b(x,.61,z,1.34,.18,2.36,PAPER)
            b(x,.72,z+.28,1.32,.19,1.63,paint)
            b(x,.78,z-.80,1.02,.18,.48,"f1ddb0")
            b(x,.64,z-1.21,1.36,1.2,.087,OAK)
            for j in range(6):
                b(x,.818,z-.38+j*.26,1.28,.014,.043,PAPER)
                b(x+side*.56,.66,z-.38+j*.26,.26,.33,.035,JADE)
            return
        if k=="pets":
            self.solid(x,z,1.27,1.25,2.02)
            b(x,.25,z,1.25,.49,2,WOOD)
            b(x,.52,z,1.19,.12,1.91,GOLD)
            for i in (-1,1):
                b(x,.77,z+i*.44,.59,.36,.56,PAPER)
                b(x-side*.18,1.02,z+i*.44,.38,.37,.36,LIGHT)
                b(x-side*.39,1.05,z+i*.44,.051,.074,.19,INK)
            return
        self.solid(x,z,1.13,1.15,1.94)
        for j in (-1,1):
            for l in (-1,1):
                b(x+j*.414,.451,z+l*.75,.12,.88,.13,WOOD)
        b(x,.88,z,1.13,.13,1.94,OAK)
        b(x,.95,z,1.13,.052,1.94,LIGHT)
        b(x,.57,z,.91,.09,1.57,WOOD)
        b(x,.991,z-.52,.72,.022,.61,paint)
        if k in ("tea","stall","care","water"):
            b(x,1.19,z-.47,.38,.41,.34,TEAL)
            b(x,1.39,z-.47,.39,.064,.37,SILVER)
            b(x,1.47,z-.47,.11,.084,.12,WOOD)
            b(x,1.18,z-.24,.12,.11,.35,TEAL,pitch=-.59)
            for j in (-.25,.25):
                b(x+j,1.09,z+.36,.19,.23,.19,PAPER)
                b(x+j,1.221,z+.36,.20,.051,.20,RED)
                b(x+j,1.25,z+.36,.16,.012,.16,"713923")
        elif k in ("tailor","work","store"):
            for j in range(4):
                b(x,1.09,z-.72+.22*j,.6,.17,.19,COLOUR[j])
            b(x,1.12,z+.39,.28,.30,.19,SLATE)
            b(x,1.29,z+.39,.41,.083,.25,SILVER)
        elif k=="sound":
            b(x,1.14,z-.31,.64,.31,.65,WOOD)
            b(x,1.31,z-.31,.52,.07,.51,INK)
            for j in range(4):
                b(x-side*.089*j,1.43+j*.081,z-.38,.14,.13+j*.11,.14+j*.11,GOLD)
            b(x-side*.371,1.68,z-.38,.052,.32,.31,INK)
        else:
            for j in (0,1):
                b(x,1+j*.042,z+.12,.65,.044,.49,"edcf8a" if j else paint)
            for j in range(4):
                b(x-.21+j*.119,1.07,z+.13,.032,.024,.31,INK)
            b(x,1.14,z-.52,.19,.30,.19,TEAL)
            for j in (-1,0,1):
                b(x-.06*j,1.4,z-.52,.034,.32,.04,WOOD,roll=j*.14)


SUNNY = "ffbb46"
if __name__ == "__main__":
    work = Path(sys.argv[sys.argv.index("--")+1]).resolve()
    TARGET.mkdir(parents=True,exist_ok=True)
    old.GLB = TARGET / "open_hamlet.glb"
    old.Building = OpenHouse
    old.run(work)
    assert len(FITTINGS) == 56
    # Keep collisions and anchors in one generated, exported Godot resource.
    entries = [f'\t"{key}":{json.dumps(val, ensure_ascii=False, separators=(",", ":"))},'
               for key,val in FITTINGS.items()]
    (TARGET/"floorplans.gd").write_text("extends RefCounted\n## 由 tools/bake_life_hamlet.py 根据门牌表生成。\n"
        + "const INSIDE := {\n" + "\n".join(entries) + "\n}\n", encoding="utf8")
