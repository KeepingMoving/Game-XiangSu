"""Rebuild rural household, field and orchard assemblies with Blender in metres.

blender -b --factory-startup --python rural_assets.py -- --models PATH --sources PATH [--previews PATH]
"""

import argparse
import math
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import street_environment as street


def stalk_ring(g, bottom, top, lower, upper, tones, phase=0):
    """Hexagonal internode or open basket band. Top winds towards +Y."""
    sides = len(tones)
    layers = []
    for p, radius in ((bottom, lower), (top, upper)):
        layers.append([(p[0]+radius*math.cos(phase-i*math.tau/sides), p[1],
                        p[2]+radius*math.sin(phase-i*math.tau/sides)) for i in range(sides)])
    for i, color in enumerate(tones):
        j = (i + 1) % sides
        g.face((layers[0][i], layers[0][j], layers[1][j], layers[1][i]), color)
    return layers[1]


def blade(g, x, y, z, direction, reach, lift, droop, width, palette):
    # Each blade has a folded midrib, a taper and a turning tip; the underside
    # is modelled so the same silhouette survives a camera walking past it.
    dx, dz = math.cos(direction), math.sin(direction)
    rails = []
    for advance, high, half in ((0, 0, .20), (.22, .82, .95), (.57, 1, .72), (1, 0, .025)):
        cx = x + dx * reach * advance - dz * reach * .08 * advance**2
        cz = z + dz * reach * advance + dx * reach * .08 * advance**2
        cy = y + lift*high - droop * advance**2
        rails.append(((cx-dz*width*half, cy, cz+dx*width*half),
                      (cx, cy+width*half*.44, cz),
                      (cx+dz*width*half, cy, cz-dx*width*half)))
    for a, b in zip(rails, rails[1:]):
        for side in range(2):
            quad = (a[side], b[side], b[side+1], a[side+1])
            g.face(quad, palette[side])
            g.face(quad[::-1], palette[side+2])


def one_cane(g, origin, height, radius, angle, ripe):
    x, z = origin
    def center(t):
        return (x + .20*math.cos(angle)*t*t, height*t, z + .20*math.sin(angle)*t*t)
    green = ("76834d","74824d","839052","899858","a1a259","8e9958")
    gold = ("a87546","bd8a50","d0a05b","e0b26d","c99b59","b58a52")
    joint = ("827a4d","9e9457","afaa72","bcbc80","a7a46d","999262")
    ripe_joint = ("afa16d","c4ba86","ddd1a1","e1d3a0","c8bd86","b7ac75")
    g.group("Segmented culms and raised waxy nodes", "leaf")
    for i in range(8):
        t = i / 8
        r = radius * (1 - .4*t)
        collar = (i + .15)/8
        stalk_ring(g, center(t), center(collar), r*1.16, r*1.12, ripe_joint if ripe else joint)
        end = stalk_ring(g, center(collar), center((i+1)/8), r, r*.97, gold if ripe else green)
    g.face(end, "c8b777")
    g.group("Striped leaf sheaths and folded tapering blades", "leaf")
    palettes = [("78924e","a5a85e","607644","718446"), ("809048","a6a353","697846","778b48"),
                ("648454","91a45b","587447","6b8652"), ("92974c","b4a954","717f42","879146")]
    for i in range(9):
        t = .39+i*.069
        px, py, pz = center(t)
        a = angle + i*2.38
        length = height * (.40 if i < 7 else .28)
        blade(g, px, py, pz, a, length, height*(.10+.018*i), height*(.19-.013*i),
              .068 if i < 6 else .049, palettes[(i+int(ripe))%4])
    for i in range(2):
        px, py, pz = center(.28+i*.12)
        blade(g, px, py, pz, angle+i*2.85, height*.17, .06, .32,
              .050, ("b5a26a","c9b478","8a8051","a19561"))


def field_cane(g):
    one_cane(g, (-.12,-.025), 1.70, .044, .75, False)
    one_cane(g, (.13,.025), 1.38, .041, 3.18, False)


def harvest_cane(g):
    one_cane(g, (0,0), 1.84, .085, .48, True)
    g.group("Faded red cloth tied below the crown", "leaf")
    collar = ("93513e","9f5943","ae6247","b86a4e","a9634b","92513e")
    stalk_ring(g, (.068,1.17,.035), (.073,1.25,.038), .084, .085, collar)
    blade(g, .09,1.20,.078, .03,.23,.025,.13,.041,
          ("aa5942","bd7657","925140","a45d44"))


def pear_tree(g):
    wood, leaves = {}, {}
    stem_pitch, leaf_pitch = .105, .145
    g.group("Pear bark, lifted roots and open fork", "wood")
    paths = [[(0,0,0,.30),(.12,.81,-.01,.22),(-.08,1.76,-.03,.17),(.12,2.65,.05,.12),(.19,3.70,.10,.047)]]
    for i in range(7):
        a = i*2.399+.15
        x, z = math.cos(a), math.sin(a)
        reach = 1.48 + (i%3)*.19
        high = 3.03 + (i%3)*.43
        paths.append([(-.02,1.32 + i*.12,0,.125),(.44*x,2.50+i*.065,.44*z,.11),
                      (reach*.79*x,high,reach*.79*z,.085),(reach*x,high+.41,reach*z,.04)])
        for j in (-1, 1):
            cx = x*reach*.89 - z*j*.37
            cz = z*reach*.89 + x*j*.37
            cy = high+.38 + .16*j
            street.locust_spray(leaves, (cx,cy,cz), (.82,.46,.66), .025*j, leaf_pitch)
            street.locust_spray(leaves, (cx*.81,cy+.32,cz*.81), (.66,.39,.53), .06, leaf_pitch)
        paths.append([(.03,.29,.02,.20),(.45*x,.14,.45*z,.11),(.74*x,0,.74*z,.05)])
    for path in paths:
        street.woody_path(wood, stem_pitch, path)
    g.volume(wood, stem_pitch)
    g.group("Small broken crowns and sunward shoots", "leaf")
    street.locust_spray(leaves, (.05,4.35,.12), (.96,.61,.83), .08, leaf_pitch)
    pear = dict(zip(street.LEAVES, ("526e55","5b7755","768c52","879856","9fa25e","a9a65b","bcb46c","c9bb77")))
    g.volume({p: pear[color] for p, color in leaves.items()}, leaf_pitch)


def harvest_portrait(g):
    g.group("Weathered drying rack, legs and cross-lashed rails", "wood")
    for side in (-1,1):
        for depth in (-.28,.21):
            g.beam((side*.88,0,depth),(side*.82,1.84,0), .073,.078,"876747")
    g.beam((-.99,1.72,0),(.99,1.72,0),.090,.082,"a08257")
    g.beam((-.84,.56,.1),(.84,.56,.1),.072,.068,"9b815b")
    g.beam((-.82,.12,.09),(.70,1.62,.065),.055,.042,"8e704d")
    g.group("Braided husks and strings of drying maize", "matte")
    gold = ("c38939","d9a049","e4b45f","d2a24e","c28e41","b7813c")
    for i in range(9):
        x = -.71 + .179*i
        drop = .20 + .045*(i%3)
        g.beam((x,1.74,.04),(x-.035,1.58-drop,.10),.017,.017,"b29b70")
        for j in range(2 if i%3 else 3):
            cx, cy, cz = x+.047*(j%2), 1.54-drop-j*.206, .108+.092*(j%2)
            for k in range(5):
                width = (.046,.058,.060,.055,.038,.015)
                shade = tuple(gold[(v+(k%2))%6] for v in range(6))
                stalk_ring(g, (cx,cy+k*.035,cz),(cx,cy+(k+1)*.035,cz),width[k],width[k+1],shade)
            g.beam((cx,cy+.14,cz),(cx-.050,cy+.215,cz+.02),.028,.012,"d3c08b")
    g.group("Low woven grain basket and chaff", "wood")
    basket(g, .98,.25,.33)


def basket(g,x,z,r):
    strips = ("93734e","a08258","a98b5e","b69868","b49463","96774e","9c7c55","ad8a59")
    for row in range(6):
        radius = r*(.74+.045*row)
        border = stalk_ring(g,(x,.06+row*.044,z),(x,.096+row*.044,z),radius,radius+.008,
                            tuple(strips[(i+row%2)%8] for i in range(8)))
    g.face(border,"b7a169")
    for i in range(5):
        g.box(x+g.random.uniform(-r*.55,r*.55), .322, z+g.random.uniform(-r*.35,r*.35),
              .083,.035,.062,g.random.choice(("caab63","b39c57","c5a55e")))


def wash_porch(g):
    g.group("Limestone wash bench, hollow sill and fluted board")
    for x in (-.63,.63):
        g.box(x,.22,.10,.21,.44,.58,"897e6a")
    g.box(0,.44,.10,1.53,.14,.64,"a79b84")
    for z in (-.19,.38):
        g.box(0,.56,z,1.55,.15,.074,"b4a78e")
    for x in (-.735,.735):
        g.box(x,.56,.10,.075,.15,.51,"9d9481")
    g.box(0,.51,.10,1.38,.012,.48,"667772")
    for row in range(8):
        g.box(-.41,.555+row*.009,-.145+row*.064,.40,.03,.047,"998a73" if row%2 else "a89b81")
    g.group("Bamboo line and stitched household linens", "wood")
    for x in (-.96,.96):
        g.beam((x,0,-.28),(x,2.06,-.18),.064,.060,"a38a61")
    for i in range(8):
        x = -.96+i*.24
        y = lambda a: 1.99-.097*(1-(a/.96)**2)
        g.beam((x,y(x),-.18),(x+.24,y(x+.24),-.18),.019,.019,"a99778")
    for x,w,h,tone,border in [(-.46,.57,.68,"83939b","667c88"),(.22,.44,.47,"c1b296","a39276"),(.65,.20,.45,"a48576","917369")]:
        for panel in range(5):
            px = x + (panel-2)*w/5
            g.box(px,1.90-h/2,-.14+.016*(panel%2), w/5+.002,h,.031,tone)
            g.box(px,1.93-h,-.116+.016*(panel%2),w/5+.002,.026,.008,border)
        for peg in (-.33,.33):
            g.box(x+peg*w,1.91,-.13,.024,.082,.036,"897457")
    g.group("Woven laundry basket", "wood")
    basket(g, 1.03,.38,.245)


RURAL_BUILDERS = {"rural_cane":field_cane, "rural_ripe":harvest_cane, "rural_pear":pear_tree,
                  "rural_maize":harvest_portrait, "rural_wash":wash_porch}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--models", type=Path, required=True)
    parser.add_argument("--sources", type=Path, required=True)
    parser.add_argument("--previews", type=Path)
    parser.add_argument("--asset", choices=RURAL_BUILDERS, action="append")
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    for path in [args.models,args.sources,args.previews]:
        if path:
            path.mkdir(parents=True, exist_ok=True)
    for name in args.asset or RURAL_BUILDERS:
        if not args.verify_only:
            street.build_asset(name,args.models,args.sources,RURAL_BUILDERS[name])
        obj = street.validate(name,args.models,args.sources)
        if args.previews:
            street.preview(name,obj,args.previews)


if __name__ == "__main__":
    main()
