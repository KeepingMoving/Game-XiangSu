"""K15–K21. Open-air cinema, starlight, tickets, school and the side door."""

from math import cos, pi, sin

from geometry import (
    BLUE, BRASS, INK, IVORY, NAVY, PAPER, RED, WATER, WOOD, WOOD_DARK, WOOD_LIGHT,
    Keep, plank_grain,
)


def cinema_shadow(asset_id):
    keep = Keep(asset_id, (0, 0.39, 0.29))
    seat = keep.part("OldWoodCinemaSeat")
    for x in (-0.25, 0.25):
        seat.slab((x, 0.023, 0), (0.153, 0.046, 0.471), WOOD_DARK, 0.026)
        seat.box((x, 0.118, -0.01), (0.054, 0.161, 0.311), WOOD)
    seat.slab((0, 0.210, 0.021), (0.66, 0.073, 0.482), WOOD_LIGHT, 0.050)
    seat.board((0, 0.389, -0.193), (0.624, 0.283, 0.077), WOOD, 0.043)
    for x in (-0.242, 0.242):
        seat.box((x, 0.343, -0.162), (0.026, 0.214, 0.014), WOOD_DARK)
    shadow = keep.part("SeatedIndigoSilhouette", motion=("MotionA", (0, 0.247, 0)))
    shape = [(-0.148, 0.300), (-0.135, 0.422), (-0.094, 0.473), (-0.047, 0.476),
             (-0.070, 0.520), (-0.051, 0.586), (-0.006, 0.607), (0.053, 0.593),
             (0.087, 0.556), (0.080, 0.503), (0.061, 0.473), (0.139, 0.437),
             (0.161, 0.326), (0.132, 0.269), (-0.126, 0.269)]
    shadow.prism(shape, (-0.147, -0.080), "283950", "z")
    shadow.slab((0, 0.277, 0.002), (0.330, 0.044, 0.280), "283950", 0.043)
    # Thighs bridge over the wooden seat, then bend at knees beyond its front edge.
    legs = keep.part("LegsAndShoes")
    for x in (-0.087, 0.087):
        knee = (x, 0.294, 0.310)
        ankle = (x, 0.076, 0.314)
        legs.beam((x * 0.86, 0.300, 0.049), knee, 0.061, 0.064, "354b65")
        legs.stack((x, 0.279, 0.304), (0.067, 0.066, 0.065), "354b65")
        legs.beam(knee, ankle, 0.065, 0.045, "283950")
        legs.slab((x, 0.069, 0.329), (0.081, 0.044, 0.082), "283950", 0.015)
        legs.slab((x, 0.049, 0.329), (0.083, 0.010, 0.083), "304261", 0.014)
    ticket = keep.part("OrangeSeatStub", motion=("MotionA", (0, 0.247, 0)))
    ticket.slab((0.034, 0.324, 0.085), (0.243, 0.017, 0.129), "dd8444", 0.016, -0.16)
    for i in range(4):
        ticket.box((0.098, 0.333, 0.049 + i * 0.023), (0.005, 0.002, 0.009), "8f5239")
    ticket.box((0.007, 0.334, 0.103), (0.101, 0.003, 0.014), PAPER)
    return keep


def star_puddle(asset_id):
    keep = Keep(asset_id, (0, 0.035, 0.47))
    surface = keep.part("SteppedPuddleAndPebbles")
    outline = [(-0.575, -0.06), (-0.495, -0.279), (-0.315, -0.389), (0.024, -0.421),
               (0.306, -0.361), (0.432, -0.288), (0.501, -0.105), (0.575, 0.032),
               (0.455, 0.252), (0.250, 0.325), (0.122, 0.426), (-0.186, 0.419),
               (-0.388, 0.306), (-0.515, 0.195)]
    surface.prism(outline, (0, 0.015), "688b92")
    surface.prism([(x * 0.938, z * 0.925) for x, z in outline], (0.015, 0.026), BLUE)
    surface.prism([(x * 0.79, z * 0.75) for x, z in outline], (0.026, 0.031), NAVY)
    for x, z, size in ((-0.483, -0.126, 0.070), (-0.35, 0.279, 0.070),
                       (0.429, -0.196, 0.072), (0.25, 0.319, 0.061)):
        surface.stack((x, 0.015, z), (size, 0.029, size * 0.72), "8d8977")
    rills = keep.part("WaterRills", motion=("MotionB", (0, 0.032, 0)))
    for i, (x, z) in enumerate(((-0.28, 0.19), (0.33, 0.095), (-0.24, -0.208), (0.14, -0.247))):
        rills.slab((x, 0.035, z), (0.174 + (i % 2) * 0.062, 0.003, 0.010),
                   (WATER if i % 2 else "83abb4"), 0.004)
    star = keep.part("EmissiveStarlight", motion=("MotionA", (0, 0.032, 0)), glow="f4cd78")
    for x, z, r in ((-0.350, -0.105, 0.048), (-0.071, -0.164, 0.040), (0.093, -0.024, 0.069),
                    (0.280, -0.041, 0.036), (0.217, 0.149, 0.047), (-0.155, 0.132, 0.052),
                    (0.020, 0.244, 0.026)):
        silhouette = [(x + cos(i * pi / 4) * r * (0.36 if i % 2 else 1),
                       z + sin(i * pi / 4) * r * (0.36 if i % 2 else 1)) for i in range(8)]
        star.prism(silhouette, (0.036, 0.047 if r >= 0.045 else 0.043), "f4cd78")
    return keep


def moon_ticket(asset_id):
    keep = Keep(asset_id, (0, 0.034, 0.17))
    backing = keep.part("CrescentPunchedTicket")
    # Both edge strips follow the actual crescent cuts. The floor is visible through the opening.
    left_arc = [(0.148, -0.095), (0.112, -0.090), (0.080, -0.068), (0.064, -0.038),
                (0.058, 0), (0.064, 0.038), (0.080, 0.068), (0.112, 0.090), (0.148, 0.095)]
    right_arc = [(0.148, -0.095), (0.133, -0.078), (0.123, -0.059), (0.116, -0.027),
                 (0.112, 0.001), (0.116, 0.027), (0.123, 0.059), (0.133, 0.078), (0.148, 0.095)]
    left = [(-0.25, -0.133), (-0.230, -0.156), (0.148, -0.156)] + left_arc + [
        (0.148, 0.156), (-0.227, 0.156), (-0.25, 0.13), (-0.224, 0.082), (-0.25, 0.048),
        (-0.247, -0.043), (-0.224, -0.084)]
    right = [(0.148, -0.156), (0.23, -0.156), (0.25, -0.133), (0.25, 0.135),
             (0.225, 0.156), (0.148, 0.156)] + list(reversed(right_arc))
    for outline in (left, right):
        backing.prism(outline, (0, 0.028), PAPER)
    printwork = keep.part("RailBorderAndInk")
    for z in (-0.135, 0.133):
        printwork.slab((-0.004, 0.029, z), (0.443, 0.004, 0.014), RED, 0.003)
    for i in range(6):
        printwork.box((0.175, 0.029, -0.115 + i * 0.044), (0.006, 0.004, 0.021), RED)
    for i in range(4):
        printwork.box((-0.089 + i * 0.007, 0.030, 0.095 - i * 0.044),
                      (0.202 - i * 0.022, 0.004, 0.008 if i else 0.018), INK)
    curl = keep.part("TicketLiftedCorner", motion=("MotionA", (-0.192, 0.029, 0.128)))
    curl.prism([(-0.243, 0.137), (-0.216, 0.115), (-0.165, 0.151), (-0.193, 0.155)],
               (0.029, 0.038), IVORY)
    return keep


def cardboard_room(asset_id):
    keep = Keep(asset_id, (0, 0.201, 0.35))
    walls = keep.part("ScoredCartonWithRealWindow")
    walls.slab((0, 0.019, 0), (0.68, 0.038, 0.59), "a68054", 0.013)
    walls.board((0, 0.122, -0.273), (0.67, 0.174, 0.037), "b68450", 0.014)
    walls.board((0, 0.397, -0.273), (0.67, 0.070, 0.037), "b78a58", 0.013)
    for x in (-0.241, 0.241):
        walls.board((x, 0.298, -0.273), (0.186, 0.158, 0.037), "c4925c", 0.007)
    for x in (-0.324, 0.324):
        walls.box((x, 0.136, 0.002), (0.031, 0.210, 0.551), "c09764")
        walls.box((x, 0.232, 0.006), (0.039, 0.018, 0.535), "d3a976")
        for z in (-0.227, 0.218):
            walls.box((x, 0.135, z), (0.040, 0.178, 0.036), "a8784a")
    walls.beam((-0.143, 0.285, -0.246), (0.142, 0.285, -0.246), 0.012, 0.014, WOOD_DARK)
    walls.beam((0, 0.212, -0.246), (0, 0.372, -0.246), 0.013, 0.013, WOOD_DARK)
    walls.slab((0, 0.035, 0.213), (0.664, 0.046, 0.279), "d1a36c", 0.018)
    walls.box((0, 0.057, 0.328), (0.615, 0.010, 0.021), "ad854f")
    room = keep.part("PillowMattressAndPaperRug")
    room.slab((-0.106, 0.069, -0.056), (0.268, 0.065, 0.338), WOOD_DARK, 0.018)
    room.slab((-0.106, 0.108, -0.049), (0.259, 0.037, 0.322), "6a90a1", 0.038)
    room.stack((-0.106, 0.147, -0.159), (0.195, 0.066, 0.087), IVORY)
    room.slab((-0.106, 0.127, 0.019), (0.243, 0.025, 0.187), "91aba6", 0.018)
    for i in range(6):
        room.box((-0.202 + i * 0.038, 0.142, 0.069), (0.015, 0.005, 0.049), BLUE)
    room.slab((0.102, 0.064, 0.077), (0.141, 0.020, 0.181), RED, 0.017)
    room.slab((0.102, 0.075, 0.077), (0.100, 0.005, 0.137), "d19b64", 0.013)
    curtain = keep.part("FoldedPaperCurtain", motion=("MotionA", (0, 0.362, -0.233)))
    for i in range(7):
        x = (i - 3) * 0.037
        curtain.board((x, 0.343 - (i % 2) * 0.008, -0.237 + (i % 2) * 0.011),
                      (0.047, 0.044 + ((i + 1) % 4) * 0.016, 0.012),
                      ("f1ddad" if i % 2 else "e3c899"), 0.011)
    return keep


def rain_board(asset_id):
    keep = Keep(asset_id, (0, 0.380, 0.14))
    supports = keep.part("ChalkboardStand")
    for x in (-0.268, 0.268):
        supports.slab((x, 0.024, 0), (0.124, 0.048, 0.338), WOOD_DARK, 0.023)
        supports.beam((x, 0.043, -0.106), (x * 0.91, 0.461, -0.022), 0.067, 0.050, WOOD)
    frame = keep.part("TiltedSlateAndChalkRainGlyph")
    angle = -0.16
    frame.board((0, 0.455, 0.017), (0.814, 0.457, 0.071), WOOD_LIGHT, 0.031, angle)
    frame.board((0, 0.455, 0.057), (0.744, 0.378, 0.014), "445656", 0.019, angle)
    # Physical strokes were laid out on the slate, with the missing fourth drop below.
    def stroke(points, width=0.013, color=IVORY):
        frame.line([(x * cos(angle) - y * sin(angle) - 0.119,
                     0.467 + x * sin(angle) + y * cos(angle), 0.069)
                    for x, y in points], width, color)
    stroke([(-0.134, 0.108), (0.060, 0.116), (0.139, 0.107)])
    stroke([(-0.106, 0.046), (-0.110, -0.117)])
    stroke([(-0.105, 0.044), (0.118, 0.042), (0.118, -0.115), (0.081, -0.122)])
    stroke([(0.012, 0.101), (0.005, -0.107)])
    for x, y in ((-0.077, 0.011), (0.043, 0.010), (-0.072, -0.049), (0.051, -0.055)):
        stroke([(x, y), (x + 0.033, y - 0.022)], 0.011, "c2d0c2")
    frame.slab((0.081, 0.204, 0.064), (0.416, 0.030, 0.098), WOOD, 0.016)
    frame.box((0.157, 0.231, 0.092), (0.063, 0.020, 0.018), IVORY)
    keep.anchor("SignAnchor", (0.166, 0.408, 0.083))
    drops = keep.part("DiagonalRaindrops", motion=("MotionA", (0.23, 0.379, 0.099)))
    for i, (x, y, z) in enumerate(((0.193, 0.339, 0.109), (0.280, 0.306, 0.130),
                                   (0.347, 0.226, 0.166), (0.208, 0.157, 0.207))):
        drops.beam((x, y, z), (x + 0.039, y - 0.082, z + 0.027),
                   0.016 - (i % 2) * 0.003, 0.020, (BLUE if i % 2 else WATER))
    return keep


def schoolbell(asset_id):
    keep = Keep(asset_id, (0, 0.296, 0.18))
    bell = keep.part("HollowHammeredBrass")
    bell.profile((0, 0, 0), [
        (0.254, 0.019, WOOD_DARK), (0.242, 0.067, "775b3d"), (0.140, 0.071, "8c6d3d"),
        (0.062, 0.105, "a8814d"), (0.009, 0.142, "987442"), (0.000, 0.152, "947046"),
        (0.016, 0.169, BRASS), (0.040, 0.165, "e0b65d"), (0.066, 0.142, "b8914b"),
        (0.144, 0.105, BRASS), (0.235, 0.093, "d1a251"), (0.282, 0.072, BRASS),
        (0.305, 0.027, WOOD_DARK),
    ], 16)
    for i in range(12):
        a = 2 * pi * i / 12
        bell.slab((cos(a) * 0.105, 0.133, sin(a) * 0.105), (0.015, 0.012, 0.018), "d5ad62", 0.003)
    grip = keep.part("WoodLoopWithCopperPins")
    grip.line([(-0.041, 0.302, 0), (-0.063, 0.364, 0), (-0.041, 0.414, 0),
               (0.040, 0.414, 0), (0.063, 0.364, 0), (0.041, 0.303, 0)], 0.031, WOOD_DARK)
    for x in (-0.039, 0.039):
        grip.board((x, 0.338, 0.016), (0.013, 0.015, 0.005), BRASS, 0.004)
    clapper = keep.part("ClapperAndPull", motion=("MotionA", (0, 0.242, 0)))
    clapper.beam((0, 0.243, 0), (0, 0.095, 0.035), 0.017, 0.017, WOOD_DARK)
    clapper.stack((0, 0.085, 0.036), (0.065, 0.056, 0.063), "976938")
    # Two outer ribbons make the ringing visible above the lip.
    tags = keep.part("RibbonOnGrip", motion=("MotionB", (0.044, 0.377, 0.006)))
    tags.line([(0.045, 0.389, 0.026), (0.093, 0.347, 0.040), (0.073, 0.309, 0.069)], 0.023, RED)
    return keep


def side_gate(asset_id):
    keep = Keep(asset_id, (0, 2.169, 0.18))
    frame = keep.part("RebatedDoorFrame")
    for x in (-0.821, 0.821):
        frame.slab((x, 0.064, 0), (0.178, 0.128, 0.287), "7b7561", 0.027)
        frame.box((x, 1.105, 0), (0.171, 2.013, 0.218), WOOD_LIGHT)
        frame.box((x, 1.096, 0.096), (0.143, 1.968, 0.036), WOOD)
        frame.box((x - (0.071 if x > 0 else -0.071), 1.119, -0.045), (0.025, 1.984, 0.081), WOOD_DARK)
        for i in range(9):
            frame.box((x + (((i * 3) % 7) - 3) * 0.013, 0.29 + i * 0.201, 0.116),
                      (0.004, 0.127 + (i % 3) * 0.039, 0.005), WOOD_DARK)
        frame.box((x, 2.123, 0.105), (0.138, 0.082, 0.052), RED)
    frame.board((0, 2.207, 0), (1.82, 0.251, 0.256), WOOD, 0.022)
    frame.board((0, 2.292, 0.128), (1.80, 0.116, 0.028), WOOD_DARK, 0.016)
    frame.board((0, 2.201, 0.132), (1.76, 0.097, 0.022), WOOD_LIGHT, 0.015)
    frame.box((0, 2.129, 0.090), (1.61, 0.040, 0.131), "944c3b")
    plank_grain(frame, (0, 2.201, 0.147), 1.57, 15, "996144", plane="vertical")
    iron = keep.part("IronworkAndWoodenPegs")
    for x in (-0.814, 0.814):
        for y in (0.334, 1.697, 2.202):
            iron.board((x, y, 0.137), (0.087, 0.143 if y < 2.0 else 0.061, 0.028), INK, 0.018)
            iron.board((x, y + 0.025, 0.155), (0.023, 0.025, 0.010), BRASS, 0.005)
    iron.beam((0.816, 1.229, 0.138), (0.824, 1.186, 0.201), 0.020, 0.019, INK)
    cup_pivot = ("MotionA", (0.819, 1.191, 0.185))
    cord = keep.part("SuspensionCord", motion=cup_pivot)
    cord.line([(0.819, 1.191, 0.185), (0.772, 1.139, 0.197), (0.724, 1.066, 0.204),
               (0.726, 1.046, 0.194), (0.729, 1.034, 0.211), (0.730, 1.050, 0.225),
               (0.727, 1.068, 0.211)], 0.011, PAPER)
    cord.board((0.726, 1.066, 0.209), (0.019, 0.019, 0.023), IVORY, 0.005)
    mug = keep.part("DanglingEnamelMug", motion=cup_pivot)
    mug.profile((0.819, 0.924, 0.194), [
        (0, 0.058, BLUE), (0.012, 0.066, IVORY), (0.122, 0.070, IVORY),
        (0.139, 0.073, BLUE), (0.145, 0.070, BLUE), (0.142, 0.060, IVORY),
        (0.026, 0.054, "e5cda6"),
    ], 12)
    handle = keep.part("EnamelHandle", motion=cup_pivot)
    handle.line([(0.765, 1.041, 0.209), (0.725, 1.053, 0.209), (0.707, 1.027, 0.209),
              (0.717, 0.975, 0.209), (0.767, 0.963, 0.209)], 0.018, BLUE)
    mug.box((0.819, 0.983, 0.259), (0.044, 0.029, 0.008), RED)
    return keep


RETURN_VISIT = (cinema_shadow, star_puddle, moon_ticket, cardboard_room, rain_board, schoolbell, side_gate)
