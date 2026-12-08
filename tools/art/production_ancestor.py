"""Build the silver-haired Wu elder in the same 25 mm voxels as the village cast."""
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from production_civic import Part, export_actor, leg


def elder_head():
    p = Part("Head", (0, 0, 51))
    # A receding hairline, hollow temples, thick brows and a combed split beard.
    for x, d, z, top, color in [(5, 5, 51, 54, "ad785f"), (7, 6, 54, 58, "be866a"),
                                  (8, 7, 57, 63, "cf987a"), (7, 6, 63, 66, "d5a485"),
                                  (6, 5, 66, 68, "d6ab8d")]:
        p.chamfered(-x, x, -d, d, z, top, 2, color)
    p.chamfered(-6, 6, -6, 4, 66, 68, 2, "c7c0b4")
    p.chamfered(-4, 5, -5, 2, 68, 69, 1, "dfd6c5")
    p.box(-6, 6, -7, -3, 56, 65, "96958f")
    p.box(-1, 1, 7, 9, 56, 60, "c38c6f")
    p.box(-2, 2, 7, 9, 56, 57, "ac745f")
    for side in (-1, 1):
        m = lambda *bounds: p.mirrored(side, *bounds)
        m(7, 9, -1, 3, 55, 60, "c48c72")
        m(8, 9, 0, 2, 56, 59, "ad7965")
        m(6, 8, -4, 3, 60, 65, "b7b1a6")
        m(6, 7, 0, 3, 61, 66, "e0d5c3")
        m(6, 8, -2, 2, 58, 61, "cecab9")
        m(2, 6, 6, 8, 60, 61, "968e80")
        m(2, 5, 7, 8, 61, 62, "ddd4bd")
        m(2, 5, 6, 8, 58, 59, "6d594e")
        m(3, 4, 7, 8, 58, 59, "3d3634")
        m(4, 6, 6, 7, 57, 58, "b47d66")
        m(5, 7, 5, 6, 55, 56, "ae7d64")
        m(1, 5, 6, 8, 54, 55, "ccc4b2")
        m(1, 3, 7, 8, 55, 56, "e2d8bf")
        m(2, 5, 5, 7, 52, 54, "c0baaa")
        m(1, 4, 5, 7, 50, 52, "b2afa3")
        m(1, 3, 5, 7, 49, 51, "d0c8b7")
    p.box(-2, 2, 6, 7, 53, 54, "8d6657")
    p.box(-2, 2, 6, 8, 51, 53, "d8cdb7")
    return p


def elder_robe():
    p = Part("Torso")
    for z, top, width, depth, color in [(17, 26, 9, 6, "454d59"), (25, 32, 9, 6, "4e5864"),
                                         (32, 44, 8, 6, "566270"), (43, 48, 9, 6, "5d6977"),
                                         (47, 50, 7, 5, "6d7780")]:
        p.chamfered(-width, width, -depth, depth, z, top, 2, color)
    p.box(-3, 3, -2, 3, 48, 54, "b48268")
    p.box(-3, 3, 3, 5, 49, 51, "b5b3a4")
    for offset in range(5):
        p.box(offset-1, offset+1, 5, 7, 48-offset, 50-offset, "87939a")
    p.box(3, 4, 5, 7, 28, 44, "404d59")
    for z in (31, 36, 41, 45):
        p.box(2, 6, 6, 7, z, z+1, "9a9380")
        p.box(5, 6, 7, 8, z, z+1, "b9a47c")
    for side in (-1, 1):
        p.mirrored(side, 6, 8, 4, 6, 19, 31, "414c59")
        p.mirrored(side, 4, 5, 5, 6, 20, 29, "65707b")
    p.box(-7, 7, -6, -5, 42, 44, "687581")
    return p


def elder_arm(side, label):
    p = Part("Arm" + label, (10*side, 0, 46))
    for x0, x1, d0, d1, z, top, color in [
            (9, 14, -3, 4, 39, 47, "596775"), (10, 15, -3, 4, 34, 41, "54606e"),
            (10, 15, -2, 5, 30, 36, "4c5968"), (10, 15, -2, 5, 29, 31, "92999a"),
            (11, 14, -1, 4, 25, 29, "b78368"), (11, 15, 1, 4, 26, 28, "cea084")]:
        p.mirrored(side, x0, x1, d0, d1, z, top, color)
    if side == 1:
        p.box(12, 14, 3, 5, 0, 28, "75604f")
        p.box(11, 15, 2, 6, 27, 29, "aa8b62")
        p.box(12, 14, 3, 5, 0, 2, "484746")
    return p


if __name__ == "__main__":
    repo = Path(__file__).resolve().parents[2]
    parts = [elder_robe(), elder_head()]
    for side, label in ((-1, "Left"), (1, "Right")):
        parts.extend((elder_arm(side, label), leg(False, side, label)))
    export_actor("char_ancestor", parts, repo / "像素/wu_village/production/models", repo / "tools/art/source")
