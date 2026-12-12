"""Bake the P1 ledger and terrain channels from the archived v2.4 design (openpyxl, Pillow)."""

import argparse
import json
from pathlib import Path

from openpyxl import load_workbook
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
BOOK = ROOT / "doc/design/wu-village-v2.4/吴家村_建筑与游线台账_v2.4.xlsx"
WORLD = ROOT / "像素/wu_village/world"
OUT = WORLD / "old_hamlet.json"
MASK = WORLD / "landscape/p1_paths.png"
JAMB_INSET = 1.4  # 1.8 m opening plus two 0.5 m structural margins.

# Section 02 of the supplied PDF uses (420,468) pt as (0,0) and 24/7 pt per
# metre. Read the street centre lines on its 1 m grid, not the map key or
# proposed post-rain vine bridge. These are local streets, not C-1 mileage.
AVENUES = [
    [(0, 0), (0, -5), (0, -24), (-6, -42), (-6, -75), (0, -83), (0, -96), (4, -131)],
    [(0, 0), (-9, 0), (-14, -9), (-25, -9), (-47, -3), (-65, 0), (-96, 0), (-132, -8)],
    [(0, 0), (16, 0), (26, -4), (42, -4), (62, 0), (96, 0), (127, 11)],
    [(0, 0), (1, 6), (1, 21), (-5, 28), (-5, 49), (0, 65), (0, 96), (-12, 125)],
]
LANES = [
    [(-35, -22), (-30, -21), (-14, -9), (-4, -4), (0, -5), (4, -4), (26, -4),
     (23, -12), (32, -18), (35, -16)],
    [(0, 0), (6, 4), (7, 5), (12, 8), (14, 10), (27, 7), (68, 17), (96, 0), (70, -37)],
    [(7, 5), (1, 6), (-5, 5), (-12, 12), (-16, 9), (1, 6)],
    [(-30, -21), (-31, -24), (-35, -22), (-43, -33), (-45, -63), (-77, -78),
     (-67, -31), (-35, -22)],
    [(-45, -63), (-6, -58), (39, -66), (70, -37), (76, -78)],
    [(-43, -33), (-6, -58)], [(39, -66), (32, -18)], [(68, 17), (82, 72)],
    [(26, -4), (27, 7)], [(-68, 18), (-57, 28), (-42, 48), (-30, 42), (-26, 38),
     (-19, 29)], [(-57, 28), (-20, 21), (-12, 12), (-68, 18)],
    [(-26, 38), (-24, 41), (-13, 43), (-8, 39), (-5, 34), (9, 34), (22, 41),
     (36, 45), (48, 52), (55, 58), (58, 48), (68, 17)],
    [(55, 58), (82, 72)], [(48, 52), (46, 69), (38, 83)],
    [(14, 10), (20, 23), (29, 36), (48, 52)],
    [(-77, -78), (-116, -99)], [(76, -78), (106, -112)], [(82, 72), (111, 112)],
    [(-66, 78), (-93, 113)],
]
TRAILS = [
    [(6, 4), (8, 3), (12, 8)], [(-14, -9), (-16, 9), (-20, 21), (-16, 27), (-19, 29)],
    [(-67, -31), (-96, 0), (-68, 18), (-78, 54), (-66, 78), (-34, 83), (0, 96),
     (38, 83), (82, 72), (96, 0), (76, -78), (39, -66), (0, -96)],
    [(23, -12), (16, -15), (4, -4)],
    [(70, -37), (55, -28), (48, -23), (47, -15), (38, -15), (35, -16)],
    [(-42, 48), (-53, 45), (-65, 48), (-78, 54)],
]
POND = [(-36, 43), (-27, 43), (-17, 47), (-13, 53), (-14, 62), (-22, 69),
        (-34, 72), (-44, 69), (-52, 64), (-53, 56), (-42, 55), (-37, 49)]


def address(row):
    key, name, district, _, _, access, _, _, x, z, w, d, h, dx, dz, rx, rz, _, _ = row
    if district != "老槐庄" or max(abs(x) + w / 2, abs(z) + d / 2) > 112:
        raise ValueError(f"Outside P1: {key}")
    # Slide the opening along the same facade while keeping both ledger points.
    on_x = abs(dx - x) == w / 2
    on_z = abs(dz - z) == d / 2
    if not (on_x or on_z):
        raise ValueError(f"Porch is off the perimeter: {key}")
    ex, ez = dx, dz
    if on_x and (not on_z or abs(rx - dx) > abs(rz - dz)):
        face = "E" if dx > x else "W"
        ez = min(max(dz, z - d / 2 + JAMB_INSET), z + d / 2 - JAMB_INSET)
    else:
        face = "S" if dz > z else "N"
        ex = min(max(dx, x - w / 2 + JAMB_INSET), x + w / 2 - JAMB_INSET)
    return dict(id=key, name=name, planned_access=access, x=x, z=z, w=w, d=d, h=h,
                face=face, door_x=dx, door_z=dz, entry_x=ex, entry_z=ez, road_x=rx, road_z=rz)


def surface(rows):
    # Non-colour channels: red = paved paths, green = stone slabs, blue = water.
    road, flags, water = [Image.new("L", (1024, 1024)) for _ in range(3)]

    def point(x, z):
        return round(512 + 4*x), round(512 + 4*z)

    def draw_lines(image, paths, width):
        canvas = ImageDraw.Draw(image)
        for path in paths:
            canvas.line([point(*p) for p in path], 255, round(width*4), joint="curve")
            for x, z in path:
                canvas.ellipse((point(x-width/2, z-width/2), point(x+width/2, z+width/2)), 255)

    draw_lines(road, AVENUES, 5)
    draw_lines(flags, AVENUES, 3)
    draw_lines(road, LANES, 3.4)
    draw_lines(road, TRAILS, 2.3)
    draw_lines(road, [[(-3, -6), (-1, -13), (0, -25)]], 4.5)
    ImageDraw.Draw(road).ellipse((point(-8, -7), point(9, 8)), 255)
    ImageDraw.Draw(flags).ellipse((point(-6, -4), point(6, 5)), 255)
    draw_lines(road, [[(7, 4), (15, 9), (20, 12)]], 7)
    ImageDraw.Draw(water).polygon([point(*p) for p in POND], 255)
    draw_lines(water, [[(-116, 50), (-90, 43), (-79, 39), (-72, 44), (-66, 61), (-50, 61)]], 5)
    draw_lines(water, [[(-50, 61), (-26, 62), (-12, 58), (-2, 50), (2, 44), (9, 24)]], 2)
    branches = []
    for row in rows:
        x, z, w, d = [row[key] for key in ("x", "z", "w", "d")]
        ImageDraw.Draw(road).rectangle((point(x-w/2-1, z-d/2-1), point(x+w/2+1, z+d/2+1)), 255)
        branches.append([(row["entry_x"], row["entry_z"]), (row["road_x"], row["road_z"])])
    draw_lines(road, branches, 2.5)
    draw_lines(flags, branches, 1.8)
    return Image.merge("RGB", [layer.filter(ImageFilter.GaussianBlur(1.4)) for layer in (road, flags, water)])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Fail on stale content, without writing")
    args = parser.parse_args()
    book = load_workbook(BOOK, data_only=True, read_only=True)
    rows = book["216栋建筑"].iter_rows(min_row=4, values_only=True)
    records = [address(row) for row in rows if row[4] == "P1"]
    book.close()
    if [r["id"] for r in records] != [f"B{n:03}" for n in range(1, 57)]:
        raise ValueError("Expected B001 to B056 in P1")
    payload = json.dumps({"buildings": records}, ensure_ascii=False, indent=2) + "\n"
    channels = surface(records)
    if args.check:
        if OUT.read_text(encoding="utf8") != payload or Image.open(MASK).tobytes() != channels.tobytes():
            raise SystemExit("Stale P1 data or surface mask")
    else:
        OUT.write_text(payload, encoding="utf8", newline="\n")
        channels.save(MASK)
    print(f"Verified {len(records)} P1 footprints, road references and terrain")


if __name__ == "__main__":
    main()
