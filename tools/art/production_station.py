"""Build and reread the village bus, shelter and stop furniture as one static GLB.

Run in Blender with --python production_station.py. Origins match the former
parked bus, with the painted front towards Godot -Z. All distances in metres.
"""
import math
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import street_environment as env

CREAM = "d2c8a9"
PAINT = "a45745"
TEAL = "718e87"
FRAME = "565854"
METAL = "91958b"
RUBBER = "414347"
RUST = "9b7157"


def disc(g, cx, cy, cz, radius, width, tint, segments=16):
    # Both exposed sidewalls and tread close the volume. Axles run along X.
    rim = [(cy + radius * math.cos(i * math.tau / segments),
            cz + radius * math.sin(i * math.tau / segments)) for i in range(segments)]
    left = [(cx - width/2, y, z) for y, z in rim]
    right = [(cx + width/2, y, z) for y, z in rim]
    g.face(left[::-1], tint)
    g.face(right, tint)
    for i in range(segments):
        j = (i + 1) % segments
        g.face((right[i], left[i], left[j], right[j]), tint)


def running_gear(g):
    g.group("Leaf springs, tyres and hubs")
    g.box(0, .50, .02, 1.80, .24, 3.80, "45474a")
    for axle in (-1.32, 1.34):
        g.box(0, .43, axle, 2.21, .12, .17, "494c49")
        for sign in (-1, 1):
            x = sign * 1.14
            disc(g, x, .435, axle, .432, .287, RUBBER)
            disc(g, sign*1.285, .435, axle, .340, .038, "505052")
            disc(g, sign*1.306, .435, axle, .252, .045, "8a8982")
            disc(g, sign*1.330, .435, axle, .191, .019, "777b77")
            disc(g, sign*1.345, .435, axle, .108, .036, "b0a38e", 12)
            for i in range(6):
                angle = math.tau * i / 6
                disc(g, sign*1.344, .435+.147*math.cos(angle),
                     axle+.147*math.sin(angle), .025, .021, "c3bba3", 6)
            g.box(x, .276, axle+.46, .245, .315, .046, "514e4c")


def coachwork(g):
    g.group("Coachwork, steel sash, radiator and lamps", "tin")
    g.box(0, .752, 0, 2.49, .31, 4.20, "887764")
    g.box(0, .929, 0, 2.56, .17, 4.28, PAINT)
    g.box(0, 1.268, 0, 2.57, .54, 4.28, CREAM)
    g.box(0, 2.346, 0, 2.57, .14, 4.27, CREAM)
    g.box(0, 2.46, .01, 2.57, .14, 4.25, "d4cbb3")
    g.box(0, 2.54, .02, 2.42, .065, 4.12, "e2d9bb")
    for s in (-1, 1):
        x = 1.29*s
        # Deep free wheel arches, a narrow painted waist and bolt-on luggage panels.
        for z, length in ((0,1.58), (-1.99,.31), (1.99,.31)):
            g.box(x, .703, z, .055, .48, length, PAINT)
        for axle in (-1.32,1.34):
            for i in range(9):
                def arch(k):
                    angle = math.pi*k/9
                    return (s*1.304,.43+.502*math.sin(angle),axle+.507*math.cos(angle))
                g.beam(arch(i),arch(i+1),.058,.042, "a88570")
        g.box(x, 1.059, 0, .036, .093, 4.26, PAINT)
        g.box(x, 1.14, -.08, .044, .029, 4.06, "ad8f6f")
        g.box(x, 1.475, 0, .063, .096, 4.26, TEAL)
        g.box(x, 1.536, 0, .076, .027, 4.26, "afad99")
        g.box(x, 2.267, 0, .060, .029, 4.25, TEAL)
        for z in (-2.08,-1.48,-.90,-.23,.48,1.21,2.08):
            g.box(x,1.91,z,.078,.773,.058,FRAME)
            g.box(s*1.30,1.915,z+.017,.075,.745,.024,CREAM)
        g.box(x,2.187,0,.065,.043,4.20,CREAM)
        for z in (-.68,-.04,.61):
            g.box(x, .754, z, .046,.337,.013,"754e43")
            g.box(s*1.313,.862,z+.13,.035,.042,.077,METAL)
        # Traces of exposed primer run along the foot rail and roof gutter.
        for i in range(35):
            z = g.random.uniform(-2.04,2.04)
            y = g.random.choice((.965,1.03,2.32)) + g.random.uniform(-.019,.019)
            g.box(s*1.314,y,z,.010,g.random.uniform(.008,.019),g.random.uniform(.028,.126),
                  g.random.choice((RUST,"b88b70","a2917a","c6b59b")), (0 if s<0 else 1,))
        # The front door folds on the boarding side. Show its frame on top of the skirt.
        if s < 0:
            for z in (-1.72,-1.42,-1.12):
                g.box(-1.329,1.222,z,.055,1.06,.033,"5b615d")
            for z in (-1.57,-1.27):
                g.box(-1.324,1.24,z,.047,.45,.246,"89978a")
                g.box(-1.337,.826,z,.034,.195,.244,"9d7563")
            g.box(-1.37,.556,-1.42,.16,.064,.70,"85847a")
            g.box(-1.352,1.46,-1.18,.031,.112,.026,"c4b797")
        # Door mirror bracket and back of the worn metal shell.
        g.beam((x,2.18,-1.94),(s*1.47,2.15,-2.19),.038,.032,FRAME)
        g.box(s*1.48,2.061,-2.21,.123,.197,.047,FRAME)
        g.box(s*1.48,2.06,-2.181,.090,.152,.010,"93aaa2")
    for z in (-2.14,2.14):
        g.box(0,.596,z,2.63,.147,.125,"8e887e")
        g.box(0,.680,z,2.47,.039,.138,"b6b19f")
        g.box(0,1.454,z,2.56,.113,.068,CREAM)
        for x in (-1.242,0,1.242):
            g.box(x,1.902,z,.052,.777,.078,FRAME)
        g.box(0,2.21,z,2.54,.057,.080,FRAME)
    for x in (-.98,.98):
        g.box(x,1.08,-2.168,.35,.21,.074,FRAME)
        g.box(x,1.097,-2.213,.257,.147,.031,"e6d4a7")
        g.box(x,1.080,-2.231,.207,.034,.014,"f0dcaf")
        g.box(x*1.16,.922,-2.176,.155,.092,.053,"cd985a")
        g.box(x,.986,2.173,.241,.192,.051,"9d5144")
        g.box(x,1.062,2.201,.171,.053,.016,"ce9360")
    g.box(0,1.071,-2.167,.987,.237,.037,"555754")
    for i in range(5):
        g.box(0,.978+i*.043,-2.19,.939,.013,.024,"93968a")
    g.box(0,.754,-2.202,.43,.137,.030,"dbc18e")
    for x in (-.59,.59):
        g.beam((x-.38,1.513,-2.199),(x+.16,1.719,-2.197),.023,.027,"484c49")
        g.beam((x-.27,1.573,-2.214),(x+.30,1.743,-2.211),.029,.029,"4c504c")
    g.box(0,2.332,-2.156,1.66,.260,.061,"5d635b")
    g.box(0,2.332,-2.198,1.57,.207,.023,"616d5c")
    g.box(-1.328,2.389,.46,.036,.21,1.64,"9b5143")
    g.box(0,1.26,2.165,.84,.247,.041,TEAL)
    # Shallow convex pressed roof with rain seams and the passenger roof vent.
    for z in (-1.56,-.74,.08,.9,1.69):
        g.box(0,2.578,z,2.29,.021,.032,"bbbaaa")
    g.box(0,2.60,.61,.85,.073,.49,TEAL)
    for i in range(6):
        g.box(-.34+i*.134,2.643,.61,.068,.018,.41,"aab0a0")


def cabin(g):
    g.group("Driver bench, instrument binnacle and passenger seats")
    g.box(0,1.00,-.06,2.30,.129,3.98,"716f63")
    g.box(0,1.38,-1.82,2.15,.21,.43,"666c64")
    g.box(.60,1.56,-1.81,.49,.15,.17,"4c5452")
    g.beam((.58,1.27,-1.74),(.58,1.63,-1.60),.062,.066,"505653")
    for i in range(10):
        def spoke(k):
            a = math.tau*k/10
            return (.58+.193*math.cos(a),1.63+.120*math.sin(a),-1.60+.096*math.sin(a))
        g.beam(spoke(i),spoke(i+1),.037,.035,"55574d")
    g.beam(spoke(0),spoke(5),.032,.030,"64665b")
    g.box(.58,1.39,-1.25,.52,.14,.46,"877b64")
    g.box(.58,1.66,-1.012,.49,.50,.105,"827861")
    for z in (-.51,.30,1.11,1.78):
        for x in (-.73,.73):
            g.box(x,1.296,z,.77,.096,.37,"7e8980")
            g.box(x,1.49,z+.192,.745,.34,.094,"788b82")
            g.box(x,1.67,z+.192,.75,.047,.099,"a5a18b")
            g.box(x,1.095,z,.26,.28,.14,"5b6058")
    g.group("Windscreen and passenger glazing","glass")
    for z in (-2.124,2.124):
        g.box(0,1.871,z,2.43,.646,.016,"a3bdb7")
    for s in (-1,1):
        for start,end in zip((-2.05,-1.44,-.86,-.19,.52,1.25),(-1.52,-.94,-.27,.44,1.17,2.05)):
            g.box(s*1.273,1.888,(start+end)/2,.013,.655,end-start,"96b5b2")


def shelter(g):
    x, z = -3.48, 2.43
    g.group("Shelter posts, corrugated tiles and drain","tin")
    for side in (-1,1):
        xx = x + side*1.66
        for zz in (z+.63,z-.64):
            g.box(xx,.098,zz,.207,.186,.21,"999081")
            g.box(xx,1.18,zz,.077,2.17,.077,TEAL)
            g.box(xx,.153,zz,.13,.12,.126,"868575")
        g.beam((xx,2.02,z+.63),(xx,2.224,z+.33),.050,.046,"839185")
        g.beam((xx,2.02,z-.64),(xx,2.31,z-.36),.050,.046,"839185")
    g.box(x,2.257,z,3.95,.115,1.86,"87958a")
    for n in range(33):
        xx = x-1.94+n*.121
        tone = g.random.choice(("819388","87988c","829387","8b998e","8c9b8d"))
        g.beam((xx,2.342,z-.94),(xx,2.253,z+.96),.114,.055,tone)
        if n%5 == 2:
            g.box(xx,2.234,z+.955,.105,.069,.041,RUST)
    g.box(x,2.216,z-.964,4.02,.105,.08,"769080")
    g.box(x,2.189,z+.975,4.04,.091,.092,"758878")
    g.box(x-1.72,1.099,z+.76,.058,2.13,.058,"918c7f")
    g.group("Wooden slatted seat, backrest and timetables","wood")
    for seat_x in (x-.94,x+.85):
        g.box(seat_x,.254,z+.27,.15,.43,.41,"807c6e")
    for n in range(4):
        g.box(x,.515,z+.024+n*.122,2.65,.080,.108,env.WOOD[(n+1)%len(env.WOOD)])
    for n in range(3):
        g.box(x,.711+n*.13,z+.50,2.67,.10,.063,env.WOOD[(n+2)%len(env.WOOD)])
    for xx in (x-.94,x+.85):
        g.box(xx,.690,z+.55,.059,.675,.069,FRAME)
    g.box(x,1.536,z+.625,1.37,.713,.072,FRAME)
    g.box(x,1.536,z+.577,1.284,.637,.035,"d5c4a5")
    # Small stop flag beside the original boarding interaction.
    g.group("Boarding flag, masonry plinth and platform lip")
    flag_x, flag_z = -2.80,-1.00
    g.box(flag_x,.088,flag_z,.337,.156,.35,"9a9384")
    g.box(flag_x,1.16,flag_z,.079,2.18,.079,"778679")
    g.box(flag_x,1.992,flag_z,.117,.64,.80,"768a7a")
    g.box(flag_x,2.246,flag_z,.137,.115,.83,"a05e4e")
    # Kerb is entirely south of the game's boarding interaction.
    for i in range(19):
        xx=x-1.8+.20*i
        g.box(xx,.037,z-.91,.194,.060,.20,g.random.choice(("999488","a49d8d","a59987")))


def forecourt(g):
    g.group("Worn gravel bus bay, broken aggregate and tyre dust","earth")
    # The bay is wider at the boarding end. A softly curving hand-laid outline
    # follows the tracks, rather than ending in the rectangle of a road tile.
    courses = 17
    strips = 18
    rows = []
    for i in range(courses + 1):
        t = i/courses
        x = -6.03 + 8.28*t
        edge = math.sin(math.pi*t)**0.56
        front = -.81 - 2.35*edge + .12*math.sin(t*17)
        rear = 1.06 + 2.77*edge + .13*math.cos(t*14)
        rows.append([(x + .09*math.sin(i*2.4+k*.84),.031,front+(rear-front)*k/strips
                      + .07*math.sin(k*1.6+i*1.7)) for k in range(strips+1)])
    shades = ("938777","9c9081","a39787","a89d8c","aea28f")
    edge_shades = ("968674","9b8e75","a0947c","a39681")
    for i in range(courses):
        for k in range(strips):
            a,b,c,d=rows[i][k],rows[i][k+1],rows[i+1][k+1],rows[i+1][k]
            x,z=(a[0]+c[0])*.5,(a[2]+c[2])*.5
            worn = env.value_noise(x*1.3,z*1.3,286) + .15*math.cos(x*1.72+z*2.1)
            palette = edge_shades if min(i,k,courses-1-i,strips-1-k) < 1 else shades
            col = palette[min(len(palette)-1,max(0,int(worn*len(palette))))]
            g.face((a,b,c,d),col)
    for _ in range(330):
        i,k = g.random.randrange(1,courses), g.random.randrange(1,strips)
        cx,_,cz=rows[i][k]
        xx,zz=cx+g.random.uniform(-.15,.15),cz+g.random.uniform(-.10,.10)
        length = g.random.uniform(.024,.093)
        g.box(xx,.034,zz,length,.004,length*g.random.uniform(.45,.85),
              g.random.choice(("91897b","bab19d","a29886","a99f8d")), (3,))
    g.group("Repaired waiting platform and brick gutter","earth")
    # Low patchwork slabs leave entrances clear; the timber bench rests on the platform.
    for row in range(5):
        lengths = (.37,.72,.69,.80,.74,.56) if row%2 else (.68,.78,.71,.69,.67,.35)
        left = -5.48
        for width in lengths:
            z=1.59+row*.364
            g.box(left+width/2,.048,z,width-.012,.052,.354,
                  g.random.choice(("aaa294","b0a697","aba295","b6ab98","a89e91")))
            left+=width
    for i in range(19):
        x=-5.36+i*.21
        g.box(x,.023,3.546,.205,.041,.172,g.random.choice(("917b67","9c826a","897967")))
    g.group("Drain grates and galvanized waste basket","tin")
    for xx in (-5.2,-3.64,-2.1):
        g.box(xx,.056,3.55,.31,.018,.175,"706e61")
        for slit in range(5):
            g.box(xx-.115+slit*.056,.067,3.55,.014,.007,.128,"4c514b",(3,))
    x,z=-5.65,2.97
    g.box(x,.15,z,.31,.245,.30,"74877e")
    g.box(x,.355,z,.345,.21,.331,"778c80")
    g.box(x,.473,z,.365,.047,.351,"a7a896")
    g.box(x,.498,z,.291,.014,.278,"575e56")
    for i in (-1,0,1):
        g.box(x+i*.091,.285,z-.171,.014,.324,.022,"a0a393")
    g.box(x,.326,z-.185,.182,.116,.021,"d1c8ad")


def approach_sign(g):
    g.group("Two-sided village enamel boarding sign", "tin")
    origin_x,origin_z,angle=-5.8,-3.5,-.93
    def box(x,y,z,w,h,d,tint):
        corners=[]
        for ux,uy,uz in env.OFFSETS:
            xx,zz=x+(ux-.5)*w,z+(uz-.5)*d
            corners.append((origin_x+xx*math.cos(angle)+zz*math.sin(angle),
                            y+(uy-.5)*h,origin_z-xx*math.sin(angle)+zz*math.cos(angle)))
        for side in env.SIDES:
            g.face([corners[v] for v in side],tint)
    for x in (-.49,.49):
        box(x,.47,0,.051,.90,.055,"758174")
        box(x,.11,0,.135,.18,.144,"9c9687")
    box(0,1.287,0,1.70,.671,.084,"5e695c")
    for normal in (-1,1):
        z=normal*.049
        box(0,1.288,z,1.614,.586,.022,"d9c9a9")
        box(0,1.552,z+normal*.012,1.611,.049,.016,"975744")
        box(0,1.019,z+normal*.012,1.611,.042,.016,"9a5d4a")
        for x in (-.766,.766):
            for y in (1.073,1.507):
                box(x,y,z+normal*.017,.024,.024,.017,"8b826d")


def build(g):
    running_gear(g)
    coachwork(g)
    cabin(g)
    shelter(g)
    forecourt(g)
    approach_sign(g)


def material(finish):
    mat = env.make_material(finish)
    if finish == "glass":
        mat.node_tree.nodes.get("Principled BSDF").inputs["Alpha"].default_value = .285
        mat.surface_render_method = "BLENDED"
    return mat


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[2]
    models = root / "像素/wu_village/production/models"
    models.mkdir(exist_ok=True, parents=True)
    sources = root / "tools/art/source"
    env.build_asset("station", models, sources, build, material)
    env.validate("station", models, sources)
