"""K08–K14. The mail, dam, matinee, flower bridge and bamboo library."""

from math import pi, sin

from geometry import (
    BLUE, BRASS, INK, IVORY, LEAF, NAVY, PAPER, RED, WATER, WOOD, WOOD_DARK, WOOD_LIGHT,
    Keep, blossoms, leaves, plank_grain,
)


def letter_dove(asset_id):
    keep = Keep(asset_id, (0, 0.27, 0.29))
    bird = keep.part("DoveAndTailFeathers")
    bird.stack((0, 0.159, -0.024), (0.218, 0.238, 0.291), IVORY)
    bird.stack((0, 0.258, 0.084), (0.132, 0.179, 0.126), "dddccf")
    bird.stack((0, 0.290, 0.142), (0.145, 0.132, 0.139), "eee8d6")
    bird.prism([(0, 0.294), (-0.034, 0.264), (0, 0.250), (0.036, 0.273)],
               (0.187, 0.244), "cb915a", "z")
    for x in (-0.054, 0.054):
        bird.box((x, 0.310, 0.194), (0.024, 0.021, 0.028), INK)
        bird.box((x, 0.314, 0.209), (0.009, 0.008, 0.004), "fff4dc")
        bird.box((x, 0.034, 0.071), (0.018, 0.054, 0.022), "db9c75")
        bird.box((x, 0.009, 0.093), (0.038, 0.018, 0.075), "cf8a61")
    for i in range(5):
        x = (i - 2) * 0.033
        bird.beam((x * 0.62, 0.155, -0.109), (x, 0.171, -0.252 + abs(x) * 0.42),
                  0.040, 0.026, "e5ddc9")
    message = keep.part("WaxSealedHalfLetter")
    message.prism([(-0.087, 0.253), (0.101, 0.261), (0.096, 0.186), (0.050, 0.177),
                   (0.018, 0.188), (-0.007, 0.181), (-0.035, 0.199), (-0.089, 0.195)],
                  (0.234, 0.251), PAPER, "z")
    message.prism([(-0.087, 0.252), (0.086, 0.253), (0.014, 0.201)],
                  (0.251, 0.255), IVORY, "z")
    message.board((0.013, 0.210, 0.258), (0.035, 0.036, 0.010), RED, 0.008)
    message.box((0.013, 0.209, 0.263), (0.017, 0.012, 0.003), "bc5c4a")
    for side, name in ((-1, "MotionA"), (1, "MotionB")):
        wing = keep.part("LeftPrimaryFeathers" if side < 0 else "RightPrimaryFeathers",
                         motion=(name, (side * 0.075, 0.203, -0.037)))
        for i in range(5):
            x = (0.304 - i * 0.021) * side
            wing.beam((side * 0.092, 0.214 - i * 0.007, 0.047 - i * 0.027),
                      (x, 0.187 - i * 0.009, 0.008 - i * 0.047),
                      0.036, 0.042, ("eee4cb", "ddd7c7")[i % 2])
        wing.stack((side * 0.124, 0.212, -0.022), (0.116, 0.061, 0.180), "ede2c6")
    return keep


def horn(asset_id):
    keep = Keep(asset_id, (0, 0.208, 0.22))
    stand = keep.part("LeatherRestAndGrip")
    stand.slab((0, 0.016, -0.024), (0.326, 0.032, 0.273), "6d5141", 0.021)
    stand.beam((-0.015, 0.047, -0.052), (-0.015, 0.167, -0.107), 0.066, 0.078, WOOD_DARK)
    stand.box((-0.015, 0.052, -0.070), (0.073, 0.035, 0.075), NAVY)
    amp = keep.part("HornAndBakeliteMouth", motion=("MotionA", (0, 0.194, -0.09)))
    amp.profile((0, 0.208, 0), [
        (-0.186, 0.050, NAVY), (-0.146, 0.062, "446785"), (-0.105, 0.070, BRASS),
        (-0.090, 0.075, IVORY), (0.041, 0.100, IVORY), (0.157, 0.143, RED),
        (0.184, 0.151, "be694e"), (0.198, 0.144, RED), (0.194, 0.125, "5b4439"),
        (0.135, 0.105, "7b523d"), (0.008, 0.042, INK), (-0.038, 0.038, INK),
    ], 12, axis="z")
    candy = keep.part("MintWrapper")
    for i in range(2):
        x, z = 0.115 - i * 0.052, 0.154 - i * 0.042
        candy.slab((x, 0.021, z), (0.075, 0.042, 0.058), ("a6c3a0", "6d9a81")[i], 0.016)
        candy.prism([(x - 0.031, z), (x - 0.055, z + 0.026), (x - 0.053, z - 0.022)],
                    (0.011, 0.031), IVORY)
        candy.prism([(x + 0.032, z), (x + 0.053, z - 0.021), (x + 0.056, z + 0.021)],
                    (0.011, 0.031), IVORY)
        candy.box((x, 0.041, z), (0.047, 0.003, 0.009), "dce2b6")
    return keep


def soup_boat(asset_id):
    keep = Keep(asset_id, (0, 0.23, 0.81))
    hull = keep.part("ClinkerHullAndGunwale")
    hull.profile((0, 0, 0), [
        (0.0, 0.230, WOOD_DARK), (0.042, 0.268, "76513d"), (0.101, 0.300, WOOD),
        (0.153, 0.319, WOOD_LIGHT), (0.225, 0.337, "9b6548"), (0.252, 0.347, "c68d5e"),
        (0.271, 0.340, WOOD_DARK), (0.261, 0.303, "875336"), (0.180, 0.283, "805738"),
        (0.110, 0.235, "835a3c"),
    ], 12, aspect=2.30)
    deck = keep.part("ThwartsAndRivets")
    for z, width in ((-0.465, 0.46), (0, 0.59), (0.452, 0.45)):
        deck.slab((0, 0.205, z), (width, 0.045, 0.126), WOOD_LIGHT, 0.015)
        for x in (-width * 0.42, width * 0.42):
            deck.slab((x, 0.228, z), (0.019, 0.004, 0.019), INK, 0.005)
        plank_grain(deck, (0, 0.227, z), width * 0.91, 4, "936044")
    for z in (-0.70, 0.71):
        deck.slab((0, 0.250, z), (0.16, 0.055, 0.100), RED, 0.017)
        deck.slab((0, 0.293, z), (0.036, 0.040, 0.037), WOOD_DARK, 0.008)
    ladle = keep.part("HangingSoupLadle", motion=("MotionA", (0.33, 0.257, 0.24)))
    ladle.line([(0.309, 0.253, 0.239), (0.358, 0.255, 0.236), (0.374, 0.224, 0.225)],
               0.012, PAPER)
    ladle.beam((0.374, 0.229, 0.228), (0.385, 0.115, 0.305), 0.025, 0.019, WOOD_LIGHT)
    ladle.profile((0.389, 0.082, 0.334), [
        (-0.028, 0.035, WOOD_DARK), (-0.017, 0.070, WOOD), (0.009, 0.079, WOOD_LIGHT),
        (0.020, 0.077, "d7a272"), (0.016, 0.063, WOOD), (-0.005, 0.043, WOOD_DARK),
    ], 8, aspect=1.14)
    return keep


def opera_case(asset_id):
    keep = Keep(asset_id, (0, 0.30, 0.33))
    case = keep.part("LacquerStageAndBrass")
    for x in (-0.49, 0.49):
        for z in (-0.20, 0.20):
            case.slab((x, 0.025, z), (0.126, 0.050, 0.121), WOOD_DARK, 0.022)
    case.slab((0, 0.142, 0), (1.20, 0.186, 0.592), RED, 0.028)
    case.slab((0, 0.236, 0), (1.17, 0.040, 0.562), "bd5f48", 0.019)
    case.slab((0, 0.275, -0.023), (0.972, 0.040, 0.483), WOOD_DARK, 0.023)
    for x in (-0.49, 0.49):
        case.board((x, 0.140, 0.300), (0.084, 0.116, 0.018), BRASS, 0.012)
        case.box((x, 0.14, 0.312), (0.026, 0.034, 0.010), WOOD_DARK)
    case.beam((-0.589, 0.207, 0.295), (0.589, 0.207, 0.295), 0.014, 0.011, BRASS)
    for x in (-0.26, -0.13, 0, 0.13, 0.26):
        case.board((x, 0.12, 0.300), (0.066, 0.066, 0.011), BRASS, 0.009, pi / 4)
        case.board((x, 0.12, 0.307), (0.039, 0.039, 0.010), "9b4840", 0.006, pi / 4)
    scene = keep.part("MoonBackdropAndCurtains")
    scene.board((0, 0.437, -0.230), (1.063, 0.304, 0.048), NAVY, 0.035)
    scene.board((0.256, 0.475, -0.200), (0.141, 0.141, 0.018), PAPER, 0.040)
    for x in (-0.491, -0.444, 0.444, 0.491):
        scene.board((x, 0.446, -0.182), (0.051, 0.303, 0.052),
                    ("b85346" if abs(x) < 0.46 else RED), 0.018)
        scene.box((x, 0.40, -0.153), (0.050, 0.017, 0.010), BRASS)
    player = keep.part("OperaPuppet", motion=("MotionA", (-0.105, 0.296, 0.052)))
    player.stack((-0.105, 0.387, 0.052), (0.186, 0.181, 0.120), BLUE)
    player.board((-0.105, 0.394, 0.121), (0.049, 0.117, 0.013), "86b6b4", 0.011)
    player.stack((-0.105, 0.528, 0.074), (0.119, 0.124, 0.104), IVORY)
    player.stack((-0.105, 0.593, 0.074), (0.169, 0.071, 0.113), INK)
    for x in (-0.135, -0.075):
        player.box((x, 0.542, 0.128), (0.017, 0.012, 0.013), INK)
        player.box((x, 0.517, 0.126), (0.020, 0.009, 0.013), RED)
        player.stack((x, 0.632, 0.076), (0.047, 0.041, 0.043), RED)
    for side in (-1, 1):
        player.beam((-0.105 + side * 0.069, 0.453, 0.055),
                    (-0.105 + side * 0.141, 0.415, 0.108), 0.064, 0.057, BLUE)
        player.box((-0.105 + side * 0.146, 0.417, 0.118), (0.030, 0.057, 0.061), IVORY)
    return keep


def flower_waymark(asset_id):
    keep = Keep(asset_id, (0, 0.231, 0.13))
    wood = keep.part("HalfSignWithBrokenEnd")
    outline = [(-0.325, 0.298), (-0.271, 0.394), (0.284, 0.367), (0.269, 0.332),
               (0.319, 0.291), (0.281, 0.256), (0.309, 0.222), (-0.203, 0.209)]
    wood.prism(outline, (-0.041, 0.032), WOOD, "z")
    wood.slab((0.027, 0.024, 0), (0.232, 0.048, 0.176), WOOD_DARK, 0.018)
    wood.box((0.027, 0.146, -0.005), (0.083, 0.238, 0.087), WOOD_DARK)
    wood.prism([(-0.277, 0.301), (-0.235, 0.359), (0.236, 0.341),
                (0.230, 0.249), (-0.190, 0.239)], (0.032, 0.037), WOOD_LIGHT, "z")
    plank_grain(wood, (-0.015, 0.278, 0.038), 0.458, 9, "b27b52", plane="vertical")
    wood.board((-0.217, 0.304, 0.043), (0.066, 0.027, 0.016), WOOD_DARK, 0.009)
    keep.anchor("SignAnchor", (0.012, 0.308, 0.050))
    petals = keep.part("TiedOsmanthusSprig", motion=("MotionA", (0.203, 0.273, 0.067)))
    petals.line([(0.197, 0.339, 0.042), (0.225, 0.254, 0.055), (0.201, 0.177, 0.066),
                 (0.248, 0.122, 0.081)], 0.012, WOOD_DARK)
    for i in range(6):
        x = 0.207 + sin(i * 2.3) * 0.055
        y = 0.268 - i * 0.025
        leaves(petals, (x, y, 0.077), 0.071, LEAF, 0.6 * (-1)**i)
        blossoms(petals, (x + 0.027, y - 0.015, 0.103), 0.031, "e3b74a", BRASS)
    return keep


def soymilk_pair(asset_id):
    keep = Keep(asset_id, (0, 0.113, 0.18))
    wood = keep.part("JoinedCupHolders")
    wood.slab((0, 0.025, 0), (0.447, 0.050, 0.255), WOOD_DARK, 0.034)
    wood.slab((0, 0.060, 0), (0.449, 0.035, 0.258), WOOD_LIGHT, 0.031)
    plank_grain(wood, (0, 0.078, 0.095), 0.360, 8, "986347")
    for x in (-0.118, 0.118):
        wood.profile((x, 0.062, 0), [
            (0.001, 0.104, WOOD), (0.029, 0.102, WOOD_DARK), (0.040, 0.099, BRASS),
            (0.042, 0.081, WOOD_DARK), (0.010, 0.081, WOOD_DARK),
        ], 12)
    for i, x in enumerate((-0.118, 0.118)):
        cup = keep.part("BlueCup" if i == 0 else "RedCup",
                        motion=("MotionA" if i == 0 else "MotionB", (x, 0.096, 0)))
        color = BLUE if i == 0 else RED
        cup.profile((x, 0.083, 0), [
            (0.0, 0.055, NAVY), (0.011, 0.058, color), (0.068, 0.070, IVORY),
            (0.079, 0.073, color), (0.148, 0.079, IVORY), (0.159, 0.081, color),
            (0.167, 0.079, color), (0.166, 0.069, "cfbb8f"), (0.116, 0.063, "efdeb0"),
        ], 12)
        cup.profile((x, 0.207, 0), [(0.0, 0.064, "efdeb0"), (0.011, 0.068, "f2dca5")], 12)
        cup.line([(x + 0.057, 0.200, 0.025), (x + 0.099, 0.201, 0.025),
                  (x + 0.115, 0.175, 0.025), (x + 0.093, 0.145, 0.025),
                  (x + 0.056, 0.146, 0.025)], 0.019, color)
    return keep


def bamboo_chair(asset_id):
    keep = Keep(asset_id, (0, 0.59, 0.34))
    chair = keep.part("BambooFrameAndLashings")
    for x in (-0.229, 0.229):
        for z in (-0.208, 0.210):
            cap = (x * 1.11, 0.017, z * 1.09)
            chair.slab(cap, (0.063, 0.034, 0.071), WOOD_DARK, 0.014)
            tilt = -0.138 if z < 0 else -0.015
            height = 0.982 if z < 0 else 0.627
            chair.beam(cap, (x, height, z + tilt), 0.048, 0.047, "b78d56")
            for k in range(3):
                h = 0.337 + k * 0.068
                chair.slab((x * 1.06, h, z + tilt * h / height), (0.053, 0.021, 0.051), WOOD_DARK, 0.009)
        chair.beam((x, 0.603, -0.304), (x, 0.631, 0.260), 0.064, 0.057, WOOD_LIGHT)
        chair.beam((x, 0.425, -0.229), (x, 0.425, 0.265), 0.056, 0.055, WOOD_DARK)
    for y, z in ((0.432, 0.253), (0.434, -0.238), (0.978, -0.344)):
        chair.beam((-0.256, y, z), (0.256, y, z), 0.045, 0.053, WOOD_LIGHT)
    weave = keep.part("WovenBambooChecks")
    for i in range(11):
        x = (i - 5) * 0.041
        weave.beam((x, 0.455, -0.216), (x, 0.454, 0.249), 0.026, 0.028, "d5af70")
        weave.beam((x, 0.477, -0.233), (x, 0.962, -0.345), 0.024, 0.023, "d5af70")
        z = -0.191 + i * 0.040
        weave.beam((-0.216, 0.473, z), (0.217, 0.473, z), 0.021, 0.023, "ae8554")
        y = 0.492 + i * 0.045
        weave.beam((-0.216, y, -0.239 - (y - 0.48) * 0.226),
                   (0.216, y, -0.239 - (y - 0.48) * 0.226), 0.019, 0.027, "ae8554")
    boat = keep.part("PaperBoatOnArm", motion=("MotionA", (0.229, 0.654, 0.116)))
    boat.prism([(0.137, 0.676), (0.189, 0.627), (0.295, 0.628), (0.347, 0.676)],
               (0.072, 0.156), PAPER, "z")
    boat.prism([(0.149, 0.673), (0.227, 0.742), (0.307, 0.677)],
               (0.105, 0.129), IVORY, "z")
    boat.beam((0.148, 0.674, 0.158), (0.339, 0.678, 0.158), 0.010, 0.010, BLUE)
    return keep


MATINEE = (letter_dove, horn, soup_boat, opera_case, flower_waymark, soymilk_pair, bamboo_chair)
