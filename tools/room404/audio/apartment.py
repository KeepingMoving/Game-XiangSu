"""Nocturnal ambience, footsteps, small domestic disturbances and electrical relays."""
import numpy as np
from acoustics import SR, TAU, Sound, ticks, random_curve, band, energy
from equipment import buzz
from house import papers, water


def weather(s):
    d = s.duration
    n = len(s.x)
    if s.name == "room_hum":
        # A distant building motor fans out through concrete. Stationary but
        # not locked to the clock or any event or visitor identity.
        buzz(s, 0., d, 49.9, .165)
        buzz(s, 0., d, 60.313, .071)
        s.wash(0., d, .19, 51, 265, .001, .001, .53, .15)
        s.wash(0., d, .084, 198, 1536, .001, .001, .4, .25)
        s.wash(0., d, .011, 1027, 5772, .001, .001, .86, .19)
        s.x *= random_curve(s.rng, n, .29, .69, 1.14)
        # Uncorrelated air / common structure. Check the mono fold-down.
        center = s.x.copy()
        channels = []
        for _ in range(2):
            s.x = center.copy()
            s.wash(0., d, .074, 196, 2480, .001, .001, 1., .19)
            channels.append(s.finish(-5.8, 1.08, True))
        return np.column_stack(channels)
    if s.name == "window_rain":
        gust = random_curve(s.rng, n, .61, .54, 1.)
        s.wash(0., d, .23, 108, 579, .001, .001, 16., .24, gust)
        s.wash(0., d, .258, 643, 5932, .001, .001, 96., .12, gust)
        s.wash(0., d, .089, 3724, 9778, .001, .001, .42, .25)
        # Drops excite the pane and sill at independent times and distances.
        for i in range(round(d*178)):
            at = s.u(0., d)
            length = s.u(.002, .013)
            t = np.arange(ticks(length*5))/SR
            p = s.u(660., 4550.)
            pressure = np.exp(-t/length)*np.minimum(1., t/.0004)
            y = .42*np.sin(TAU*p*t*(1.+2.*t))+s.rng.standard_normal(len(t))*.41
            s.layer(at, y*pressure, .052*s.u(.14, 1.7)**1.8)
        for a in s.rng.uniform(.04, d-.08, 72):
            s.body(a, "panel", s.u(.037, .155), s.u(1.13, 2.14), .24)
        s.x = band(s.x, 97, 8025)
    elif s.name == "window_wind":
        pressure = random_curve(s.rng, n, .53, .38, 1.07)
        s.wash(0., d, .42, 39, 231, .001, .001, 3., .17, pressure)
        s.wash(0., d, .25, 179, 1231, .001, .001, 3., .14, pressure**1.32)
        s.wash(0., d, .057, 809, 5160, .001, .001, 7., .18, pressure)
        s.wash(0., d, .097, 494, 579, .001, .001, .75, .5, pressure**2)
        for t in s.rng.uniform(1., d-1., 6):
            s.body(t, "wood", .058, .83, 1.33)
            s.scatter(t, .23, 4, "plastic", .038)
    else:
        raise KeyError(s.name)
    return s.finish(-5.4, 1.38, True)


def feet(s):
    k = s.name
    if k == "clock_tick":
        s.hit(.001, "stick", .21, .87 if s.index else 1.17, .55)
        s.hit(.019, "brass", .11, .77 if s.index else .97, .34)
        s.body(.004, "wood", .18, 1.36, .49)
    elif k in ("terrazzo_step", "jump_push", "jump_land", "corridor_step", "wet_step"):
        scale = s.u(.83, 1.17)
        height = k == "jump_land"
        t = s.u(.049, .095)
        s.body(.008, "heel", .73, scale*(.76 if height else 1.))
        s.body(.017, "concrete", .58 if height else .29, .91, 1.33)
        s.wash(.005, .106, .59, 130, 1687, .004, .059, 65, .76, decay=.046)
        s.wash(.012, .043, .175, 1128, 7431, .004, .017)
        s.hit(t, "heel", .38, scale, .662, hard=.6)
        s.rub(t-.014, .131, .23, (183, 2240), 56, .73)
        if height:
            s.hit(.066, "concrete", .47, .98, .94, .61)
            s.wash(.119, .29, .22, 174, 2094, .111, .139)
        elif k == "jump_push":
            s.rub(.073, .144, .52, (311, 3921), 80, .69)
        elif k == "wet_step":
            # Water trapped under one sole, followed by release at toe-off.
            water(s, .012, .119, s.u(1.17, 1.77), 1.363)
            s.wash(.014, .142, .51, 637, 6679, .009, .074)
            water(s, t+.063, .106, 1.42, .72)
        elif k == "corridor_step":
            s.room(.42, 2.1, .173)
    elif k in ("danger_pulse", "sleep_pulse"):
        quick = k == "danger_pulse"
        t = s.u(.089, .114) if quick else s.u(.142, .164)
        for at, scale, amount in [(.0, 1., .78), (t, 1.34, .49)]:
            s.body(at, "chest", amount, scale, .91)
            s.wash(at, .079, .43, 45, 189, .007, .052)
            s.wash(at+.013, .052, .138, 135, 435, .011, .032)
    elif k in ("hide_breath", "tired_exhale"):
        for at, dur, f, a in [(0., .59, 1.3, .74), (.702, .695, .9, .93)]:
            env = np.sin(np.linspace(0., np.pi, ticks(dur)))**1.37
            s.wash(at, dur, .31*a, 106*f, 705*f, .048, .081, 22, .23, env)
            s.wash(at, dur, .34*a, 664*f, 1649*f, .041, .065, 32, .25, env)
            s.wash(at, dur, .13*a, 1890*f, 4360*f, .064, .079, 82, .24, env)
            s.squeal(at, dur, 380*f, .021, 305*f, 22, .12)
    else:
        raise KeyError(k)
    if k not in ("danger_pulse", "sleep_pulse", "hide_breath"):
        s.room(.136, .923)
    return s.finish(-5.9, 1.59)


def electric(s):
    k = s.name
    if k == "grid_panel":
        s.hit(.007, "plastic", .47, .83)
        s.body(.013, "panel", .46, 1.25, .71)
        s.squeal(.046, .211, 639, .11, 529, 52, .21, 5)
        s.hit(.257, "iron", .36, .91, .53)
    elif k in ("grid_toggle", "lamp_wake", "hall_light"):
        s.hit(.0, "bakelite", .75, 1.38)
        s.hit(.038, "plastic", .44, .87, .58)
        s.wash(.026, .021, .34, 1590, 7735, .001, .008)
        if k != "grid_toggle":
            for t in (.092, .152, .221):
                s.wash(t, .058, .07, 385, 6650, .002, .043)
            buzz(s, .066, .426 if k == "lamp_wake" else .191, 99.8, .113)
    elif k in ("grid_overload", "strip_fault", "altar_cut", "altar_fault"):
        d = s.duration
        buzz(s, .004, d*.83, 50.03, .34, .39)
        for i in range(round(d*66)):
            a = s.u(.005, d*.78)
            s.wash(a, .046, s.u(.089, .65), s.u(225, 1412), s.u(3958, 8265),
                   .0006, .023, 440, .68, decay=.013)
        if k == "strip_fault":
            s.body(.025, "panel", .63, .83)
        if k == "grid_overload":
            s.hit(.022, "iron", .48, .48)
            for i in range(3):
                s.wash(.019+i*.244, .122, .41, 974, 1268, .005, .025, 79, .23)
        elif k == "altar_fault":
            s.body(.191, "oak", .46, .94)
        else:
            s.hit(d*.71, "bakelite", .65, .85)
    elif k in ("altar_tap", "altar_pull", "altar_restored"):
        if k == "altar_tap":
            s.rub(.005, .172, .21, (510, 4071), 71)
            s.hit(.088, "stick", .27, .91)
            s.body(.096, "ceramic", .37, .91, .83)
        elif k == "altar_pull":
            s.rub(.016, .167, .39, (240, 3184), 104)
            s.scatter(.073, .15, 6, "stick", .26)
            s.body(.137, "ceramic", .16, .74, .77)
        else:
            s.wash(.067, .534, .21, 596, 5576, .15, .32, 105, .69)
            s.hit(.013, "brass", .25, .83, 1.24)
            s.scatter(.134, .272, 8, "chain", .086)
            s.hit(.31, "wood", .33, 1.33, .97)
    elif k in ("morning_alarm", "sleep_ready"):
        if k == "morning_alarm":
            s.hit(.004, "plastic", .26, .93)
            for i in range(19):
                at = .024+i*.044
                s.body(at, "brass", s.u(.15, .34), 1.16 if i%2 else 1.41, .79, .004)
                s.body(at, "iron", .084, 1.06, 1., .01)
                s.body(at, "stick", .183, .96, .77)
            s.hit(.968, "plastic", .33, 1.78, 1.1)
        else:
            s.hit(.018, "stick", .29, 1.25, 1.1)
            s.body(.022, "brass", .19, .98, 1.4)
            s.hit(.218, "plastic", .14, 1.17, .91)
            s.rub(.18, .208, .074, (460, 2944))
    else:
        raise KeyError(k)
    s.room(.148)
    return s.finish(-5.3, 1.61)


def noises(s):
    k = s.name
    if k in ("bed_warning", "lie_down", "spring_back"):
        s.body(.012, "oak", .54, .77, 1.28)
        s.rub(.022, .447, .31, (123, 1790), 43, .5)
        s.squeal(.121, .319, s.u(138, 232), .231, 324, 19, .18, 6)
        s.hit(.272, "iron", .195, .46, 1.27)
        s.hit(.514, "wood", .31, .72)
        if k == "bed_warning":
            s.squeal(.561, .242, 394, .133, 243, 29, .236, 6)
        elif k == "lie_down":
            s.wash(.267, .392, .37, 112, 1517, .049, .253, 45, .52)
    elif k == "bed_token":
        s.rub(.012, .174, .43, (456, 3035), 105)
        s.hit(.116, "plastic", .42, 1.61)
        s.hit(.138, "glass", .21, 1.03, .63)
        s.body(.167, "oak", .42, .77)
    elif k in ("mirror_warning", "mirror_empty"):
        s.body(.013, "glass", .27, .63, 1.39)
        s.body(.04, "wood", .59, 1.23)
        if k == "mirror_warning":
            s.squeal(.084, .454, 642, .089, 776, 72, .2)
            s.rub(.07, .481, .176, (486, 2007), 41, .83)
            s.body(.38, "glass", .178, .64, .79)
        else:
            s.rub(.04, .236, .32, (758, 5390), 117)
            s.squeal(.052, .275, 1266, .159, 2383, 71, .27)
            s.body(.172, "glass", .19, 1.16, .55)
    elif k in ("ceiling_nut", "walnut_roll"):
        for x, p in [(.0, .91), (.102, 1.16)]:
            for i in range(6):
                t = x+.011+.615*(1.-.726**i)
                s.body(t, "concrete", .6*.77**i, 1.36, .72)
                s.hit(t, "iron", .28*.76**i, .74*p, .53)
                s.body(t, "wood", .49*.77**i, 1.86*p)
        if k == "ceiling_nut":
            s.x = band(s.x, 87, 1541)
    elif k in ("mutation_shift", "brick_chip", "furniture_split"):
        s.body(.017, "concrete", .62, .89)
        s.rub(.016, .263, .33, (97, 1391), 55, .62)
        if k != "mutation_shift":
            s.hit(.036, "wood", .38, 1.22)
            s.scatter(.079, .31, 19, "stick", .23, scale=1.19)
            s.scatter(.092, .252, 7, "concrete", .34, scale=2.97)
            s.rub(.091, .226, .32, (1170, 8101), 137)
        else:
            s.hit(.173, "wood", .32, .58)
            s.body(.318, "plastic", .13, 1.1)
    elif k == "upstairs_chair":
        s.hit(.013, "oak", .43, .74)
        s.squeal(.07, .497, 146, .18, 231, 18, .18, 4)
        s.rub(.053, .639, .63, (63, 569), 131, .48)
        s.hit(.674, "concrete", .31, 1.22)
        s.x = band(s.x, 62, 696)
    elif k == "pipe_drain":
        s.body(.001, "iron", .127, .43, 2.61)
        s.wash(.0, 2.48, .27, 109, 433, .223, .519, 37, .47)
        s.wash(.16, 1.87, .169, 448, 1831, .214, .536, 26, .56)
        s.scatter(.259, 1.57, 17, "glass", .062, .74, tail=.41)
    elif k == "distant_gate":
        s.hit(.008, "iron", .26, .59, 1.2)
        s.rub(.081, .426, .28, (176, 1144), 64)
        s.hit(.561, "panel", .69, .91, 1.16)
        s.scatter(.57, .13, 13, "chain", .17)
        s.x = band(s.x, 83, 990)
    elif k == "kitchen_sink":
        s.body(.018, "ceramic", .17, .57, 1.22)
        s.wash(.032, 1.57, .31, 287, 2374, .118, .229, 9, .36)
        s.scatter(.163, .81, 3, "ceramic", .12, .74)
        s.x = band(s.x, 113, 1650)
    else:
        raise KeyError(k)
    s.room(.174, 1.2, .091)
    return s.finish(-5.46, 1.57)


def specs():
    return {
        "room_hum": (22.0, 2, weather, "near", "夜间底声", -25., "loop"),
        "window_rain": (18.0, 2, weather, "window", "开窗帘听雨", -15., "loop"),
        "window_wind": (18.0, 2, weather, "window", "开窗帘听风", -16., "loop"),
        "clock_tick": (0.16, 2, feet, "clock", "挂钟", -15.),
        "terrazzo_step": (0.42, 6, feet, "near", "水磨石脚步", -4.),
        "jump_push": (0.24, 4, feet, "near", "起跳", 0.),
        "jump_land": (0.48, 4, feet, "near", "落地", -1.),
        "wet_step": (.47, 5, feet, "near", "水迹上的鞋底与溅水声", -3.6),
        "corridor_step": (0.49, 5, feet, "near", "楼道鞋跟", -4.),
        "danger_pulse": (0.25, 4, feet, "near", "临近时限心跳", -1.),
        "sleep_pulse": (0.34, 4, feet, "near", "闭眼心跳", -3.),
        "hide_breath": (1.47, 4, feet, "near", "屏息", -6.),
        "grid_panel": (0.43, 3, electric, "grid", "拉开电表箱", 0.),
        "grid_toggle": (0.25, 4, electric, "grid", "三路闸柄切换", -3.),
        "lamp_wake": (0.57, 3, electric, "lamp", "主灯通电", -6.),
        "hall_light": (0.3, 4, electric, "near", "楼道灯继电器", -3.),
        "grid_overload": (0.9, 2, electric, "grid", "过载", -2.),
        "strip_fault": (0.34, 3, electric, "strip", "潮湿排插事故", 0.),
        "altar_cut": (0.42, 2, electric, "altar", "白香误供", 0.),
        "altar_fault": (0.65, 3, electric, "altar", "关二爷退化", 0.),
        "altar_tap": (0.38, 4, electric, "altar", "红香入炉", 0.),
        "altar_pull": (0.4, 3, electric, "altar", "拔掉异常白香", 0.),
        "altar_restored": (0.68, 3, electric, "altar", "关二爷恢复", 0.),
        "morning_alarm": (1.25, 2, electric, "near", "成功醒来", -4.),
        "sleep_ready": (0.61, 2, electric, "bed", "床头提醒", 0.),
        "bed_warning": (1.0, 4, noises, "bed", "床底预兆", 0.),
        "lie_down": (0.69, 3, noises, "bed", "躺下", 0.),
        "spring_back": (0.81, 3, noises, "bed", "铁床回弹", 0.),
        "bed_token": (0.41, 3, noises, "bed", "床底冒出绿码", 0.),
        "mirror_warning": (0.81, 4, noises, "mirror", "镜子预兆", 0.),
        "mirror_empty": (0.48, 3, noises, "mirror", "空碗镜像", 0.),
        "ceiling_nut": (0.84, 4, noises, "ceiling", "楼上掉核桃", 0.),
        "walnut_roll": (0.86, 3, noises, "near", "核桃磕过水泥地", 0.),
        "mutation_shift": (0.58, 4, noises, "near", "物件悄悄变了", 0.),
        "brick_chip": (0.54, 4, noises, "near", "暗砖露出", 0.),
        "furniture_split": (0.56, 4, noises, "near", "异常家具消失", 0.),
        "upstairs_chair": (1.1, 3, noises, "ceiling", "楼上拖椅", -9.),
        "pipe_drain": (2.62, 2, noises, "pipe", "下水管走水", -10.),
        "distant_gate": (1.29, 2, noises, "outside", "楼下防盗门", -13.),
        "kitchen_sink": (1.88, 2, noises, "kitchen", "邻家碗碟", -12.),
    }
