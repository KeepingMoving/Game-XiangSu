"""Faceted metre-scale geometry for the keeps. Game coordinates use +Z front."""

from math import cos, pi, sin

import bpy
from mathutils import Vector

from blocks import Part, material, pivot


PAPER = "e7cf9c"
INK = "463d34"
WOOD = "9d623f"
WOOD_DARK = "613e31"
WOOD_LIGHT = "bd8454"
RED = "a4443a"
BRASS = "c59a4a"
NAVY = "38506c"
BLUE = "4a84a5"
WATER = "6cb2c2"
IVORY = "f3e4bc"
LEAF = "64804d"


def circle(radius, steps):
    return [(radius * cos(2 * pi * i / steps), radius * sin(2 * pi * i / steps))
            for i in range(steps)]


def cornered(width, depth, corner):
    w, d = width * 0.5, depth * 0.5
    c = min(corner, w * 0.45, d * 0.45)
    return [(-w+c, -d), (w-c, -d), (w, -d+c), (w, d-c),
            (w-c, d), (-w+c, d), (-w, d-c), (-w, -d+c)]


def turned(outline, center, angle=0.0):
    x, y = center
    ca, sa = cos(angle), sin(angle)
    return [(x + a * ca - b * sa, y + a * sa + b * ca) for a, b in outline]


class Shape(Part):
    def prism(self, outline, limits, color, axis="y"):
        """Extrude a simple planar polygon, including concave outlines."""
        area = sum(x * next_y - next_x * y
                   for (x, y), (next_x, next_y) in zip(outline, outline[1:] + outline[:1]))
        if (area > 0) != (axis == "y"):
            outline = list(reversed(outline))
        low, high = limits
        if axis == "y":
            points = [(x, layer, z) for layer in (low, high) for x, z in outline]
        else:
            points = [(x, y, layer) for layer in (low, high) for x, y in outline]
        count = len(outline)
        faces = [tuple(range(count)), tuple(reversed(range(count, count * 2)))]
        shades = [0.76, 1.03]
        for a in range(count):
            b = (a + 1) % count
            faces.append((b, a, a + count, b + count))
            shades.append((0.81, 0.92, 0.96, 0.87)[a % 4])
        self._add(points, faces, color, shades)

    def slab(self, center, size, color, corner=0.016, angle=0.0):
        x, y, z = center
        w, h, d = size
        self.prism(turned(cornered(w, d, corner), (x, z), angle),
                   (y - h / 2, y + h / 2), color)

    def board(self, center, size, color, corner=0.016, angle=0.0):
        x, y, z = center
        w, h, d = size
        self.prism(turned(cornered(w, h, corner), (x, y), angle),
                   (z - d / 2, z + d / 2), color, axis="z")

    def beam(self, start, end, width, depth, color):
        """Join the ends of a square-section piece without Euler offsets."""
        lower, upper = Vector(start), Vector(end)
        direction = (upper - lower).normalized()
        guide = Vector((0, 0, 1)) if abs(direction.z) < 0.9 else Vector((1, 0, 0))
        across = guide.cross(direction).normalized() * width * 0.5
        normal = across.cross(direction).normalized() * depth * 0.5
        corners = (-across - normal, -across + normal, across + normal, across - normal)
        points = [tuple(center + off) for center in (lower, upper) for off in corners]
        faces = [(0, 3, 2, 1), (0, 1, 5, 4), (1, 2, 6, 5),
                 (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)]
        self._add(points, faces, color,
                  (0.82, 0.91, 0.83, 1.03, 0.92, 0.98))

    def line(self, points, width, color):
        for start, end in zip(points, points[1:]):
            self.beam(start, end, width, width, color)

    def profile(self, center, rings, steps, axis="y", aspect=1.0):
        """Join rings as a faceted lathe, including a rolled lip or inner wall.

        Each (height, radius, paint) ring owns the strip leading to the next.
        The first and last rings close a solid or the floor of a hollow vessel.
        """
        x, y, z = center
        axis_coords = circle(1.0, steps)
        if axis == "z":
            axis_coords = list(reversed(axis_coords))
        rows = []
        for height, radius, _color in rings:
            if axis == "y":
                rows.append([(x + u * radius, y + height, z + v * radius * aspect)
                             for u, v in axis_coords])
            else:
                rows.append([(x + u * radius, y + v * radius * aspect, z + height)
                             for u, v in axis_coords])
        cap = tuple(range(steps))
        self._add(rows[0], [cap], rings[0][2], [0.74])
        for row, (bottom, top) in enumerate(zip(rows, rows[1:])):
            strips = [(b, a, a + steps, b + steps)
                      for a in range(steps) for b in [(a + 1) % steps]]
            shades = [0.90 + 0.09 * cos((i / steps - 0.23) * 2 * pi) for i in range(steps)]
            self._add(bottom + top, strips, rings[row][2], shades)
        self._add(rows[-1], [tuple(reversed(cap))], rings[-1][2], [1.03])


class Keep:
    """Groups editable surfaces by authored feature and moving local pivot."""

    def __init__(self, asset_id, front):
        self.asset_id = asset_id
        self.root = pivot(asset_id, (0, 0, 0))
        self.root.empty_display_size = 0.07
        self.matte = material("Matte painted voxels")
        self.anchor("Front", front)
        self.parts = []

    def anchor(self, name, point):
        anchor = pivot(name, point, self.root)
        anchor.empty_display_type = "ARROWS"
        anchor.empty_display_size = 0.05
        return anchor

    def part(self, name, *, motion=None, glow=None):
        origin = (0, 0, 0)
        parent = self.root
        if motion:
            key, origin = motion
            parent = bpy.data.objects.get(key)
            if parent is None:
                parent = self.anchor(key, origin)
        surface = material("Starlight enamel", glow=glow) if glow else self.matte
        shape = Shape(surface, origin)
        self.parts.append((name, parent, shape))
        return shape

    def finish(self):
        for name, parent, shape in self.parts:
            shape.build(name, parent)


def plank_grain(part, center, length, count, color, *, plane="horizontal"):
    x, y, z = center
    for i in range(count):
        offset = ((i * 17) % 9 - 4) * 0.006
        spread = length * (0.12 + ((i * 13) % 7) * 0.032)
        segment_x = x + (((i * 7) % 11) - 5) * length * 0.056
        if plane == "horizontal":
            part.box((segment_x, y + 0.0008, z + offset), (spread, 0.0016, 0.003), color)
        else:
            part.box((segment_x, y + offset, z), (spread, 0.003, 0.002), color)


def leaves(part, center, size, color, tilt=0.0):
    x, y, z = center
    part.board((x, y, z), (size, size * 0.44, size * 0.23), color, size * 0.17, tilt)
    part.beam((x - size * 0.28, y, z + size * 0.12),
              (x + size * 0.28, y + tilt * size * 0.20, z + size * 0.12),
              size * 0.044, size * 0.044, "9a9b58")


def blossoms(part, center, size, petal, gold):
    x, y, z = center
    for d_x, d_y in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        part.box((x + size * 0.37 * d_x, y + size * 0.37 * d_y, z),
                 (size * 0.44, size * 0.44, size * 0.30), petal)
    part.box((x, y, z + size * 0.16), (size * 0.34, size * 0.34, size * 0.30), gold)
