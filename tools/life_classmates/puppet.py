"""Original painted actors. All authoring points are in game metres, +Z forward."""

from blocks import Part, local, material, pivot

INK = "2a2531"
MILK = "fff1d2"
SNOW = "fffbed"
RED = "ca4637"
GOLD = "ffc45a"
NAVY = "304668"
JADE = "418474"
MINT = "8fd3b0"
ROSE = "f48e7a"
WOOD = "a95a38"
SIDES = (-1, 1)
RIM = ((-0.5, 1), (0.5, 1))


class Puppet:
    """Keep every rigid joint editable, one vertex-painted surface per part."""

    def __init__(self, name):
        self.root = pivot(name, (0, 0, 0))
        self.mat = material("Enamel and fabric")
        self.parts = {}
        self.body = self.joint("Body", (0, 0, 0), None)

    def joint(self, name, point, parent="Body"):
        return self._part(name, point, parent, True)

    def _part(self, name, point, parent, hinged):
        part = Part(self.mat, point)
        self.parts[name] = (part, parent, hinged)
        return part

    def face(self, y, z, spread, size, parent="Body", sleepy=False, cheeks=True):
        eye = self._part("Eyes", (0, y, z), parent, False)
        base = self.parts[parent][0]
        h = size * (0.60 if sleepy else 1.12)
        for side in SIDES:
            x = side * spread
            eye.box((x, y, z), (size * 0.8, h, 0.017), INK)
            eye.box((x - size * 0.16, y + h * 0.23, z + 0.01),
                    (size * 0.27, h * 0.29, 0.006), SNOW)
            if sleepy:
                eye.box((x, y + h * 0.5, z + 0.001), (size * 1.25, 0.009, 0.016), INK)
            if cheeks:
                base.box((x * 1.12, y - size * 0.85, z - 0.004),
                         (size * 1.05, size * 0.39, 0.018), ROSE)

    def feet(self, dx, height, width, depth, color, z=0.03):
        for side, name in zip(SIDES, ("Left", "Right")):
            foot = self.joint("Foot" + name, (dx * side, height, z))
            foot.stack((side * dx, height / 2, z), (width, height, depth), color)
            foot.stack((side * dx, height * 0.18, z), (width, height * 0.36, depth),
                       WOOD, RIM)

    def finish(self):
        parents = {None: self.root}
        origins = {None: (0, 0, 0)}
        for name, (part, parent, hinged) in self.parts.items():
            delta = tuple(a - b for a, b in zip(part.pivot, origins[parent]))
            if hinged:
                parents[name] = pivot(name, delta, parents[parent])
                part.build(name + "Paint", parents[name])
            else:
                mesh = part.build(name, parents[parent])
                mesh.location = local(delta)
            origins[name] = part.pivot
