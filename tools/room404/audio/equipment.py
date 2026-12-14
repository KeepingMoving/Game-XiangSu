"""Broadcast interference, crackling Bakelite controls and the wall telephone."""
import numpy as np

from acoustics import TAU, SR, random_curve, ticks


def buzz(s, start, seconds, hz, strength, grit=.15):
    """Motor hum or line frequency, with wow, slip and a rectified component."""
    n = ticks(seconds)
    phase = np.cumsum(TAU*hz*random_curve(s.rng, n, 7, .994, 1.007)/SR)
    wobble = random_curve(s.rng, n, 12, .68, 1.06)
    wav = .42*np.sin(phase) + .22*np.sin(2*phase+.63) + grit*np.tanh(4.1*np.sin(phase*3.))
    if seconds < 2:
        wobble *= np.minimum(1., np.sin(np.pi*np.arange(n)/n)*20)
    s.layer(start, wav*wobble, strength)


def static(s, center):
    s.wash(.003, center, .43, 321, 7550, .006, .021, 114, .69)
    for t in s.rng.uniform(.0, center-.026, 9):
        s.wash(t, s.u(.005, .024), s.u(.13, .51), 625, 9880, .0007, .006)
    s.body(.02, "plastic", .19, .78, .5)


def appliance(s):
    k = s.name
    if k in ("tube_idle", "snow_floor", "tape_bed", "radio_air", "line_air", "tuner_search"):
        n = s.duration
        if k == "tube_idle":
            s.wash(0., n, .48, 69, 461, .001, .001, 7, .09)
            s.wash(0., n, .077, 818, 5139, .001, .001, 18, .2)
            buzz(s, 0., n, 50.01, .6)
        elif k == "snow_floor":
            s.wash(0., n, .53, 238, 7261, .001, .001, 79, .21)
            s.wash(0., n, .401, 87, 842, .001, .001, 31, .27)
            buzz(s, 0., n, 49.99, .104)
        elif k == "tape_bed":
            s.wash(0., n, .31, 1134, 6346, .001, .001, 7, .09)
            s.wash(0., n, .12, 196, 985, .001, .001, 14, .28)
            buzz(s, 0., n, 84.4, .22)
            for i in np.arange(.046, n-.019, .44):
                s.wash(i, .024, .073, 492, 2934, .001, .019)
        elif k == "radio_air":
            s.wash(0., n, .18, 294, 4037, .001, .001, 15, .13)
            buzz(s, 0., n, 99.97, .049)
        elif k == "line_air":
            s.wash(0., n, .23, 255, 3490, .001, .001, 9, .18)
            buzz(s, 0., n, 49.98, .26)
            for t in s.rng.uniform(.18, n-.16, 4):
                s.wash(t, .019, .12, 688, 3624, .0003, .014)
        else:
            s.wash(0., n, .42, 316, 6040, .001, .001, 21, .26)
            s.wash(0., n, .194, 97, 589, .001, .001, 9, .73)
            s.squeal(n*.37, .56, 1077, .031, 312, 8, .14, 1)
        return s.finish(-6.8, 1.27, loop=True)
    if k in ("tv_on", "tv_off"):
        rising = k == "tv_on"
        s.hit(.012, "bakelite", .61, .87)
        s.hit(.047, "plastic", .48, 1.37, .64)
        s.body(.081, "panel", .31, .68, 1.26)
        buzz(s, .057, .344, 51, .22)
        s.squeal(.106, .29, 643 if rising else 4210, .063, 4784 if rising else 426, 11, .04, 1)
        s.wash(.085, .312, .26, 350, 6465, .036 if rising else .004, .132, 54, .61)
        for t in s.rng.uniform(.108, .463, 18):
            s.wash(t, .014, .216, 2100, 9026, .0005, .012)
    elif k in ("channel_cut", "cctv_relay", "radio_click", "tuner_lock", "ad_jam", "tape_end"):
        a = .028 if k != "channel_cut" else .05
        s.hit(.006, "bakelite", .57, 1.34, .87)
        s.hit(a+.009, "stick", .34, .92)
        if k == "channel_cut":
            s.wash(.047, .143, .53, 819, 6882, .018, .056, 63, .52)
            s.body(.173, "plastic", .26, 1.51)
        elif k == "cctv_relay":
            s.hit(.103, "iron", .25, 1.24, .5)
            s.hit(.124, "plastic", .29, 1.58, .53)
        elif k == "tape_end":
            s.hit(.155, "bakelite", .49, .77)
            s.scatter(.21, .287, 7, "card", .19)
            buzz(s, .159, .403, 82, .095)
        elif k == "ad_jam":
            static(s, .136)
            s.wash(.191, .117, .139, 110, 1366, .013, .079, 75, .57)
        elif k == "tuner_lock":
            s.wash(.024, .082, .31, 280, 3714, .006, .003)
    elif k in ("tube_snap", "tv_occupant", "signal_drop", "tv_shiver"):
        if k == "tube_snap":
            s.wash(.008, .085, .61, 177, 7425, .0004, .051, 121, .38, decay=.021)
            s.hit(.005, "plastic", .54, 1.43)
        else:
            static(s, .22 if k == "tv_occupant" else .36)
            s.body(.038, "panel", .32, 1.36, .71)
            s.squeal(.058, .214, 2272, .061, 519, 18, .24, 1)
            if k == "signal_drop":
                s.hit(.246, "glass", .37, .72, .64)
    elif k == "tuner":
        s.hit(.002, "plastic", .39, .77)
        s.rub(.024, .263, .16, (473, 1433), 64)
        s.wash(.056, .34, .31, 187, 5580, .034, .049, 111, .53)
        s.squeal(.084, .181, s.u(1225, 2736), .08, 447, 15, .09, 1)
        s.hit(.237, "stick", .31, .86)
    elif k == "wall_ring":
        # Two physical bells struck by a fast alternating armature.
        for group in (.012, .573):
            for i in range(9):
                t = group+i*.039+s.u(0., .006)
                p = .872 if i%2 else 1.108
                s.body(t, "brass", s.u(.37, .53), p, 1.12, .005)
                s.body(t+.003, "iron", .22, .916, .93, .007)
                s.hit(t, "bakelite", .165, 1.49)
            buzz(s, group, .315, 24.8, .14)
    elif k in ("lift", "hang"):
        up = k == "lift"
        s.hit(.012, "bakelite", .57, 1.18 if up else .89)
        s.hit(.074 if up else .043, "plastic", .52, .77, 1.12)
        s.hit(.106, "bakelite", .41, .91)
        s.scatter(.091, .151, 5, "brass", .083, scale=.76)
        s.rub(.106, .236, .159, (234, 2140), 42)
        if up:
            s.wash(.184, .214, .079, 271, 3034, .036, .064)
        else:
            s.body(.053, "oak", .41, .73)
    elif k in ("dial_contact", "disconnect"):
        s.hit(.006, "bakelite", .53, 1.62, .6)
        s.wash(.005, .023, .49, 468, 4340, .001, .007)
        if k == "disconnect":
            s.hit(.049, "plastic", .28, .9, .54)
            s.wash(.024, .093, .183, 245, 3030, .003, .015)
    elif k == "dial_return":
        s.rub(.009, .428, .29, (312, 2574), 61)
        for i in range(9):
            t = .016+.392*(i/8)**.83
            s.hit(t, "stick", .34, .75, .49)
            s.body(t+.01, "bakelite", .25, .91, .45)
        s.hit(.436, "bakelite", .53, .91, .67)
    elif k in ("busy_line", "dial_tone"):
        # Telephone signalling at 450 Hz; no musical content.
        for onset in ([.01, .71] if k == "busy_line" else [.01]):
            t = np.arange(ticks(.35 if k == "busy_line" else .694))/SR
            envelope = np.minimum(1., np.minimum(t, t[-1]-t)*251.)
            s.layer(onset, np.sin(TAU*450.*t)*envelope, .25)
            s.wash(onset, t[-1], .014, 306, 3411, .004, .016)
    elif k == "show_room":
        # A set-recorded cup and tiny chair noise under the shot reverse shot.
        s.rub(.006, .267, .15, (117, 1025), 36)
        s.hit(.235, "ceramic", .37, .95)
        s.body(.237, "wood", .18, 1.1)
        s.room(.13)
    else:
        raise KeyError(k)
    if k not in ("busy_line", "dial_tone", "disconnect"):
        s.room(.128, .69)
    return s.finish(-5.4, 1.51)


def specs():
    items = [
        ("tube_idle", 7., 1, "tv", "电视机壳", -26.),
        ("snow_floor", 6., 1, "tv", "四台雪花", -17.),
        ("tape_bed", 8., 1, "radio", "磁带底声", -23.),
        ("radio_air", 6., 1, "radio", "收音机锁定", -28.),
        ("line_air", 5., 1, "near", "听筒底噪", -30.),
        ("tuner_search", 7., 1, "radio", "空台搜索", -20.),
        ("tv_on", .62, 2, "tv", "电视通电", -1.),
        ("tv_off", .58, 2, "tv", "电视断电", -1.),
        ("channel_cut", .32, 4, "tv", "切台与失锁", -3.),
        ("cctv_relay", .29, 4, "tv", "监控接通", -2.),
        ("radio_click", .22, 4, "radio", "开关收音机", -2.),
        ("tuner_lock", .19, 4, "radio", "锁台", -3.),
        ("ad_jam", .37, 4, "tv", "插播广告", -6.),
        ("tube_snap", .21, 4, "tv", "异常电弧", -8.),
        ("tv_occupant", .35, 3, "tv", "显像管异动", -3.),
        ("signal_drop", .57, 3, "tv", "图像断裂", -4.),
        ("tv_shiver", .48, 3, "tv", "电视前兆", -3.),
        ("tape_end", .75, 2, "radio", "带尾卷空", -1.),
        ("tuner", .46, 4, "radio", "调频", -4.),
        ("wall_ring", 1.19, 4, "phone", "机械双铃", 0.),
        ("lift", .56, 4, "phone", "摘机", -3.),
        ("hang", .45, 4, "phone", "挂机", -1.),
        ("dial_contact", .107, 4, "near", "拨盘触点", -8.),
        ("dial_return", .51, 4, "near", "拨盘回弹", -6.),
        ("disconnect", .23, 3, "near", "线路断开", -7.),
        ("busy_line", 1.14, 1, "near", "无法接通", -20.),
        ("dial_tone", .74, 1, "near", "拨号音", -23.),
        ("show_room", .85, 2, "tv", "港剧室内杯座声", -11.)]
    return {key: (seconds, count, appliance, at, text, gain, "loop" if seconds >= 4 else "")
            for key, seconds, count, at, text, gain in items}
