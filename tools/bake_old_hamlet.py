"""Bake P1 from the checked-in ledger extract. No Blender add-ons or external assets.

    blender -b -t 4 --factory-startup --python-exit-code 1 \
        -P tools/bake_old_hamlet.py -- <external_work_directory>

One flat-shaded mesh and editable vertex groups per address. All shapes
are authored in metres, local +Z in front, +Y up. Blender uses (X,-Z,Y).
"""
import json
import math
import random
import sys
from pathlib import Path

import bpy

WORLD = Path(__file__).resolve().parents[1] / "像素/wu_village/world"
GLB = WORLD / "houses/old_hamlet.glb"
WOOD, OAK, LIGHT, INK = "643728", "9e5535", "d18d54", "352733"
STONE, JADE, BLUE, PAPER = "746761", "297664", "237daa", "f9deae"
RED, GOLD, PINK, SILVER = "d83921", "ffc453", "ed806b", "d1d6c9"
SLATE, TEAL, RUST = "494750", "406365", "a44c2f"
SUN = "ffbb46"
BRICK = ("cb6741", "be613a", "a85336", "d17548", "b35338")
PLASTER = ("edc995", "f7d5a6", "dfb78b", "edd09d", "f1d2a5")
GLASS = ("365866", "44737c", "719a94")
HERITAGE = {1, 20, 29, 54}
FLAT = {4, 7, 9, 11, 15, 17, 18, 19, 23, 24, 28, 32, 43, 47, 48, 50, 52, 53}
SHOP = {2, 12, 16, 21, 22, 25, 26, 27, 30, 31, 36, 39, 41, 42, 44, 49, 55}
TIMBER = {3, 5, 6, 8, 13, 14, 16, 33, 35, 40, 46, 49, 51}
WALL_RED = {2, 3, 7, 10, 11, 15, 18, 20, 22, 23, 27, 29, 30, 31, 35,
            39, 40, 43, 44, 47, 50, 53, 55}

# Top, base, front, rear, right, left in the +Z-forward construction frame.
FACES = ((6, 7, 3, 2), (1, 5, 4, 0), (4, 5, 7, 6), (0, 2, 3, 1),
         (1, 3, 7, 5), (0, 4, 6, 2))
DIRECTIONS = {"S": (0, 1), "E": (1, 0), "N": (0, -1), "W": (-1, 0)}


class Building:
    def __init__(self, data):
        self.data = data
        self.id = int(data["id"][1:])
        self.rng = random.Random(19000 + self.id)
        self.verts = []
        self.faces = []
        self.colors = []
        self.groups = {}
        self.frame()
        side, front = DIRECTIONS[data["face"]]
        self.yaw = math.atan2(side, front)
        self.w, self.d = (data["d"], data["w"]) if side else (data["w"], data["d"])
        self.height = (4.72 if self.id == 4 else 3.28 + (data["h"] - 1) * 2.86)
        if self.id in {1, 10, 29}:
            self.height += 1.0
        dx, dz = data["entry_x"] - data["x"], data["entry_z"] - data["z"]
        self.door = dx * front - dz * side
        assert abs(self.door) <= self.w / 2 - 1.395
        assert math.isclose(dx * side + dz * front, self.d / 2)
        self.wall = BRICK if self.id in WALL_RED else PLASTER
        self.timber = RED if self.id in HERITAGE else WOOD
        self.trim = self.rng.choice([TEAL, OAK, WOOD, SLATE])
        self.tile = self.rng.choice([SLATE, "595760", "58626a", "695955", "4e596c"])

    def frame(self, axis=0, offset=0, group="Roof"):
        self.s, self.c = list(DIRECTIONS.values())[axis]
        self.offset = offset
        self.group = group

    def box(self, x, y, z, w, h, d, paint, *, faces=range(6), pitch=0.0, roll=0.0):
        assert min(w, h, d) > 0, (self.data["id"], w, h, d)
        begin = len(self.verts)
        si, co = math.sin(pitch), math.cos(pitch)
        sr, cr = math.sin(roll), math.cos(roll)
        for i in range(8):
            u = w * ((i & 1) - .5)
            v = h * (((i >> 1) & 1) - .5)
            t = d * (((i >> 2) & 1) - .5)
            v, t = v * co - t * si, v * si + t * co
            u, v = u * cr - v * sr, u * sr + v * cr
            u, v, t = u + x, v + y, t + z + self.offset
            self.verts.append((self.c * u + self.s * t, self.s * u - self.c * t, v))
        self.groups.setdefault(self.group, []).extend(range(begin, begin + 8))
        self.colors.extend(bytes.fromhex(paint + "ff") * 8)
        for face in faces:
            self.faces.append(tuple(begin + j for j in FACES[face]))

    def panel(self, x, y, z, w, h, paint, angle=0):
        self.box(x, y, z, w, h, .008, paint, faces=(2,), roll=angle)

    def build(self, material):
        for axis in range(4):
            aw, depth = (self.d, self.w) if axis % 2 else (self.w, self.d)
            self.frame(axis, depth / 2, ("Front", "Right", "Rear", "Left")[axis])
            self.facade(aw, axis)
        self.frame(0, self.d / 2, "Threshold")
        self.entrance()
        self.group = "Trade"
        self.furnish()
        self.frame()
        self.roof()
        self.group = "Skyline"
        self.skyline()
        mesh = bpy.data.meshes.new(self.data["id"] + " " + self.data["name"])
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        attr = mesh.color_attributes.new(name="Paint", type="BYTE_COLOR", domain="POINT")
        attr.data.foreach_set("color_srgb", [v / 255 for v in self.colors])
        mesh.materials.append(material)
        obj = bpy.data.objects.new(self.data["id"], mesh)
        bpy.context.collection.objects.link(obj)
        obj.location = (self.data["x"], -self.data["z"], 0)
        obj.rotation_euler.z = self.yaw
        for name, indices in self.groups.items():
            obj.vertex_groups.new(name=name).add(indices, 1, "REPLACE")

    def facade(self, width, axis):
        b, y = self.box, self.height
        edge = width / 2
        # Split the masonry around the recessed double doors. Keep both
        # jambs, and put the stone sill clear of the porch's turning area.
        spans = [(-edge, edge)]
        if axis == 0:
            spans = [(-edge, self.door - .91), (self.door + .91, edge)]
            b(self.door, (y + 2.40) / 2, -.115, 1.82, y - 2.40, .23, self.wall[1])
        for left, right in spans:
            x, w = (left + right) / 2, right - left
            b(x, y / 2, -.12, w, y, .24, "99523d" if self.wall == BRICK else self.wall[0])
            b(x, .27, -.04, w, .54, .21, STONE)
            b(x, .53, .04, w, .1, .15, "aa9884")
            for k in range(int(w / .62)):
                self.panel(left + .32 + .62*k, .28, .067, .59, .33,
                           self.rng.choice(["7c716b", "746660", "6a5f5a", "86766d"]))
            for row in range(int((y - .60) / .22)):
                for col in range(int(w / .51)):
                    xx = left + .26 + col * .51 + (row % 2) * .255
                    if xx > right - .24:
                        continue
                    if self.wall == PLASTER and self.rng.random() < .86:
                        continue
                    self.panel(xx, .69 + row * .22, .006, .49, .20, self.rng.choice(self.wall))
        # Window bays, scaled to fit the actual leftover wall width.
        for floor in range(self.data["h"]):
            for left, right in (spans if floor == 0 else [(-edge, edge)]):
                if (right - left) < 1.8:
                    continue
                if axis == 0 and floor == 0 and self.id in SHOP:
                    continue
                count = max(1, int((right - left) / 2.8))
                for k in range(count):
                    x = left + (k + .5) * (right - left) / count
                    if axis == 3 and self.id == 4 and abs(x) < 1.6:
                        continue
                    self.window(x, 1.66 + (2.23 if self.id == 4 else 2.68) * floor, min(2.06, (right-left)/count - .82))
        for i in [-1, 1]:
            x = i * (edge - .115)
            b(x, y / 2, .026, .18, y, .16, self.timber)
            b(x, .36, .04, .22, .72, .24, STONE)
            b(x, y - .26, .065, .24, .22, .22, OAK)
        if axis == 2 and self.id in SHOP | {6, 8, 33, 37, 45, 46, 56}:
            self.laundry(width)
        if self.data["h"] == 2:
            b(0, 3.15, .15, width + .25, .16, .32, self.trim)
            if axis == 0 and self.id in {6, 20, 21, 33, 37, 54}:
                b(0, 3.2, .46, width, .19, .96, WOOD)
                b(0, 4.06, .86, width, .11, .14, self.timber)
                for k in range(width * 3):
                    b((k + .5) / 3 - edge, 3.65, .86, .086, .79, .10, self.timber)
        if self.id in HERITAGE:
            for k in range(1, width * 2):
                b(k / 2 - edge, y - .19, .24, .12, .16, .52, GOLD if k % 3 == 1 else RED)
        b(0, y - .08, .08, width + .2, .17, .22, self.timber)

    def window(self, x, y, width):
        b = self.box
        b(x, y, .052, width + .16, 1.47, .10, self.trim)
        b(x, y, .105, width, 1.34, .045, INK)
        count = 4 if width > 1.4 else 3
        w = width / count
        light = self.rng.random() < .14
        for i in range(count):
            u = x + (i - (count - 1) / 2) * w
            self.panel(u, y + .40, .130, w - .043, .46, "f4bf78" if light else GLASS[2])
            self.panel(u, y - .25, .130, w - .043, .77, "d68445" if light else GLASS[i % 2])
            self.panel(u, y - .05, .136, w - .044, .045, SILVER if light else "7a9489")
        b(x, y + .79, .12, width + .32, .12, .29, WOOD)
        b(x, y - .77, .13, width + .32, .12, .32, "ad9076")
        if self.id in TIMBER:
            for i in (-1, 1):
                b(x + i * (width / 2 + .17), y, .09, .19, 1.4, .15, OAK)
                for j in (-.49, .49):
                    b(x + i * (width / 2 + .17), y + j, .17, .22, .09, .055, WOOD)

    def laundry(self, width):
        b = self.box
        for i in (-1, 1):
            b(i * (width / 2 - .55), 2.58, .24, .09, .10, .51, WOOD)
        b(0, 2.62, .49, width - 1.0, .036, .036, INK)
        for i, color in enumerate([JADE, PAPER, PINK, BLUE]):
            x = (i - 1.5) * .76
            length = self.rng.choice([.75, .92, 1.24])
            b(x, 2.63 - length / 2, .49, .67, length, .045, color)
            self.panel(x, 2.73 - length, .518, .65, .06, GOLD)
            for side in (-.22, .22):
                b(x + side, 2.61, .495, .06, .14, .09, LIGHT)

    def entrance(self):
        b, x = self.box, self.door
        b(x, 1.18, -.159, 1.82, 2.36, .10, INK)
        for side in (-1, 1):
            for i in range(5):
                b(x + side * (.099 + .175 * i), 1.18, -.088, .165, 2.24, .068,
                  self.rng.choice((OAK, "934929", "884327")) if self.id not in HERITAGE else RED)
            for y in (.33, 1.01, 2.13):
                b(x + side * .45, y, -.049, .865, .098, .066, WOOD)
            b(x + side * .149, 1.19, -.039, .135, .24, .095, INK)
            b(x + side * .149, 1.22, .05, .11, .13, .12, GOLD)
            b(x + side * 1.01, 1.18, .062, .20, 2.36, .166, self.timber)
            b(x + side * 1.01, 1.24, .155, .15, 1.91, .042, RED)
            for i in range(7):
                self.panel(x + side * 1.01, .52 + .24*i, .18, .078, .08, GOLD, .76)
        b(x, .059, .10, 2.16, .118, .60, "b19678")
        self.panel(x, 1.72, -.016, .55, .55, RED, math.pi / 4)
        self.panel(x, 1.72, -.004, .36, .36, GOLD, math.pi / 4)
        self.panel(x, 1.72, .005, .23, .23, RED, math.pi / 4)
        b(x, 2.68, .061, 2.50, .60, .18, WOOD)
        b(x, 2.68, .14, 2.43, .54, .04, "e7b962")
        b(x, 2.68, .156, 2.35, .46, .028, "71241b")
        b(x, 3.02, .23, 2.66, .11, .55, WOOD)
        for i in range(11):
            b(x + (i - 5)*.245, 3.11, .26, .15, .11, .64, self.tile, pitch=.11)
        for side in (-1, 1):
            self.lamp(x + side * 1.325, 2.105, .29, RED if self.id not in {9, 32} else PAPER)

    def lamp(self, x, y, z, color):
        b = self.box
        b(x, y + .58, z, .028, .87, .028, INK)
        b(x, y, z, .265, .46, .265, color)
        b(x, y, z, .37, .306, .37, color)
        for i in (-1, 1):
            b(x, y + i*.25, z, .19, .06, .19, GOLD)
        b(x, y - .37, z, .06, .21, .06, RED)
        self.panel(x - .065, y, z + .186, .052, .26, PINK if color == RED else SUN)

    def roof(self):
        b, w, d, y = self.box, self.w, self.d, self.height
        b(0, y, 0, w + .47, .16, d + .56, STONE if self.id in FLAT else WOOD)
        if self.id in FLAT:
            for i in [-1, 1]:
                if self.id == 4 and i == -1:
                    # Leave the west parapet open between the ladder and the camera.
                    b(i * (w/2 - .03), y + .21, -1.87, .19, .34, 3.9, self.wall[0])
                    b(i * (w/2 - .03), y + .39, -1.87, .26, .07, 3.9, self.tile)
                    continue
                b(0, y + .21, i * (d/2 - .03), w + .16, .34, .19, self.wall[0])
                b(0, y + .39, i * (d/2 - .03), w + .23, .07, .26, self.tile)
                b(i * (w/2 - .03), y + .21, 0, .19, .34, d - .25, self.wall[0])
                b(i * (w/2 - .03), y + .39, 0, .26, .07, d - .25, self.tile)
            if self.id != 4:
                b(0, y + .50, d/2 - .18, w * .62, .44, .32, self.wall[-1])
                b(0, y + .742, d/2 - .18, w * .66, .09, .42, self.tile)
            return
        ornate = self.id in HERITAGE
        step = .42
        rise = .20 if ornate else .153
        rows = math.ceil((d / 2 + .45) / step)
        for direction in (-1, 1):
            b(0, y, direction * (d / 2 + .43), w + .65, .19, .55, self.timber)
            for j in range(w * 2):
                b((j+.5) * .50 - w/2, y - .12, direction * (d / 2 + .28),
                  .13, .14, .69, self.rng.choice([LIGHT, OAK, WOOD]))
        for row in range(rows):
            z = (rows - row - .5) * step
            v = y + row * rise + .16
            b(0, v, 0, w, rise + .02, max(.19, 2*z - .62), self.wall[(row+1)%5])
            for direction in (-1, 1):
                b(0, v, z * direction, w + .67, rise + .02, .51, self.tile)
                for side in (-1, 1):
                    b((w/2 + .26)*side, v+.135, z * direction, .21, .17, .56, "999189")
                if ornate and row < 3:
                    for i in range(3):
                        b((w/2 + .37 + i*.13)*direction, v + i*.11, z, .15, .22, .60, self.tile)
        # Continuous ribbed caps on the stepped pantiles.
        pitch = math.atan(rise / step)
        for direction in (-1, 1):
            for j in range(3*w + 1):
                x = -w/2 + j/3
                color = self.rng.choice(["7e7d80", "6e7278", "706d72", "64626e"])
                b(x, y + .25 + rise * rows / 2, direction * rows * step / 2, .14, .096,
                  math.hypot(rise, step)*rows + .09, color, pitch=direction*pitch)
        crown = y + rows * rise + .20
        b(0, crown, 0, w + .82, .28, .46, self.tile)
        b(0, crown + .16, 0, w + .91, .08, .49, "a19c8a")
        for side in (-1, 1):
            for j in range(5 if ornate else 2):
                b(side*(w/2 + .19 + j*.095), crown + .25 + j*.113, 0,
                  .42 - j*.045, .135, .36, self.tile)

    def chimney(self, x, base, z, height, width):
        b = self.box
        b(x, base + height/2, z, width, height, width, RUST)
        for j in range(4):
            b(x, base + height - .12 - j*.34, z, width + .04, .08, width + .04, "cb7751")
        b(x, base + height, z, width + .14, .15, width + .14, SLATE)
        b(x, base + height + .08, z, width * .70, .04, width * .70, INK)

    def camera(self, x, y, z):
        b = self.box
        b(x, y+.24, z, .78, .44, .38, BLUE)
        b(x, y+.46, z, .75, .10, .39, SILVER)
        b(x-.18, y+.57, z, .23, .13, .28, INK)
        b(x, y+.23, z+.27, .36, .36, .25, INK)
        b(x, y+.23, z+.40, .23, .23, .06, "4ebcfc")
        b(x-.055, y+.27, z+.44, .08, .08, .03, "ffffff")

    def skyline(self):
        b, i, y = self.box, self.id, self.height + .08
        if i == 4:
            self.chimney(-2.95, y, .31, 1.30, .57)
            # The blue body rests on the ridge stand above the parapet.
            for k in range(4):
                b(-2, y+.09+.18*k, 1, 1.32-k*.10, .18, 1.22-k*.08, self.tile if k % 2 else STONE)
            self.frame(3, 0, "Skyline")
            self.camera(1, y+.70, 2)
            self.frame(0, 0, "Skyline")
            b(2, y+.34, -.65, .96, .68, .78, "fffcef")
            b(2, y+.34, -.65, .098, .70, .82, RED)
            b(2, y+.34, -.65, .99, .70, .098, RED)
            for z in (-.40, .40):
                b(-5.31, 2.62, z, .11, 5.24, .11, OAK)
            for k in range(15):
                b(-5.32, .28 + k*.32, 0, .095, .09, .82, LIGHT)
        elif i in {15, 47}:
            h = 8 if i == 15 else 4.1
            self.chimney(-.23 * self.w, y, -1.25, h, 1.39)
            for layer in range(5):
                w = 3.5 - layer*.4
                b(.16 * self.w, y + .14 + .26*layer, 1.31, w, .28, w, self.wall[4-layer])
        elif i in {18, 34}:
            # Red and white mast, two back-to-back banks of horn speakers.
            y += 0 if i == 18 else 1.3
            for level in range(8):
                b(0, y + .28 + .55*level, 0, .22, .55, .22, PAPER if level%2 else RED)
            b(0, y+3.1, 0, .16, .13, 2, WOOD)
            for side in [-1, 1]:
                for direction in [-1, 1]:
                    for n in range(5):
                        w = .25 + .13*n
                        b(direction * (.18 + n*.155), y + 3.10, side*.8, .16, w, w, "cc7841")
                    b(direction*.874, y+3.10, side*.8, .02, .57, .57, INK)
                    b(direction*.92, y+3.10, side*.8, .11, .18, .18, LIGHT)
        elif i in {19, 50}:
            for k in range(5):
                b(0, y + .22 + k*.42, 0, 4.05, .42, 4.05, "5894a2" if k != 2 else PAPER)
            for v in [.15, 1.93, 2.18]:
                b(0, y+v, 0, 4.32, .14, 4.32, TEAL)
            for side in [-1, 1]:
                b(side*1.4, y+1.51, 2.18, .2, 3.12, .2, STONE)
            b(0, y+3, 2.18, 2.90, .2, .2, STONE)
        elif i == 52:
            for j in range(5):
                d = 4.72 - j*.53
                b(0, y+.28 + j*.48, 0, d, .49, d, SILVER if j else TEAL)
            b(0, y+2.15, 1.66, .74, .66, 3.43, TEAL, pitch=-.45)
            b(0, y+2.82, 3.15, .95, .95, .54, INK, pitch=-.45)
            b(0, y+2.96, 3.43, .78, .76, .08, BLUE, pitch=-.45)
        elif i in {3, 5, 8, 12, 22, 25, 33, 37, 39, 41, 44, 46, 55}:
            self.chimney(self.w*.25, y+.12, -self.d*.22, 2.47, .58)
        elif i in {10, 17, 28, 30, 36}:
            b(0, y + 1.60, 0, .071, 3.61, .071, SLATE)
            b(.66, y + 3.06, 0, 1.33, .69, .072, RED if i != 28 else JADE)
            b(.67, y + 3.06, .04, .66, .08, .03, GOLD)

    def furnish(self):
        # A short street-side vignette opposite each door, clear of the
        # recessed entry. Shelf goods fit behind the sill.
        b, i = self.box, self.id
        side = -1 if self.door > 0 else 1
        x = side * (self.w / 2 - 1.43)
        if i in SHOP:
            self.counter(side)
        if i in {1, 20, 29, 54}:
            for k in range(4):
                u = x - side * (.25 + k * .77)
                self.lamp(u, 2.82, .57, RED)
                b(u, 2.05, .50, .54, 1.52, .08, "a53123")
                b(u, 1.44, .51, .55, .088, .095, GOLD)
            b(x - side*1.37, 3.35, .37, 3.48, .14, .79, self.timber)
        elif i == 8:
            self.parcel(x, .28, .51, OAK)
            self.parcel(x+.56, .28, .48, JADE)
        elif i in {7, 10, 17, 37, 38}:
            b(x, 1.55, .21, 2.20, 1.23, .17, OAK)
            b(x, 1.55, .31, 2.08, 1.11, .08, TEAL)
            for n, color in enumerate([PAPER, PAPER, PINK, PAPER]):
                u = x + (n - 1.5) * .44
                self.panel(u, 1.65, .36, .34, .62, color)
                for j in range(4):
                    self.panel(u, 1.82 - j*.094, .37, .23, .022, WOOD)
        elif i in {9, 32}:
            b(x, 1.78, .18, 1.49, 1.43, .17, PAPER)
            b(x, 1.78, .29, 1.11, .34, .07, RED)
            b(x, 1.78, .30, .34, 1.11, .07, RED)
        elif i in {13, 43, 51}:
            self.ring(x, 1.57, .27, RED, PAPER)
        elif i in {11, 24, 40, 50}:
            b(x, 1.56, .18, 2.17, .97, .16, JADE if i == 24 else WOOD)
            b(x, 1.55, .32, 1.79, .12, .12, SILVER)
            for k in [-1, 1]:
                b(x + k*.60, 1.55, .33, .24, .69, .23, INK)
                b(x + k*.78, 1.55, .33, .13, .48, .22, SLATE)
        elif i in {3, 4, 6, 14, 33, 45, 46, 56}:
            self.flowers(x)
            if i == 45:
                self.cat(x)
        elif i in {5, 15, 18, 19, 23, 28, 35, 47, 48, 52, 53}:
            b(x, .53, .205, .74, 1.06, .37, JADE if i == 28 else self.trim)
            b(x, 1.09, .205, .85, .08, .42, GOLD)
            b(x, .84, .39, .58, .094, .04, INK)
            b(x, .50, .39, .37, .28, .04, PAPER)
        elif i == 21:
            self.camera(x, 1.0, .35)
        elif i == 26:
            for j in range(11):
                b(x, 1.73+j*.092, .34, .28, .095, .29, [BLUE, PAPER, RED][j%3])

    def cat(self, x):
        b = self.box
        b(x, 1.43, .29, 1.22, .09, .44, WOOD)
        b(x, 1.69, .32, .36, .45, .32, LIGHT)
        b(x, 1.97, .31, .53, .38, .38, LIGHT)
        for i in (-1, 1):
            b(x + i*.17, 2.19, .31, .11, .13, .21, OAK)
            b(x + i*.12, 1.97, .51, .06, .07, .03, INK)
        b(x-.31, 1.57, .32, .43, .11, .11, OAK)
        b(x-.47, 1.69, .32, .12, .22, .11, LIGHT)

    def flowers(self, x):
        b = self.box
        for i in (-1, 1):
            u = x + i*.35
            b(u, .18, .21, .37, .36, .37, RUST)
            b(u, .37, .21, .41, .08, .41, OAK)
            for j in range(4):
                t = u + self.rng.uniform(-.17, .17)
                y = self.rng.uniform(.63, .90)
                b(t, y - .17, .213 + j*.053, .085, .37, .12, "669036")
                b(t, y, .213 + j*.053, .16, .13, .16, self.rng.choice([GOLD, PINK, RED]))

    def ring(self, x, y, z, primary, accent):
        for j in range(16):
            a = 2 * math.pi * j / 16
            self.box(x+math.cos(a)*.46, y+math.sin(a)*.46, z, .19, .21, .17,
                     primary if j%4 else accent, roll=a)

    def parcel(self, x, y, z, color):
        b = self.box
        b(x, y, z, .52, .52, .32, color)
        b(x, y, z, .08, .54, .34, GOLD)
        b(x, y+.30, z, .20, .08, .13, INK)
        b(x+.12, y+.01, z+.17, .12, .17, .04, PAPER)

    def counter(self, side):
        b, i, width = self.box, self.id, self.w - 3.34
        x = side * (self.w / 2 - .29 - width / 2)
        blue = i == 2
        depth = 3.23 if blue else .96
        fabric = BLUE if blue else self.rng.choice([BLUE, JADE, RED, RUST])
        b(x, 1.54, .062, width, 2.13, .11, INK)
        b(x, .44, .20, width, .88, .41, self.trim)
        b(x, .94, .28, width + .05, .13, .58, LIGHT)
        cover = self.w - .32 if blue else width
        stripe = cover / round(cover*4)
        for j in range(round(cover*4)):
            u = (.0 if blue else x) + (j+.5)*stripe - cover/2
            color = fabric if j % 4 else ("74bbda" if blue else PAPER)
            b(u, 2.80 + (.39 if blue else 0.), depth / 2, stripe, .088, depth, color, pitch=.10)
            b(u, 2.66 + (.39 if blue else 0.) - depth*.05, depth-.02, stripe, .25 - (j%2)*.04, .07, color)
        for row in range(2):
            y = 1.02 + row*.60
            if row:
                b(x, y-.056, .22, width, .10, .32, OAK)
            for j in range(int(width*3)-1):
                u = x - width/2 + .31 + j*.33
                color = self.rng.choice([PINK, LIGHT, JADE, BLUE, SUN])
                if i in {16, 27, 36, 49}:
                    b(u, y+.21, .21, .22, .43, .18, color)
                    b(u, y+.08, .215, .22, .044, .19, PAPER)
                else:
                    b(u, y+.17, .25, .18, .34, .18, color)
                    b(u, y+.18, .25, .19, .11, .19, PAPER)
                    b(u, y+.38, .25, .10, .11, .10, RED)
        if blue:
            self.panel(x - .72, 1.30, .46, .78, .55, PAPER)
            self.panel(x - .72, 1.32, .47, .67, .42, STONE)
            self.panel(x - .72, 1.20, .48, .67, .17, LIGHT)
            b(x - .49, 1.22, .54, .13, .44, .13, JADE)
            b(x - .49, 1.47, .54, .075, .16, .075, JADE)
            b(x - .49, 1.19, .54, .14, .13, .14, PAPER)
            self.parcel(x+1, .27, .66, LIGHT)


def inspect_scene(data):
    bpy.context.view_layer.update()
    expected = {b["id"] for b in data}
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    assert {o.name for o in meshes} == expected
    for obj in meshes:
        address = data[int(obj.name[1:])-1]
        assert abs(obj.location.x-address["x"]) < .01 and abs(obj.location.y+address["z"]) < .01
        assert obj.dimensions.z > 3.3
        # Sightlines from the street to the notice and the camera prop.
        # An oblique view of the first B on the ancestral hall plaque.
        if obj.name == "B001":
            hit, *_ = obj.ray_cast((-10.25, -11.7, 1.92), (4.06, 7., .70), distance=8.08)
            assert not hit, "Lantern hides the plaque"
        if obj.name == "B002":
            hit, *_ = obj.ray_cast((1.96, -11.3, 2.01), (-5.06, 7.1, .67), distance=7.0)
            assert not hit, "Shop canopy occludes address"
        if obj.name == "B004":
            hit, *_ = obj.ray_cast((-17., -9., 1.80), (15., 8., 3.97), distance=16.78)
            assert not hit, "Camera hidden from drying yard"
        assert obj.data.color_attributes.active_color is not None
        assert len(obj.data.materials) == 1
        assert not obj.data.validate(), obj.name
    print(f"Validated {len(meshes)} addresses, {sum(len(o.data.polygons) for o in meshes)} polygons")


def run(work):
    data = json.loads((WORLD/"old_hamlet.json").read_text(encoding="utf8"))["buildings"]
    assert [b["id"] for b in data] == [f"B{i:03}" for i in range(1, 57)]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    material = bpy.data.materials.new("OldHamletPaint")
    if material.node_tree is None:
        material.use_nodes = True
    material.use_backface_culling = True
    nodes = material.node_tree.nodes
    color = nodes.new("ShaderNodeVertexColor")
    color.layer_name = "Paint"
    color.location = (-510, 250)
    shader = nodes.get("Principled BSDF")
    material.node_tree.links.new(color.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = .95
    for building in data:
        Building(building).build(material)
    inspect_scene(data)
    work.mkdir(parents=True, exist_ok=True)
    blend = work/"old_hamlet.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend), compress=True)
    bpy.ops.wm.open_mainfile(filepath=str(blend))
    inspect_scene(data)
    bpy.ops.export_scene.gltf(filepath=str(work/GLB.name), export_format="GLB", export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_animations=False, export_cameras=False, export_lights=False)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(work/GLB.name))
    inspect_scene(data)
    GLB.parent.mkdir(exist_ok=True)
    GLB.write_bytes((work/GLB.name).read_bytes())


if __name__ == "__main__":
    run(Path(sys.argv[sys.argv.index("--") + 1]).resolve())
