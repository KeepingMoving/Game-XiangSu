"""Small flat-shaded meshes in the village frame. Author in cm, Y up, -Z forward."""
from math import cos, sin, tau

import bpy

# Flat faces with an outward winding. One colour stream and surface per moving part.
FACES = ((6, 7, 3, 2), (1, 5, 4, 0), (4, 5, 7, 6), (0, 2, 3, 1),
         (1, 3, 7, 5), (0, 4, 6, 2))
INK, CREAM, BRASS, RED, LEATHER = "38252a", "fff2ce", "e9b057", "bd3930", "704333"


def shade(colour, amount):
    return bytes(max(0, min(255, c + amount)) for c in bytes.fromhex(colour)).hex()


def point(x, y, z):
    return x / 100, -z / 100, y / 100


def material(name):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        if mat.node_tree is None:
            mat.use_nodes = True
        mat.use_backface_culling = True
        nodes = mat.node_tree.nodes
        paint = nodes.new("ShaderNodeVertexColor")
        paint.layer_name = "Paint"
        paint.location = (-500, 200)
        bsdf = nodes.get("Principled BSDF")
        mat.node_tree.links.new(paint.outputs["Color"], bsdf.inputs["Base Color"])
        roughness, metallic = {"Steel": (.48, .38), "Enamel": (.40, .06)}.get(name, (.91, 0))
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def pivot(name, parent, offset, data=None):
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    if parent is not None:
        obj.parent = parent.obj if isinstance(parent, Part) else parent
    obj.location = point(*offset)
    if data is None:
        obj.empty_display_size = .05
    return obj


class Part:
    def __init__(self, name, parent=None, offset=(0, 0, 0), finish="Cotton"):
        self.obj = pivot(name, parent, offset, bpy.data.meshes.new(name))
        self.finish, self.group = finish, name
        self.vertices, self.faces = [], []
        self.colours, self.groups = bytearray(), {}

    def _solid(self, corners, colour):
        first = len(self.vertices)
        self.groups.setdefault(self.group, []).extend(range(first, first + 8))
        self.vertices.extend(corners)
        self.colours.extend(bytes.fromhex(colour + "ff") * 8)
        self.faces.extend(tuple(first + j for j in face) for face in FACES)

    def box(self, x, y, z, w, h, d, colour, *, pitch=0., roll=0., yaw=0.):
        assert min(w, h, d) > 0, self.obj.name
        cp, sp, cr, sr, cy, sy = cos(pitch), sin(pitch), cos(roll), sin(roll), cos(yaw), sin(yaw)
        corners = []
        for i in range(8):
            u = w * ((i & 1) - .5)
            v = h * (((i >> 1) & 1) - .5)
            t = d * (((i >> 2) & 1) - .5)
            v, t = v * cp - t * sp, v * sp + t * cp
            u, v = u * cr - v * sr, u * sr + v * cr
            u, t = u * cy + t * sy, -u * sy + t * cy
            corners.append(point(x + u, y + v, z + t))
        self._solid(corners, colour)

    def arc(self, inner, outer, z, depth, colour, start=0, end=tau, steps=64):
        for step in range(steps):
            corners = []
            for i in range(8):
                angle = start + (end - start) * (step + ((i >> 1) & 1)) / steps
                r = outer if i & 1 else inner
                corners.append(point(r * cos(angle), r * sin(angle), z + depth * (((i >> 2) & 1) - .5)))
            self._solid(corners, colour if isinstance(colour, str) else colour[step % len(colour)])

    def end(self):
        mesh = self.obj.data
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        paint = mesh.color_attributes.new(name="Paint", type="BYTE_COLOR", domain="POINT")
        paint.data.foreach_set("color_srgb", [v / 255 for v in self.colours])
        mesh.materials.append(material(self.finish))
        for name, indices in self.groups.items():
            self.obj.vertex_groups.new(name=name).add(indices, 1, "REPLACE")
        return self
