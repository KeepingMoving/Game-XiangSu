"""Build the two street actors, their Blender sources and their model sheets.

Run with Blender in background mode, followed by -- --output /path/to/outputs.
Coordinates below use a 25 mm grid: X is the actor's right, D faces forward,
H is height. Blender exports +Y as glTF/Godot -Z. All six faces of each solid
are editable; only exposed, coplanar, like-colored faces are merged.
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
    "hair": "282321", "locks": "322C29", "shine": "403834", "hair_deep": "201D1C",
    "skin": "CA916F", "light": "DEA783", "blush": "C78569", "shade": "AD745C",
    "lip": "91614F", "eye": "352D2A", "glint": "EED5AA", "eye_light": "DCC6A7",
    "linen": "B5A99B", "yoke": "C1B4A4", "weave": "AA9C8D", "pleat": "978B80",
    "cuff": "93867A", "seam": "A2978B", "button": "796E61",
    "trouser": "454348", "denim": "4D4A4D", "dark_denim": "393940", "hem": "504B4A",
    "sole": "37312F", "boot": "50423A", "toe": "5C4C41", "lace": "766554",
    "belt": "695144", "olive": "6B6748", "bag": "59563E", "flap": "767051",
    "bag_edge": "494935", "leather": "5B4E37", "brass": "A78A55", "brass_hi": "BB9B64",
    "coat": "C89143", "honey": "D7A054", "sunfur": "DFAC62", "sable": "AE7839",
    "cream": "E9C890", "fur_light": "F0D5A5", "ear": "C38967", "ear_dark": "A76D51",
    "nose": "3C332B", "nose_top": "594A39", "muzzle": "704C36",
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

    def __init__(self, name, pivot=(0, 0, 0), parent=None):
        self.name = name
        self.pivot = pivot
        self.parent = parent
        self.cells = {}

    def box(self, x0, x1, d0, d1, h0, h1, color):
        for x in range(x0, x1):
            for d in range(d0, d1):
                for h in range(h0, h1):
                    self.cells[x, d, h] = color

    def mirrored(self, side, x0, x1, *rest):
        self.box(*((x0, x1) if side == 1 else (-x1, -x0)), *rest)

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
                        points.append(tuple((n - center) * GRID for n, center in zip(p, self.pivot)))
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
        obj.location = tuple((a - b) * GRID for a, b in zip(self.pivot, relative_to))
        objects[self.name] = obj


def tourist():
    body = Part("Torso")
    b = body.box
    # Shirt and waistband. The back has a proper shoulder yoke and box pleat.
    b(-8, 8, -5, 5, 28, 48, "linen")
    b(-9, 9, -5, 5, 41, 49, "linen")
    b(-8, 8, -5, 5, 27, 30, "trouser")
    b(-8, 8, -5, 5, 30, 32, "belt")
    b(-2, 2, 5, 6, 30, 32, "brass")
    b(-8, 8, -5, 5, 47, 50, "yoke")
    b(-8, 8, -6, -5, 46, 49, "yoke")
    b(-8, 8, -6, -5, 45, 46, "seam")
    b(-1, 1, -6, -5, 39, 45, "weave")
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
    b(-7, 7, -4, 6, 52, 54, "skin")
    b(-8, 8, -5, 7, 54, 65, "light")
    b(-8, 8, -5, 6, 64, 67, "skin")
    for s in (-1, 1):
        body.mirrored(s, 7, 9, -1, 3, 55, 60, "skin")
        body.mirrored(s, 8, 9, 0, 2, 56, 58, "blush")
        body.mirrored(s, 3, 6, 6, 7, 58, 60, "eye_light")
        body.mirrored(s, 3, 5, 6, 7, 58, 60, "eye")
        body.mirrored(s, 3, 6, 6, 7, 59, 60, "hair")
        body.mirrored(s, 3, 6, 6, 7, 61, 62, "locks")
        body.mirrored(s, 6, 8, 6, 7, 56, 57, "skin")
    b(-1, 1, 7, 8, 56, 59, "skin")
    b(-1, 1, 7, 8, 56, 57, "blush")
    b(-1, 2, 6, 7, 54, 55, "lip")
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
    # Strap crosses shoulder, front and back. The satchel sits behind the left hip.
    for h in range(30, 50):
        x = -8 + (h - 30) * 15 // 19
        b(x - 1, x + 2, -7, -5, h, h + 1, "olive")
        b(x - 1, x + 2, 5, 7, h, h + 1, "olive")
    b(5, 9, -5, 6, 49, 50, "olive")
    b(2, 5, 6, 8, 44, 45, "brass")
    b(-11, -2, -10, -4, 24, 34, "bag")
    b(-10, -3, -11, -9, 25, 32, "olive")
    b(-11, -2, -11, -7, 31, 35, "flap")
    b(-10, -3, -12, -10, 30, 33, "flap")
    b(-10, -3, -12, -10, 29, 30, "leather")
    b(-8, -6, -12, -10, 27, 31, "leather")
    b(-8, -6, -13, -11, 28, 29, "brass")
    b(-12, -10, -9, -5, 26, 32, "bag_edge")
    b(-12, -10, -8, -5, 31, 33, "olive")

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
    body = Part("Body")
    b = body.box
    # The spine rises from grounded haunches to the chest; the forelegs are straight.
    b(-6, 6, -10, 2, 3, 14, "coat")
    b(-6, 6, -9, -3, 1, 6, "coat")
    b(-6, 6, -8, 4, 10, 18, "honey")
    b(-6, 6, -5, 6, 14, 21, "honey")
    b(-6, 6, -2, 7, 18, 23, "sunfur")
    b(-5, 5, 1, 9, 16, 23, "honey")
    b(-5, 5, 5, 9, 12, 19, "cream")
    b(-4, 4, 7, 10, 15, 20, "fur_light")
    b(-3, 3, 6, 9, 10, 16, "cream")
    b(-2, 2, 6, 8, 8, 12, "cream")
    b(-4, 4, -8, -5, 17, 19, "coat")
    for side in (-1, 1):
        def p(x0, x1, *rest):
            body.mirrored(side, x0, x1, *rest)
        p(3, 7, 4, 8, 2, 15, "honey")
        p(3, 7, 6, 10, 1, 5, "cream")
        p(3, 7, 6, 11, 0, 2, "fur_light")
        p(5, 6, 10, 11, 0, 1, "cream")
        p(4, 8, -9, 0, 1, 12, "coat")
        p(5, 8, -8, -1, 5, 13, "honey")
        p(6, 9, -7, -3, 5, 10, "coat")
        p(4, 8, -10, -4, 1, 6, "sable")
        p(4, 8, -8, 2, 0, 3, "honey")
        p(5, 8, -1, 3, 0, 2, "cream")
    b(-6, 6, 1, 10, 21, 23, "red")
    b(-6, 6, 1, 10, 20, 21, "red_dark")
    b(-4, 4, 9, 10, 21, 22, "red_lit")
    b(0, 2, 9, 11, 19, 21, "brass")
    b(-1, 2, 10, 11, 17, 19, "brass_hi")

    head = Part("Head", (0, 5, 23))
    f = head.box
    f(-6, 6, 1, 11, 23, 29, "honey")
    f(-6, 6, 2, 10, 28, 30, "sunfur")
    f(-5, 5, 2, 9, 29, 31, "sunfur")
    f(-5, 5, 8, 13, 23, 26, "cream")
    f(-4, 4, 10, 15, 23, 26, "fur_light")
    f(-4, 4, 12, 15, 22, 23, "muzzle")
    f(-3, 3, 10, 14, 21, 23, "cream")
    f(-2, 2, 14, 16, 25, 27, "nose")
    f(-1, 1, 14, 16, 26, 27, "nose_top")
    f(-1, 0, 14, 15, 23, 25, "nose")
    for side in (-1, 1):
        def e(x0, x1, *rest):
            head.mirrored(side, x0, x1, *rest)
        e(3, 6, 10, 11, 26, 28, "nose")
        e(3, 4, 10, 11, 26, 27, "eye")
        e(4, 5, 10, 11, 27, 28, "glint")
        e(3, 6, 9, 12, 28, 29, "honey")
        e(5, 7, 4, 9, 23, 27, "sunfur")
        e(4, 6, 6, 10, 22, 24, "cream")
        e(3, 7, 1, 5, 29, 33, "coat")
        e(4, 7, 1, 4, 32, 35, "sunfur")
        e(5, 7, 1, 3, 34, 36, "honey")
        e(6, 7, 1, 3, 36, 37, "honey")
        e(4, 6, 4, 5, 30, 32, "ear_dark")
        e(5, 6, 3, 4, 32, 34, "ear")
    tail = Part("Tail", (2, -9, 7))
    t = tail.box
    t(1, 5, -13, -8, 6, 10, "coat")
    t(3, 7, -14, -10, 8, 13, "honey")
    t(5, 9, -14, -10, 11, 15, "sunfur")
    t(6, 10, -12, -8, 14, 18, "sunfur")
    t(6, 10, -10, -6, 16, 19, "cream")
    t(6, 9, -7, -4, 16, 18, "fur_light")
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
