"""Build the two street actors, their Blender sources and their model sheets.

Run with Blender in background mode, followed by -- --output /path/to/outputs.
The tourist uses a 25 mm grid and the dog a 12.5 mm grid. X is the actor's
right, D faces forward, H is height. Blender exports +Y as glTF/Godot -Z.
Only exposed, coplanar, like-colored voxel faces are merged.
"""

import argparse
from collections import defaultdict
from functools import cache
import hashlib
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector


GRID = 0.025
REPO = Path(__file__).resolve().parents[2]
ART = REPO / "像素" / "wu_village" / "art_review"
PALETTE = {
    "hair": "2C2828", "locks": "393333", "shine": "494040", "hair_deep": "252125",
    "skin": "CA916F", "light": "DEA783", "blush": "C78569", "shade": "AD745C",
    "lip": "91614F", "eye": "352D2A", "glint": "EED5AA", "eye_light": "DCC6A7",
    "linen": "AD9D91", "yoke": "BDB0A1", "weave": "A3948A", "pleat": "8C7F79",
    "cuff": "918079", "seam": "A79B8C", "button": "796E61", "linen_light": "C6B9A6",
    "trouser": "454348", "denim": "4D4A4D", "dark_denim": "393940", "hem": "504B4A",
    "sole": "37312F", "boot": "50423A", "toe": "5C4C41", "lace": "766554",
    "belt": "695144", "olive": "706C4C", "bag": "626048", "flap": "807A54",
    "bag_edge": "4D503C", "canvas_lit": "938964", "leather": "60543F",
    "brass": "A58B5D", "brass_hi": "BDA97B",
    "coat": "AE8C5B", "honey": "BC9967", "sunfur": "C9AA79", "sable": "95764F",
    "cream": "D0B78C", "fur_light": "DDC9A6", "ear": "BA9681", "ear_dark": "8C6D5C",
    "nose": "493F3B", "nose_top": "65584F", "muzzle": "79684E", "dog_eye": "443A33",
    "dog_iris": "786649", "bib": "C4A678", "guard_hair": "A28358",
    "red": "994A37", "red_lit": "B55B43", "red_dark": "713C31",
    "stalk": "818B56", "joint": "B2AD75", "water": "90ADB1", "label": "D4D8C6",
    "cap": "657D86", "can": "CCAA68", "can_dark": "8B5B42",
}


@cache
def rgb(name):
    value = PALETTE.get(name, name)
    srgb = [int(value[n:n + 2], 16) / 255 for n in (0, 2, 4)]
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
                 for c in srgb) + (1.0,)


class Part:
    """A named rigid part; coordinates are absolute to make joints easy to edit."""

    def __init__(self, name, pivot=(0, 0, 0), parent=None, cell_size=GRID):
        self.name = name
        self.pivot = pivot
        self.parent = parent
        self.cell_size = cell_size
        self.cells = {}

    def box(self, x0, x1, d0, d1, h0, h1, color):
        for x in range(x0, x1):
            for d in range(d0, d1):
                for h in range(h0, h1):
                    self.cells[x, d, h] = color

    def mirrored(self, side, x0, x1, *rest):
        self.box(*((x0, x1) if side == 1 else (-x1, -x0)), *rest)

    def chamfered(self, x0, x1, d0, d1, h0, h1, bevel, color):
        """Flat voxel courses with cut corners, viewed from above."""
        for x in range(x0, x1):
            cut = max(0, bevel - min(x - x0, x1 - 1 - x))
            self.box(x, x + 1, d0 + cut, d1 - cut, h0, h1, color)

    def paint(self, x0, x1, d0, d1, h0, h1, color):
        for x in range(x0, x1):
            for d in range(d0, d1):
                for h in range(h0, h1):
                    if (x, d, h) in self.cells:
                        self.cells[x, d, h] = color

    def surface(self):
        planes = defaultdict(dict)
        for position, color in self.cells.items():
            for axis in range(3):
                for sign in (-1, 1):
                    adjacent = list(position)
                    adjacent[axis] += sign
                    if tuple(adjacent) in self.cells:
                        continue
                    level = position[axis] + int(sign > 0)
                    uv = position[(axis + 1) % 3], position[(axis + 2) % 3]
                    planes[axis, sign, level][uv] = color

        points, faces, colors = [], [], []
        indices = {}
        for (axis, sign, level), grid in sorted(planes.items()):
            for u, v in sorted(grid, key=lambda p: (p[1], p[0])):
                if (u, v) not in grid:
                    continue
                color = grid[u, v]
                width = height = 1
                while grid.get((u + width, v)) == color:
                    width += 1
                while all(grid.get((i, v + height)) == color for i in range(u, u + width)):
                    height += 1
                for j in range(v, v + height):
                    for i in range(u, u + width):
                        del grid[i, j]
                quad = []
                for i, j in ((u, v), (u + width, v), (u + width, v + height), (u, v + height)):
                    p = [0, 0, 0]
                    p[axis], p[(axis + 1) % 3], p[(axis + 2) % 3] = level, i, j
                    key = tuple(p)
                    if key not in indices:
                        indices[key] = len(points)
                        points.append(tuple((n - center) * self.cell_size for n, center in zip(p, self.pivot)))
                    quad.append(indices[key])
                faces.append(quad if sign > 0 else quad[::-1])
                colors.append(rgb(color))
        return points, faces, colors

    def instantiate(self, collection, root, objects, material):
        points, faces, colors = self.surface()
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(points, [], faces)
        mesh.update()
        attr = mesh.color_attributes.new(name="Palette", type="BYTE_COLOR", domain="CORNER")
        attr.data.foreach_set("color", [value for color in colors for _ in range(4) for value in color])
        mesh.color_attributes.active_color = attr
        mesh.materials.append(material)
        obj = bpy.data.objects.new(self.name, mesh)
        collection.objects.link(obj)
        obj.parent = objects[self.parent.name] if self.parent else root
        relative_to = self.parent.pivot if self.parent else (0, 0, 0)
        obj.location = tuple((a - b) * self.cell_size for a, b in zip(self.pivot, relative_to))
        objects[self.name] = obj


def tourist():
    body = Part("Torso")
    b = body.box
    # Shirt and waistband. The back has a proper shoulder yoke and box pleat.
    body.chamfered(-8, 8, -5, 5, 28, 43, 1, "linen")
    body.chamfered(-9, 9, -5, 6, 41, 48, 2, "linen")
    body.chamfered(-8, 8, -5, 5, 48, 50, 2, "yoke")
    b(-8, 8, -5, 5, 27, 30, "trouser")
    b(-8, 8, -5, 5, 30, 32, "belt")
    b(-2, 2, 5, 6, 30, 32, "brass")
    # The shoulder seam dips at the middle. Weight of the bag pulls the lower
    # cloth left; there is a rolled ridge of fabric just below the strap.
    b(-7, 7, -6, -4, 46, 49, "yoke")
    b(-4, 4, -6, -4, 45, 46, "yoke")
    b(-4, 4, -6, -5, 44, 45, "pleat")
    b(-7, -4, -6, -5, 45, 46, "seam")
    b(4, 7, -6, -5, 45, 46, "seam")
    b(-2, 0, -6, -4, 39, 44, "weave")
    b(-3, -1, -6, -4, 36, 40, "weave")
    b(4, 7, -6, -4, 33, 34, "pleat")
    b(2, 6, -6, -4, 34, 35, "weave")
    b(1, 4, -6, -4, 35, 36, "yoke")
    b(-6, -3, -6, -4, 37, 38, "pleat")
    b(-7, -5, -6, -4, 38, 40, "weave")
    b(6, 8, -5, -3, 32, 40, "weave")
    b(-7, -6, -5, -4, 32, 40, "weave")
    b(5, 7, -5, -4, 33, 36, "weave")
    b(-2, 0, 5, 6, 33, 47, "yoke")
    for h in (34, 38, 42, 45):
        b(-1, 0, 5, 6, h, h + 1, "button")
    b(3, 8, 5, 6, 39, 44, "weave")
    b(3, 8, 6, 7, 43, 44, "yoke")
    b(5, 6, 6, 7, 42, 43, "button")
    b(-7, -3, 5, 6, 33, 34, "weave")
    b(4, 7, 5, 6, 35, 36, "seam")
    # Collar points frame a small neck opening.
    b(-3, 3, -2, 3, 49, 54, "skin")
    b(-4, 4, -3, 2, 49, 51, "yoke")
    for s in (-1, 1):
        body.mirrored(s, 1, 4, 3, 6, 48, 50, "yoke")
        body.mirrored(s, 2, 4, 5, 7, 47, 49, "weave")
        body.mirrored(s, 2, 3, 5, 7, 46, 47, "yoke")

    # Broad cheeks, flatter jaw, distinct ears; face remains a few readable pixels.
    body.chamfered(-6, 6, -4, 6, 52, 54, 1, "shade")
    body.chamfered(-7, 7, -5, 7, 54, 56, 2, "skin")
    body.chamfered(-8, 8, -5, 7, 56, 65, 2, "light")
    b(-8, 8, -5, 6, 64, 67, "skin")
    for s in (-1, 1):
        body.mirrored(s, 7, 9, -1, 3, 55, 60, "skin")
        body.mirrored(s, 8, 9, 0, 2, 56, 58, "blush")
        body.mirrored(s, 3, 6, 6, 7, 58, 60, "eye_light")
        body.mirrored(s, 3, 5, 6, 7, 58, 60, "eye")
        body.mirrored(s, 3, 4, 6, 7, 59, 60, "eye_light")
        body.mirrored(s, 3, 6, 6, 7, 61, 62, "locks")
        body.mirrored(s, 6, 8, 6, 7, 56, 57, "skin")
    b(-1, 1, 7, 8, 56, 59, "skin")
    b(-1, 1, 7, 8, 56, 57, "blush")
    b(-1, 2, 6, 7, 54, 55, "lip")
    b(1, 3, 6, 7, 55, 56, "skin")
    b(-6, -3, 6, 7, 57, 58, "skin")
    b(6, 8, 3, 6, 56, 59, "skin")
    # Hair is sculpted in locks and terraces with a slightly off-center part.
    b(-8, 8, -7, 6, 62, 67, "hair")
    b(-9, 8, -7, 5, 64, 68, "locks")
    b(-8, 7, -6, 5, 67, 69, "locks")
    b(-7, 5, -5, 4, 68, 70, "hair")
    b(-8, 8, -7, -4, 56, 65, "hair")
    b(-7, 7, -7, -4, 54, 57, "hair_deep")
    for x0, x1, bottom, top, tone in (
        (-8, -6, 58, 63, "locks"), (-6, -3, 56, 64, "locks"),
        (-3, 1, 55, 65, "hair"), (1, 4, 56, 65, "hair"),
        (4, 6, 57, 64, "locks"), (6, 8, 60, 63, "hair"),
    ):
        b(x0, x1, -8, -6, bottom, top, tone)
    b(3, 8, -7, -4, 57, 61, "hair")
    b(-8, -6, -6, 2, 58, 65, "locks")
    b(7, 9, -5, 2, 60, 65, "hair")
    b(7, 8, -2, 2, 57, 61, "locks")
    b(-9, -7, -2, 3, 59, 64, "hair")
    for x0, x1, base, depth, tone in (
        (-8, -6, 60, 7, "hair"), (-6, -3, 62, 8, "locks"),
        (-3, 2, 63, 8, "hair"), (2, 5, 64, 7, "locks"), (5, 8, 62, 7, "hair"),
    ):
        b(x0, x1, 3, depth, base, 66, tone)
    b(-7, -3, -3, 3, 69, 70, "locks")
    b(-8, -6, -6, 1, 66, 68, "shine")
    b(3, 7, -5, -3, 67, 69, "locks")
    # Two sets of locks grow out of a part above the right temple.
    b(-5, 0, -6, -4, 68, 69, "shine")
    b(-6, -3, -5, -2, 69, 70, "locks")
    b(-7, -4, -8, -7, 60, 63, "locks")
    b(-4, 1, -8, -6, 62, 64, "locks")
    b(0, 3, -8, -6, 63, 65, "shine")
    b(3, 6, -7, -5, 65, 66, "locks")
    b(-5, -2, 6, 8, 61, 63, "locks")
    b(-5, -3, 7, 8, 60, 61, "hair")
    b(-3, 1, 6, 8, 62, 64, "hair")
    # Strap crosses shoulder, front and back. The satchel sits behind the left hip.
    for h in range(30, 50):
        x = -8 + (h - 30) * 15 // 19
        b(x - 1, x + 2, -7, -5, h, h + 1, "olive")
        b(x - 2, x - 1, -7, -5, h, h + 1, "bag_edge")
        b(x - 1, x + 2, 5, 7, h, h + 1, "olive")
    b(5, 9, -5, 6, 49, 50, "olive")
    b(2, 5, 6, 8, 44, 45, "brass")
    body.chamfered(-12, -1, -11, -4, 24, 34, 2, "bag")
    body.chamfered(-11, -2, -10, -4, 23, 25, 2, "bag_edge")
    body.chamfered(-12, -1, -12, -5, 31, 35, 1, "flap")
    b(-11, -2, -12, -10, 29, 31, "flap")
    b(-10, -4, -12, -10, 28, 29, "leather")
    b(-10, -7, -12, -10, 26, 29, "olive")
    b(-8, -6, -13, -11, 26, 31, "leather")
    b(-8, -6, -13, -11, 28, 29, "brass")
    b(-10, -4, -12, -11, 33, 34, "canvas_lit")
    b(-12, -11, -9, -5, 25, 32, "bag_edge")
    b(-12, -11, -8, -5, 28, 30, "olive")
    b(-2, 0, -9, -6, 33, 35, "leather")
    b(-2, 0, -9, -7, 34, 35, "brass")

    parts = [body]
    arms = {}
    for side, name in ((-1, "Left"), (1, "Right")):
        arm = Part("Arm" + name, (side * 10, 0, 47))
        parts.append(arm)
        arms[name] = arm
        def a(x0, x1, *rest):
            arm.mirrored(side, x0, x1, *rest)
        a(9, 14, -4, 4, 40, 48, "linen")
        a(9, 13, -4, 4, 47, 49, "yoke")
        a(10, 15, -3, 4, 34, 42, "linen")
        a(10, 15, -4, 4, 33, 36, "cuff")
        a(11, 15, -4, 4, 36, 37, "weave")
        a(14, 15, -3, -1, 38, 41, "weave")
        a(13, 14, -4, 1, 42, 44, "seam")
        a(11, 14, -4, -3, 39, 41, "weave")
        a(12, 15, -4, -3, 38, 39, "pleat")
        a(11, 14, -4, 2, 35, 36, "yoke")
        a(13, 14, -4, -3, 34, 35, "seam")
        a(10, 15, -3, 3, 28, 33, "skin")
        a(11, 15, -3, 4, 26, 30, "light")
        a(10, 11, 1, 4, 28, 31, "skin")
        a(12, 14, 3, 4, 26, 27, "skin")

        leg = Part("Leg" + name, (side * 4, 0, 29))
        parts.append(leg)
        def l(x0, x1, *rest):
            leg.mirrored(side, x0, x1, *rest)
        l(1, 8, -4, 5, 6, 27, "trouser")
        l(2, 7, -3, 4, 26, 30, "trouser")
        l(1, 8, -5, 4, 15, 22, "trouser")
        l(1, 8, -4, 5, 7, 10, "hem")
        l(7, 8, -3, -2, 11, 28, "denim")
        l(3, 7, -5, -4, 23, 28, "denim")
        l(3, 7, -5, -4, 23, 24, "dark_denim")
        l(2, 7, -5, -4, 16, 17, "dark_denim")
        l(4, 7, -5, -4, 17, 18, "denim")
        l(1, 4, -4, -3, 10, 11, "dark_denim")
        l(3, 7, 4, 5, 15, 16, "dark_denim")
        l(1, 8, -4, 5, 2, 7, "boot")
        l(1, 8, 2, 8, 2, 5, "toe")
        l(1, 8, -4, 8, 0, 2, "sole")
        l(3, 6, 4, 6, 5, 6, "lace")
        l(3, 6, 3, 5, 6, 7, "lace")

    cane = Part("CaneSocket", (13, 3, 28), arms["Right"])
    for d in range(-8, 28):
        h = 28 + (d - 3) // 4
        cane.box(12, 15, d, d + 1, h, h + 3, "joint" if d in (-5, 3, 11, 19, 27) else "stalk")
    parts.append(cane)
    for name, tint, top in (("WaterBottle", "water", "cap"), ("EnergyCan", "can", "can_dark")):
        item = Part(name, (-13, 4, 28), arms["Left"])
        item.box(-15, -11, 3, 7, 24, 30, tint)
        item.box(-14, -12, 4, 6, 23, 24, top)
        item.box(-15, -11, 3, 7, 26, 28, "label" if name == "WaterBottle" else top)
        parts.append(item)
    return parts


def dahuang():
    # Half-cells on this smaller actor keep the muzzle, eyelids and curl distinct
    # at the same world scale as the tourist. Existing controller pivots are in metres.
    cell = GRID / 2
    body = Part("Body", cell_size=cell)
    box = body.box
    shell = body.chamfered

    # A dog sitting on its hocks: broad pelvis on the ground, tucked-in waist,
    # then a second, more upright volume for the ribs and brisket.
    for x0, x1, d0, d1, low, high, corners, color in (
        (-11, 12, -20, 4, 2, 8, 5, "coat"),
        (-13, 13, -21, 4, 8, 16, 5, "honey"),
        (-14, 14, -19, 6, 15, 23, 6, "coat"),
        (-12, 13, -16, 7, 23, 29, 5, "honey"),
        (-11, 12, -12, 9, 29, 34, 4, "coat"),
        (-10, 11, -9, 11, 34, 38, 4, "honey"),
        (-12, 13, -4, 14, 26, 36, 4, "honey"),
        (-13, 14, -2, 15, 35, 42, 4, "honey"),
        (-12, 12, 2, 17, 41, 46, 4, "sunfur"),
        (-9, 10, 6, 19, 31, 42, 3, "bib"),
        (-7, 8, 8, 18, 26, 32, 3, "cream"),
        (-5, 5, 9, 17, 23, 27, 2, "bib"),
    ):
        shell(x0, x1, d0, d1, low, high, corners, color)

    # Broad uninterrupted fur planes; small tonal changes follow the flank
    # and shoulder rather than manufacturing a noisy uniform fur texture.
    for d, low, high in ((-18, 17, 19), (-15, 19, 22), (-12, 21, 24), (-9, 23, 26)):
        body.paint(-14, 15, d, d + 3, low, high, "guard_hair")
    for d, h in ((-4, 34), (-2, 36), (0, 38)):
        body.paint(-13, 14, d, d + 2, h, h + 2, "sunfur")
    body.paint(-5, 4, 17, 19, 36, 40, "cream")
    body.paint(-3, 3, 16, 20, 32, 36, "cream")

    for side in (-1, 1):
        def limb(x0, x1, d0, d1, low, high, corners, tone):
            left, right = (x0, x1) if side == 1 else (-x1, -x0)
            shell(left, right, d0, d1, low, high, corners, tone)

        # The thigh rests out and forward of the hip, stepping down onto the
        # hock, whose paw points out beside the much narrower standing forepaw.
        limb(7, 15, -16, 0, 4, 14, 3, "coat")
        limb(8, 17, -15, 2, 9, 17, 4, "honey")
        limb(9, 18, -13, 3, 12, 19, 4, "honey")
        limb(9, 16, -12, 2, 19, 23, 3, "sunfur")
        limb(9, 13, -10, -1, 23, 25, 2, "coat")
        limb(10, 16, -16, -8, 2, 8, 2, "sable")
        limb(9, 15, -11, 5, 0, 4, 2, "honey")
        limb(9, 15, 2, 7, 0, 3, 1, "bib")

        # Left forepaw sits one cell ahead of the other.
        ahead = 1 if side == -1 else 0
        limb(6, 13, 3, 13, 23, 34, 3, "honey")
        limb(6, 12, 5 + ahead, 14 + ahead, 15, 25, 2, "coat")
        limb(6, 11, 7 + ahead, 15 + ahead, 6, 16, 1, "honey")
        limb(6, 11, 9 + ahead, 16 + ahead, 3, 8, 1, "bib")
        limb(5, 12, 9 + ahead, 19 + ahead, 0, 4, 2, "cream")
        limb(6, 11, 15 + ahead, 21 + ahead, 0, 2, 1, "cream")
        body.mirrored(side, 8, 9, 19 + ahead, 20 + ahead, 1, 2, "bib")

    # A worn red cloth collar with a little hanging brass ring.
    shell(-10, 11, 1, 18, 43, 47, 3, "red_dark")
    shell(-11, 12, 1, 19, 44, 47, 4, "red")
    body.paint(-6, 7, 17, 19, 45, 46, "red_lit")
    box(1, 4, 18, 20, 42, 45, "brass")
    box(1, 2, 18, 20, 40, 43, "brass")
    box(3, 4, 18, 20, 40, 43, "brass")
    box(1, 4, 18, 20, 39, 40, "brass_hi")

    head = Part("Head", (0, 10, 46), cell_size=cell)
    face = head.chamfered
    # Split cheek, stop and muzzle give the silhouette a break between the
    # forehead and nose in profile. The underjaw hangs back from the nose.
    for low, high, width, back, front, corners, tone in (
        (45, 49, 8, 5, 20, 3, "bib"),
        (48, 54, 12, 3, 22, 4, "honey"),
        (54, 60, 14, 1, 22, 4, "honey"),
        (60, 63, 13, 1, 20, 3, "sunfur"),
        (63, 65, 11, 2, 18, 3, "sunfur"),
        (65, 66, 8, 4, 17, 2, "honey"),
    ):
        face(-width, width, back, front, low, high, corners, tone)
    face(-6, 7, 15, 27, 45, 50, 2, "cream")
    face(-6, 7, 17, 28, 49, 51, 2, "muzzle")
    face(-8, 8, 17, 27, 51, 55, 2, "cream")
    face(-6, 7, 22, 30, 51, 55, 2, "fur_light")
    face(-5, 5, 21, 29, 55, 57, 2, "bib")
    face(-4, 4, 27, 32, 54, 57, 1, "nose")
    face(-3, 3, 27, 31, 57, 58, 1, "nose_top")
    head.box(0, 1, 28, 30, 51, 54, "muzzle")
    head.box(-6, -4, 21, 25, 50, 52, "muzzle")
    head.paint(-3, 4, 20, 23, 59, 63, "sunfur")
    for side in (-1, 1):
        def detail(x0, x1, *rest):
            head.mirrored(side, x0, x1, *rest)

        # Expression comes from a compact dark pupil under a tan brow, with
        # the eye ending on the turned side plane. The cheeks stay light.
        detail(6, 10, 19, 22, 56, 59, "dog_iris")
        detail(6, 9, 20, 22, 56, 59, "dog_eye")
        detail(6, 7, 21, 22, 58, 59, "fur_light")
        detail(9, 11, 19, 21, 57, 58, "dog_eye")
        detail(6, 9, 19, 22, 60, 61, "cream")
        detail(9, 12, 17, 20, 59, 60, "sunfur")
        detail(10, 13, 15, 20, 52, 55, "bib")
        detail(10, 14, 9, 16, 51, 54, "sunfur")
        detail(11, 14, 7, 13, 54, 56, "honey")
        detail(7, 9, 18, 22, 51, 53, "cream")
        detail(5, 6, 25, 27, 52, 53, "bib")

    # Two listening ears in different attitudes, broad at their roots. One
    # folds over at its outer corner; the other stands above the brow.
    for side in (-1, 1):
        def ear(x0, x1, d0, d1, low, high, tone):
            head.mirrored(side, x0, x1, d0, d1, low, high, tone)
        ear(5, 13, 2, 11, 62, 66, "sable")
        ear(6, 14, 3, 10, 65, 68, "honey")
        ear(8, 13, 9, 11, 64, 66, "ear_dark")
        ear(8, 12, 9, 10, 66, 68, "ear")
        if side == 1:
            ear(7, 13, 3, 9, 68, 70, "sunfur")
            ear(9, 13, 4, 8, 70, 72, "honey")
            ear(10, 13, 4, 7, 72, 74, "sable")
            ear(9, 12, 8, 9, 68, 70, "ear")
        else:
            ear(8, 16, 3, 10, 68, 70, "coat")
            ear(11, 17, 5, 11, 66, 69, "sunfur")
            ear(14, 18, 6, 11, 64, 67, "sable")

    tail = Part("Tail", (4, -18, 14), cell_size=cell)
    curl = tail.chamfered
    # The curl sweeps around the right haunch, exposing a sliver of light
    # through its centre. Keep its base anchored at the original wag pivot.
    curl(0, 9, -24, -16, 12, 20, 2, "coat")
    curl(3, 11, -27, -21, 17, 24, 2, "coat")
    curl(6, 14, -28, -22, 22, 29, 2, "honey")
    curl(10, 18, -27, -21, 27, 32, 2, "sunfur")
    curl(14, 20, -24, -17, 29, 34, 2, "honey")
    curl(15, 20, -20, -13, 29, 34, 1, "bib")
    curl(14, 19, -16, -10, 27, 32, 1, "cream")
    curl(13, 18, -12, -8, 25, 29, 1, "cream")
    return [body, head, tail]


def vertex_material():
    mat = bpy.data.materials.new("StreetActorPalette")
    mat.diffuse_color = rgb("linen")
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = 0.94
    shader.inputs["Specular IOR Level"].default_value = 0.17
    colors = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    colors.layer_name = "Palette"
    mat.node_tree.links.new(colors.outputs["Color"], shader.inputs["Base Color"])
    return mat


def light(scene, name, location, energy, color, size, target):
    data = bpy.data.lights.new(name, "AREA")
    data.energy, data.color, data.shape, data.size = energy, color, "DISK", size
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()


def setup_studio(scene):
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.cycles.max_bounces = 3
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.world = bpy.data.worlds.new("Studio sky")
    scene.world.use_nodes = True
    sky = scene.world.node_tree.nodes.get("Background")
    sky.inputs["Color"].default_value = (0.64, 0.71, 0.81, 1)
    sky.inputs["Strength"].default_value = 0.7
    light(scene, "Window", (-4, 5, 7), 340, (1, 0.93, 0.85), 5, (0, 0, 0.85))
    light(scene, "Bounce", (4, 2, 4), 110, (0.87, 0.92, 1), 5, (0, 0, 1))
    light(scene, "Hair light", (1, -4, 6), 300, (1, 0.90, 0.76), 4, (0, 0, 1))
    camera = bpy.data.cameras.new("Orthographic")
    camera.type = "ORTHO"
    scene.camera = bpy.data.objects.new("Model Camera", camera)
    scene.collection.objects.link(scene.camera)
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.resolution_percentage = 100


def set_camera(scene, target, offset, scale):
    scene.camera.location = Vector(target) + Vector(offset)
    scene.camera.rotation_euler = (-Vector(offset)).to_track_quat("-Z", "Y").to_euler()
    scene.camera.data.ortho_scale = scale


def render(scene, path, width, height, transparent):
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.render.film_transparent = transparent
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def build_asset(name, parts, output):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    collection = bpy.data.collections.new("Actor")
    scene.collection.children.link(collection)
    root = bpy.data.objects.new(name, None)
    collection.objects.link(root)
    root.empty_display_type = "PLAIN_AXES"
    root.empty_display_size = 0.1
    objects = {}
    material = vertex_material()
    for part in parts:
        part.instantiate(collection, root, objects, material)
    bpy.ops.export_scene.gltf(filepath=str(ART / "models" / (name + ".glb")),
                              export_format="GLB", export_animations=False, export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    # Hidden hand props remain in the source and the GLB. Gameplay selects them.
    for obj_name in ("CaneSocket", "WaterBottle", "EnergyCan"):
        if obj_name in objects:
            objects[obj_name].hide_render = True
            objects[obj_name].hide_set(True)
    person = name == "char_tourist"
    height = 1.75 if person else 0.925
    setup_studio(scene)
    set_camera(scene, (0, 0, height / 2), (2.3, 5, 1.3), height * 1.18)
    scene.render.resolution_x, scene.render.resolution_y = 720, 720
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective = "CAMERA"
            area.spaces.active.shading.color_type = "VERTEX"
    bpy.ops.wm.save_as_mainfile(filepath=str(output / "source" / (name + ".blend")))
    if person:
        set_camera(scene, (0, 0, 1.47), (-0.8, 5, 0.55), 0.66)
        render(scene, ART / "ui" / "player_portrait.png", 96, 96, True)

    # Four true orthographic views of the very same collection, at one scale.
    # Camera is on +D, so its horizontal axis points toward -X.
    pitch = 1.23 if person else 1.04
    scene.collection.children.unlink(collection)
    for index, angle in enumerate((0, -90, 180, 90)):
        instance = bpy.data.objects.new(("Front", "Left", "Back", "Right")[index], None)
        scene.collection.objects.link(instance)
        instance.instance_type = "COLLECTION"
        instance.instance_collection = collection
        instance.location.x = (1.5 - index) * pitch
        instance.rotation_euler.z = math.radians(angle)
    # Light path keeps the environment used for lighting separate from the flat paper backdrop.
    nodes = scene.world.node_tree.nodes
    sky, out = nodes.get("Background"), nodes.get("World Output")
    paper = nodes.new("ShaderNodeBackground")
    paper.inputs["Color"].default_value = rgb("DED7CA")
    mixed = nodes.new("ShaderNodeMixShader")
    links = scene.world.node_tree.links
    links.new(nodes.new("ShaderNodeLightPath").outputs["Is Camera Ray"], mixed.inputs[0])
    links.new(sky.outputs[0], mixed.inputs[1])
    links.new(paper.outputs[0], mixed.inputs[2])
    links.new(mixed.outputs[0], out.inputs["Surface"])
    set_camera(scene, (0, 0, height * 0.50), (0, 6, 0), pitch * 4)
    render(scene, output / "characters" / (name + "_four_views.png"),
           1440, round(1440 * height * 1.15 / (pitch * 4)), False)


def readback(name, output):
    binary = ART / "models" / (name + ".glb")
    source = output / "source" / (name + ".blend")
    bpy.ops.wm.open_mainfile(filepath=str(source))
    expected = {obj.name for obj in bpy.data.collections["Actor"].objects if obj.type == "MESH"}
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(binary))
    meshes = {obj.name: obj for obj in bpy.context.scene.objects if obj.type == "MESH"}
    assert set(meshes) == expected, (set(meshes), expected)
    for obj in meshes.values():
        assert len(obj.data.materials) == 1
        assert obj.data.color_attributes
        assert min(obj.scale) > 0.999 and max(obj.scale) < 1.001
    if name == "char_tourist":
        assert meshes["CaneSocket"].parent == meshes["ArmRight"]
        assert meshes["WaterBottle"].parent == meshes["ArmLeft"]
        assert meshes["EnergyCan"].parent == meshes["ArmLeft"]
    points = [obj.matrix_world @ Vector(vertex) for obj in meshes.values() for vertex in obj.bound_box]
    low = [round(min(p[axis] for p in points), 5) for axis in range(3)]
    high = [round(max(p[axis] for p in points), 5) for axis in range(3)]
    assert low[2] == 0 and high[2] == (1.75 if name == "char_tourist" else 0.925)
    assert len(bpy.data.materials) == 1
    return {
        "mesh_nodes": sorted(meshes), "triangles_including_props": sum(len(o.data.polygons) for o in meshes.values()),
        "blender_bounds_m": [low, high], "forward_blender": "+Y", "forward_godot": "-Z",
        "materials": [m.name for m in bpy.data.materials], "sha256_glb": hashlib.sha256(binary.read_bytes()).hexdigest(),
        "sha256_blend": hashlib.sha256(source.read_bytes()).hexdigest(),
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--verify", action="store_true", help="Only reopen the existing BLEND and GLB files")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    for directory in (ART / "models", ART / "ui", args.output / "source", args.output / "characters"):
        directory.mkdir(parents=True, exist_ok=True)
    if not args.verify:
        build_asset("char_tourist", tourist(), args.output)
        build_asset("char_dahuang", dahuang(), args.output)
    report = {name: readback(name, args.output) for name in ("char_tourist", "char_dahuang")}
    (args.output / "characters" / "blender-readback.json").write_text(json.dumps(report, indent=2), encoding="utf8")
    print(json.dumps(report, indent=2))
