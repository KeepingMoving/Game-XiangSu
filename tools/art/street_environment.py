"""Build editable Wu Village street assets in Blender.

blender -b -noaudio --factory-startup --python street_environment.py -- \
    --models PATH --sources PATH [--previews PATH] [--asset shop]

Authored in metres in game coordinates (X right, Y up, +Z storefront).
The .blend keeps named assemblies. Each runtime GLB has one mesh and one
vertex-coloured surface, with collision and Chinese lettering owned by Godot.
"""

import argparse
from functools import lru_cache
import math
from pathlib import Path
import random
import sys

import bpy
from mathutils import Vector


BRICK = ("985b49", "a26751", "aa6d55", "ac715a", "985f50", "af795f")
PLASTER = ("cfbea2", "c6b49b", "cebea7", "c2b199")
STONE = ("9a9181", "9b8d7c", "aa9b84", "b3a48e", "a09587")
TILE = ("53545a", "58595e", "625e5c", "676666", "74706a", "5d5d61")
TIN = ("55798f", "62869b", "54768d", "67869a")
WOOD = ("674633", "845c40", "926a49", "9a7652", "79563e")
MORTAR = "856e5e"
GOODS = ("b1513d", "d4a24f", "789175", "bd8c63", "738b9b", "c5b999")
GRASS = ("667041", "80874b", "90944e", "a6a05a")
LEAVES = ("445436", "536739", "65783d", "738543", "859047", "95994e", "a3a457")
BARK = ("584331", "634936", "6e5138", "795b40", "886847")
SIDES = ((0, 4, 7, 3), (1, 2, 6, 5), (0, 1, 5, 4),
         (3, 7, 6, 2), (0, 3, 2, 1), (4, 5, 6, 7))
OFFSETS = ((0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0),
           (0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1))
DIRECTIONS = ((-1, 0, 0), (1, 0, 0), (0, -1, 0), (0, 1, 0), (0, 0, -1), (0, 0, 1))


@lru_cache(maxsize=256)
def rgba(hexcode):
    return tuple(int(hexcode[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (1.0,)


def blender_position(point):
    return point[0], -point[2], point[1]


class Geometry:
    def __init__(self, seed=74):
        self.random = random.Random(seed)
        self.groups = {}
        self.group("Geometry")

    def group(self, name):
        self.current = self.groups.setdefault(name, ([], [], [], {}))

    def face(self, corners, color):
        vertices, polygons, colors, table = self.current
        indices = []
        for point in corners:
            key = (*point, color)
            index = table.get(key)
            if index is None:
                index = len(vertices)
                table[key] = index
                vertices.append(blender_position(point))
                colors.append(color)
            indices.append(index)
        polygons.append(indices)

    def box(self, x, y, z, w, h, d, color, sides=range(6)):
        corners = [(x + (a - .5) * w, y + (b - .5) * h, z + (c - .5) * d)
                   for a, b, c in OFFSETS]
        for side in sides:
            self.face([corners[i] for i in SIDES[side]], color)

    def beam(self, start, end, width, depth, color):
        a, b = Vector(start), Vector(end)
        axis = (b - a).normalized()
        reference = Vector((0, 1, 0)) if abs(axis.y) < .92 else Vector((0, 0, 1))
        right = axis.cross(reference).normalized() * width / 2
        up = axis.cross(right).normalized() * depth / 2
        rings = [[tuple(p + right * u + up * v) for u, v in
                  ((-1, -1), (1, -1), (1, 1), (-1, 1))] for p in (a, b)]
        self.face(rings[0][::-1], color)
        self.face(rings[1], color)
        for i in range(4):
            j = (i + 1) % 4
            self.face([rings[0][i], rings[0][j], rings[1][j], rings[1][i]], color)

    def volume(self, cells, pitch, offset=(0, 0, 0), sides=range(6)):
        """Only emit exposed faces, joining adjacent coplanar cells of one hue."""
        planes = {}
        for point, color in cells.items():
            for side, normal in enumerate(DIRECTIONS):
                if side not in sides or tuple(a + b for a, b in zip(point, normal)) in cells:
                    continue
                axis = side // 2
                other = tuple(i for i in range(3) if i != axis)
                layer = point[axis] + (side % 2)
                plane = planes.setdefault((side, layer, color), set())
                plane.add((point[other[0]], point[other[1]]))
        for (side, layer, color), points in planes.items():
            axis = side // 2
            first, second = (i for i in range(3) if i != axis)
            for u, v in sorted(points):
                if (u, v) not in points:
                    continue
                width = 1
                while (u + width, v) in points:
                    width += 1
                height = 1
                while all((i, v + height) in points for i in range(u, u + width)):
                    height += 1
                points.difference_update((i, j) for j in range(v, v + height) for i in range(u, u + width))
                corners = []
                for index in SIDES[side]:
                    grid = list(OFFSETS[index])
                    grid[axis] = layer
                    grid[first] = u + grid[first] * width
                    grid[second] = v + grid[second] * height
                    corners.append(tuple(n * pitch + off for n, off in zip(grid, offset)))
                self.face(corners, color)


class Wall:
    """Along increases left-to-right as seen from outside. Out is wall depth."""

    def __init__(self, geometry, side, distance):
        self.g, self.side, self.distance = geometry, side, distance

    def box(self, along, y, out, w, h, d, color, sides=range(6)):
        side, plane = self.side, self.distance + out
        if side in ("front", "back"):
            direction = 1 if side == "front" else -1
            self.g.box(direction * along, y, direction * plane, w, h, d, color, sides)
        else:
            direction = 1 if side == "right" else -1
            self.g.box(direction * plane, y, -direction * along, d, h, w, color, sides)

    def masonry(self, span, top, holes=(), lime=False):
        # Courses are split around openings, including their reveals and inner faces.
        step = .16
        face = {"front": 5, "back": 4, "left": 0, "right": 1}[self.side]
        boundaries = sorted({0, top} | {edge for hole in holes for edge in hole[2:]})
        for low, high in zip(boundaries, boundaries[1:]):
            cuts = [-span / 2, span / 2]
            for left, right, bottom, upper in holes:
                if low < upper and high > bottom:
                    cuts.extend((left, right))
            cuts.sort()
            for left, right in zip(cuts[::2], cuts[1::2]):
                self.box((left + right) / 2, (high + low) / 2, -.096,
                         right - left, high - low, .19, MORTAR)
        for row in range(math.ceil(top / step)):
            low, high = row * step, min(top, (row + 1) * step)
            cuts = [-span / 2, span / 2]
            for left, right, bottom, upper in holes:
                if bottom < high - .001 and upper > low + .001:
                    cuts.extend((left, right))
            for left, right in zip(sorted(cuts)[::2], sorted(cuts)[1::2]):
                if right - left < .002:
                    continue
                brick_width = .38
                start = -span / 2 - brick_width * (.5 if row % 2 else 0)
                while start < right:
                    a, b = max(left, start) + .005, min(right, start + brick_width) - .005
                    if b - a > .003:
                        x = (a + b) / 2
                        if row <= 2:
                            palette = STONE
                        elif lime and row < 16 + 1.1 * math.sin(x * 2) and (
                                row > 4 or math.cos(x * 1.5) + row * .17 > .42):
                            palette = PLASTER
                        else:
                            palette = BRICK
                        lifted = self.g.random.random() < .12
                        depth = .038 if lifted else .011
                        visible = (face, 3) if lifted else (face,)
                        if palette is PLASTER:
                            scrape = math.sin(x * 2.30 + .65*row) * .45 + math.cos(x * .9 - .63*row) * .52
                            shade = BRICK[4] if scrape > .92 and row < 7 else PLASTER[min(3, max(0, int((scrape+.99)*2)))]
                            self.box(x, (high + low) / 2, .016, b - a + .009, high - low - .001,
                                     .012, shade, (face,))
                        else:
                            self.box(x, (high + low) / 2, depth/2-.001, b - a, high - low - .011,
                                     depth, self.g.random.choice(palette), visible)
                    start += brick_width

    def window(self, x, bottom, w, h, shutters=False):
        y = bottom + h / 2
        self.box(x, bottom - .045, .035, w + .22, .10, .36, STONE[3])
        self.box(x, bottom + h + .055, .025, w + .21, .11, .28, STONE[0])
        for sign in (-1, 1):
            self.box(x + sign * (w / 2 - .04), y, -.033, .085, h, .15, WOOD[0])
            self.box(x, y + sign * (h / 2 - .037), -.033, w, .078, .15, WOOD[0])
        for shift in (-.25, 0, .25):
            self.box(x + shift * w, y, -.068, .045, h - .13, .056, WOOD[2])
        self.box(x, y + h * .14, -.065, w - .12, .055, .058, WOOD[2])
        if shutters:
            for sign in (-1, 1):
                loc = x + sign * (w * .5 + .24)
                for slat in range(3):
                    self.box(loc + (slat - 1) * .135, y, .075, .129, h - .02, .08, WOOD[slat + 1])
                for band in (-.3, .3):
                    self.box(loc, y + band * h, .128, .44, .07, .04, WOOD[0])


def tiled_roof(g, width, depth, eave, rise):
    g.group("Kiln fired pantiles and timber eaves")
    overhang, edge = .28, depth / 2 + .27
    width += 2 * overhang
    courses = math.ceil(edge / .245)
    pitch = edge / courses
    cols = math.ceil(width / .25)
    tile = width / cols
    for end in (-1, 1):
        g.box(0, eave -.09, end * (edge - .05), width, .21, .19, WOOD[0])
        for c in range(cols):
            x = (c + .5) * tile - width / 2
            if c % 2 == 0:
                g.box(x, eave -.18, end * (edge -.09), .105, .13, .21, WOOD[2])
        for row in range(courses):
            z = end * (edge - (row + .5) * pitch)
            y = eave + row * rise / courses
            g.box(0, y, z, width, .15, pitch + .06, TILE[0])
            for c in range(cols + 1):
                x = -width / 2 + c * tile
                g.box(x, y + .068, z + end * .018, tile * .39, .10, pitch + .055,
                      g.random.choice(TILE), (0, 1, 3, 4 if end < 0 else 5))
                if c < cols:
                    g.box(x + tile * .5, y + .063, z - end * .016, tile * .68, .045, pitch + .015,
                          g.random.choice(TILE[:5]), (3, 4 if end < 0 else 5))
    for c in range(cols):
        x = -width / 2 + (c + .5) * tile
        g.box(x, eave + rise + .02, 0, tile - .003, .19, .32, g.random.choice(TILE[2:]))
    for end in (-1, 1):
        for turn in range(3):
            g.box(end * (width / 2 - .22 + turn * .09), eave + rise + .11 + turn * .055, 0,
                  .23 - turn * .035, .12, .25, TILE[3])


def gable(g, side, plane, depth, eave, rise):
    wall = Wall(g, side, plane)
    for row in range(math.ceil(rise / .16)):
        bottom = row * .16
        span = depth * (1 - (bottom + .13) / rise)
        if span < .06:
            continue
        count = max(1, round(span / .36))
        for c in range(count):
            wall.box((c + .5) * span / count - span / 2, eave + bottom + .08, -.085,
                     span / count - .009, .152, .19, g.random.choice(BRICK))


def tufts(g, x, z, factor=1, y=.02):
    for i in range(g.random.randint(5, 10)):
        tall = g.random.uniform(.09, .31) * factor
        dx, dz = (g.random.uniform(-.16, .16) * factor for _ in range(2))
        color = g.random.choice(GRASS)
        g.box(x + dx, y + tall * .34, z + dz, .045 * factor, tall * .70, .062 * factor, color)
        g.box(x + dx * 1.17, y + tall * .81, z + dz * 1.12, .036 * factor, tall * .36,
              .049 * factor, color)


def package(g, x, base, z, kind, color, scale=1):
    """Three recognisable profiles: capped soda, printed tin, paper carton."""
    if kind == 0:
        for dx, y, w, h, d, paint in (
                (0, .115, .128, .23, .13, color), (0, .245, .091, .04, .097, color),
                (0, .286, .055, .052, .064, color), (0, .32, .069, .026, .075, "c8ba8e"),
                (0, .123, .132, .078, .134, "dfcea0"), (.025, .122, .04, .055, .138, color)):
            g.box(x + dx * scale, base + y * scale, z, w * scale, h * scale, d * scale, paint)
    elif kind == 1:
        g.box(x, base + .078 * scale, z, .14 * scale, .156 * scale, .13 * scale, color)
        for level in (.012, .149):
            g.box(x, base + level * scale, z, .143 * scale, .017 * scale, .135 * scale, "b1a58b")
        g.box(x, base + .079 * scale, z + .066 * scale, .088 * scale, .048 * scale, .01, "ded0a8")
    else:
        g.box(x, base + .103 * scale, z, .185 * scale, .206 * scale, .125 * scale, color)
        g.box(x, base + .167 * scale, z + .064 * scale, .18 * scale, .033 * scale, .01, "e2ca99")
        g.box(x -.036 * scale, base + .075 * scale, z + .064 * scale, .064 * scale, .085 * scale, .011, "d9bd85")


def rack(g, x, z, width, levels):
    top = levels[-1] + .38
    for side in (-1, 1):
        for end in (-1, 1):
            g.box(x + side * width / 2, top / 2, z + end * .20, .087, top, .074, WOOD[0])
    for row, level in enumerate(levels):
        g.box(x, level, z, width + .08, .085, .49, WOOD[2])
        for section in range(3):
            n = max(1, int((width / 3 - .10) / .19))
            for index in range(n):
                if row == 1 and section == 1 and index >= n - 2:
                    continue
                px = x - width / 2 + (section + .5) * width / 3 + (index - (n - 1) / 2) * .195
                kind = (row + section) % 3
                pigment = GOODS[(row * 2 + section * 3 + index // 3) % len(GOODS)]
                package(g, px, level + .044, z + g.random.uniform(.04, .095), kind, pigment)
            g.box(x - width / 2 + (section + .5) * width / 3, level, z + .252, .105, .060, .016, "d9be90")


def produce_crate(g, x, base, z, w, color, produce=False):
    d, h = w * .74, w * .62
    for ix in (-1, 1):
        for iz in (-1, 1):
            g.box(x + ix * (w / 2 - .045), base + h / 2, z + iz * (d / 2 - .045),
                  .085, h, .085, color)
    for i in range(3):
        y = base + (i + .5) * h / 3
        for sign in (-1, 1):
            g.box(x, y, z + sign * d / 2, w, h / 3 - .024, .034, color)
            g.box(x + sign * w / 2, y, z, .034, h / 3 - .024, d, color)
    g.box(x, base + .05, z, w - .06, .07, d - .07, WOOD[0])
    if produce:
        for i in range(12):
            g.box(x + (i % 4 - 1.5) * w * .19, base + h - .056 + g.random.uniform(-.024, .024),
                  z + (i // 4 - 1) * d * .25, w * .16, .115, .12,
                  g.random.choice(("b2934f", "b39b5b", "a78b47")))


def shop(g):
    g.group("Bonded brick shell with cut-through openings")
    front = Wall(g, "front", 3)
    lofts = [(-2.55, -1.49, 3.52, 4.32), (1.15, 2.21, 3.52, 4.32)]
    front.masonry(7.8, 4.55, [(-3.35, 1.42, .32, 2.72), (1.75, 3.12, 0, 2.24), *lofts])
    for left, right, bottom, up in lofts:
        front.window((left + right) / 2, bottom, right - left, up - bottom)
    for side in ("left", "right"):
        wall = Wall(g, side, 3.9)
        wall.masonry(6.0, 4.55, [(-.78, .78, 1.12, 2.4)], lime=(side == "right"))
        wall.window(0, 1.12, 1.56, 1.28, shutters=True)
        gable(g, side, 3.9, 6.0, 4.55, 1.18)
    back = Wall(g, "back", 3)
    back.masonry(7.8, 4.55, [(-2.70, -1.50, .96, 2.24), (1.15, 2.28, 0, 2.08)], lime=True)
    back.window(-2.1, .96, 1.2, 1.28)
    for i in range(7):
        back.box(1.15 + (i + .5) * 1.13 / 7, 1.03, -.035, .154, 2.06, .115, WOOD[i % 4])
    for y in (.36, 1.69):
        back.box(1.72, y, .032, 1.11, .11, .060, WOOD[0])
    back.box(2.07, 1, .095, .072, .116, .07, "534a40")
    tiled_roof(g, 7.8, 6, 4.57, 1.18)

    g.group("Joinery and open trading room")
    for side in (-3.30, 1.37, 1.79, 3.09):
        front.box(side, 1.38, .03, .12, 2.76, .25, WOOD[1])
    front.box(-.97, 2.76, .025, 4.97, .19, .30, WOOD[0])
    front.box(2.44, 2.3, .025, 1.53, .15, .26, WOOD[0])
    for i in range(4):
        front.box(2.85 + i * .075, 1.12, -.12, .072, 2.20, .13, WOOD[i])
    g.box(0, .075, 0, 7.62, .15, 5.91, STONE[0])
    g.box(0, 2.96, .56, 7.60, .12, 4.78, WOOD[0])
    # Dark shelving has real depth behind both the counter and the keeper.
    g.box(-1.12, 1.44, .64, 4.85, 2.78, .11, "634f3d")
    rack(g, -1.08, 1.60, 4.36, [.39, .98, 1.52, 2.07])
    rack(g, 2.4, .45, 1.74, [.36, .96, 1.58])

    g.group("Counter and front merchandise")
    for i in range(5):
        x = -2.31 + i * .80
        g.box(x, .22, 3.06, .76, .28, .50, WOOD[0])
        for sign in (-1, 1):
            g.box(x + sign * .356, .54, 3.09, .068, .81, .58, WOOD[2])
        g.box(x, .47, 3.06, .75, .068, .57, WOOD[2])
        for k in range(3):
            package(g, x + (k - 1) * .20, .505, 3.26, 2, GOODS[(k // 2 + i) % 6], .85)
    g.box(-.71, .935, 3.09, 4.22, .095, .66, WOOD[2])
    for i in range(12):
        x = -2.57 + i * .29
        if -.99 < x < -.32:
            continue
        package(g, x, .983, 3.21, i // 4 % 3, GOODS[(i // 2) % len(GOODS)], .94)
    # Old metal chest freezer, painted snowflake built from square enamel marks.
    x, z = 2.0, 4.10
    g.box(x, .115, z, 1.43, .17, .72, "546779")
    g.box(x, .50, z, 1.51, .77, .74, "c9c5af")
    g.box(x, .91, z, 1.55, .10, .78, TIN[0])
    for panel in (-1, 1):
        g.box(x + panel * .365, .97, z, .68, .045, .65, "899fa1")
        g.box(x + panel * .37, 1.003, z + .22, .23, .036, .05, "c9c5b7")
    for a, b in ((0, 0), (1, 0), (-1, 0), (2, 0), (-2, 0), (0, 1), (0, -1),
                 (0, 2), (0, -2), (-1, 1), (1, 1), (1, -1), (-1, -1),
                 (-2, 2), (2, -2), (-2, -2), (2, 2)):
        g.box(x - .20 + a * .047, .51 + b * .047, z + .375, .048, .048, .015, TIN[0])
    for i in range(6):
        g.box(x + .44 + i * .034, .35, z + .376, .015, .17, .012, "778480")
    for i in range(4):
        g.box(x + .755, .38 + i * .065, z + .04, .018, .020, .39, "78827e")
    for xx, zz, scale, pigment in [(-3.25, 3.64, .71, "a04f3e"), (-3.28, 4.20, .63, "ad844f"),
                                   (3.30, 2.51, .62, "97734c")]:
        produce_crate(g, xx, .09, zz, scale, pigment, True)
    produce_crate(g, -3.25, .54, 3.64, .63, "936644", True)

    g.group("Blue corrugated awning and painted sign blank")
    for side in (-3.63, 3.63):
        g.box(side, 1.35, 4.39, .105, 2.70, .112, "685547")
        g.box(side, .18, 4.39, .19, .36, .18, STONE[1])
        g.beam((side, 2.20, 4.38), (side, 2.79, 3.78), .079, .079, WOOD[1])
    g.box(0, 2.62, 4.39, 7.78, .12, .14, WOOD[0])
    # Roof sheet runs with the pitch. Corrugation ends make a serrated lip.
    for strip in range(43):
        sx = (strip - 21) * .185
        shade = TIN[(strip // 6) % len(TIN)]
        g.beam((sx, 3.09, 2.85), (sx, 2.72, 4.59), .192, .080, shade)
        g.beam((sx - .057, 3.14, 2.85), (sx - .057, 2.77, 4.59), .051, .066, TIN[1])
        g.box(sx, 2.65, 4.58, .187, .16 if strip % 4 else .19, .065, shade)
        if strip % 5 == 1:
            g.box(sx-.057, 2.813, 4.43, .033, .026, .040, "97978b")
        if strip in (2, 8, 28, 29, 39):
            g.box(sx-.04, 2.633, 4.617, .057, .032, .015, "99735b")
    for sx in (-1.99, 1.99):
        g.beam((sx, 2.86, 3.75), (sx, 3.86, 4.27), .10, .10, WOOD[0])
        g.box(sx, 3.23, 4.27, .09, .95, .12, WOOD[0])
    g.box(0, 3.53, 4.32, 5.22, .86, .17, "5c635f")
    g.box(0, 3.53, 4.413, 5.09, .726, .022, "ddc6a6")
    for sx in (-2.44, 2.44):
        for sy in (3.23, 3.82):
            g.box(sx, sy, 4.431, .037, .038, .012, "716352")
    # Face kept clear for the runtime CJK type. Small chips only at the rim.
    for i in range(26):
        sx = g.random.uniform(-2.50, 2.50)
        sy = g.random.choice((3.181, 3.872))
        g.box(sx, sy, 4.429, g.random.uniform(.03, .14), .021, .01, "c2aa8a")
    g.group("Threshold stones and foundation weeds")
    for i in range(17):
        g.box(-3.78 + i * .47, .085, 3.47, .46, .17, .46 + .08 * (i % 3), g.random.choice(STONE))
    for sx, sz in [(-3.99, 1.68), (-3.95, 2.35), (3.99, .16), (3.96, -2.31), (-3.78, -3.16)]:
        tufts(g, sx, sz, 1.4)
    g.group("Electric service meter and ceramic conduit")
    wall = Wall(g, "left", 3.9)
    wall.box(1.82, 1.56, .093, .39, .47, .18, "728078")
    wall.box(1.82, 1.60, .192, .28, .26, .045, "a6ab97")
    wall.box(1.82, 1.67, .220, .18, .065, .014, "53605d")
    wall.box(1.78, 2.74, .058, .048, 1.94, .069, "7f796a")
    wall.box(1.89, .85, .058, .044, .98, .06, "8c8774")
    for y in (.59, 1.09, 2.10, 3.20):
        wall.box(1.89 if y < 1.2 else 1.78, y, .101, .098, .037, .039, "867b66")


def cottage(g):
    g.group("Limewashed running bond and deep windows")
    front = Wall(g, "front", 2.7)
    front.masonry(6.4, 3.20, [(-2.48, -1.36, .96, 2.08), (-.55, .55, 0, 2.08),
                             (1.33, 2.45, .96, 2.08)], lime=True)
    for x in (-1.92, 1.89):
        front.window(x, .96, 1.12, 1.12)
    for i in range(6):
        front.box(-.55 + (i + .5) * 1.1 / 6, 1.05, -.09, .175, 2.10, .14, WOOD[i % 4])
    for side in (-1, 1):
        front.box(side * .60, 1.11, .02, .115, 2.22, .25, WOOD[0])
        front.box(side * .46, 1.06, .028, .062, .093, .055, "67594b")
        front.box(side * .67, 1.49, .066, .066, .90, .024, "9c5545")
    front.box(0, 2.19, .01, 1.40, .16, .25, WOOD[0])
    for side in ("left", "right"):
        wall = Wall(g, side, 3.2)
        wall.masonry(5.4, 3.20, [(-.56, .56, 1.28, 2.24)], lime=True)
        wall.window(0, 1.28, 1.12, .96)
        gable(g, side, 3.2, 5.4, 3.20, 1.42)
    back = Wall(g, "back", 2.70)
    back.masonry(6.4, 3.20, [(-.66, .66, 1.12, 2.24)], lime=True)
    back.window(0, 1.12, 1.32, 1.12)
    tiled_roof(g, 6.4, 5.4, 3.25, 1.42)
    g.group("Kitchen chimney")
    for i in range(7):
        y = 4.18 + i * .14
        g.box(-2.02, y, -.93, .53, .137, .45, g.random.choice(BRICK))
        g.box(-2.02 + (-.08 if i % 2 else .09), y, -1.158, .015, .129, .008, MORTAR)
    g.box(-2.02, 5.12, -.93, .64, .13, .55, STONE[0])
    g.box(-2.02, 5.19, -.93, .37, .025, .30, "554c41")
    g.group("Doorstep and household details")
    for i in range(3):
        g.box(0, .05 + .05 * i, 3.19 - .19 * i, 1.43, .1 + .10 * i,
              .21, g.random.choice(STONE))
    for sx, sz in [(-3.28, -1.74), (3.27, 1.80), (2.59, 2.78), (-2.71, 2.83)]:
        tufts(g, sx, sz, 1.4)
    # Eaveside earthenware water jar, with a faceted lip and dark open top.
    cx, cz = 2.8, 3.05
    for y, width, h, color in [(.13, .43, .23, "705842"), (.38, .55, .31, "82654e"),
                               (.62, .46, .20, "7e644e"), (.75, .48, .08, "93765a")]:
        g.box(cx, y, cz, width, h, width * .72, color)
        g.box(cx, y, cz, width * .72, h, width, color)
    g.box(cx, .795, cz, .34, .012, .30, "4e5147")


def hash_noise(x, y, z):
    n = (x * 374761393 + y * 668265263 + z * 2246822519) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff) / 65535


def wave(x, y, z):
    # Broad continuous patches keep neighbouring leaf/earth colours related.
    return (math.sin(x * 1.41 + y * .61 + z * .81) * .42
            + math.cos(z * 1.58 - y * .96) * .33 + math.sin(x * 2.42 - z * 1.73 + y) * .25)


def woody_path(cells, pitch, knots):
    """Rasterize a tapered bent limb into the common, hollow-face-culled wood volume."""
    for first, last in zip(knots, knots[1:]):
        start, end = Vector(first[:3]), Vector(last[:3])
        delta = end - start
        margin = max(first[3], last[3]) + pitch
        lo = [math.floor((min(start[i], end[i]) - margin) / pitch) for i in range(3)]
        hi = [math.ceil((max(start[i], end[i]) + margin) / pitch) for i in range(3)]
        for ix in range(lo[0], hi[0] + 1):
            for iy in range(max(0, lo[1]), hi[1] + 1):
                for iz in range(lo[2], hi[2] + 1):
                    p = Vector(((ix + .5) * pitch, (iy + .5) * pitch, (iz + .5) * pitch))
                    t = max(0, min(1, (p - start).dot(delta) / delta.length_squared))
                    r = (1 - t) * first[3] + t * last[3]
                    if (p - start.lerp(end, t)).length > r * (1 + .10 * wave(p.x * 3, p.y * .6, p.z * 3)):
                        continue
                    score = .47 + wave(p.x * 3.4, p.y * .48, p.z * 3.4) * .32
                    score += .16 * (hash_noise(ix, iy // 4, iz) - .5)
                    cells[ix, iy, iz] = BARK[min(4, max(0, int(5 * score)))]


def locust(g):
    g.group("Weathered trunk, roots and tapering boughs")
    wood, pitch = {}, .15
    base = [(0, .12, 0, .69), (.12, 1.00, .04, .52), (.26, 2.05, -.08, .45),
            (.10, 3.13, -.10, .43), (-.47, 4.05, .05, .36), (-.5, 5.17, .32, .23)]
    woody_path(wood, pitch, base)
    for idx in range(7):
        angle = idx * 2 * math.pi / 7
        ux, uz = math.cos(angle), math.sin(angle)
        woody_path(wood, pitch, [(.02, .61, 0, .39), (.64 * ux, .29, .62 * uz, .27),
                                (ux * 1.05, .12, uz * .98, .15), (ux * 1.39, .04, uz * 1.21, .08)])
    boughs = [
        ((.12, 2.47, -.10, .39), (1.13, 3.44, -.50, .32), (2.31, 3.94, -.62, .23), (3.37, 4.98, -.61, .12)),
        ((-.16, 3.42, -.03, .31), (-1.40, 3.94, -.31, .29), (-2.51, 4.10, -.14, .23), (-3.77, 4.78, .15, .10)),
        ((.03, 2.82, -.11, .31), (.26, 3.74, 1.08, .28), (.65, 4.34, 2.06, .18), (1.11, 5.29, 2.58, .08)),
        ((-.44, 4.01, .08, .24), (-1.01, 4.78, 1.21, .21), (-2.0, 5.42, 1.72, .15), (-2.46, 6.05, 2.08, .1)),
        ((-.46, 3.95, .07, .29), (-.25, 4.82, -.93, .25), (-.86, 5.65, -1.78, .16), (-.45, 6.15, -2.41, .10)),
        ((.98, 3.4, -.49, .26), (1.32, 4.59, -.91, .19), (1.41, 5.68, -1.59, .15), (2.24, 6.26, -1.98, .09)),
        ((2.2, 3.95, -.59, .19), (2.53, 4.25, .49, .16), (3.21, 4.65, 1.21, .09)),
        ((-2.48, 4.11, -.15, .19), (-2.72, 4.71, -1.18, .15), (-3.24, 5.43, -1.65, .09)),
        ((-.53, 4.67, .20, .22), (.15, 5.48, .37, .18), (.58, 6.44, .63, .10))]
    for limb in boughs:
        woody_path(wood, pitch, limb)
    g.volume(wood, pitch)

    g.group("Irregular leaf clusters with open skylights")
    leaves, pitch = {}, .245
    clumps = [
        (-3.36, 5.12, .18, 1.36, .98, 1.04), (-2.69, 5.64, -.8, 1.29, 1.13, 1.20),
        (-3.12, 5.77, -1.64, .89, .72, .85), (-2.04, 6.28, 1.52, 1.48, 1.02, 1.31),
        (-1.52, 6.86, .54, 1.47, .88, 1.00), (-.58, 6.52, -1.82, 1.52, .93, 1.24),
        (.40, 7.06, -.72, 1.43, 1.00, 1.30), (.84, 6.90, .79, 1.28, .99, .95),
        (1.54, 5.62, 2.26, 1.18, .96, 1.15), (2.52, 6.51, -1.73, 1.34, .98, 1.23),
        (3.31, 5.38, -.60, 1.36, 1.21, 1.13), (3.11, 5.18, 1.06, 1.04, .79, 1.00),
        (-.67, 5.64, 2.38, .72, .74, .79)]
    for cx, cy, cz, rx, ry, rz in clumps:
        lower = [math.floor((k - r * 1.23) / pitch) for k, r in ((cx, rx), (cy, ry), (cz, rz))]
        upper = [math.ceil((k + r * 1.23) / pitch) for k, r in ((cx, rx), (cy, ry), (cz, rz))]
        for i in range(lower[0], upper[0] + 1):
            for j in range(lower[1], upper[1] + 1):
                for k in range(lower[2], upper[2] + 1):
                    x, y, z = ((n + .5) * pitch for n in (i, j, k))
                    d = ((x-cx)/rx)**2 + ((y-cy)/ry)**2 + ((z-cz)/rz)**2
                    noise = hash_noise(i, j, k)
                    if d > 1 + .24 * wave(x * 2, y * 2, z * 2) + .36 * (noise - .5):
                        continue
                    chroma = .44 + .24 * (y - cy) / ry + .20 * wave(x * 1.7, y, z * 1.7)
                    chroma += .14 * (noise - .5) + .10 * (cx - x) / rx
                    tone = max(0, min(6, int(chroma * 7)))
                    leaves[i, j, k] = LEAVES[tone]
    for cell, color in tuple(leaves.items()):
        i, j, k = cell
        for a, b, c in ((0,-1,0), (-1,0,0), (1,0,0), (0,0,-1), (0,0,1)):
            tip = (i+a,j+b,k+c)
            if tip not in leaves and hash_noise(i+a*93,j+b*57,k+c*71) > .968:
                leaves[tip] = color
                if b == -1 and hash_noise(i, j+341, k) > .72:
                    leaves[i,j-2,k] = color
    g.volume(leaves, pitch)
    g.group("Votive red cotton")
    # The diagonal sash follows the trunk's taper; cotton tails are stepped.
    colors = ("9c3d31", "ac4635", "b7533c")
    for i in range(14):
        angle = i / 14 * 2 * math.pi
        after = (i + 1) / 14 * 2 * math.pi
        a = (.23 + .49*math.cos(angle), 2.10 + .20*math.sin(angle), -.06 + .50*math.sin(angle))
        b = (.23 + .49*math.cos(after), 2.10 + .20*math.sin(after), -.06 + .50*math.sin(after))
        g.beam(a, b, .09, .19, colors[i // 5])
    for x, y, z, length in [(2.25, 4.05, -.54, .73), (-2.65, 4.20, -.04, .85),
                            (.27, 2.13, .46, .79), (-1.91, 5.36, 1.68, .54)]:
        g.box(x, y, z, .23, .16, .23, colors[1])
        for n in range(6):
            g.box(x + n * .014, y - length*(n+.5)/6, z + .04 + .018*(n//2),
                  .124 if n < 5 else .078, length/6+.01, .051, colors[(n//2)%3])
    g.group("Leaf litter and bank growth")
    for i in range(20):
        a, r = g.random.uniform(0, math.tau), g.random.uniform(.84, 1.42)
        if i % 4 == 0:
            tufts(g, math.cos(a)*r, math.sin(a)*r, 1.10)
        else:
            g.box(math.cos(a)*r, .025, math.sin(a)*r, .12, .035, .075, g.random.choice(GRASS))


def lane(g):
    g.group("Worn concrete with aggregate and soft shoulders")
    pitch = .10
    cells = {}
    shades = ("a39b8d", "aaa091", "b0a697", "b5ab9c", "b9af9f")
    shoulder = ("8f7c61", "988469", "a38e70", "ac987b")
    for i in range(-27, 27):
        for j in range(-40, 40):
            x, z = (i+.5)*pitch, (j+.5)*pitch
            n = hash_noise(i, 0, j)
            value = wave(x * 1.08, .82, z*.88) + .27*(n-.5)
            edge = abs(x) > 2.55 - .12 * math.cos(z * 1.8) - .06 * n
            palette = shoulder if edge else shades
            # Leave some larger warm grey areas at the centre of the lane.
            k = int((.53 + value * .40) * len(palette))
            cells[i, 0, j] = palette[min(len(palette) - 1, max(0, k))]
    g.volume(cells, pitch, (0, -.073, 0), sides=(0, 1, 3, 4, 5))
    g.group("Repaired joints, stone chips and occasional verge weeds")
    for start, length, along in [((-1.86, -2.85), 12, True), ((.35, .98), 19, True), ((1.93, 2.52), 12, False)]:
        x, z = start
        for n in range(length):
            if n % 4 != 1:
                g.box(x, .030, z, .12 if along else .026, .005, .026 if along else .13,
                      "958c7e" if n % 4 == 0 else "9c9385", (3,))
            x += .11 if along else g.random.choice((-.03, 0, .03))
            z += g.random.choice((-.043, 0, .043)) if along else .12
    for i in range(170):
        x, z = g.random.uniform(-2.67, 2.67), g.random.uniform(-3.97, 3.97)
        width = g.random.uniform(.021, .077) * (1.65 if abs(x) > 2.20 else 1)
        g.box(x, .031, z, width, .009, width * .67,
              g.random.choice(("a29887", "bdb3a1", "a99d8b", "c0b49f")), (3,))
    for x, z in [(-2.60, -1.05), (2.61, 3.55), (2.65, -.31)]:
        tufts(g, x, z, .56, .028)


def ridge(g):
    g.group("Distant terraced earth and weathered cliff bands")
    pitch = 1.0
    layers = {}
    greens = ("7a8060", "83886a", "8b8e70", "919676", "999b7c")
    outcrop = ("958874", "9c8e7d", "a39783", "a69a86")
    for i in range(-32, 33):
        for k in range(-8, 9):
            crest = (6.4 + 2.8 * math.sin(i*.132) + 1.4 * math.sin(i*.355+.8)) * (
                1 - min(.92, abs(k + 1.4*math.sin(i*.16))/10)**1.65)
            if abs(i) > 27:
                crest *= (33 - abs(i)) / 6
            height = max(1, round(crest + .55 * wave(i*.8, .4, k*.6)))
            for j in range(height):
                palette = greens if j >= height-2 or k < 1 else outcrop
                score = .5 + .30*wave(i*.45, j, k*.4) + .18*(hash_noise(i,j,k)-.5)
                layers[i,j,k] = palette[min(len(palette)-1, max(0,int(score * len(palette))))]
    g.volume(layers,pitch)
    g.group("Skyline coppices")
    for i in range(46):
        x, z = g.random.randint(-28, 29), g.random.randint(-5, 4)
        y = 1 + max((j for j in range(15) if (x,j,z) in layers), default=0)
        trunk = g.random.uniform(.41, 1.10)
        g.box(x+.5, y + trunk*.45, z+.5, .33, trunk*.90, .32, "746f58")
        for xx, yy, zz, size in [(-.4,.45,-.13,1.04), (.38,.64,.09,1.13), (0,1.12,0,.83)]:
            g.box(x+.5+xx, y+trunk*.78+yy, z+.5+zz, size, size*.85, size*.95, g.random.choice(greens[:3]))


def broadcast(g):
    g.group("Concrete broadcast pole and ceramic insulators")
    for i in range(14):
        w = .29 - i * .006
        g.box(0, .19 + i * .38, 0, w, .38, w, ("9b9586", "9e998a", "a6a191")[i // 5])
    g.box(0, .33, 0, .35, .66, .35, STONE[1])
    for tier, w in ((4.72, .76), (5.09, 1.12)):
        g.box(0, tier, 0, w, .085, .105, "695a4b")
        for sign in (-1, 1):
            x = sign * (w / 2 -.08)
            g.box(x, tier+.065, 0, .046, .14, .049, "5e605b")
            for yy in (.114, .166):
                g.box(x, tier + yy, 0, .108, .034, .11, "b7b1a0")
    g.group("Opposed cast metal village loudspeakers")
    for sign in (-1, 1):
        ring_points = ((-.55,-1), (.55,-1),(1,-.55),(1,.55),(.55,1),(-.55,1),(-1,.55),(-1,-.55))
        def ring(at, r):
            return [(sign * at, 4.06 + at * .11 + v*r, .04 + u*r) for u, v in ring_points]
        rings = [(ring(.16,.081), "777769"), (ring(.32,.104),"919184"),
                 (ring(.52,.225),"a19c8b"), (ring(.68,.315),"aaa593"),
                 (ring(.69,.273),"7d8177"), (ring(.43,.089),"686e65")]
        for (a,_), (b, color) in zip(rings, rings[1:]):
            for i in range(8):
                j = (i+1)%8
                face = [a[i], a[j], b[j], b[i]]
                g.face(face if sign > 0 else list(reversed(face)), color)
        # Diaphragm and its central driver.
        g.face(rings[-1][0] if sign > 0 else list(reversed(rings[-1][0])), "595f56")
        g.box(sign * .52, 4.13, .04, .16, .085, .085, "6b6b61")
    g.box(0, 3.98, 0, .42, .10, .21, "6b6558")
    for y in (3.75, 4.14):
        g.box(0, y, 0, .26, .068, .27, "716d5f")


BUILDERS = {"shop": shop, "locust": locust, "lane": lane, "cottage": cottage,
            "ridge": ridge, "broadcast": broadcast}


def make_material():
    mat = bpy.data.materials.new("Village matte palette")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = .90
    color = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    color.layer_name = "VillagePalette"
    mat.node_tree.links.new(color.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0


def build_asset(name, model_dir, source_dir):
    reset()
    geometry = Geometry()
    BUILDERS[name](geometry)
    material = make_material()
    for label, (positions, faces, colors, _) in geometry.groups.items():
        if not positions:
            continue
        mesh = bpy.data.meshes.new(label)
        mesh.from_pydata(positions, [], faces)
        mesh.update()
        attr = mesh.color_attributes.new(name="VillagePalette", type="BYTE_COLOR", domain="POINT")
        attr.data.foreach_set("color_srgb", [v for color in colors for v in rgba(color)])
        mesh.color_attributes.active_color = attr
        obj = bpy.data.objects.new(label, mesh)
        bpy.context.collection.objects.link(obj)
        mesh.materials.append(material)
    objects = list(bpy.context.scene.objects)
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    # Fit the first modelling view to the object at actual scale.
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.shading.color_type = "VERTEX"
            area.spaces.active.region_3d.view_distance = 12 if name != "ridge" else 70
            area.spaces.active.region_3d.view_location = (0, 0, 2)
    filename = "env_" + name
    bpy.ops.wm.save_as_mainfile(filepath=str(source_dir / (filename + ".blend")), compress=True)
    if len(objects) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = filename
    obj.data.name = filename
    obj.data.validate()
    bpy.ops.export_scene.gltf(filepath=str(model_dir / (filename + ".glb")), export_format="GLB",
                              use_selection=True, export_texcoords=False, export_animations=False,
                              export_yup=True, export_cameras=False, export_lights=False)
    print(f"BUILT {filename} from {len(objects)} editable assemblies", flush=True)


def validate(name, model_dir, source_dir):
    import json
    import struct
    filename = "env_" + name
    file = model_dir / (filename + ".glb")
    raw = file.read_bytes()
    magic, version, length, chunk_size, chunk_type = struct.unpack("<4sIIII", raw[:20])
    assert magic == b"glTF" and version == 2 and length == len(raw) and chunk_type == 0x4e4f534a
    doc = json.loads(raw[20:20 + chunk_size])
    assert len(doc["meshes"]) == 1
    primitives = doc["meshes"][0]["primitives"]
    assert len(primitives) == 1
    prim = primitives[0]
    assert "COLOR_0" in prim["attributes"] and "NORMAL" in prim["attributes"]
    pos = doc["accessors"][prim["attributes"]["POSITION"]]
    expected_bounds = [pos["min"], pos["max"]]
    bpy.ops.wm.open_mainfile(filepath=str(source_dir / (filename + ".blend")), load_ui=False, use_scripts=False)
    source_objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    assert len(source_objects) >= 2
    points = [p for o in source_objects for p in o.bound_box]
    actual = [[min(p[0] for p in points), min(p[2] for p in points), -max(p[1] for p in points)],
              [max(p[0] for p in points), max(p[2] for p in points), -min(p[1] for p in points)]]
    for bounds, source_bounds in zip(expected_bounds, actual):
        assert all(abs(a-b) < .003 for a,b in zip(bounds,source_bounds)), (bounds, source_bounds)
    reset()
    bpy.ops.import_scene.gltf(filepath=str(file))
    obj, = (o for o in bpy.context.scene.objects if o.type == "MESH")
    assert obj.data.color_attributes and len(obj.data.materials) == 1
    count = doc["accessors"][prim["indices"]]["count"] // 3
    print(f"VERIFIED {filename}: {count} triangles, {len(raw)} bytes, "
          f"bounds={[tuple(round(v, 3) for v in b) for b in actual]}", flush=True)
    return obj


def preview(name, obj, path):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 7
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 800
    scene.render.resolution_y = 600
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "AgX"
    world = bpy.data.worlds.new("Neutral daylight")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (.56,.65,.75,1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = .80
    scene.world = world
    sun = bpy.data.lights.new("Afternoon key", "SUN")
    sun.energy, sun.angle, sun.color = 2.22, .12, (1,.86,.70)
    lamp = bpy.data.objects.new("Afternoon key", sun)
    scene.collection.objects.link(lamp)
    lamp.rotation_euler = Vector((.52,.47,-.8)).to_track_quat("-Z","Y").to_euler()
    bbox = [obj.matrix_world @ Vector(p) for p in obj.bound_box]
    center = sum(bbox, Vector()) / len(bbox)
    extent = max(obj.dimensions)
    # A neutral matte floor makes contact shadows and through-windows visible.
    bpy.ops.mesh.primitive_plane_add(size=extent*200, location=(0,0,min(p.z for p in bbox)-.018))
    floor_mat = bpy.data.materials.new("Neutral ground")
    floor_mat.diffuse_color = (.29,.25,.20,1)
    bpy.context.object.data.materials.append(floor_mat)
    data = bpy.data.cameras.new("Inspection camera")
    data.type = "ORTHO"
    obj_cam = bpy.data.objects.new("Inspection camera", data)
    scene.collection.objects.link(obj_cam)
    scene.camera = obj_cam
    for view, vector in [("front", (.53, -.98, .42)), ("rear", (-.74, .98, .50))]:
        if name == "lane":
            vector = (.30, -.8, 1.6) if view == "front" else (-.44, .9, 1.45)
        camera_direction = Vector(vector).normalized()
        obj_cam.location = center + camera_direction * (extent * 2.8)
        obj_cam.rotation_euler = (-camera_direction).to_track_quat("-Z", "Y").to_euler()
        camera_right = obj_cam.rotation_euler.to_quaternion() @ Vector((1,0,0))
        camera_up = obj_cam.rotation_euler.to_quaternion() @ Vector((0,1,0))
        w = max(p.dot(camera_right) for p in bbox) - min(p.dot(camera_right) for p in bbox)
        h = max(p.dot(camera_up) for p in bbox) - min(p.dot(camera_up) for p in bbox)
        data.ortho_scale = max(w, h*scene.render.resolution_x/scene.render.resolution_y)*1.075
        data.clip_end = extent*6
        scene.render.filepath = str(path / f"env_{name}_{view}.png")
        bpy.ops.render.render(write_still=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--models", type=Path, required=True)
    parser.add_argument("--sources", type=Path, required=True)
    parser.add_argument("--previews", type=Path)
    parser.add_argument("--asset", choices=BUILDERS, action="append")
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    for directory in (args.models, args.sources, args.previews):
        if directory:
            directory.mkdir(parents=True, exist_ok=True)
    for name in args.asset or BUILDERS:
        if not args.verify_only:
            build_asset(name, args.models, args.sources)
        obj = validate(name, args.models, args.sources)
        if args.previews:
            preview(name, obj, args.previews)


if __name__ == "__main__":
    main()
