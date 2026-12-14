"""Close-up work, fabrics, ceramics and drawers, recorded as one take per event."""
import numpy as np

from acoustics import SR, TAU, ticks


def water(s, at, seconds, depth=1., amount=1.):
    """Broad stream plus aperiodic, pressure-dependent air entrainment."""
    n = ticks(seconds)
    t = np.arange(n)/n
    flow = (.3+.7*np.sin(t*np.pi)**.5)*(.82+.18*np.sin(t*12.1+1.4)**2)
    s.wash(at, seconds, .47*amount, 365, 4470, .08, .09, 29, .43, flow)
    s.wash(at, seconds, .51*amount, 89, 480, .13, .084, 14, .6, flow)
    for _ in range(round(297*seconds)):
        pos = s.u(0., .993)
        hz = s.u(390., 2530.)*depth*(1.+pos*.28)
        d = s.u(.0036, .017)
        local = np.arange(ticks(d*4))/SR
        y = np.sin(TAU*hz*local*(1.+local*s.u(2., 12.)))*np.exp(-local/d)
        s.layer(at+pos*seconds, y, s.u(.016, .154)*flow[int(n*pos)]*amount)
    for _ in range(round(seconds*6)):
        q = s.u(.0, .86)
        s.body(at+q*seconds, "plastic", s.u(.075, .22)*amount, depth*s.u(.37, .97), .61)


def vessel(s, key):
    if key == "pour_flask":
        s.hit(.01, "plastic", .43, .76, .71)
        s.body(.068, "ceramic", .26, .72, 1.1)
        water(s, .067, .945, s.u(.92, 1.1))
        for i in range(4):
            s.body(i*.205+.14, "ceramic", .127, .57+i*.13, 1.)
        s.wash(.91, .213, .29, 170, 808, .031, .125, 45, .7)
    elif key == "cup_filled":
        s.body(.0, "ceramic", .32, 1.26, .92)
        s.rub(.018, .11, .28, (630, 7900), 132)
        s.wash(.045, .482, .31, 1900, 8500, .075, .235, 82, .41)
        water(s, .029, .16, 1.14, .31)
    elif key == "fog_glass":
        s.rub(.002, .127, .14, (120, 923), 38)
        s.wash(.027, .562, .37, 680, 5682, .147, .186, 48, .24)
        s.wash(.068, .532, .19, 3318, 9900, .21, .133, 195, .39)
    elif key == "fog_bead":
        s.body(.013, "glass", .19, .81, .39)
        water(s, .016, .12, 1.51, .36)
        s.wash(.084, .2, .077, 1230, 7830, .02, .12)
    elif key == "mop_stain":
        s.body(.012, "wood", .37, .65)
        for a, d, f in ((.027, .568, .84), (.644, .607, 1.05)):
            s.rub(a, d, .29, (121, 874), 39, .59)
            s.rub(a+.026, d-.085, .19, (679, 5798), 108, .54)
            s.wash(a, d, .32, 92, 782, .17, .201, 45, .42)
            water(s, a+.05, d-.112, f, .29)
            s.squeal(a+.102, d*.5, 472*f, .046, 393, 37, .2)
        s.body(.612, "heel", .19, .96)
    elif key == "mop_lift":
        s.rub(.004, .159, .33, (73, 1823), 52)
        water(s, .043, .215, .74, .67)
        s.hit(.234, "wood", .21, .67, .73)
    elif key == "vent_turn":
        s.hit(.005, "iron", .32, 1.27, .59)
        for t in (.046, .27, .517):
            s.rub(t, .129, .29, (347, 4332), 87)
            s.squeal(t, .118, s.u(678, 1560), .123, 883, 163, .36, 4)
            s.scatter(t+.091, .046, 4, "iron", .185, .87, tail=.29)
    elif key == "vent_release":
        s.hit(.013, "iron", .5, .41, 1.27)
        s.body(.029, "panel", .57, 1.3, .78)
        for i in range(6):
            s.hit(.09+.33*(1.-.71**i), "brass", .31*(.79**i), 1.13, .36)
    elif key == "eat_dumpling":
        s.body(.014, "ceramic", .24, .92, 1.)
        for t in (.137, .359, .544):
            s.rub(t, .113, .186, (300, 3100), 47, .62)
            water(s, t+.008, .048, .63, .35)
        s.body(.684, "heel", .21, .91, .74)
        s.wash(.675, .151, .23, 247, 1119, .021)
    elif key == "mirror_meal":
        s.body(.015, "ceramic", .21, 1.14, 1.)
        for t, d in ((.058, .355), (.487, .224)):
            water(s, t, d, .72, .73)
            s.squeal(t, d, 256, .14, 634, 58, .38)
            s.wash(t, d, .48, 515, 2220, .084, .013, 52, .7)
        s.hit(.697, "stick", .32, 1.19)
    else:
        raise KeyError(key)


def papers(s, at, seconds, gain, stiff=1.):
    span = seconds*.86
    s.rub(at, span, gain*.45, (538*stiff, 7726*stiff), 84, .58)
    s.wash(at, span, gain*.58, 173*stiff, 1039*stiff, span*.32, span*.37, 47, .52)
    for i in range(round(35*seconds)+2):
        t = at+span*s.u(.05, .88)
        s.wash(t, s.u(.008, .039), s.u(.05, .315)*gain, 1530, 9687, .001, .009)
    s.body(at+span*.74, "card", gain*.5, stiff, .79)


def handling(s, key):
    stuff = {
        "take_flask": ("plastic", .72, "glass", .78), "take_mop": ("wood", .77, "heel", 1.31),
        "take_bowl": ("ceramic", .88, "wood", .79), "take_driver": ("iron", 1.08, "plastic", 1.25),
        "take_tape": ("card", .83, "plastic", 1.16), "take_incense": ("stick", 1.27, "wood", 1.51),
        "take_carton": ("card", .77, "card", .94), "serve_hot": ("ceramic", .92, "stick", 1.11),
        "dry_refused": ("card", 1.21, "plastic", 1.71), "belt_select": ("plastic", .94, "card", .93),
        "desk_setdown": ("wood", 1.04, "oak", .86), "calendar_glass": ("glass", 1.1, "stick", .75),
    }
    material, p, extra, q = stuff["desk_setdown" if key.startswith("desk_") else key]
    d = s.duration
    s.rub(.012, d*.55, .29, (116, 2130), 37, .5)
    s.hit(.038, material, .66, p*s.u(), .83)
    s.hit(.29*d, extra, .27, q*s.u(), .7)
    if key == "take_flask":
        s.scatter(.075, .169, 5, "brass", .15, scale=.85)
        water(s, .067, .26, .48, .34)
    elif key in ("take_carton", "take_tape", "dry_refused"):
        papers(s, .018, d*.71, .6, 1.31)
    elif key in ("take_mop", "take_incense"):
        s.rub(.103, d*.5, .23, (428, 5950), 96)
        s.scatter(.119, d*.37, 5, "stick", .19)
    elif key.startswith("desk_"):
        # Variation within one material. The game chooses from the actual item.
        m = {"desk_setdown":"card", "desk_iron":"iron", "desk_plastic":"plastic",
             "desk_bowl":"ceramic", "desk_wood":"stick", "desk_flask":"glass"}[key]
        s.hit(.051, m, .58, s.u(.87, 1.24), .61)
        if m == "card":
            papers(s, .064, .18, .45)


def drawer(s, key):
    d = s.duration
    if key in ("altar_slide", "cabinet_slide", "search_desk", "closet_move"):
        scale = {"altar_slide": 1.08, "cabinet_slide": .92, "search_desk": 1.32, "closet_move": .68}[key]
        s.hit(.015, "wood", .56, scale)
        s.rub(.041, d*.67, .47, (97*scale, 790*scale), 46, .44)
        s.rub(.067, d*.56, .17, (310*scale, 2383*scale), 102, .45)
        s.squeal(.108, d*.42, 238*scale, .23, s.u(162, 422)*scale, 34, .18, 6)
        s.hit(.73*d, "oak", .56, scale)
        s.scatter(.73*d, d*.101, 4, "iron" if key == "cabinet_slide" else "stick", .13)
        if key == "search_desk":
            papers(s, .19, .39, .51)
        if key == "closet_move":
            s.rub(.32, .43, .32, (175, 1204), 37, .53)
    elif key == "curtain_pull":
        s.wash(.035, .69, .29, 193, 1342, .21, .27, 67, .35)
        for i in range(9):
            at = .021+i*.068+s.u(0., .033)
            s.hit(at, "plastic", s.u(.083, .242), 1.9, .72)
            s.rub(at, .055, .18, (450, 2783), 93)
        s.hit(.681, "wood", .19, .78)
        s.wash(.38, .47, .243, 204, 2244, .071, .21, 71, .51)
    elif key in ("lift_pillow", "search_coat", "bag_out", "search_bin", "clothes"):
        material = {"lift_pillow": (67, 1030), "search_coat": (243, 3480),
                    "bag_out": (719, 7800), "search_bin": (461, 4210), "clothes": (334, 2980)}[key]
        s.rub(.002, d*.62, .47, material, 74, .63)
        s.rub(d*.42, d*.54, .5, material, 127, .7)
        if key == "search_coat":
            s.scatter(.237, .135, 3, "plastic", .17, scale=1.21)
        if key == "search_bin":
            s.body(.075, "plastic", .41, .61, 1.6)
            s.scatter(.165, .36, 8, "plastic", .32)
            papers(s, .28, .48, .36)
        if key == "lift_pillow":
            s.body(.024, "heel", .47, .56, 1.32)
            s.wash(.26, .38, .27, 96, 491, .036, .197)
        if key == "bag_out":
            papers(s, .07, .61, .53, 1.49)
            s.body(.61, "plastic", .31, .51)
    else:
        raise KeyError(key)


def stationery(s, key):
    if key == "menu_clasp":
        # Soft metal clasp on the tenant's key tag, without a pitched chime.
        s.hit(.004, "brass", .34, s.u(.91,1.11), .54)
        s.body(.003, "plastic", .42, .94, .67)
        s.hit(s.u(.029,.047), "stick", .18, .85, .49)
    elif key == "answer_leaf":
        papers(s, .001, s.duration*.78, .59, s.u(.9,1.34))
        s.rub(.016, .09, .24, (530, 4480), 87, .73)
    elif key in ("notice_peel", "peephole_tape", "lease_tear"):
        s.hit(.0, "card", .36, .73)
        n = round(s.duration*99)
        for i in range(n):
            t = .021+s.duration*.74*((i/n)**1.19)
            s.wash(t, .015, s.u(.161, .63), 560, 8340, .0006, .007)
        s.squeal(.044, s.duration*.67, 811, .16, 1424, 154, .42, 4)
        papers(s, s.duration*.66, s.duration*.32, .79)
    elif key in ("truth_pencil", "job_mark", "pencil_sign"):
        count = {"truth_pencil": 3, "job_mark": 2, "pencil_sign": 5}[key]
        d = s.duration/count
        for i in range(count):
            t = d*i+.003
            s.hit(t, "stick", .15, .85, .45)
            s.rub(t+.007, d*.69, .39, (987, 7120), 113, .55)
            s.squeal(t+.013, d*.48, 1284, .043, 1653, 66, .25)
    elif key in ("honor_stamp", "forfeit_stamp", "seal_release"):
        force = key == "forfeit_stamp"
        s.body(.024, "oak", .84 if force else .48, .83 if force else 1.17)
        s.hit(.023, "wood", .86, .93 if force else 1.35)
        s.wash(.021, .071, .42, 132, 5297, .001, .03, decay=.023)
        papers(s, .035, s.duration*.44, .63)
        s.hit(.194 if force else .134, "plastic", .22, .85)
    else:
        stiff = {"journal_flip": .86, "notice_read": 1.21, "calendar_flip": .92,
                 "take_paper_money": 1.62, "paper_offer": 1.17, "take_noodles": 1.74,
                 "offer_rub": .94, "contract_open": .82}[key]
        n = s.duration
        papers(s, .01, n*.87, .82, stiff)
        if key == "take_noodles":
            s.rub(.016, .344, .42, (2127, 9411), 161)
            s.scatter(.169, .099, 14, "stick", .09, scale=1.94)
        if key == "journal_flip":
            s.hit(.085, "wood", .29, .75)
        if key == "offer_rub":
            s.scatter(.422, .24, 5, "stick", .32)
            s.wash(.66, .24, .38, 580, 6859, .042, .112, 149, .7)


TOOLS = {
    vessel: "pour_flask cup_filled fog_glass fog_bead mop_stain mop_lift vent_turn vent_release eat_dumpling mirror_meal",
    handling: "take_flask take_mop take_bowl take_driver take_tape take_incense take_carton serve_hot dry_refused belt_select desk_setdown desk_iron desk_plastic desk_bowl desk_wood desk_flask calendar_glass",
    drawer: "altar_slide cabinet_slide search_desk closet_move curtain_pull lift_pillow search_coat bag_out search_bin clothes",
    stationery: "menu_clasp answer_leaf notice_peel peephole_tape lease_tear truth_pencil job_mark pencil_sign honor_stamp forfeit_stamp seal_release journal_flip notice_read calendar_flip take_paper_money paper_offer take_noodles offer_rub contract_open"
}


def make(s):
    for generator, keys in TOOLS.items():
        if s.name in keys.split():
            generator(s, s.name)
            break
    else:
        raise KeyError(s.name)
    s.room(.116)
    return s.finish(-5.4, 1.55)


def specs():
    return {
        "menu_clasp": (.17, 5, make, "near", "菜单钥匙扣", -10.),
        "answer_leaf": (.17, 5, make, "near", "盘问翻纸", -9.),
        "pour_flask": (1.15, 4, make, "near", "暖水瓶倒水", 0.),
        "cup_filled": (0.54, 3, make, "near", "热面泡好", 0.),
        "fog_glass": (0.62, 3, make, "near", "热碗熏玻璃", 0.),
        "fog_bead": (0.29, 3, make, "near", "镜面或窗上显字", 0.),
        "mop_stain": (1.32, 4, make, "strip", "拖黑脚印", 0.),
        "mop_lift": (0.39, 3, make, "strip", "拖净收尾", 0.),
        "vent_turn": (0.72, 4, make, "vent", "开通风口", 0.),
        "vent_release": (0.47, 3, make, "vent", "通风盖松开", 0.),
        "eat_dumpling": (0.86, 3, make, "near", "吃饺子", 0.),
        "mirror_meal": (0.81, 4, make, "mirror", "周明嗦面", 0.),
        "take_flask": (0.45, 3, make, "near", "拿暖水瓶", 0.),
        "take_mop": (0.52, 3, make, "near", "拿拖把", 0.),
        "take_bowl": (0.43, 3, make, "near", "捧起热饺子", 0.),
        "take_driver": (0.33, 3, make, "near", "拾取螺丝刀", 0.),
        "take_tape": (0.28, 2, make, "near", "黑胶带入手", 0.),
        "take_incense": (0.29, 3, make, "near", "拾取红香或白香", 0.),
        "take_carton": (0.36, 3, make, "near", "拿起烟盒", 0.),
        "serve_hot": (0.46, 3, make, "mirror", "递热面", 0.),
        "dry_refused": (0.34, 2, make, "mirror", "递干面被拒", 0.),
        "belt_select": (0.24, 4, make, "near", "切换手持物", -6.),
        "desk_setdown": (0.31, 4, make, "desk", "纸包放回书桌", 0.),
        "desk_iron": (.31, 3, make, "desk", "金属工具落桌", -1.),
        "desk_plastic": (.31, 3, make, "desk", "塑料壳放回书桌", 0.),
        "desk_bowl": (.35, 3, make, "desk", "瓷碗放回书桌", -.8),
        "desk_wood": (.34, 3, make, "desk", "木柄与线香碰桌", 0.),
        "desk_flask": (.36, 3, make, "desk", "玻璃内胆轻响", -.8),
        "calendar_glass": (0.26, 3, make, "table", "黄历下方玻璃", 0.),
        "altar_slide": (0.78, 4, make, "altar", "拉供桌抽屉", 0.),
        "cabinet_slide": (0.79, 3, make, "cabinet", "拉柜子", 0.),
        "search_desk": (0.67, 4, make, "desk", "翻书桌", 0.),
        "closet_move": (0.78, 4, make, "wardrobe", "进出衣柜", 0.),
        "curtain_pull": (0.86, 4, make, "window", "窗帘开合", -3.),
        "lift_pillow": (0.68, 3, make, "bed", "掀枕头", 0.),
        "search_coat": (0.77, 4, make, "coat", "摸风衣口袋", 0.),
        "bag_out": (0.89, 3, make, "bin", "倒垃圾", 0.),
        "search_bin": (0.83, 4, make, "bin", "翻垃圾桶", 0.),
        "clothes": (0.43, 4, make, "near", "肩袖摩擦", -10.),
        "notice_peel": (0.77, 3, make, "door", "掀下歪章通知", 0.),
        "peephole_tape": (0.66, 3, make, "door", "黑胶带封猫眼", 0.),
        "lease_tear": (1.12, 3, make, "near", "合同裂开", 0.),
        "truth_pencil": (0.36, 4, make, "near", "发现真相", -6.),
        "job_mark": (0.19, 4, make, "near", "杂活打勾", -6.),
        "pencil_sign": (0.65, 6, make, "near", "结局六落笔", -6.),
        "honor_stamp": (0.29, 4, make, "near", "荣誉印章", 0.),
        "forfeit_stamp": (0.51, 4, make, "near", "违约收据", 0.),
        "seal_release": (0.44, 3, make, "near", "印泥脱落", 0.),
        "journal_flip": (0.49, 4, make, "near", "手账开合与杂活单", -3.),
        "notice_read": (0.46, 4, make, "near", "翻门边通知或旧票据", 0.),
        "calendar_flip": (0.56, 4, make, "table", "翻老黄历", 0.),
        "take_paper_money": (0.41, 3, make, "near", "取出冥币", 0.),
        "paper_offer": (0.46, 3, make, "near", "用纸钞处理异常", 0.),
        "take_noodles": (0.4, 3, make, "near", "拿干泡面", 0.),
        "offer_rub": (1.0, 3, make, "altar", "供上烟盒物品", -3.),
        "contract_open": (0.92, 3, make, "near", "租约抻开", 0.),
    }
