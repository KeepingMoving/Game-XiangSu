"""Build the ancestral hall, Dahuang's shelter and the square hens in metres."""
import argparse
import math
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from street_environment import STONE, TILE, WOOD, build_asset, validate

BRICK = ("74584e", "805f52", "866454", "926e5a", "796158")
RED = ("92473d", "9d5041", "88443a", "aa5946")


def tile_roof(g, width, depth, eave_y, rise, rows, cols, upturn):
    pitch = (depth / 2) / rows
    spacing = width / cols
    for side in (-1, 1):
        for course in range(rows):
            t = (course + .5) / rows
            for col in range(cols):
                x = (col + .5 - cols / 2) * spacing
                lift = upturn * (abs(2 * x / width) ** 7) * (1 - t) ** 2
                y = eave_y + rise * t ** 1.25 + lift
                z = side * depth * (1 - t) / 2
                g.box(x, y, z, spacing + .004, .11, pitch + .08,
                      g.random.choice(TILE), (0, 1, 2, 3, 4, 5))
                if col % 2 == 0:
                    g.box(x - spacing / 2, y + .063, z, spacing * .40,
                          .073, pitch + .095, TILE[(col // 3 + course) % 6], (0, 1, 3, 4, 5))
    trim = min(1.0, width / 5)
    for col in range(cols):
        x = (col + .5 - cols / 2) * spacing
        g.box(x, eave_y + rise + .12 * trim, 0, spacing + .006, .29 * trim, .32 * trim, TILE[(col // 3) % 6])
    for side in (-1, 1):
        for step in range(4):
            g.box(side * (width / 2 + (-.30 + step * .085) * trim), eave_y + rise + (.21 + step * .115)*trim,
                  0, (.35 - .035 * step)*trim, .14*trim, (.27 - .03 * step)*trim, TILE[3])


def hall(g):
    g.group("Dressed granite platform and steps")
    g.box(0, .23, 0, 6.1, .46, 5.9, "887f75")
    for step in range(3):
        g.box(0, .075 * (step + 1), 3.40 - step * .245, 3.76, .15 * (step + 1), .32, STONE[step])
    for col in range(11):
        g.box((col - 5) * .548, .42, 2.92, .54, .16, .24, STONE[col % 5])
    g.group("Fired brick walls and raised gables")
    g.box(0, 1.69, -2.66, 5.79, 2.50, .18, "78665b")
    for side in (-1, 1):
        g.box(side*2.81,1.69,-.42,.17,2.50,4.50,"8c7867")
        for course in range(15):
            y = .53 + course * .185
            for col in range(12):
                z = -2.61 + col * .381 + (course % 2) * .16
                g.box(side * 2.88, y, z, .10, .168, .367, g.random.choice(BRICK), (0, 1, 3))
        for level in range(5):
            g.box(side * 2.86, 3.25 + level * .252, -.10, .34, .29, 5.35 - level * .91, BRICK[2])
            g.box(side * 2.86, 3.42 + level * .252, -.10, .47, .089, 5.44 - level * .91, TILE[4])
    g.group("Red lacquer doors, open lattice bays and carved porch", "wood")
    g.box(0, 2.89, 1.77, 5.63, .32, .15, "513d36")
    for side in (-1, 1):
        g.box(side*1.91,1.70,1.77,1.80,2.54,.12,"513d36")
        # The scarlet doors stand open against the inner jambs.
        g.box(side*1.04,1.52,1.25,.13,2.12,1.01,RED[0])
        for row in range(5):
            for col in range(3):
                g.box(side*.96,.83+row*.34,.86+col*.31,.036,.051,.051,"ba9360")
        g.box(side*.945,1.54,.88,.07,.135,.072,"a98755")
        g.box(side * 1.97, 1.57, 1.92, 1.55, 1.84, .12, "3d3831")
        for col in range(7):
            g.box(side * (1.30 + col * .224), 1.66, 2.00, .055, 1.56, .085, WOOD[col % 5])
        for row in range(5):
            g.box(side * 1.97, 1.02 + row * .313, 2.03, 1.53, .054, .08, WOOD[(row + 1) % 5])
        for x in (1.15, 2.71):
            g.box(side*x, .57, 2.66, .43, .31, .43, STONE[3])
            g.box(side*x, 1.90, 2.66, .27, 2.42, .27, RED[0])
            for h, w in ((2.89,.37),(3.01,.50),(3.15,.66)):
                g.box(side*x, h, 2.66, w, .13, .36, WOOD[0])
    for y, width, color in ((3.16,6.03,WOOD[0]),(3.28,6.17,RED[2]),(3.42,6.38,WOOD[1])):
        g.box(0, y, 2.61, width, .13, .42, color)
    g.box(0, 2.81, 2.76, 2.14, .60, .15, "4b3832")
    g.box(0, 2.81, 2.85, 2.00, .49, .05, "373532")
    g.group("Hand-laid grey pantiles")
    tile_roof(g, 6.82, 6.54, 3.39, 1.45, 10, 33, .32)
    g.group("Pleated red gate lanterns")
    for side in (-1, 1):
        x, z = side * 2.03, 2.95
        g.box(x, 3.06, z, .035, .40, .035, WOOD[0])
        for ring, diameter in enumerate((.22,.36,.43,.46,.43,.36,.22)):
            for rib in range(8):
                angle = rib * math.tau / 8
                g.box(x + math.cos(angle)*diameter*.33, 2.45 + ring*.067,
                      z + math.sin(angle)*diameter*.33, diameter*.36, .075, diameter*.36,
                      RED[(rib + ring // 4) % 4])
        for y in (2.41, 2.90):
            g.box(x, y, z, .23, .055, .23, "b29457")
        for strand in (-1, 0, 1):
            g.box(x + strand*.04, 2.29, z, .024, .22 - abs(strand)*.04, .023, "b57444")
    g.group("Open register, blue stitched binding and brush rest", "wood")
    for x in (-2.17, -1.35):
        for z in (2.53, 2.90):
            g.box(x, .77, z, .085, .63, .085, WOOD[0])
    g.box(-1.76, 1.10, 2.72, 1.12, .11, .59, WOOD[2])
    for side in (-1, 1):
        g.box(-1.76 + side*.145, 1.186, 2.75, .285, .066, .36, "cdbb96")
        for row in range(6):
            g.box(-1.76 + side*(.044 + row*.033), 1.223, 2.72, .009, .007, .18 - (row%2)*.042, "8f8066", (3,))
    g.box(-1.76, 1.223, 2.75, .018, .014, .37, "5d6d72")
    g.beam((-1.36,1.17,2.57),(-1.29,1.17,2.83),.021,.021,"5c4941")
    g.group("Stone-paved chamber, memorial tablets and family altar", "wood")
    for i in range(8):
        for j in range(6):
            g.box((i-3.5)*.69,.458,-2.28+j*.69,.678,.022,.676,STONE[(3*i+j)%len(STONE)])
    g.box(0,.98,-2.02,2.43,.14,.59,WOOD[0])
    for x in (-.98,.98):
        g.box(x,.70,-2.02,.19,.49,.39,WOOD[1])
    g.box(0,1.14,-2.15,1.47,.20,.41,RED[0])
    for k in range(5):
        x = (k-2)*.246
        h = .50 + .09*(2-abs(k-2))
        g.box(x,1.24+h/2,-2.15,.18,h,.09,"544537")
        g.box(x,1.24+h*.58,-2.089,.035,h*.55,.017,"b69766")
    for x in (-.97,.97):
        g.box(x,1.13,-1.90,.14,.12,.14,"a88b56")
        g.box(x,1.30,-1.90,.058,.25,.057,RED[1])
    for x in (-1.73,1.73):
        g.box(x,2.05,-2.52,.23,1.17,.042,"915146")
        for line in range(6):
            g.box(x,1.63+line*.14,-2.488,.049,.062,.019,"bca475")


def kennel(g):
    g.group("Brick plinth, shaded straw floor")
    for side in (-1, 1):
        for col in range(5):
            g.box(side*.62,.101,(col-2)*.24,.21,.195,.224,BRICK[(col+1)%5])
    g.box(0,.12,0,1.43,.16,1.35,"8a7662")
    g.box(0,.216,.14,1.03,.039,.97,"aa8f5c")
    g.group("Weathered pine siding around the open doorway", "wood")
    for col in range(9):
        x = (col - 4)*.145
        g.box(x,.60,-.575,.138,.78,.085,WOOD[col%5])
        height = .77 if abs(col-4)>=3 else .14 + abs(col-4)*.035
        g.box(x,1.00-height/2,.598,.14,height,.083,WOOD[(col+1)%5])
    for side in (-1,1):
        for layer in range(6):
            g.box(side*.628,.28+layer*.135,0,.09,.127,1.20,WOOD[(layer+1)%5])
    g.group("Terracotta ridge and chipped roof")
    tile_roof(g,1.55,1.58,.99,.29,4,9,.035)
    g.group("Worn straw scattered in the doorway", "earth")
    for _ in range(38):
        x,z=g.random.uniform(-.55,.55),g.random.uniform(.34,.86)
        g.beam((x,.225,z),(x+g.random.uniform(-.09,.09),.222,z+.10),.012,.012,g.random.choice(("a88e5c","b8a473","8f7e53")))


def hen(g):
    g.group("Layered ochre feathers")
    for z, y, w, h in ((-.15,.29,.18,.20),(-.06,.28,.28,.29),(.06,.31,.31,.28),(.16,.32,.26,.23)):
        g.box(0,y,z,w,h,.14,"aa7646")
    for side in (-1,1):
        for i in range(4):
            g.box(side*(.12+i*.007),.32-i*.018,.015+i*.045,.075,.12,.10,("c09357","b88550","97714b","805c41")[i])
    for i in range(4):
        g.box((i-1.5)*.043,.405+i*.014,.224+i*.014,.050,.19,.074,("505a4b","616350","776d50","6b5842")[i])
    g.group("Comb, beak and feet")
    g.box(0,.465,-.135,.15,.22,.13,"bea06c")
    g.box(0,.55,-.19,.18,.16,.16,"c5a16c")
    for step in range(3):
        g.box(0,.635+(.01 if step==1 else 0),-.23+step*.048,.057,.067,.041,"9e4a3e")
    g.box(0,.532,-.294,.09,.051,.077,"be9250")
    for side in (-1,1):
        g.box(side*.092,.574,-.216,.012,.030,.030,"3d352d")
        g.box(side*.073,.097,.016,.026,.18,.025,"9a7848")
        for toe in (-1,1):
            g.beam((side*.073,.023,.02),(side*.073+toe*.035,.014,-.068),.018,.015,"ad8d58")


def headland(g):
    """An irregular field bank with poplar windbreak, seen beyond the bus route."""
    g.group("Terraced ochre soil and grassed banks", "earth")
    for seg in range(30):
        x = (seg - 14.5)*1.20
        shoulder = .65*math.sin(seg*.39) + .49*math.sin(seg*.81)
        for level in range(3):
            h = .29 + level*.42 + .12*math.sin(seg*.35+level*.57)
            z = shoulder + level*1.80
            g.box(x,h/2,z,1.22,h,2.51,("84735c","7c7854","758056")[level])
            g.box(x,h+.037,z,1.22,.081,2.42,("8f895c","83865a","768052")[level])
    g.group("Dry field stubble")
    for _ in range(300):
        x,z = g.random.uniform(-17.8,17.8),g.random.uniform(-1.2,1.35)
        h = g.random.uniform(.09,.25)
        g.box(x,.36+h/2,z,.048,h,.052,g.random.choice(("9a8c69","a0946b","a99c70")))
    g.group("Windbreak branches", "wood")
    trees = []
    for i in range(12):
        x = (i-5.5)*2.85 + g.random.uniform(-.65,.65)
        z = 2.8 + g.random.uniform(-1.6,1.8)
        h = g.random.uniform(3.05,5.85)
        trees.append((x,z,h))
        g.box(x,1.0+h*.30,z,.145,h*.60,.15,"7d7766")
        for side in (-1,1):
            g.beam((x,1.0+h*.29,z), (x+side*.43,1.0+h*.59,z+.19),.082,.073,"807764")
    g.group("Broken silhouettes of poplars", "leaf")
    for x,z,h in trees:
        for layer in range(7):
            t=(layer+.35)/7
            radius=(.27+.84*math.sin(math.pi*t))*h/4.6
            for island in range(5):
                angle=island*math.tau/5+layer*.39
                w=radius*g.random.uniform(.46,.85)
                g.box(x+math.cos(angle)*radius*.48,1.0+h*(.36+.64*t),
                      z+math.sin(angle)*radius*.46,w,h*.135,w*.92,
                      g.random.choice(("5f7058","738059","7b895c","899461","687957")))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--models", required=True, type=Path)
    parser.add_argument("--sources", required=True, type=Path)
    parser.add_argument("--asset", choices=("hall","kennel","hen","headland"), action="append")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    for directory in (args.models, args.sources):
        directory.mkdir(parents=True, exist_ok=True)
    for name, builder in (("hall", hall), ("kennel", kennel), ("hen", hen), ("headland", headland)):
        if args.asset and name not in args.asset:
            continue
        build_asset(name, args.models, args.sources, builder)
        validate(name, args.models, args.sources)
