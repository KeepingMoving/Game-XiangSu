"""Regenerate the Wu Village review HUD sprites with Pillow. Artwork is drawn on a 20 px grid."""
from pathlib import Path

from PIL import Image, ImageDraw


HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "像素/wu_village/art_review/ui"
INK, SHADOW, IVORY, GOLD = "#34251f", "#765439", "#f5e4bb", "#e7b64c"
BLUE, LEAF, RED = "#7295a5", "#74824f", "#ac5141"


def frames():
    source = Image.open(HERE / "street_hud.source.png").convert("RGBA")
    opaque = source.getchannel("A").point(lambda value: 255 if value >= 160 else 0)
    paper = source.crop(opaque.getbbox()).resize((176, 49), Image.Resampling.BOX)
    # Snap edge coverage to the pixel grid. Preserve the approved frame, including
    # its lower bevel, weak paper grain and double stair-stepped corner.
    for y in range(paper.height):
        for x in range(paper.width):
            r, g, b, a = paper.getpixel((x, y))
            paper.putpixel((x, y), (r, g, b, 255) if a >= 128 else (0, 0, 0, 0))
    paper.save(OUT / "paper_frame.png")
    for filename, fill, rim, shine in [
        ("dark_frame", (49, 37, 29, 232), (117, 91, 62, 255), (163, 134, 94, 255)),
        ("wanted_frame", (101, 51, 42, 239), (140, 86, 57, 255), (190, 139, 85, 255)),
    ]:
        result = paper.copy()
        for y in range(result.height):
            for x in range(result.width):
                r, g, b, a = paper.getpixel((x, y))
                if a == 0:
                    continue
                if r < 130:
                    color = (46, 34, 27, 255)
                elif b < 170:
                    color = rim
                elif r > 247 and b > 226:
                    color = shine
                else:
                    color = fill
                result.putpixel((x, y), color)
        result.save(OUT / (filename + ".png"))


def icon_atlas():
    atlas = Image.new("RGBA", (160, 80))
    names = ["star", "star_empty", "cash", "clock", "goal", "receipt", "paper", "ticket",
             "cane", "sausage", "drink", "interact", "jump", "sprint", "guide", "pause",
             "director", "shop", "station", "tree", "dog", "arrow", "water", "check", "hall"]
    for i, name in enumerate(names):
        sprite = Image.new("RGBA", (20, 20))
        d = ImageDraw.Draw(sprite)

        def poly(points, fill, outline=INK):
            d.polygon(points, fill=fill, outline=outline)

        def rect(box, fill, outline=None):
            d.rectangle(box, fill=fill, outline=outline)

        def line(points, fill, width=1):
            d.line(points, fill=fill, width=width)

        if name in ("star", "star_empty"):
            poly([(9,1),(11,1),(13,7),(19,7),(19,9),(14,12),(15,18),(13,18),
                  (10,15),(6,18),(4,18),(5,12),(1,9),(1,7),(7,7)],
                 GOLD if name == "star" else "#594435", IVORY if name == "star_empty" else INK)
            if name == "star":
                line([(3,8),(8,8),(10,3)], "#fff1ae")
                line([(13,11),(12,13),(15,17)], "#ab752c")
        elif name == "cash":
            poly([(1,7),(14,3),(19,6),(18,14),(5,18),(1,15)], "#54764c")
            poly([(1,6),(14,2),(19,5),(6,10)], "#a4b56b")
            line([(3,12),(6,14),(16,11)], "#c6bd82")
            poly([(7,5),(10,4),(15,7),(15,13),(12,14),(12,9)], "#d3b175")
        elif name == "clock":
            d.ellipse((2,2,17,17), fill=GOLD, outline=INK, width=2)
            d.ellipse((5,5,14,14), fill=IVORY)
            line([(9,5),(9,10),(13,11)], INK, 2)
        elif name in ("goal", "receipt", "paper", "ticket", "guide"):
            if name == "guide":
                poly([(1,4),(6,3),(10,5),(15,3),(19,4),(19,16),(15,15),(10,17),(6,15),(1,16)], IVORY)
                line([(10,5),(10,16)], SHADOW)
                line([(3,7),(6,6),(8,7)], SHADOW)
                line([(12,10),(15,9),(17,10)], SHADOW)
            elif name == "ticket":
                poly([(1,5),(18,5),(18,8),(16,9),(16,11),(18,12),(18,15),
                      (1,15),(1,12),(3,11),(3,9),(1,8)], "#ddb382")
                line([(5,8),(10,8)], RED, 2)
                line([(13,6),(13,14)], SHADOW)
            else:
                poly([(3,2),(14,2),(17,5),(17,17),(5,17),(3,15)], GOLD if name == "goal" else IVORY)
                line([(14,3),(14,6),(16,6)], SHADOW)
                if name == "goal":
                    rect((8,5,10,10), INK)
                    rect((8,12,10,13), INK)
                else:
                    rect((6,6,9,10), BLUE)
                    line([(11,8),(14,8)], SHADOW)
                    line([(6,12),(14,12)], SHADOW)
        elif name == "cane":
            poly([(3,16),(12,3),(15,3),(17,5),(7,18),(4,18)], "#8e9856")
            for x,y in [(5,14),(8,10),(11,6)]:
                line([(x,y),(x+3,y+2)], "#e5cb75", 2)
            poly([(12,5),(10,1),(13,2),(14,4),(18,1),(17,5)], LEAF)
        elif name == "sausage":
            poly([(3,14),(3,11),(11,3),(14,3),(16,5),(16,8),(8,16),(5,16)], RED)
            line([(5,12),(12,5)], "#e5a077", 2)
            rect((1,16,4,18), "#dbaa71", INK)
            rect((15,1,18,4), "#dbaa71", INK)
        elif name in ("drink", "water"):
            poly([(7,2),(12,2),(12,4),(14,6),(14,16),(12,18),(6,18),(5,16),(5,6),(7,4)],
                 "#93b9bd" if name == "water" else RED)
            rect((7,1,12,4), "#c7d2bd", INK)
            rect((6,8,13,12), BLUE if name == "water" else "#ddb273")
            line([(7,6),(7,15)], IVORY)
        elif name == "interact":
            poly([(4,11),(2,9),(2,7),(4,6),(7,9),(7,3),(9,2),(11,3),(11,7),
                  (13,6),(16,7),(18,9),(17,14),(14,17),(8,17)], IVORY)
            line([(12,8),(12,11)], SHADOW)
            line([(15,8),(15,11)], SHADOW)
        elif name == "jump":
            poly([(10,1),(17,8),(12,8),(12,13),(8,13),(8,8),(3,8)], IVORY)
            poly([(3,15),(8,15),(11,17),(17,16),(16,19),(4,19)], GOLD)
        elif name == "sprint":
            d.ellipse((11,1,16,6), fill=IVORY, outline=INK)
            poly([(7,6),(12,5),(15,9),(18,9),(18,12),(13,12),(11,10),
                  (9,12),(13,14),(11,18),(8,18),(9,15),(6,14),(4,17),(1,16),
                  (5,11),(8,8),(5,8),(3,10),(1,8),(4,6)], IVORY)
        elif name == "pause":
            rect((4,3,8,16), IVORY, INK)
            rect((11,3,15,16), IVORY, INK)
        elif name in ("director", "shop", "station"):
            rect((3,7,16,16), "#e4c89a", INK)
            if name == "station":
                rect((2,4,17,14), GOLD, INK)
                rect((4,6,8,10), "#7295a5"); rect((10,6,15,10), "#7295a5")
                rect((4,14,6,17), INK); rect((13,14,15,17), INK)
            else:
                poly([(1,8),(4,4),(15,4),(19,8),(18,10),(2,10)],
                     BLUE if name == "shop" else RED)
                rect((8,11,11,16), SHADOW)
        elif name == "hall":
            rect((3,9,16,16), "#ad6751", INK)
            poly([(1,5),(4,7),(8,4),(12,4),(16,7),(19,5),(18,10),(2,10)], "#66666a")
            rect((8,11,11,16), SHADOW)
            line([(4,17),(15,17)], IVORY, 2)
        elif name == "tree":
            rect((8,11,11,17), SHADOW, INK)
            poly([(2,11),(3,6),(6,5),(7,2),(12,2),(14,5),(16,5),(18,10),(15,13),(5,13)], LEAF)
            line([(5,7),(8,5),(11,5)], "#a9ac69")
        elif name == "dog":
            poly([(2,4),(6,4),(8,6),(13,6),(15,3),(17,3),(17,11),(15,14),
                  (12,16),(7,16),(3,13)], "#d6a54d")
            rect((6,9,7,10), INK); rect((12,9,13,10), INK)
            rect((9,12,11,13), INK)
        elif name == "arrow":
            poly([(9,1),(11,1),(18,17),(16,18),(10,14),(4,18),(2,17)], GOLD)
            line([(5,14),(10,4)], "#ffdf83")
        elif name == "check":
            poly([(1,10),(4,7),(8,11),(15,3),(18,6),(8,17)], LEAF)
        atlas.paste(sprite, ((i % 8) * 20, (i // 8) * 20))
    atlas.save(OUT / "street_icons.png")


def touch_controls():
    sheet = Image.new("RGBA", (80 * 4, 80))
    for i, kind in enumerate(["stick", "knob", "button", "pressed"]):
        sprite = Image.new("RGBA", (80, 80))
        d = ImageDraw.Draw(sprite)
        for inset, color in [(1, "#30241ed9"), (3, "#c9ae83dd"), (4, "#5c4938df"),
                             (6, "#e6c887ee" if kind == "pressed" else "#907954c9"),
                             (7, "#715134d9" if kind == "pressed" else "#3b3026b0")]:
            d.ellipse((inset, inset, 79 - inset, 79 - inset), fill=color)
        if kind == "stick":
            d.ellipse((13,13,66,66), outline="#bea27979", width=1)
            for x,y in [(39,10),(39,68),(10,39),(68,39)]:
                d.rectangle((x-1,y-1,x+1,y+1), fill="#e8ce9bb5")
        elif kind == "knob":
            d.ellipse((9,9,70,70), fill="#ac916dd8")
            d.arc((12,12,67,67), 190, 263, fill="#f0d7ace4", width=3)
        else:
            d.arc((8,8,71,71), 195, 267, fill="#f0d7aca0", width=2)
        sheet.paste(sprite, (i*80, 0))
    sheet.save(OUT / "touch_controls.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    frames()
    icon_atlas()
    touch_controls()
