"""Scholar tree, seat stones, the old paper branch and plaza edges."""
from math import atan2, ceil, cos, floor, pi, sin, tau
from .kit import Set, GOLD, ROCK, SCARLET, TIMBER, GREEN, basket, tufts, lamp
from .voxel import Volume

BARK = ("432b29", "51322a", "60392a", "71452c", "845535", "96633b")
LEAVES = ("34472d", "46592d", "5f702c", "758a32", "91a33a", "adba46", "c5c657")


def bark(i, j, k):
    grain = (i*133 + k*23 + i*k*21 + j//7) % 17
    return BARK[min(5, 1 + (grain % 4) + (j % 9 == 2) - (j < 5))]


def tuft(volume, rng, pos, radius, hue):
    # Leaves overlap in clusters with quiet patches and jagged, sunlit edges.
    x, y, z = [round(c/volume.step) for c in pos]
    w = radius/volume.step
    h, d = .62*w, w*rng.uniform(.8, 1.18)
    for i in range(floor(-w), ceil(w)):
        for k in range(floor(-d), ceil(d)):
            depth = (i/w)**2 + (k/d)**2
            if depth > 1.22:
                continue
            height = h*max(.05, 1.0-depth)**.5
            shift = rng.choice((-1, 0, 0, 0, 1))
            for j in range(floor(-height)+shift, ceil(height)+shift):
                if (depth > .8 or abs(j) >= height-1) and rng.random() < .23:
                    continue
                tone = hue+round(j/h*1.55)+int(k < -2)+int(i < -2)
                volume.cells[i+x, max(16, j+y), k+z] = LEAVES[min(6, max(0, tone))]


def ribbons(p, x, y, z, length, turn=0):
    p.group = "TiedEnds"
    for side in (1, -1):
        t = turn+side*.5
        p.box(x+side*10, y, z+4, 17, 12, 8, SCARLET[2], roll=t)
        p.box(x+side*11, y+1, z+9, 11, 5, 4, SCARLET[0], roll=t)
        n = 4 if side == 1 else 3
        xx, yy, zz = x+side*5, y-1, z+5
        for k in range(n):
            a = (.28, .12, -.09, .05)[k]*side+turn
            dx = length/4*sin(a)
            dy = length/4*cos(a)
            p.box(xx+dx*.5, yy-dy*.5, zz, 9, length/4+1, 3, SCARLET[1+(k+side)%3], roll=a)
            xx, yy, zz = xx+dx, yy-dy, zz+.5
        p.box(xx, yy, zz, 10, 3, 4, GOLD)
    p.box(x, y, z+7, 11, 14, 12, SCARLET[4], roll=.24)


def tree():
    s = Set("OldScholar", (0, 0, -500))
    rng = s.rng
    trunk, crown, forks = Volume(10), Volume(20), Volume(12)
    for j in range(58):
        y = j*10+5
        radius = 62 + 32*max(0, 1-y/123) + 7*sin(y*.022) - max(0, y-285)*.14
        for i in range(-12, 12):
            for k in range(-12, 12):
                x = i*10+5+sin(y*.009)*11
                z = k*10+5-cos(y*.012)*7
                angle = atan2(z, x)
                if x*x+z*z < (radius + 5*cos(8*angle+y*.004) + 4*sin(13*angle))**2:
                    trunk.cells[i, j, k] = bark(i, j, k)
    for i in range(12):
        a = i*tau/12
        x, z = cos(a), sin(a)
        trunk.limb((40*x, rng.randint(80, 220), 40*z), (85*x, 48, 85*z), 23, 17, bark)
        trunk.limb((85*x, 48, 85*z), (135*x, 8, 135*z), 17, 10, bark)
    branches = []
    for i in range(9):
        angle = i*tau/9 + .09
        dx, dz = cos(angle), sin(angle)
        length = rng.randint(325, 455)
        level = rng.randint(315, 405)
        elbow = (dx*180, level+36, dz*180)
        end = (dx*length, level+135, dz*length)
        branches.append((elbow, end))
        forks.limb((-10, level-67, 0), elbow, 46, 31, bark)
        forks.limb(elbow, end, 31, 14, bark)
        for turn in (-.44, .38):
            ex = dx*305-dz*turn*288
            ez = dz*305+dx*turn*288
            ey = level+rng.randint(75, 243)
            forks.limb(elbow, (ex, ey, ez), 23, 10, bark)
            tuft(crown, rng, (ex, ey+38, ez), rng.randint(96, 143), rng.randint(1, 3))
        tuft(crown, rng, (end[0], end[1]+60, end[2]), rng.randint(120, 154), 2)
        tuft(crown, rng, (end[0]+66*dx, end[1]-4, end[2]+66*dz), rng.randint(72, 102), 3)
        tuft(crown, rng, (dx*179, level+294, dz*179), rng.randint(138, 185), 3)
    tuft(crown, rng, (0, 770, -40), 190, 3)
    # The low eastern fork ends at the newspaper's in-game hanging point.
    for a, b, r, tip in [
        ((7, 335, 20), (115, 382, 223), 37, 30),
        ((115, 382, 223), (189, 418, 460), 30, 22),
        ((189, 418, 460), (220, 382, 566), 22, 14),
        ((220, 382, 566), (267, 302, 659), 14, 8),
        ((190, 412, 460), (355, 459, 586), 19, 10),
        ((220, 394, 543), (153, 427, 656), 16, 9),
    ]:
        forks.limb(a, b, r, tip, bark)
    for x, y, z, r in ((158, 464, 635, 114), (345, 485, 558, 109),
                       (232, 449, 516, 124), (110, 416, 683, 67), (311, 425, 631, 64)):
        tuft(crown, rng, (x, y, z), r, 2)
    for key, volume in [("Bark", trunk), ("Forks", forks), ("Crown", crown)]:
        part = s.part(key, "Leaves" if key == "Crown" else "Timber")
        volume.surface(part)
        part.end()
    p = s.part("Sash", "Cotton")
    for j in range(32):
        a = j*tau/32
        p.box(81*cos(a)-11, 222+22*cos(a), 81*sin(a)-5, 17, 23, 14,
              SCARLET[1+j%3], yaw=pi/2-a)
        p.box(81*cos(a)-11, 214+22*cos(a), 81*sin(a)-5, 17, 2.8, 15, "efab48", yaw=pi/2-a)
    ribbons(p, 18, 228, 75, 111, -.28)
    for i, (elbow, end) in enumerate(branches):
        if i % 2 == 0:
            ribbons(p, *elbow, 82+i*3)
        if i in (0, 1, 3, 6):
            ribbons(p, *end, 138)
    ribbons(p, 170, 407, 391, 118)
    ribbons(p, 226, 376, 578, 93, .12)
    p.end()
    p = s.part("AerialRoots")
    for i in range(35):
        elbow = rng.choice(branches)[0]
        x, y, z = elbow
        x += rng.randint(-23, 23)
        z += rng.randint(-23, 23)
        end_y = max(239, y-rng.randint(53, 154))
        p.beam((x, y, z), (x+4, end_y, z-7), rng.choice((3, 4, 7)), rng.choice(BARK[:4]))
        if i % 7 == 2:
            p.box(x+4, end_y, z, 12, 16, 11, GREEN[1])
    lamp(s, p, "tree_lamp", 146, 283, 235, 97)
    p.end()
    p = s.part("SeatStones", "Masonry")
    for i in range(24):
        a = i*tau/24
        dx, dz = sin(a), cos(a)
        p.group = "Seat%02d" % i
        for j in range(3):
            r = 152+j*2
            width = 36+j*1.15
            p.box(dx*r, 7+j*14, dz*r, width, 13.8, 43,
                  rng.choice(ROCK[j//2:4]), yaw=a)
        p.box(dx*155, 47, dz*155, 40, 10, 52, rng.choice(ROCK[2:]), yaw=a)
        p.box(dx*155, 53, dz*155, 38, 2, 49, rng.choice(ROCK[3:]), yaw=a)
        p.box(dx*155, 27, dz*155, 40, 3, 45, ROCK[0], yaw=a)
        p.box(dx*181, 45, dz*181, 9, 4, 2, ROCK[2], yaw=a)
        tufts(p, rng, dx*113, 3, dz*113, 6, rng.uniform(31, 57), i%3 == 0)
        if i in (2, 5, 11, 12, 19, 23):
            tufts(p, rng, dx*188, 0, dz*188, 9, 38, True)
    basket(p, rng, 106, 54, 112, 24, 32)
    p.end()
    # Keep the original coach's swept path free.
    for i in range(8):
        a = i*tau/8
        s.solid("Seat%d" % i, (151*sin(a), 26, 151*cos(a)), (132, 52, 52), a)
    return s


def verge():
    s = Set("SquareEdges", (0, 0, 0), seed=721144)
    p, rng = s.part("FallenLeaves", "Leaves"), s.rng
    for n, (x, z, radius, count) in enumerate([
        (-195, -164, 160, 48), (198, 137, 134, 49), (332, 244, 113, 30),
        (250, 585, 167, 33), (904, 365, 163, 43), (802, 631, 122, 27),
        (598, 569, 166, 20), (835, 60, 136, 23), (173, -368, 88, 36),
        (-345, 398, 105, 20), (404, 449, 77, 15), (631, 94, 193, 28)]):
        p.group = "Drift%02d" % n
        for i in range(count):
            a = rng.uniform(0, tau)
            u, v = x+radius*rng.uniform(-1, 1), z+radius*rng.uniform(-1, 1)
            tone = rng.choice(("ae702d", "d7a12b", "9e9029", "a3aa34", "ebbe4a", "c57c25"))
            l = rng.uniform(7, 15)
            p.box(u, 1.0, v, l, 1.8, l*.52, tone, roll=.10, yaw=a)
            if i%3 == 0:
                p.box(u+cos(a)*l*.47, 1.75, v-sin(a)*l*.47, l*.42, 1.8, l*.36,
                      rng.choice(("e2aa44", "e1bf4b")), roll=.28, yaw=a)
    p.end()
    p = s.part("Flagstones", "Masonry")
    for x, z, angle, n in [(-52, 300, .26, 11), (57, 570, .45, 8), (836, 93, .36, 14),
                           (859, 411, -.03, 6), (713, 708, -.10, 7)]:
        for i in range(n):
            u, v = x+sin(angle)*i*25, z+cos(angle)*i*25
            p.box(u, 1.2, v, 37, 3.4, 24.5, rng.choice(ROCK[1:4]), yaw=angle)
            p.box(u+cos(angle)*18, 3, v-sin(angle)*18, 6, 1.1, 23, ROCK[3], yaw=angle)
            if i % 3 == 1:
                tufts(p, rng, u+cos(angle)*31, 0, v-sin(angle)*31, 4, 14)
    p.end()
    p = s.part("Ledge", "Masonry", (1090, 0, 125))
    for z in (-130, -90, -50, -10, 30, 70, 110, 150, 190):
        for j in range(3):
            p.box(-71, 7+14*j, z, 40, 13.8, 39, rng.choice(ROCK[:4]))
        p.box(-71, 46, z, 52, 9, 40, rng.choice(ROCK[3:]))
        p.box(-72, 51, z, 50, 2, 37, ROCK[3])
        tufts(p, rng, -102, 0, z, 5, 32, z % 3 == 0)
        tufts(p, rng, 15, 5, z, 14, 51, True)
    for x in (-30, 11, 52):
        for z in (-130, 190):
            for j in range(3):
                p.box(x, 7+14*j, z, 40, 13.8, 39, rng.choice(ROCK[1:4]))
            p.box(x, 46, z, 41, 10, 50, ROCK[3])
    for side in (-1, 1):
        for z in range(-94, 166, 23):
            tufts(p, rng, 17+side*35, 0, z, 12, rng.uniform(32, 74), True)
    basket(p, rng, -70, 52, 140, 22, 29)
    p.end()
    s.solid("Flowerbed", (1081, 25, 155), (162, 51, 354))
    # A second, younger tree on the far side frames the view down the lane.
    p = s.part("YoungAsh", "Timber", (1105, 0, 120))
    wood = Volume(10)
    leaves = Volume(18)
    wood.limb((0, 0, 0), (19, 457, -12), 33, 17, bark)
    for i in range(6):
        a = i*tau/6+.44
        w = rng.randint(149, 231)
        tip = (cos(a)*w, rng.randrange(351, 485), sin(a)*w)
        wood.limb((15, 230+i*11, 0), tip, 20, 9, bark)
        tuft(leaves, rng, tip, 107, 2)
        tuft(leaves, rng, (tip[0]*.72, tip[1]+100, tip[2]*.72), 134, 3)
    tuft(leaves, rng, (20, 609, 0), 164, 3)
    wood.surface(p)
    p.end()
    p = s.part("AshLeaves", "Leaves", (1105, 0, 120))
    leaves.surface(p)
    p.end()
    s.solid("Sapling", (1105, 193, 120), (55, 385, 55))
    return s
