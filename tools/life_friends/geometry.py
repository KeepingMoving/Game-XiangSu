"""Named editable components sharing one vertex-painted material per model."""

from math import cos, sin, tau

from mathutils import Vector

from blocks import BOX_FACES, FACE_TINT, Part, local, material, pivot


STEP = ((-0.5, 0.68), (-0.37, 0.86), (-0.25, 1.0), (0.23, 1.0),
        (0.35, 0.89), (0.47, 0.70), (0.5, 0.55))
FACET = ((-0.5, 0.70), (-0.35, 0.95), (-0.18, 1.0), (0.24, 1.0),
         (0.4, 0.91), (0.5, 0.62))


class Asset:
    def __init__(self, name, preview=(0, 0.35, 0)):
        self.root = pivot(name, (0, 0, 0))
        self.solid = material("Matte painted voxels")
        self.preview_at = local(preview)

    def group(self, name, at=(0, 0, 0), parent=None):
        return pivot(name, at, parent if parent is not None else self.root)

    def part(self, mat=None):
        return Geometry(self.solid if mat is None else mat, (0, 0, 0))


class Geometry(Part):
    def form(self, center, size, color, profile=STEP, axis="y"):
        self.stack(center, size, color, profile=profile, axis=axis)

    def beam(self, start, end, wide, deep, color):
        """A square or rectangular wire between two specified contact points."""
        start = Vector(start)
        end = Vector(end)
        vertical = (end - start).normalized()
        depth_axis = Vector((0, 0, 1))
        if abs(vertical.dot(depth_axis)) > 0.93:
            depth_axis = Vector((1, 0, 0))
        right = vertical.cross(depth_axis).normalized() * (wide * 0.5)
        depth = right.normalized().cross(vertical) * (deep * 0.5)
        corners = (-right - depth, -right + depth, right + depth, right - depth)
        points = [tuple(a + b) for a in (start, end) for b in corners]
        self._add(points, BOX_FACES, color, FACE_TINT)

    def wheel_band(self, center, width, outer_radius, inner_radius, color, sides=20, inset=0):
        """Closed tyre or rim section, oriented along the local X axle."""
        x, y, z = center
        outer = (
            (-0.5, outer_radius - inset), (-0.33, outer_radius),
            (0.33, outer_radius), (0.5, outer_radius - inset),
            (0.5, inner_radius), (-0.5, inner_radius),
        )
        points = [
            (x + offset * width, y + radius * cos(i * tau / sides),
             z + radius * sin(i * tau / sides))
            for offset, radius in outer for i in range(sides)
        ]
        faces, shades = [], []
        for row in range(len(outer)):
            lo = row * sides
            hi = ((row + 1) % len(outer)) * sides
            for i in range(sides):
                j = (i + 1) % sides
                faces.append((lo + i, lo + j, hi + j, hi + i))
                shades.append((0.88, 1.04, 0.94)[i % 3] if row == 1 else 1.0)
        self._add(points, faces, color, shades)

    def wheel_hub(self, x, depth, radius, color, sides=12):
        vertices = [(x + d, radius * cos(i * tau / sides), radius * sin(i * tau / sides))
                    for d in (-depth / 2, depth / 2) for i in range(sides)]
        faces = [tuple(reversed(range(sides)))]
        for i in range(sides):
            j = (i + 1) % sides
            faces.append((i, j, j + sides, i + sides))
        faces.append(tuple(range(sides, sides * 2)))
        self._add(vertices, faces, color, [0.94] + [1.0] * sides + [1.02])

    def cross_body(self, rings, palette):
        """Extrude asymmetric sculpted whale rings along +X with a painted belly."""
        rim = ((1, 0.46), (0.76, 0.78), (0.43, 1.0), (0, 1.0),
               (-0.48, 0.96), (-0.81, 0.75), (-1.0, 0.38), (-1, -0.38),
               (-0.81, -0.75), (-0.48, -0.96), (0, -1.0), (0.43, -1.0),
               (0.76, -0.78), (1, -0.46))
        n = len(rim)
        points = [(x, y + a * height, z + b * depth)
                  for x, y, z, height, depth in rings for a, b in rim]
        self._add(points[:n], [tuple(reversed(range(n)))], palette[1], [0.88])
        for row in range(len(rings) - 1):
            for i, color in enumerate(palette):
                j = (i + 1) % n
                idx = row * n
                self._add([points[idx + i], points[idx + j], points[idx + n + j], points[idx + n + i]],
                          [(0, 1, 2, 3)], color, [0.97 + (row % 3) * 0.022])
        self._add(points[-n:], [tuple(range(n))], palette[0], [0.83])

    def star(self, center, size, color):
        x, y, z = center
        self.box(center, (size, size * 0.27, size * 0.24), color)
        self.box((x, y, z - 0.001), (size * 0.27, size, size * 0.21), color)
        self.box((x, y, z + size * 0.08), (size * 0.15, size * 0.15, size * 0.16), "fff0bc")


def brush(part, center, front, color, sizes):
    """Paint three short stepped markings following the visible front plane."""
    x, y, z = center
    for i, width in enumerate(sizes):
        part.box((x + front * i * 0.014, y - i * 0.014, z),
                 (width, 0.012, 0.008), color)
