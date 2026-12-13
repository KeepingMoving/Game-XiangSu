"""Four original animals drawn with metre-scale faceted and stepped shapes."""

from math import cos, radians, sin, tau

from blocks import material
from geometry import Asset, FACET, STEP, brush


def pomelo():
    asset = Asset("PomeloAsset", (0, 0.72, 0))
    body = asset.part()
    body.form((0, 0.39, -0.09), (0.93, 0.67, 0.75), "93bb4d")
    body.form((0, 0.33, 0.22), (0.54, 0.48, 0.25), "cee786", FACET)
    for side in (-1, 1):
        x = side * 0.27
        body.form((x, 0.113, 0.18), (0.30, 0.226, 0.38), "a7cc57")
        body.box((x, 0.011, 0.22), (0.177, 0.018, 0.19), "e9a875")
        for digit in range(-1, 2):
            body.box((x + digit * 0.058, 0.075, 0.353), (0.039, 0.039, 0.035), "e2be81")
        body.box((x, 0.18, -0.34), (0.18, 0.13, 0.17), "648b3f")
    body.build("BodyAndPaws", asset.root)

    face = asset.group("Face", (0, 0.68, 0))
    head = asset.part()
    head.form((0, 0.13, -0.020), (1.24, 0.74, 0.82), "a8ce55", STEP)
    head.form((0, 0.255, 0.046), (0.86, 0.29, 0.72), "b5d860", FACET)
    head.form((0, -0.06, 0.312), (0.55, 0.35, 0.25), "d6e886", FACET)
    for side in (-1, 1):
        # The ear silhouettes are stepped all the way to the tips.
        for x, y, w, d in ((0.47, 0.36, 0.29, 0.29), (0.52, 0.435, 0.25, 0.24),
                           (0.57, 0.50, 0.18, 0.18), (0.60, 0.56, 0.112, 0.12),
                           (0.62, 0.61, 0.065, 0.073)):
            head.box((side * x, y, 0.014), (w, 0.095, d), "8db84b")
        head.box((side * 0.534, 0.456, 0.138), (0.125, 0.064, 0.028), "eeb099")
        head.box((side * 0.57, 0.510, 0.104), (0.081, 0.050, 0.026), "f3c3a6")
        head.box((side * 0.182, 0.275, 0.396), (0.107, 0.025, 0.024), "739c41", side * 0.21)
    for x, y, z, w in ((0.03, 0.338, 0.385, 0.057), (-0.058, 0.32, 0.395, 0.042),
                       (0.12, 0.352, 0.345, 0.034)):
        head.box((x, y, z), (w, 0.023, 0.014), "d8ec85")
    head.build("HeadAndEars", face)

    for side, label in ((-1, "Left"), (1, "Right")):
        cheek = asset.group("Cheek" + label, (side * 0.421, -0.062, 0.328), face)
        fur = asset.part()
        fur.form((0, 0, 0), (0.647, 0.414, 0.445), "d8e785")
        for x, y, z, color in ((0.064, 0.039, 0.221, "f0bb78"), (0.145, 0.009, 0.207, "eca877"),
                                (-0.022, 0.002, 0.223, "e5ad70"), (0.092, 0.09, 0.199, "eabd7a")):
            fur.box((side * x, y, z), (0.033, 0.026, 0.014), color)
        fur.build("CheekFur" + label, cheek)

        antenna = asset.group("Antenna" + label, (side * 0.24, 1.098, -0.04))
        stem = asset.part()
        stem.beam((0, 0, 0), (side * 0.07, 0.33, 0.033), 0.074, 0.067, "749e3c")
        stem.form((side * 0.077, 0.377, 0.04), (0.199, 0.206, 0.18), "cfe46d", FACET)
        stem.box((side * 0.061, 0.426, 0.108), (0.067, 0.044, 0.018), "ecf7a6")
        stem.box((side * 0.132, 0.404, 0.032), (0.045, 0.057, 0.082), "b7d550")
        stem.build("AntennaPaint" + label, antenna)

        arm = asset.group("Arm" + label, (side * 0.484, 0.468, 0.008))
        limb = asset.part()
        limb.form((side * 0.037, -0.106, 0.018), (0.204, 0.30, 0.24), "9ec44d")
        limb.form((side * 0.066, -0.216, 0.098), (0.222, 0.181, 0.233), "b9d969")
        limb.box((side * 0.066, -0.215, 0.216), (0.104, 0.078, 0.024), "efaf79")
        for digit in range(-1, 2):
            limb.box((side * 0.066 + digit * 0.049, -0.169, 0.214), (0.029, 0.022, 0.022), "ffd18d")
        limb.build("Paw" + label, arm)

    eyes = asset.part()
    for side in (-1, 1):
        x = side * 0.177
        eyes.form((x, 0, 0), (0.187, 0.192, 0.043), "faf3cd", FACET)
        eyes.form((x + 0.015, -0.008, 0.024), (0.122, 0.157, 0.026), "37583e", FACET)
        eyes.box((x + 0.008, -0.015, 0.041), (0.067, 0.092, 0.012), "23372c")
        eyes.box((x - 0.012, 0.041, 0.048), (0.043, 0.044, 0.009), "ffffea")
        eyes.box((x + 0.051, -0.041, 0.048), (0.022, 0.022, 0.009), "d5e992")
    eyes.build("EyePaint", asset.group("Eyes", (0, 0.155, 0.413), face))
    lids = asset.part()
    for side in (-1, 1):
        lids.pixels(side * 0.177, 0.155, 0.452, 0.032, ("k...k", ".kkk."), {"k": "43633c"})
    lids.build("ClosedLids", face)

    smile = asset.part()
    smile.form((0, 0.056, -0.005), (0.092, 0.064, 0.043), "765046", FACET)
    smile.pixels(0, 0.016, 0.017, 0.033, ("k.....k", "kkkkkkk", ".dtttd.", "..ttt.."),
                 {"k": "4b3d31", "d": "692e33", "t": "e89985"})
    smile.box((-0.032, -0.009, 0.022), (0.062, 0.024, 0.012), "fff0b9")
    smile.build("SmilingMuzzle", asset.group("Expression", (0, -0.125, 0.457), face))
    asset.group("Mouth", (0, 0.56, 0.52))

    tail = asset.group("Tail", (0, 0.35, -0.35))
    tail_fur = asset.part()
    tail_fur.beam((0, 0, 0), (0.13, 0.09, -0.15), 0.18, 0.177, "759a3f")
    tail_fur.form((0.18, 0.164, -0.182), (0.239, 0.28, 0.241), "9dc34f")
    tail_fur.form((0.18, 0.258, -0.131), (0.242, 0.188, 0.226), "c7dc68", FACET)
    tail_fur.build("TailFur", tail)
    return asset


def leaf_height(radius, angle):
    # The dome peaks at the frog perch and the alternating edge sections curl.
    return 0.15 - 0.032 * radius ** 2 + 0.026 * radius ** 7 * (0.5 + 0.5 * cos(5 * angle))


def leaf_radius(angle):
    notch = max(0.0, 1.0 - abs(angle - radians(35)) / radians(31))
    return (1.472 + 0.008 * cos(7 * angle)) * (1.0 - 0.52 * notch)


def leaf_point(radius, angle, dy=0.0):
    reach = radius * leaf_radius(angle)
    return (reach * sin(angle), leaf_height(radius, angle) + dy, reach * cos(angle))


def lotus():
    asset = Asset("LotusAsset", (0, 0.27, 0))
    pad = asset.group("Pad")
    leaf = asset.part()
    sectors = 36
    rings = (0.18, 0.49, 0.75, 0.92, 1.0)
    angles = [radians(i * 360 / sectors - 180) for i in range(sectors)]
    top = [leaf_point(radius, angle) for radius in rings for angle in angles]
    outer = [leaf_point(1.0, angle, -0.032) for angle in angles]
    underside = [(x * 0.84, 0.018 + 0.018 * (1 + cos(5 * angle)), z * 0.84)
                 for (x, _, z), angle in zip(outer, angles)]
    palette = ("779b4c", "7a9d52", "81a451", "6f954c", "6f974b", "779c4e")
    for i, angle in enumerate(angles):
        j = (i + 1) % sectors
        color = palette[i % len(palette)]
        leaf._add([(0, 0.15, 0), top[i], top[j]], [(0, 1, 2)], "87a652", [1.0])
        for row in range(len(rings) - 1):
            first = row * sectors
            next_ = first + sectors
            leaf._add([top[first + i], top[next_ + i], top[next_ + j], top[first + j]],
                      [(0, 1, 2, 3)], color, [1.04 - row * 0.012])
        edge = (len(rings) - 1) * sectors
        leaf._add([top[edge + i], outer[i], outer[j], top[edge + j]],
                  [(0, 1, 2, 3)], "9eae66", [1.0 + 0.02 * (i % 3)])
        leaf._add([outer[i], underside[i], underside[j], outer[j]],
                  [(0, 1, 2, 3)], "557748", [0.93 + 0.03 * (i % 3)])
        leaf._add([underside[i], (0, 0.006, 0), underside[j]], [(0, 1, 2)], "4d6841", [0.92])
    leaf.form((0, 0.026, -0.013), (0.39, 0.052, 0.35), "586d3b", FACET)
    leaf.build("CuppedLeaf", pad)

    veins = asset.part()
    for deg in (-158, -129, -100, -71, -40, -8, 12, 67, 94, 124, 155, 180):
        angle = radians(deg)
        points = [leaf_point(r, angle, 0.004) for r in (0.07, 0.31, 0.54, 0.73, 0.91, 0.99)]
        for i, (a, b) in enumerate(zip(points, points[1:])):
            veins.beam(a, b, 0.024 - i * 0.003, 0.004, "9daa65" if i < 3 else "a4b474")
        for branch in (-1, 1):
            a = leaf_point(0.57, angle, 0.004)
            b = leaf_point(0.73, angle + branch * 0.104, 0.004)
            c = leaf_point(0.86, angle + branch * 0.175, 0.004)
            veins.beam(a, b, 0.011, 0.004, "8fab62")
            veins.beam(b, c, 0.008, 0.004, "8fab62")
    veins.build("RadialVeins", pad)

    droplets = asset.part(material("Pond dew", alpha=0.86))
    for r, deg, size in ((0.62, 72, 0.095), (0.70, 64, 0.063), (0.83, -46, 0.080),
                         (0.66, -137, 0.099), (0.77, -144, 0.049), (0.72, 171, 0.070)):
        x, y, z = leaf_point(r, radians(deg))
        height = size * 0.45
        droplets.form((x, y + height * 0.42, z), (size, height, size * 0.69), "bce9cd", FACET)
        droplets.box((x - size * 0.14, y + height * 0.88, z + size * 0.08),
                     (size * 0.30, 0.007, size * 0.22), "f3fff0")
    droplets.build("BeadedDew", pad)

    frog = asset.group("Frog", (0, 0.15, 0))
    belly = asset.part()
    belly.form((0, 0.25, -0.045), (0.73, 0.45, 0.57), "699453", FACET)
    belly.form((0, 0.242, 0.147), (0.57, 0.38, 0.37), "e9dea2", FACET)
    for side in (-1, 1):
        belly.form((side * 0.302, 0.125, -0.014), (0.325, 0.25, 0.51), "58874f")
        belly.form((side * 0.265, 0.067, 0.238), (0.278, 0.134, 0.277), "94ac60")
        for digit in range(3):
            x = side * (0.18 + digit * 0.077)
            z = 0.375 - digit * 0.020
            belly.box((x, 0.037, z), (0.059, 0.062, 0.069), "acc17b")
    for x, y, w in ((0.009, 0.12, 0.21), (-0.012, 0.166, 0.28), (0.011, 0.204, 0.20)):
        belly.box((x, y, 0.327), (w, 0.012, 0.010), "d6bf88")
    belly.build("CrouchAndWebbedFeet", frog)

    face = asset.group("FrogFace", (0, 0.37, 0.021), frog)
    head = asset.part()
    head.form((0, 0.128, 0.029), (0.796, 0.326, 0.586), "8eb267")
    head.form((0, 0.03, 0.181), (0.625, 0.161, 0.31), "bec887")
    head.box((-0.048, 0.145, 0.331), (0.034, 0.023, 0.012), "527343")
    head.box((0.048, 0.145, 0.331), (0.034, 0.023, 0.012), "527343")
    head.pixels(0, 0.097, 0.341, 0.031,
                ("x.......x", "xxxxxxxxx", ".xdtttdx.", "..ttttt..", "...ttt..."),
                {"x": "3d5140", "d": "6d4846", "t": "d58579"})
    head.build("LaughingMouth", face)

    for side, label in ((-1, "Left"), (1, "Right")):
        eye = asset.part()
        eye.form((side * 0.244, 0.247, 0.128), (0.252, 0.239, 0.231), "96b86c", FACET)
        eye.form((side * 0.244, 0.254, 0.236), (0.178, 0.168, 0.077), "f5ebc0", FACET)
        eye.form((side * 0.230, 0.252, 0.279), (0.101, 0.102, 0.026), "3e543f", FACET)
        eye.box((side * 0.213, 0.271, 0.295), (0.033, 0.034, 0.011), "fff8d4")
        eye.build("RaisedEye" + label, face)

        cheek = asset.part()
        cheek.form((0, 0, 0), (0.184, 0.121, 0.146), "b9c683", FACET)
        brush(cheek, (side * 0.02, 0.025, 0.072), side, "d0a071", (0.082, 0.064, 0.042))
        cheek.build("FrogCheekPaint" + label,
                    asset.group("FrogCheek" + label, (side * 0.29, 0.089, 0.256), face))

        arm = asset.group("FrogArm" + label, (side * 0.293, 0.29, 0.106), frog)
        paws = asset.part()
        paws.beam((0, 0, 0), (side * 0.006, -0.065, 0.123), 0.099, 0.104, "83a35f")
        paws.beam((side * 0.012, -0.066, 0.117), (-side * 0.104, -0.103, 0.200),
                  0.085, 0.078, "a6b66f")
        for digit in range(3):
            paws.box((-side * (0.084 + digit * 0.025), -0.111 + digit * 0.006, 0.216),
                     (0.031, 0.036, 0.050), "c7d08d")
        paws.build("FrogToes" + label, arm)
    return asset
