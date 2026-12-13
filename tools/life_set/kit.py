"""Village centimetres, +Y up and +Z toward the front of each set.
Use the same Paint stream and flat face winding as the articulated villagers.
"""
from math import atan2, cos, hypot, sin, tau
from random import Random

from life_people.geometry import Part, FACES, pivot, point

TIMBER = ("674335", "81503b", "955f41", "a76d48", "b77d50")
HONEY = ("a15e34", "bc7e40", "cd904a", "dda559", "ebb961")
ROCK = ("746666", "84766b", "938574", "aa9983", "beac94")
GREEN = ("394c2d", "586c32", "728533", "97a238", "b2b846")
SCARLET = ("7e2b29", "ab3d32", "c4402c", "d84a30", "eb6941")
BLUE = ("293b5a", "345a79", "466d90", "577e95", "789ead")
MILK = ("b8b0a7", "d4cbb3", "e5dac1", "f5e5c4", "fff2d8")
INK, GOLD, TEAL = "3c2d32", "f8bc42", "448379"


class Set:
    def __init__(self, name, position, yaw=0, seed=9001):
        self.root = pivot(name, None, position)
        self.root.rotation_euler.z = yaw
        self.rng = Random(seed)

    def part(self, name, material="Timber", pos=(0, 0, 0), yaw=0):
        p = Batch(name, self.root, pos, material)
        p.obj.rotation_euler.z = yaw
        return p

    def marker(self, name, pos, yaw=0):
        node = pivot(name, self.root, pos)
        node.rotation_euler.z = yaw
        return node

    def solid(self, name, pos, size, yaw=0):
        # Named Blender empties are the source of both player and A* obstacles.
        node = self.marker("Solid_" + name, pos, yaw)
        node.empty_display_type = "CUBE"
        node.empty_display_size = .5
        w, h, d = size
        node.scale = (w/100, d/100, h/100)


class Batch(Part):
    def end(self):
        super().end()
        if self.finish == "Patina":
            shader = self.obj.data.materials[0].node_tree.nodes["Principled BSDF"]
            shader.inputs["Roughness"].default_value = .67
            shader.inputs["Metallic"].default_value = .12
        return self

    def beam(self, a, b, side, colour, h=None):
        x, y, z = a
        u, v, w = (b[j] - a[j] for j in range(3))
        self.box(x + u/2, y + v/2, z + w/2, side, h or side, hypot(u, v, w), colour,
                 pitch=-atan2(v, hypot(u, w)), yaw=atan2(u, w))

    def band(self, x, y, z, radius, height, colour, *, bore=0., top=None, steps=12):
        """Faceted turned ware or weave. Omit hidden radial end caps."""
        for i in range(steps):
            verts = []
            for j in range(8):
                a = tau * (i + .5 + (j >> 2)) / steps
                r = (top if top and j & 2 else radius) if j & 1 else bore
                verts.append(point(x + r*cos(a), y + height*((j >> 1 & 1) - .5), z + r*sin(a)))
            base = len(self.vertices)
            self.vertices.extend(verts)
            self.groups.setdefault(self.group, []).extend(range(base, base + 8))
            tint = colour if isinstance(colour, str) else colour[i % len(colour)]
            self.colours.extend(bytes.fromhex(tint + "ff") * 8)
            for k in (0, 1, 4, 5):
                if k == 5 and not bore:
                    continue
                face = FACES[k]
                if not bore and k < 2:
                    face = (6, 7, 3) if k == 0 else (1, 5, 4)
                self.faces.append(tuple(base + v for v in face))


def tufts(p, rng, x, y, z, count=6, size=26, flowers=False):
    for i in range(count):
        a = rng.uniform(0, tau)
        dx, dz = x + cos(a)*size*.45, z + sin(a)*size*.45
        length = size*rng.uniform(.55, 1.25)
        p.box(dx, y+length*.43, dz, size*.19, length, size*.15, rng.choice(GREEN[1:]),
              roll=rng.uniform(-.55, .55), yaw=a)
        if flowers and i % 3 == 1:
            p.box(dx, y+length*.58, dz, 2, length*1.16, 2, GREEN[1])
            p.box(dx, y+length*1.16, dz, 10, 5, 10, rng.choice((MILK[4], "ec8629", GOLD)))
            p.box(dx, y+length*1.16+3, dz, 5, 3, 5, "ffcd48")


def planter(p, rng, x, y, z, r=23, enamel=False):
    p.group = "Flowerpots"
    h = r*1.58
    colours = MILK if enamel else ("8c4736", "a15240", "b96043", "c5794e", "dd9058")
    p.band(x, y+.47*h, z, r*.72, .94*h, colours[2], top=r)
    p.band(x, y+.91*h, z, r*1.08, .22*h, BLUE[2] if enamel else colours[3], bore=.84*r)
    p.band(x, y+.96*h, z, .89*r, .055*h, "4e3a31")
    p.band(x, y+.21*h, z, r*.82, .08*h, colours[0])
    tufts(p, rng, x, y+h*.96, z, 12, r*1.25, True)


def basket(p, rng, x, y, z, radius, height, full=True):
    p.group = "BambooWeave"
    p.band(x, y+.44*height, z, radius*.84, height*.88, HONEY[:3],
           bore=0 if full else radius*.76, top=radius, steps=16)
    if not full:
        p.band(x, y+2, z, radius*.82, 4, TIMBER[1], steps=16)
    for i in range(5):
        r = radius*(.85+.038*i)
        p.band(x, y+height*(.13+i*.188), z, r*1.031, height*.107, HONEY[1+i%3], bore=r*.87, steps=16)
    for i in range(12):
        a = i*tau/12
        p.beam((x+cos(a)*radius*.84, y, z+sin(a)*radius*.84),
               (x+cos(a)*radius*1.02, y+height, z+sin(a)*radius*1.02), 3, HONEY[3])
    p.band(x, y+height*.965, z, radius*1.075, height*.125, HONEY[4], bore=.9*radius, steps=16)
    if full:
        for i in range(10):
            a = i*tau/10
            s = radius*rng.uniform(.35, .55)
            p.box(x+radius*.61*cos(a), y+height, z+radius*.61*sin(a),
                  s, s, s, rng.choice(("e98a27", "efad35", "b6b139")), roll=.12, yaw=a)
        for i in (-1, 1):
            p.box(x+i*.19*radius, y+height+.28*radius, z, radius*.52, radius*.48, radius*.60,
                  "f0b030", roll=i*.13, yaw=i*.43)
        p.box(x, y+height+.55*radius, z, radius*.52, 4, 9, GREEN[2], roll=.23)


def lamp(scene, p, key, x, y, z, cord, small=False):
    p.group = "Pendant_" + key
    p.box(x, y+cord/2, z, 2, cord, 2, INK)
    if small:
        p.band(x, y+10, z, 5, 12, INK, top=4)
        p.band(x, y+6, z, 17, 6, TEAL, top=7)
        p.band(x, y, z, 7, 10, "ffdb85")
        p.band(x, y-6, z, 5, 3, "fff7c4")
    else:
        p.band(x, y, z, 19, 31, ("b52b21", "c63822", "e45127"))
        p.band(x, y+19, z, 19, 8, "ce3420", top=12)
        p.band(x, y-19, z, 12, 8, "d84821", top=19)
        for i in (1, -1):
            p.band(x, y+i*24, z, 10, 6, GOLD)
            p.band(x, y+i*16, z, 19.6, 2, HONEY[2], bore=18)
        for i in range(0, 12, 2):
            a = tau*(i+.5)/12
            p.box(x+19*cos(a), y, z+19*sin(a), 1.4, 31, 1.4, SCARLET[0])
        p.box(x, y-35, z, 4, 23, 5, GOLD)
        p.box(x, y-40, z, 8, 17, 8, SCARLET[2])
    scene.marker("Pin_" + key, (x, y-9, z+6))
