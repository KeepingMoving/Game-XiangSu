"""Small parametric block-model construction API. Coordinates are game metres."""

import math

import bpy


FACE_TINT = (0.74, 0.87, 0.92, 0.82, 0.98, 1.04)
BOX_FACES = ((0, 3, 2, 1), (0, 1, 5, 4), (1, 2, 6, 5),
             (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7))
OCTAGON = ((-0.63, -1.0), (0.63, -1.0), (1.0, -0.63), (1.0, 0.63),
           (0.63, 1.0), (-0.63, 1.0), (-1.0, 0.63), (-1.0, -0.63))


def local(point):
    x, y, z = point
    return x, -z, y


def linear(channel):
    if channel <= 0.04045:
        return channel / 12.92
    return ((channel + 0.055) / 1.055) ** 2.4


def rgb(hex_color, shade=1.0):
    return tuple(linear(min(int(hex_color[i:i + 2], 16) * shade / 255, 1.0))
                 for i in (0, 2, 4))


def material(name, alpha=1.0, glow=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.86
    if glow:
        bsdf.inputs["Base Color"].default_value = (*rgb(glow), 1.0)
        bsdf.inputs["Emission Color"].default_value = (*rgb(glow), 1.0)
        bsdf.inputs["Emission Strength"].default_value = 0.85
        return mat

    attr = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Paint"
    mat.node_tree.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Alpha"].default_value = alpha
    mat.diffuse_color = (1, 1, 1, alpha)
    if alpha < 1.0:
        mat.surface_render_method = "BLENDED"
        mat.use_backface_culling = True
        bsdf.inputs["Roughness"].default_value = 0.45
    return mat


class Part:
    """Editable paint and low-draw filtered geometry for a single moving part."""

    def __init__(self, mat, pivot):
        self.mat = mat
        self.pivot = pivot
        self.vertices = []
        self.faces = []
        self.paint = []

    def _add(self, points, faces, color, shades):
        offset = len(self.vertices)
        self.vertices.extend(local(tuple(a - b for a, b in zip(point, self.pivot)))
                             for point in points)
        # Faces are wound outward in game coordinates.
        for face, shade in zip(faces, shades):
            self.faces.append(tuple(offset + index for index in face))
            self.paint.append((*rgb(color, shade), 1.0))

    def box(self, center, size, color, tilt=0.0):
        x, y, z = center
        dx, dy, dz = (value * 0.5 for value in size)
        # Start with the lower ring, then the upper ring.
        corners = ((-dx, -dy, -dz), (-dx, -dy, dz), (dx, -dy, dz), (dx, -dy, -dz),
                   (-dx, dy, -dz), (-dx, dy, dz), (dx, dy, dz), (dx, dy, -dz))
        cs, sn = math.cos(tilt), math.sin(tilt)
        points = [(x + a * cs - b * sn, y + a * sn + b * cs, z + c) for a, b, c in corners]
        self._add(points, BOX_FACES, color, FACE_TINT)

    def stack(self, center, size, color, profile=None, axis="y"):
        """Faceted cross sections, with stepped pixel shoulders where they read best."""
        if profile is None:
            profile = ((-0.5, 0.64), (-0.39, 0.86), (-0.24, 1.0),
                       (0.22, 1.0), (0.38, 0.87), (0.5, 0.62))
        x, y, z = center
        dx, dy, dz = size
        points = []
        for height, width in profile:
            for u, v in OCTAGON:
                if axis == "y":
                    points.append((x + u * dx * width / 2, y + height * dy, z + v * dz * width / 2))
                else:
                    points.append((x + u * dx * width / 2, y - v * dy * width / 2, z + height * dz))
        faces = [tuple(range(8))]
        shades = [0.74]
        for row in range(len(profile) - 1):
            for edge in range(8):
                a = row * 8 + edge
                b = row * 8 + (edge + 1) % 8
                faces.append((b, a, a + 8, b + 8))
                shade = (0.81, 0.88, 0.93, 0.99, 1.0, 0.91, 0.87, 0.81)[edge]
                shades.append(shade + (row % 3 - 1) * 0.024)
        faces.append(tuple(reversed(range(len(points) - 8, len(points)))))
        shades.append(1.04)
        self._add(points, faces, color, shades)

    def pixels(self, x, y, z, grid, rows, colors):
        cols = len(rows[0])
        for row, pattern in enumerate(rows):
            for col, mark in enumerate(pattern):
                if mark != ".":
                    self.box((x + (col - (cols - 1) * 0.5) * grid, y - row * grid, z),
                             (grid * 0.99, grid * 0.99, 0.007), colors[mark])

    def build(self, name, parent):
        if not self.faces:
            return
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, (), self.faces)
        mesh.update()
        paint = mesh.color_attributes.new("Paint", "BYTE_COLOR", "CORNER")
        for polygon, color in zip(mesh.polygons, self.paint):
            for index in polygon.loop_indices:
                paint.data[index].color = color
        mesh.materials.append(self.mat)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent = parent
        return obj


def pivot(name, position, parent=None):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.location = local(position)
    obj.parent = parent
    return obj


class Cast:
    def __init__(self, asset_id, gesture, front, glow=None):
        self.asset_id = asset_id
        self.root = pivot(asset_id, (0, 0, 0))
        self.gesture = pivot("Gesture", gesture, self.root)
        self.front = pivot("Front", front, self.root)
        self.solid = material("Matte painted voxels")
        self.body = Part(self.solid, (0, 0, 0))
        self.motion = Part(self.solid, gesture)
        self.eyes = Part(self.solid, (0, 0, 0))
        self.glass = None
        self.lamp = Part(material("Warm enamel light", glow=glow), (0, 0, 0)) if glow else None

    def translucent(self, alpha):
        self.glass = Part(material("Tinted translucent gel", alpha=alpha), (0, 0, 0))
        return self.glass

    def finish(self):
        self.body.build("Body", self.root)
        self.motion.build("GesturePaint", self.gesture)
        self.eyes.build("Eyes", self.root)
        if self.glass:
            self.glass.build("Glass", self.root)
        if self.lamp:
            self.lamp.build("Lamp", self.root)
