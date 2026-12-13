"""A blue-green township cargo trike with hardware and a clear plank bed."""

from math import cos, pi, sin, tau

from blocks import material
from geometry import Asset, FACET


RADIUS = 0.34
FRONT_Z = -0.979
REAR_Z = 0.795
REAR_X = 0.679


def wheel(asset, name, parent, at):
    pivot = asset.group(name, at, parent)
    rubber = asset.part()
    rubber.wheel_band((0, 0, 0), 0.159, 0.340, 0.263, "312f2b", inset=0.018)
    rubber.wheel_band((0, 0, 0), 0.119, 0.265, 0.227, "53574c", inset=0.008)
    rubber.wheel_band((0, 0, 0), 0.109, 0.231, 0.213, "89887a", inset=0.003)
    # Angled tread blocks sit flush with the swept radius.
    for i in range(20):
        angle = i * tau / 20 + pi / 20
        for side in (-1, 1):
            a = angle - side * 0.045
            b = angle + side * 0.049
            rubber.beam((side * 0.022, 0.332 * cos(a), 0.332 * sin(a)),
                        (side * 0.067, 0.330 * cos(b), 0.330 * sin(b)),
                        0.017, 0.010, "45463c")
    for i in range(12):
        for side in (-1, 1):
            a = i * tau / 12
            b = a + 0.27 * side
            rubber.beam((side * 0.046, 0.049 * cos(a), 0.049 * sin(a)),
                        (side * 0.040, 0.224 * cos(b), 0.224 * sin(b)),
                        0.015, 0.014, "9a9984" if i % 2 else "686f67")
    rubber.wheel_hub(0, 0.131, 0.068, "636b62")
    for side in (-1, 1):
        rubber.wheel_hub(side * 0.078, 0.032, 0.031, "b3a488", sides=6)
    rubber.build(name + "Paint", pivot)
    return pivot


def mudguard(art, z, x=0.0, width=0.222, color="54837a"):
    # Paint ten connected steel facets, leaving room for the rotating tyre.
    for i in range(10):
        a = (i - 5) * 0.228
        b = a + 0.233
        art.beam((x, RADIUS + 0.365 * cos(a), z + 0.365 * sin(a)),
                 (x, RADIUS + 0.365 * cos(b), z + 0.365 * sin(b)),
                 width, 0.030, color if i % 3 else "619084")


def trike():
    asset = Asset("TrikeAsset", (0, 0.61, 0))
    chassis = asset.part()
    chassis.form((0, 0.450, 0.158), (0.355, 0.165, 1.652), "4c6b60", FACET)
    chassis.beam((0.0, 0.473, -0.45), (0.0, 0.712, -0.84), 0.112, 0.108, "4c8377")
    for side in (-1, 1):
        chassis.beam((side * 0.257, 0.472, -0.47), (side * 0.451, 0.472, 0.760),
                     0.090, 0.096, "446f67")
        chassis.box((side * 0.208, 0.514, -0.44), (0.263, 0.058, 0.356), "59786a")
        for p in range(4):
            chassis.box((side * 0.208, 0.546, -0.54 + p * 0.053), (0.201, 0.020, 0.022), "343e35")
        chassis.beam((side * 0.16, 0.448, 0.15), (side * 0.552, 0.373, REAR_Z),
                     0.077, 0.066, "454e48")
    chassis.beam((-0.710, RADIUS, REAR_Z), (0.710, RADIUS, REAR_Z), 0.088, 0.084, "646b5f")
    chassis.form((0, 0.332, REAR_Z), (0.266, 0.216, 0.279), "51584c", FACET)
    chassis.form((0, 0.47, 0.403), (0.49, 0.23, 0.52), "526e63", FACET)
    for i in range(6):
        chassis.box((0, 0.395 + i * 0.026, 0.666), (0.367, 0.010, 0.021), "92958b")
    chassis.box((0, 0.713, -0.34), (0.123, 0.125, 0.183), "465349")
    chassis.box((0, 0.575, -0.29), (0.612, 0.098, 0.151), "537d71")
    chassis.box((0, 0.416, 1.231), (1.327, 0.076, 0.105), "4b6962")
    for side in (-1, 1):
        chassis.box((side * 0.579, 0.419, 1.244), (0.110, 0.085, 0.13), "758579")
    chassis.build("FrameAxleAndFootrests", asset.root)

    # Chiselled wood planks rimmed by a separate set of steel posts and rails.
    planks = asset.part()
    wood = ("b79969", "af8d60", "bd9d70", "a98655", "b49264", "bda072")
    for i, tint in enumerate(wood):
        x = (i - 2.5) * 0.202
        planks.box((x, 0.57, 0.53), (0.200, 0.04, 1.150), tint)
        for row in range(3):
            length = 0.42 + ((i + row) % 4) * 0.09
            # Fine grain projects by less than one millimetre above the plank face.
            planks.box((x - 0.063 + row * 0.058, 0.5903, 0.433 + (row - 1) * 0.088),
                       (0.013, 0.001, length), "ac8a60" if (i + row) % 2 else "c3a272")
        for z in (0.026, 1.030):
            planks.box((x + 0.051, 0.5903, z), (0.023, 0.0008, 0.018), "75694f")
    planks.build("Bed", asset.root)

    tray = asset.part()
    tray.box((0, 0.541, 0.53), (1.306, 0.044, 1.194), "577e70")
    tray.box((0, 0.873, -0.087), (1.25, 0.055, 0.064), "678e77")
    tray.box((0, 0.657, -0.087), (1.25, 0.106, 0.063), "507b6e")
    for x in (-0.588, -0.345, 0.345, 0.588):
        tray.box((x, 0.743, -0.087), (0.055, 0.245, 0.057), "6b937c")
    for side in (-1, 1):
        x = side * 0.644
        tray.box((x, 0.649, 0.528), (0.074, 0.184, 1.187), "568778")
        tray.box((x, 0.822, 0.528), (0.075, 0.055, 1.19), "74a08a")
        for z in (-0.037, 0.185, 0.511, 0.827, 1.083):
            tray.box((x + side * 0.021, 0.707, z), (0.045, 0.277, 0.063), "6e9983")
        for z in (0.107, 0.373, 0.708, 0.982):
            tray.box((x + side * 0.043, 0.643, z), (0.014, 0.075, 0.142), "5b8d7e")
            tray.box((x + side * 0.043, 0.699, z - 0.036), (0.016, 0.026, 0.081), "a7ad88")
        mudguard(tray, REAR_Z, side * 0.665, width=0.207, color="537c74")
    tray.box((0, 0.662, 1.132), (1.28, 0.159, 0.052), "5a8877")
    tray.box((0, 0.816, 1.133), (1.28, 0.061, 0.057), "74a18c")
    for x in (-0.56, -0.29, 0.29, 0.56):
        tray.box((x, 0.728, 1.147), (0.055, 0.233, 0.035), "679581")
    for x in (-0.38, 0.38):
        tray.box((x, 0.605, 1.173), (0.106, 0.059, 0.028), "90907a")
    tray.box((0, 0.736, 1.167), (0.187, 0.061, 0.031), "b0b09b")
    tray.box((0, 0.739, 1.186), (0.119, 0.027, 0.017), "4f5c51")
    tray.build("FoldingSteelRails", asset.root)

    lights = asset.part()
    for side in (-1, 1):
        x = side * 0.545
        lights.box((x, 0.520, 1.187), (0.163, 0.090, 0.068), "545b4e")
        lights.box((x, 0.521, 1.228), (0.113, 0.061, 0.027), "a85543")
        lights.box((x, 0.529, 1.242), (0.073, 0.026, 0.011), "e28b66")
        lights.box((x - side * 0.086, 0.518, 1.221), (0.027, 0.053, 0.018), "bf9752")
    lights.build("TailLights", asset.root)

    seat = asset.part()
    seat.form((0, 0.810, -0.34), (0.63, 0.117, 0.444), "554332", FACET)
    seat.form((0, 0.841, -0.342), (0.593, 0.061, 0.421), "695540", FACET)
    for side in (-1, 1):
        seat.box((side * 0.261, 0.813, -0.333), (0.028, 0.023, 0.317), "927959")
    # A weathered canvas tool roll lives below the forward rail.
    toolkit = asset.part()
    toolkit.form((-0.403, 0.523, -0.135), (0.299, 0.225, 0.237), "9b7b53", FACET, axis="z")
    toolkit.form((-0.403, 0.575, -0.163), (0.342, 0.099, 0.209), "ac8b5f", FACET)
    for x in (-0.49, -0.321):
        toolkit.box((x, 0.536, -0.254), (0.032, 0.123, 0.023), "665441")
        toolkit.box((x, 0.548, -0.273), (0.046, 0.032, 0.018), "b79e72")
    toolkit.build("ToolRoll", asset.root)
    seat.build("Seat", asset.root)

    turn = asset.group("Steering", (0, 0, FRONT_Z))
    fork = asset.part()
    fork.beam((0, 0.667, 0.025), (0, 1.09, 0.212), 0.094, 0.090, "577b72")
    for side in (-1, 1):
        fork.beam((side * 0.119, 0.302, 0.001), (side * 0.105, 0.703, 0.082),
                  0.045, 0.049, "546e65")
        fork.box((side * 0.117, 0.343, 0.001), (0.049, 0.120, 0.068), "747c73")
    fork.box((0, 0.700, 0.074), (0.267, 0.069, 0.118), "4b746c")
    mudguard(fork, 0.0)
    fork.build("ForkAndMudguard", turn)
    wheel(asset, "FrontWheel", turn, (0, RADIUS, 0))
    wheel(asset, "RearWheelLeft", asset.root, (-REAR_X, RADIUS, REAR_Z))
    wheel(asset, "RearWheelRight", asset.root, (REAR_X, RADIUS, REAR_Z))

    controls = asset.group("Handlebars", (0, 1.116, FRONT_Z + 0.212))
    handle = asset.part()
    handle.form((0, 0.011, -0.031), (0.175, 0.141, 0.173), "557b72", FACET)
    handle.box((0, 0.066, -0.043), (0.103, 0.029, 0.109), "393f36")
    handle.box((0, 0.082, -0.046), (0.073, 0.010, 0.069), "b5b7a1")
    handle.box((0.010, 0.089, -0.041), (0.014, 0.006, 0.043), "b36a50", 0.4)
    for side in (-1, 1):
        handle.beam((side * 0.042, 0.018, -0.014), (side * 0.220, 0.078, -0.01),
                    0.044, 0.048, "a0a294")
        handle.beam((side * 0.199, 0.075, -0.012), (side * 0.353, 0.094, 0.055),
                    0.056, 0.061, "443f34")
        for i in range(4):
            handle.box((side * (0.231 + i * 0.031), 0.127, 0.002 + i * 0.012),
                       (0.012, 0.012, 0.054), "605544")
        handle.beam((side * 0.222, 0.043, -0.041), (side * 0.338, 0.042, -0.074),
                    0.023, 0.022, "8c9081")
    handle.beam((-0.231, 0.099, 0.024), (-0.394, 0.250, 0.055), 0.025, 0.023, "808675")
    handle.form((-0.402, 0.261, 0.058), (0.177, 0.107, 0.055), "5d766a", FACET)
    handle.box((-0.402, 0.261, 0.087), (0.131, 0.073, 0.014), "b3bbb1")
    handle.box((-0.429, 0.276, 0.096), (0.053, 0.013, 0.007), "d6ded0")
    handle.form((0, -0.173, -0.205), (0.242, 0.211, 0.170), "56736a", FACET)
    handle.form((0, -0.169, -0.296), (0.194, 0.168, 0.058), "b59f78", FACET)
    handle.form((0, -0.169, -0.327), (0.162, 0.137, 0.033), "f4db9a", FACET)
    for x in (-0.048, -0.017, 0.017, 0.048):
        handle.box((x, -0.163, -0.345), (0.010, 0.094, 0.009), "ddd2a5")
    handle.build("GripsBrakeMirrorAndHeadlamp", controls)

    boost = asset.part(material("Warm instrument lamp", glow="ebb562"))
    boost.box((0.059, 0.085, -0.065), (0.019, 0.013, 0.029), "ffd88c")
    boost.build("BoostLamp", controls)
    return asset
