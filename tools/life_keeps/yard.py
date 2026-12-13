"""K01–K07. Morning paper, the pond, courtyard, market and lane."""

from math import cos, sin

from geometry import (
    BLUE, BRASS, INK, IVORY, LEAF, NAVY, PAPER, RED, WATER,
    WOOD, WOOD_DARK, WOOD_LIGHT, Keep, blossoms, cornered, leaves, plank_grain, turned,
)


def crossword(asset_id):
    keep = Keep(asset_id, (0, 0.12, 0.19))
    pile = keep.part("PaperFolds")
    for i, (x, angle) in enumerate(((0, 0), (0.008, 0.031), (-0.012, -0.07), (0.009, 0.045))):
        pile.slab((x, 0.014 + i * 0.021, -0.005), (0.534, 0.028, 0.348), PAPER, 0.012, angle)
        front = 0.166 - i * 0.002
        for z in (front - 0.006, front):
            pile.box((x, 0.013 + i * 0.021, z), (0.437, 0.003, 0.0035), "b5a17d")
    ink = keep.part("CrosswordAndColumns")
    ink.slab((-0.090, 0.092, 0.012), (0.278, 0.015, 0.282), IVORY, 0.012)
    for i in range(7):
        ink.box((-0.097, 0.101, 0.107 - i * 0.035), (0.226, 0.002, 0.0037), INK)
        ink.box((-0.201 + i * 0.035, 0.101, 0.002), (0.0037, 0.002, 0.211), INK)
    for u, v in ((0, 0), (0, 1), (1, 4), (2, 2), (3, 2), (3, 3), (4, 5), (5, 0)):
        ink.box((-0.183 + u * 0.035, 0.102, 0.090 - v * 0.035), (0.032, 0.003, 0.032), INK)
    for i in range(8):
        ink.box((0.132 + (i % 3) * 0.006, 0.093, 0.110 - i * 0.030),
                (0.142 - (i % 3) * 0.018, 0.003, 0.005), "756454")
    ink.box((0.146, 0.091, 0.142), (0.182, 0.004, 0.011), RED)
    pencil = keep.part("Pencil", motion=("MotionA", (0.145, 0.113, 0.031)))
    pencil.beam((0.075, 0.121, 0.104), (0.216, 0.121, -0.109), 0.024, 0.023, "ca922f")
    pencil.beam((0.059, 0.121, 0.129), (0.075, 0.121, 0.104), 0.016, 0.016, "dcc089")
    pencil.beam((0.054, 0.121, 0.138), (0.059, 0.121, 0.129), 0.008, 0.008, INK)
    pencil.beam((0.216, 0.121, -0.109), (0.230, 0.121, -0.130), 0.025, 0.024, RED)
    return keep


def water_bench(asset_id):
    keep = Keep(asset_id, (0, 0.44, 0.29))
    blue = keep.part("WaterSeat")
    for x in (-0.64, 0.64):
        for z in (-0.148, 0.148):
            blue.stack((x, 0.191, z), (0.25, 0.382, 0.176), NAVY,
                       ((-0.5, 0.83), (-0.32, 1), (0.20, 0.67), (0.5, 0.83)))
    for i, z in enumerate((-0.177, -0.059, 0.059, 0.177)):
        blue.slab((0, 0.408, z), (1.72, 0.104, 0.115), (BLUE, WATER, BLUE, "609bb0")[i], 0.035)
    highlights = keep.part("SeatReflections")
    for i in range(13):
        x = -0.68 + i * 0.114
        highlights.slab((x, 0.458, 0.165 + (i % 3) * 0.014),
                        (0.057 + (i % 4) * 0.022, 0.004, 0.010), "94c9c8", 0.003)
    for x, key in ((-0.74, "MotionA"), (0.74, "MotionB")):
        falls = keep.part("LeftFalls" if x < 0 else "RightFalls", motion=(key, (x, 0.36, 0.14)))
        for i, (x_off, length, z) in enumerate((
            (-0.055, 0.222, 0.23), (0, 0.262, 0.264), (0.054, 0.177, 0.207), (0.016, 0.153, -0.235),
        )):
            falls.beam((x + x_off, 0.381, z - 0.021), (x + x_off * 1.18, 0.381 - length, z),
                       0.027 - i * 0.003, 0.031, (BLUE, WATER, "9cd6d4", "7fb7cf")[i])
            falls.stack((x + x_off * 1.18, 0.352 - length, z + 0.005),
                        (0.033, 0.056, 0.032), "9cd6d4")
    return keep


def quilt(asset_id):
    keep = Keep(asset_id, (0, 0.16, 0.70))
    folds = keep.part("QuiltFolds")
    folds.slab((0, 0.035, 0), (0.96, 0.070, 1.36), "536a8a", 0.071)
    folds.slab((-0.014, 0.079, 0.012), (0.956, 0.041, 1.36), "9ab2bc", 0.061)
    folds.slab((0, 0.103, -0.002), (0.986, 0.029, 1.382), "456b90", 0.054)
    pattern = keep.part("BlueFlowersAndPersonImprint")
    cols, rows = 33, 45
    width, depth = 0.99, 1.39
    step_x, step_z = width / cols, depth / rows
    tiles = {}
    flowers = {(0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)}
    for j in range(rows):
        for i in range(cols):
            edge = min(i, j, cols - 1 - i, rows - 1 - j)
            if edge == 0 and min(i, cols - 1 - i) + min(j, rows - 1 - j) < 2:
                continue
            x = (i + 0.5) * step_x - width * 0.5
            z = (j + 0.5) * step_z - depth * 0.5
            px = abs(x)
            head = (x / 0.105) ** 2 + ((z + 0.405) / 0.110) ** 2 < 1.0
            shoulders = (x / 0.200) ** 2 + ((z + 0.218) / 0.104) ** 2 < 1.0
            middle = (x / 0.153) ** 2 + ((z + 0.012) / 0.265) ** 2 < 1.0
            arms = ((px - 0.196 + z * 0.12) / 0.051) ** 2 + ((z + 0.043) / 0.215) ** 2 < 1.0
            legs = ((px - 0.077) / 0.057) ** 2 + ((z - 0.251) / 0.223) ** 2 < 1.0
            hollow = head or shoulders or middle or arms or legs
            flower_pixel = ((i + (j // 7) % 2 * 3) % 7 - 3, j % 7 - 3)
            color = "a7bbb9"
            if flower_pixel == (0, 0):
                color = "cfaf70"
            elif flower_pixel in flowers:
                color = NAVY
            if edge <= 1:
                color = "4a759b" if edge == 0 or (i + j) % 2 else "7799ae"
            if hollow:
                color = {"a7bbb9": "7795a5", "cfaf70": "a89362", NAVY: "354d67"}[color]
            top = 0.142 if hollow else 0.192 + (i % 4) * 0.0015
            if edge == 0:
                top -= 0.012
            tiles[i, j] = (x, z, top, color)
    for (i, j), (x, z, top, color) in tiles.items():
        dx, dz = step_x * 0.5, step_z * 0.5
        corners = ((x - dx, z - dz), (x - dx, z + dz), (x + dx, z + dz), (x + dx, z - dz))
        upper = [(a, top, b) for a, b in corners]
        pattern._add(upper, [(0, 1, 2, 3)], color, [1.04])
        neighbors = ((i - 1, j), (i, j + 1), (i + 1, j), (i, j - 1))
        for side, neighbor in enumerate(neighbors):
            adjacent = tiles.get(neighbor)
            bottom = adjacent[2] if adjacent else 0.116
            if bottom >= top:
                continue
            other = (side + 1) % 4
            points = [(corners[side][0], bottom, corners[side][1]),
                      (corners[other][0], bottom, corners[other][1]), upper[other], upper[side]]
            pattern._add(points, [(0, 1, 2, 3)], color, [0.85])
    corner = keep.part("LiftedHem", motion=("MotionA", (0.384, 0.149, -0.547)))
    corner.prism([(0.354, -0.537), (0.471, -0.510), (0.465, -0.629), (0.429, -0.659)],
                 (0.176, 0.198), "5c85ab")
    return keep


def red_stool(asset_id):
    keep = Keep(asset_id, (0, 0.43, 0.23))
    frame = keep.part("TaperedLegsAndBraces")
    for x in (-0.16, 0.16):
        for z in (-0.128, 0.128):
            frame.box((x * 1.17, 0.024, z * 1.18), (0.074, 0.048, 0.067), WOOD_DARK)
            frame.beam((x * 1.17, 0.045, z * 1.18), (x, 0.396, z), 0.067, 0.064, RED)
    for z in (-0.143, 0.143):
        frame.box((0, 0.170, z), (0.36, 0.051, 0.049), "984039")
        frame.box((0, 0.352, z), (0.38, 0.075, 0.057), WOOD_DARK)
    for x in (-0.17, 0.17):
        frame.box((x, 0.254, 0), (0.05, 0.04, 0.290), "8c4037")
    seat = keep.part("RedLacquerSeat", motion=("MotionA", (0, 0.427, 0)))
    seat.slab((0, 0.4335, 0), (0.485, 0.083, 0.403), RED, 0.039)
    seat.slab((0, 0.472, 0), (0.448, 0.016, 0.367), "b65745", 0.032)
    plank_grain(seat, (0, 0.480, 0.02), 0.41, 11, "bc6950")
    for x in (-0.168, 0.168):
        for z in (-0.123, 0.123):
            seat.slab((x, 0.480, z), (0.022, 0.002, 0.022), "e39768", 0.005)
    return keep


def bun_papers(asset_id):
    keep = Keep(asset_id, (0, 0.08, 0.18))
    wrappers = keep.part("TwoOilpaperWrappers")
    for x, y, z, angle, shade in ((-0.058, 0.006, 0.015, -0.16, "d6b984"),
                                 (0.057, 0.014, -0.016, 0.15, PAPER)):
        wrappers.slab((x, y, z), (0.322, 0.012, 0.284), shade, 0.023, angle)
        for h in (-0.103, 0.103):
            outline = turned(cornered(0.284, 0.008, 0.001), (0, h))
            outline = turned(outline, (x, z), angle)
            wrappers.prism(outline, (y + 0.006, y + 0.007), "aa895b")
    seals = keep.part("VermilionStamps")
    for x, z in ((-0.147, 0.107), (0.155, -0.082)):
        for i in (-1, 1):
            seals.box((x + i * 0.028, 0.022, z), (0.006, 0.002, 0.059), RED)
            seals.box((x, 0.022, z + i * 0.028), (0.059, 0.002, 0.006), RED)
        for i in range(4):
            seals.box((x + (i % 2 - 0.5) * 0.021, 0.023, z + (i // 2 - 0.5) * 0.020),
                      (0.013, 0.002, 0.007 + (i % 2) * 0.005), RED)
    bun = keep.part("BunPleats", motion=("MotionA", (0.036, 0.024, 0.018)))
    bun.stack((0.036, 0.073, 0.018), (0.149, 0.102, 0.135), IVORY)
    for i in range(8):
        a = i * 0.7854
        bun.beam((0.036 + cos(a) * 0.049, 0.106, 0.018 + sin(a) * 0.040),
                 (0.036 + cos(a + 0.28) * 0.013, 0.126, 0.018 + sin(a + 0.28) * 0.013),
                 0.008, 0.006, "e2c48e")
    return keep


def bus_sign(asset_id):
    keep = Keep(asset_id, (0, 1.64, 0.20))
    post = keep.part("PostAndFoot")
    post.slab((0, 0.048, 0), (0.48, 0.096, 0.358), "777567", 0.046)
    post.slab((0, 0.107, 0), (0.213, 0.054, 0.207), WOOD_DARK, 0.022)
    post.box((0, 1.014, 0), (0.112, 1.864, 0.117), WOOD)
    post.box((0.015, 0.94, 0.059), (0.009, 1.59, 0.003), WOOD_LIGHT)
    board = keep.part("CreamBusBoard")
    board.board((0, 1.682, 0.02), (0.73, 0.34, 0.087), WOOD_DARK, 0.029)
    board.board((0, 1.688, 0.067), (0.666, 0.275, 0.012), PAPER, 0.019)
    board.box((0.047, 1.594, 0.075), (0.503, 0.011, 0.006), RED)
    board.box((-0.219, 1.705, 0.079), (0.131, 0.069, 0.011), NAVY)
    for x in (-0.25, -0.213, -0.176):
        board.box((x, 1.719, 0.086), (0.023, 0.024, 0.005), IVORY)
    for x in (-0.265, -0.172):
        board.box((x, 1.663, 0.085), (0.024, 0.024, 0.008), INK)
    keep.anchor("SignAnchor", (0.071, 1.687, 0.095))
    vine = keep.part("LocustBlossoms", motion=("MotionA", (0, 1.284, 0.07)))
    path = [(0.044, 1.22, 0.08), (-0.104, 1.33, 0.13), (-0.123, 1.53, 0.096),
            (-0.236, 1.741, 0.085), (-0.291, 1.862, 0.069), (-0.159, 1.955, 0.083),
            (0.068, 1.969, 0.070), (0.247, 1.887, 0.034), (0.303, 1.790, 0.095)]
    vine.line(path, 0.021, "815f40")
    for i, (x, y, z) in enumerate(path[1:]):
        leaves(vine, (x, y, z + 0.002), 0.091, LEAF, 0.49 if i % 2 else -0.63)
        blossoms(vine, (x + 0.031, y - 0.013, z + 0.016), 0.046, "f2e4bb", BRASS)
        blossoms(vine, (x + 0.059, y - 0.038, z + 0.010), 0.033, "ddd7ae", BRASS)
    return keep


def swallow_kite(asset_id):
    keep = Keep(asset_id, (0, 0.622, 0.08))
    sail = keep.part("SwallowPaperSail")
    outline = [(0, 0.792), (-0.11, 0.718), (-0.525, 0.797), (-0.446, 0.624),
               (-0.28, 0.555), (-0.174, 0.514), (-0.141, 0.389), (-0.071, 0.434),
               (0.079, 0.438), (0.154, 0.389), (0.175, 0.518), (0.277, 0.557),
               (0.449, 0.628), (0.525, 0.797), (0.112, 0.721)]
    sail.prism(outline, (-0.039, -0.006), NAVY, "z")
    for side in (-1, 1):
        wing = [(0.070 * side, 0.712), (0.475 * side, 0.754), (0.405 * side, 0.655),
                (0.238 * side, 0.581), (0.107 * side, 0.594)]
        sail.prism(wing, (-0.005, 0.004), "4b7793", "z")
        for j in range(3):
            x = (0.173 + 0.091 * j) * side
            sail.beam((x, 0.629 + j * 0.034, 0.008), (x + side * 0.052, 0.660 + j * 0.031, 0.010),
                      0.017, 0.016, IVORY)
        sail.box((side * 0.023, 0.739, 0.004), (0.018, 0.018, 0.012), INK)
    sail.prism([(0, 0.736), (-0.091, 0.650), (-0.047, 0.470), (0.048, 0.470), (0.091, 0.650)],
               (-0.002, 0.011), IVORY, "z")
    sail.board((0, 0.699, 0.012), (0.090, 0.038, 0.012), RED, 0.012)
    frame = keep.part("BambooSparsAndFlyingLine")
    frame.line([(-0.483, 0.757, -0.044), (0, 0.657, -0.052), (0.485, 0.757, -0.044)], 0.015, BRASS)
    frame.beam((0, 0.779, -0.047), (0, 0.410, -0.046), 0.014, 0.014, WOOD_LIGHT)
    frame.beam((0, 0.648, 0.009), (0.051, 0.231, 0.055), 0.006, 0.006, IVORY)
    for side, pivot_name in ((-1, "MotionA"), (1, "MotionB")):
        x = side * 0.115
        tail = keep.part("LeftRibbon" if side < 0 else "RightRibbon",
                         motion=(pivot_name, (x, 0.421, -0.015)))
        points = [(x, 0.422, 0.005), (x * 1.36, 0.265, 0.029),
                  (x * 1.13, 0.138, 0.043), (x * 1.70, 0.026 + (side + 1) * 0.019, 0.024)]
        for i, (start, end) in enumerate(zip(points, points[1:])):
            tail.beam(start, end, 0.049 - i * 0.009, 0.012, (RED, "c86a4e", BRASS)[i])
        if side < 0:
            tail.prism([(points[-1][0] - 0.014, 0.035), (points[-1][0] + 0.016, 0.021),
                        (points[-1][0] - 0.004, 0.0)], (0.018, 0.031), BRASS, "z")
    return keep


YARD = (crossword, water_bench, quilt, red_stool, bun_papers, bus_sign, swallow_kite)
