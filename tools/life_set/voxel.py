"""Cull internal faces and greedily merge like neighbours on each voxel plane."""
from collections import defaultdict
from math import ceil, dist, floor

from life_people.geometry import FACES, point


class Volume:
    def __init__(self, step):
        self.step = step
        self.cells = {}

    def limb(self, start, end, width, tip, tint):
        n = max(1, ceil(dist(start, end) * 1.7/self.step))
        for j in range(n+1):
            t = j/n
            x, y, z = ((a + (b-a)*t)/self.step for a, b in zip(start, end))
            r = (width+(tip-width)*t) / self.step
            for i in range(floor(x-r), ceil(x+r)):
                for k in range(floor(z-r), ceil(z+r)):
                    for h in range(max(0, floor(y-r)), ceil(y+r)):
                        if (i+.5-x)**2+(h+.5-y)**2+(k+.5-z)**2 < r*r+.48:
                            self.cells[i, h, k] = tint(i, h, k)

    def surface(self, p):
        for axis in range(3):
            u, v = (axis+1) % 3, (axis+2) % 3
            for sign in (-1, 1):
                planes = defaultdict(set)
                for position, colour in self.cells.items():
                    adjacent = list(position)
                    adjacent[axis] += sign
                    if tuple(adjacent) not in self.cells:
                        planes[position[axis], colour].add((position[u], position[v]))
                face = FACES[(4, 0, 2)[axis] + int(sign < 0)]
                for (depth, colour), cells in planes.items():
                    for a, b in sorted(cells):
                        if (a, b) not in cells:
                            continue
                        w, h = 1, 1
                        while (a+w, b) in cells:
                            w += 1
                        while all((a+i, b+h) in cells for i in range(w)):
                            h += 1
                        for i in range(w):
                            for j in range(h):
                                cells.remove((a+i, b+j))
                        start = len(p.vertices)
                        p.groups.setdefault(p.group, []).extend(range(start, start+4))
                        for index in face:
                            vertex = [0, 0, 0]
                            vertex[u] = (a + w*(index >> u & 1))*self.step
                            vertex[v] = (b + h*(index >> v & 1))*self.step
                            vertex[axis] = (depth + int(sign > 0))*self.step
                            p.vertices.append(point(*vertex))
                        p.colours.extend(bytes.fromhex(colour + "ff")*4)
                        p.faces.append(tuple(range(start, start+4)))
