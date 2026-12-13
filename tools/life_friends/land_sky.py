"""Original bowl-centred cloud whale and the village dog."""

from mathutils.bvhtree import BVHTree

from blocks import material
from geometry import Asset, FACET


def whale():
    asset = Asset("WhaleAsset", (2.15, 0.20, -1.39))
    body = asset.part()
    body.cross_body((
        (0.93, -0.119, -1.38, 0.31, 0.45),
        (1.08, -0.018, -1.39, 0.58, 0.61),
        (1.32, 0.052, -1.39, 0.75, 0.74),
        (1.66, 0.098, -1.39, 0.831, 0.806),
        (2.20, 0.122, -1.39, 0.866, 0.854),
        (2.60, 0.131, -1.39, 0.817, 0.804),
        (2.93, 0.143, -1.39, 0.711, 0.699),
        (3.20, 0.173, -1.39, 0.579, 0.588),
        (3.48, 0.188, -1.39, 0.437, 0.453),
        (3.73, 0.208, -1.39, 0.329, 0.327),
        (4.00, 0.239, -1.39, 0.201, 0.244),
        (4.22, 0.273, -1.39, 0.132, 0.19),
    ), ("347f86", "307a84", "3f9197", "52a0a3", "dfd3ad", "f0dfa9", "e9ce95",
         "e4ce99", "ebd9a6", "d7d0ac", "4d9599", "3b8792", "337e88", "377e86"))
    shell = body.build("CarvedBody", asset.root)
    _throat_pleats(asset, shell.data)
    body = asset.part()
    # Wide lip and incisures physically meet the feeding point; the belly is clear of the bowl.
    body.form((1.035, -0.335, -1.374), (0.242, 0.10, 0.559), "3a5552", FACET)
    body.form((1.03, -0.389, -1.374), (0.239, 0.065, 0.55), "f5e6b7", FACET)
    body.form((1.056, -0.261, -1.38), (0.225, 0.076, 0.581), "71a9a3", FACET)
    for side in (-1, 1):
        z = -1.39 + side * 0.742
        for i, (x, y, w) in enumerate(((1.27, -0.30, 0.20), (1.46, -0.29, 0.19),
                                        (1.59, -0.265, 0.096), (1.65, -0.221, 0.067))):
            center_z = z + side * (-0.042 + i * 0.033)
            body.box((x, y, center_z), (w, 0.045, 0.061), "2a5257", 0.1 + i * 0.13)
        body.box((1.41, -0.063, z + side * 0.02), (0.20, 0.065, 0.038), "e4a68d", -0.10)
        for x, y, depth, w in ((1.34, 0.43, 0.725, 0.092), (1.51, 0.56, 0.735, 0.121),
                               (1.72, 0.66, 0.719, 0.157), (1.92, 0.51, 0.815, 0.094),
                               (2.09, 0.67, 0.731, 0.108), (2.30, 0.48, 0.860, 0.137),
                               (2.50, 0.56, 0.812, 0.111), (2.73, 0.45, 0.765, 0.153),
                               (2.86, 0.52, 0.714, 0.081), (3.15, 0.39, 0.607, 0.130),
                               (3.42, 0.37, 0.470, 0.074)):
            body.box((x, y, -1.39 + side * depth), (w, 0.035, 0.026), "71b3ab")
    body.build("LipAndSpeckles", asset.root)

    crown = asset.part()
    crown.form((2.77, 0.915, -1.60), (0.39, 0.22, 0.239), "236c77", FACET)
    crown.form((2.89, 1.04, -1.617), (0.232, 0.151, 0.171), "297985", FACET)
    crown.box((2.92, 1.118, -1.616), (0.124, 0.039, 0.095), "549999")
    # Brass-trimmed bib and linked rope can guide a serving to the existing bowl.
    for side in (-1, 1):
        anchor_z = -1.39 + side * 0.685
        crown.beam((1.46, -0.03, anchor_z), (1.20, -0.38, -1.39 + side * 0.43),
                   0.052, 0.054, "c38d4a")
        crown.form((1.36, -0.192, -1.39 + side * 0.594), (0.109, 0.120, 0.079), "e0b569", FACET)
        crown.beam((1.19, -0.40, -1.39 + side * 0.43), (0.89, -0.45, -1.39 + side * 0.25),
                   0.049, 0.048, "e4ba75")
    channel = asset.part()
    channel.beam((1.03, -0.433, -1.266), (0.60, -0.505, -0.956), 0.245, 0.037, "bd9a69")
    for dz in (-0.125, 0.125):
        channel.beam((1.03, -0.407, -1.266 + dz), (0.60, -0.48, -0.956 + dz),
                     0.042, 0.046, "d0ad73")
    crown.build("DorsalFinAndCord", asset.root)
    channel.build("FeedChute", asset.root)
    asset.group("Mouth", (1.04, -0.34, -1.30))

    for side, label in ((-1, "Far"), (1, "Near")):
        eye = asset.part()
        eye.form((0, 0, 0), (0.214, 0.235, 0.059), "2e4849", FACET)
        eye.box((-0.026, 0.042, side * 0.034), (0.065, 0.059, 0.019), "fcf2c9")
        eye.box((0.046, -0.047, side * 0.032), (0.033, 0.033, 0.017), "bde2d8")
        eye.build("WhaleEyePaint" + label,
                  asset.group("Eye" + label, (1.57, 0.173, -1.39 + side * 0.799)))

        fin = asset.part()
        fin.form((0.196, -0.096, side * 0.158), (0.594, 0.221, 0.315), "317982")
        fin.form((0.396, -0.193, side * 0.334), (0.539, 0.169, 0.317), "429299")
        fin.form((0.574, -0.254, side * 0.406), (0.369, 0.113, 0.259), "519ea2", FACET)
        fin.form((0.667, -0.299, side * 0.463), (0.252, 0.078, 0.156), "6fb1ad", FACET)
        fin.build("FlipperPaint" + label,
                  asset.group("Flipper" + label, (2.01, -0.099, -1.39 + side * 0.793)))

    tail = asset.part()
    tail.form((0.149, 0.044, 0), (0.489, 0.273, 0.470), "34848c")
    for side in (-1, 1):
        for x, y, z, width, depth, color in (
            (0.32, 0.086, 0.247, 0.541, 0.537, "348d96"),
            (0.427, 0.150, 0.506, 0.514, 0.477, "39979d"),
            (0.511, 0.210, 0.724, 0.418, 0.362, "4da5a8"),
            (0.545, 0.254, 0.886, 0.291, 0.209, "6ab6b1"),
        ):
            tail.form((x, y, side * z), (width, 0.168, depth), color, FACET)
    tail.build("FlukePaint", asset.group("Tail", (4.10, 0.265, -1.39)))

    spray = asset.part(material("Tinted spray", alpha=0.82))
    spray.form((0, 0.19, 0), (0.125, 0.40, 0.113), "86cac4")
    for side in (-1, 1):
        spray.beam((0, 0.30, 0), (side * 0.19, 0.54, 0.005), 0.091, 0.088, "a1ddd2")
        spray.beam((side * 0.16, 0.53, 0.006), (side * 0.29, 0.48, 0.004), 0.074, 0.063, "b4ece0")
        spray.beam((side * 0.27, 0.49, 0.004), (side * 0.38, 0.34, 0.041), 0.047, 0.059, "b4e7df")
        spray.form((side * 0.44, 0.24, 0.066), (0.069, 0.106, 0.070), "d0f6e8", FACET)
        spray.form((side * 0.49, 0.06, 0.092), (0.049, 0.062, 0.047), "d7f8ef", FACET)
    spray.beam((0, 0.32, 0), (0.13, 0.56, -0.215), 0.052, 0.046, "c2e9e0")
    spray.form((0.15, 0.62, -0.25), (0.071, 0.098, 0.069), "d7f8ef", FACET)
    spray.build("SprayPaint", asset.group("Fountain", (1.92, 0.949, -1.387)))

    stars = asset.part()
    for point, size in (((0.59, 0.12, -0.975), 0.123), ((0.67, 0.408, -1.061), 0.086),
                        ((1.11, 0.49, -0.677), 0.094), ((1.66, 0.84, -0.627), 0.095),
                        ((3.03, 0.94, -0.759), 0.087), ((3.26, 0.80, -0.68), 0.052)):
        stars.star(point, size, "e6b66b")
    stars.build("DappledGoldStars", asset.group("Stars"))
    return asset


def _throat_pleats(asset, shell):
    """Drape each sculpted pleat over the triangulated body on both sides."""
    shell.calc_loop_triangles()
    surface = BVHTree.FromPolygons(
        [vertex.co for vertex in shell.vertices],
        [triangle.vertices for triangle in shell.loop_triangles],
        all_triangles=True,
    )
    relief = asset.part()
    profile = ((-0.025, -0.340, 0.018), (0.015, -0.415, 0.034),
               (0.080, -0.530, 0.036), (0.128, -0.615, 0.029),
               (0.148, -0.651, 0.014))
    colours = ("a4805d", "b78d63", "bf996d", "c4a477")

    def edge_at(x, y, side, depth):
        hit, _, _, _ = surface.ray_cast((x, 1.39 - 2.0 * side, y), (0, side, 0))
        if hit is None:
            raise ValueError(f"Whale throat pleat has no shell at x={x:.3f}, y={y:.3f}")
        return (x, y, -hit.y + side * depth)

    for side in (-1, 1):
        for i in range(6):
            x = 1.30 + i * 0.122
            for row, ((a, y_a, w_a), (b, y_b, w_b)) in enumerate(zip(profile, profile[1:])):
                for step in range(8):
                    quad = []
                    for fraction, width_sign in ((step / 8, -1), (step / 8, 1),
                                                 ((step + 1) / 8, 1), ((step + 1) / 8, -1)):
                        y = y_a + (y_b - y_a) * fraction
                        offset = a + (b - a) * fraction
                        width = w_a + (w_b - w_a) * fraction
                        quad.append(edge_at(x + offset + width_sign * width / 2, y, side, 0.009))
                    # The narrow relief above the shell avoids coplanar flicker.
                    if side > 0:
                        quad.reverse()
                    relief._add(quad, [(0, 1, 2, 3)], colours[row], [1.0])
    relief.build("ThroatPleats", asset.root)


def dog():
    asset = Asset("DogAsset", (0, 0.58, 0))
    coat = asset.part()
    coat.form((0, 0.622, 0.040), (0.529, 0.494, 1.183), "d59a4d")
    coat.form((0, 0.760, 0.088), (0.475, 0.253, 0.931), "bc7e3a")
    coat.form((0, 0.615, -0.34), (0.463, 0.53, 0.45), "dfaa59")
    coat.form((0, 0.510, -0.384), (0.358, 0.388, 0.415), "ead4a0")
    for side in (-1, 1):
        for y, z, w, tint in ((0.70, 0.12, 0.43, "b77b3f"), (0.659, 0.09, 0.41, "c48a41"),
                              (0.617, 0.18, 0.22, "cf9249"), (0.576, 0.25, 0.17, "d19951")):
            coat.box((side * 0.244, y, z), (0.042, 0.039, w), tint)
    coat.build("GoldenSaddleAndChest", asset.root)

    collar = asset.part()
    collar.form((0, 0.779, -0.437), (0.494, 0.126, 0.495), "a74a3d", FACET)
    collar.box((0, 0.763, -0.698), (0.261, 0.055, 0.046), "bf6254")
    collar.box((0, 0.709, -0.702), (0.087, 0.074, 0.030), "845d3b")
    collar.form((0, 0.656, -0.722), (0.118, 0.104, 0.048), "d6a150", FACET)
    collar.box((-0.026, 0.673, -0.750), (0.023, 0.023, 0.011), "f2c979")
    collar.box((0.003, 0.639, -0.748), (0.047, 0.019, 0.012), "684f33")
    collar.build("RedCollarAndCopperTag", asset.root)

    head = asset.group("Head", (0, 0.89, -0.505))
    mask = asset.part()
    mask.form((0, 0.066, -0.014), (0.488, 0.414, 0.468), "dca14d")
    mask.form((0, 0.166, -0.049), (0.423, 0.213, 0.403), "e6b564", FACET)
    mask.form((0, -0.093, -0.178), (0.414, 0.247, 0.312), "f0d5aa", FACET)
    mask.form((0, -0.144, -0.241), (0.351, 0.132, 0.27), "f4ddb6", FACET)
    mask.form((0, -0.104, -0.342), (0.157, 0.095, 0.091), "453c30", FACET)
    mask.box((-0.025, -0.077, -0.390), (0.042, 0.022, 0.010), "827366")
    mask.box((0, -0.156, -0.364), (0.030, 0.098, 0.023), "5b4837")
    mask.box((0, -0.198, -0.344), (0.235, 0.040, 0.041), "5b4837")
    for side in (-1, 1):
        mask.box((side * 0.132, -0.184, -0.321), (0.044, 0.032, 0.031), "5b4837", -side * 0.32)
        for x, y, z in ((0.11, -0.125, -0.365), (0.158, -0.107, -0.333), (0.142, -0.146, -0.341)):
            mask.box((side * x, y, z), (0.018, 0.016, 0.010), "bb9e76")
        mask.box((side * 0.135, 0.127, -0.248), (0.115, 0.031, 0.026), "936438", side * 0.20)
        mask.box((side * 0.144, 0.152, -0.239), (0.059, 0.019, 0.019), "f3cb7e", side * 0.20)
    mask.build("DogFace", head)
    asset.group("Mouth", (0, -0.21, -0.345), head)

    eyes = asset.part()
    for side in (-1, 1):
        x = side * 0.129
        eyes.form((x, 0, 0), (0.111, 0.098, 0.028), "4e4536", FACET)
        eyes.box((x - side * 0.024, 0.012, -0.017), (0.045, 0.048, 0.012), "f2d6a9")
        eyes.box((x - side * 0.029, 0.023, -0.026), (0.022, 0.025, 0.011), "fff4d4")
        eyes.box((x + side * 0.011, -0.010, -0.024), (0.043, 0.061, 0.016), "3f392b")
    eyes.build("EyePaint", asset.group("DogEyes", (0, 0.047, -0.246), head))

    for side, label in ((-1, "Left"), (1, "Right")):
        ear = asset.group("Ear" + label, (side * 0.170, 0.196, 0.071), head)
        outer = asset.part()
        for x, y, w, color in ((0.014, 0.027, 0.207, "bb7d3e"), (0.039, 0.083, 0.169, "cb8d43"),
                                (0.060, 0.136, 0.122, "db9b4a"), (0.069, 0.171, 0.070, "e7aa60")):
            outer.box((side * x, y, 0), (w, 0.065, 0.169 - y * 0.28), color)
        outer.box((side * 0.039, 0.086, -0.079), (0.101, 0.082, 0.021), "a36b41")
        outer.box((side * 0.064, 0.136, -0.071), (0.045, 0.034, 0.021), "d19572")
        outer.build("EarFur" + label, ear)

        for position, z in (("Front", -0.321), ("Hind", 0.357)):
            leg = asset.group("Leg" + position + label, (side * 0.164, 0.493, z))
            fur = asset.part()
            if position == "Front":
                fur.form((0, -0.158, 0.006), (0.193, 0.337, 0.197), "cc9248")
                fur.form((0, -0.315, -0.009), (0.163, 0.216, 0.162), "dca459", FACET)
            else:
                fur.form((side * 0.008, -0.114, 0.039), (0.245, 0.347, 0.326), "c58945")
                fur.form((0, -0.318, 0.024), (0.148, 0.216, 0.174), "d3a05a", FACET)
            fur.form((0, -0.428, -0.027), (0.191, 0.13, 0.233), "e7c18a", FACET)
            fur.box((0, -0.483, -0.028), (0.148, 0.017, 0.159), "8e6747")
            for toe in (-1, 0, 1):
                fur.box((toe * 0.049, -0.452, -0.139), (0.040, 0.043, 0.021), "edce9d")
            fur.build("Paw" + position + label, leg)

    curl = asset.part()
    for x, y, z, size, color in (
        (0.0, 0.018, 0.076, (0.20, 0.183, 0.24), "bf803c"),
        (0.022, 0.081, 0.187, (0.204, 0.206, 0.212), "c78d47"),
        (0.048, 0.200, 0.250, (0.209, 0.223, 0.210), "ce974f"),
        (0.086, 0.301, 0.219, (0.211, 0.204, 0.210), "dcaa60"),
        (0.111, 0.351, 0.114, (0.205, 0.156, 0.193), "e2b978"),
        (0.121, 0.313, 0.026, (0.163, 0.166, 0.158), "e8c68d"),
    ):
        curl.form((x, y, z), size, color, FACET)
    curl.build("CurlFur", asset.group("DogTail", (0, 0.594, 0.474)))
    return asset
