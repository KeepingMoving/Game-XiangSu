"""Room-scale fracture, ritual receipts, lease signing, alley and audit cues."""
import numpy as np

from acoustics import SR, ticks, band
from house import papers
from equipment import buzz


def strike(s):
    k = s.name
    if k in ("breach_crack", "audit_entry", "document_drop"):
        focus = k == "breach_crack"
        hefty = k == "audit_entry"
        s.hit(.012, "concrete" if focus else "oak", .76, .78)
        s.body(.006, "lintel", .63, .84, 1.42)
        s.wash(.017, .138, .43, 146, 3845, .004, .091, 68, .65)
        if hefty:
            s.body(.029, "panel", .78, .82, 1.69)
            s.hit(.157, "iron", .42, .65)
            s.scatter(.111, .351, 17, "chain", .31)
            s.body(.187, "lintel", .5, .77)
        elif focus:
            s.wash(.0, .379, .3, 88, 541, .024, .138, 55, .6)
            s.rub(.063, .26, .179, (643, 6100), 115, .59)
        else:
            s.hit(.048, "card", .73)
            papers(s, .017, .435, .8)
    elif k == "wall_collapse":
        s.body(.003, "concrete", .88, .63, 2.47)
        s.body(.052, "oak", .55, .82, 1.82)
        s.rub(.056, .692, .4, (72, 1901), 87, .41)
        s.scatter(.077, .802, 18, "concrete", .53, scale=2.1, tail=1.23)
        s.scatter(.156, 1.005, 49, "stick", .41, scale=.92)
        s.wash(.128, .981, .28, 474, 5315, .019, .567, 167, .61)
    elif k == "mirror_turn":
        # Worn pivot drags before the framed mirror lands against its stop.
        s.hit(.016, "wood", .54, 1.12, .68)
        s.rub(.034, .243, .34, (314, 2146), 42, .65)
        s.squeal(.064, .186, 756, .11, 297, 22, .21)
        s.hit(.284, "brass", .18, .83, .58)
        s.body(.299, "glass", .22, .84, .82)
        s.hit(.315, "wood", .36, .77, 1.2)
    elif k == "bowl_drop":
        s.hit(.016, "ceramic", .42, .89, .86)
        s.body(.023, "oak", .64, .76, 1.34)
        s.hit(.052, "ceramic", .16, .92, .58)
        s.rub(.079, .161, .16, (151, 1976), 73, .32)
        s.scatter(.218, .095, 3, "stick", .26, .83)
    elif k == "hall_dark":
        # The unpowered armature falls back against the cover, without a buzz.
        s.body(.006, "plastic", .65, .82, .64)
        s.hit(.017, "iron", .17, 1.09, .48)
        s.hit(.059, "bakelite", .42, .87, .91)
        s.wash(.064, .071, .14, 235, 1485, .002, .029, 44, .51)
    elif k == "glass_stress":
        s.wash(.019, .529, .23, 680, 3810, .022, .133, 92, .88)
        s.squeal(.118, .442, 1563, .134, 599, 66, .27)
        s.body(.042, "glass", .19, .92, .93)
        s.scatter(.332, .252, 15, "glass", .17, tail=.39)
    elif k == "chips":
        s.scatter(.018, .258, 12, "wood", .41, scale=1.88, tail=.32)
        s.scatter(.001, .24, 16, "stick", .34, scale=.8, tail=.48)
        s.hit(.015, "plastic", .35, 1.42)
        s.wash(.01, .186, .27, 420, 6311, .004, .131, 82, .38)
    elif k == "flash_relay":
        s.hit(.019, "bakelite", .63, .85)
        s.scatter(.046, .177, 8, "stick", .27, scale=1.27, tail=.56)
        s.wash(.003, .497, .45, 214, 5337, .061, .376, 120, .58)
        s.squeal(.151, .279, 2703, .069, 1041, 29, .04, 1)
    elif k == "slide_switch":
        s.hit(.026, "bakelite", .5, .73)
        s.rub(.041, .128, .47, (304, 2010), 84, .41)
        s.scatter(.057, .068, 6, "card", .31)
        s.hit(.136, "stick", .28, .97, .7)
    elif k == "ad_spit":
        buzz(s, .017, .591, 99, .133)
        s.scatter(.026, .171, 9, "plastic", .215, scale=1.14)
        papers(s, .119, .369, .52)
        papers(s, .279, .467, .69, 1.23)
    elif k == "keyboard":
        for i in range(13):
            t = .016+i*.09+s.u(-.012, .016)
            s.hit(t, "plastic", s.u(.14, .38), s.u(1.29, 1.63), .42)
            s.hit(t+.041, "stick", .17, s.u(.89, 1.21), .61)
        s.body(1.16, "wood", .24, 1.18)
    else:
        raise KeyError(k)
    s.room(.219, 1.21, .106)
    return s.finish(-6.1, 1.53)


def money(s):
    k = s.name
    if k in ("abacus", "abacus_clear"):
        # Several worn wooden beads collide with the beam in a ragged cluster.
        for xt in ([.017, .228, .418] if k == "abacus" else [.026, .124]):
            for j in range(5):
                t = xt+.015*j+s.u(-.007, .007)
                s.hit(t, "wood", s.u(.18, .38), s.u(1.67, 2.32), .39)
                s.body(t+.003, "stick", .34, 1.31, .48)
            s.body(xt+.105, "wood", .26, .91, .77)
    elif k == "rental_keys":
        s.rub(.005, .209, .28, (246, 3710), 63)
        s.scatter(.096, .244, 17, "brass", .42, .92)
        s.hit(.33, "wood", .58)
        s.hit(.362, "iron", .48, .74)
    elif k in ("debit", "refund", "coin_change"):
        s.hit(.023, "brass", .61, 1.32, 1.44)
        s.hit(.059, "wood", .34, 1.52)
        for j in range(6 if k == "coin_change" else 3):
            t = .091+.268*(1.-.736**j)
            s.hit(t, "iron", .34*.83**j, s.u(1., 1.6), .63)
        if k != "debit":
            papers(s, .143, s.duration-.16, .41, 1.52)
    else:
        raise KeyError(k)
    s.room(.17, .88, .058)
    return s.finish(-6.2, 1.54)


def specs():
    items = [
        ("breach_crack", .52, 4, "near", "违约近景重压", -3.),
        ("audit_entry", .95, 3, "door", "查房铁门撞框", 0.),
        ("document_drop", .56, 3, "near", "退租清点落桌", -3.),
        ("abacus", .63, 4, "near", "算盘扣款", -2.),
        ("abacus_clear", .36, 3, "near", "清算盘", -2.),
        ("debit", .43, 4, "near", "扣款触点", -3.),
        ("refund", .69, 4, "near", "退还纸钞", -2.),
        ("coin_change", .87, 3, "near", "找零", -3.),
        ("wall_collapse", 1.35, 3, "west", "西墙碎落", 0.),
        ("mirror_turn", .69, 3, "lease", "应急镜翻转与轴销", 1.5),
        ("hall_dark", .29, 3, "bulb", "楼道灯熄灭回弹", -2.),
        ("bowl_drop", .61, 3, "wang", "楼道放下饺子碗", -4.),
        ("glass_stress", .79, 4, "mirror", "镜面裂纹", -1.),
        ("flash_relay", .66, 3, "liu", "键盘与闪光", 1.),
        ("chips", .39, 5, "near", "近处碎片", -4.),
        ("slide_switch", .31, 3, "near", "倒戈换幻灯片", -3.),
        ("ad_spit", .83, 3, "door", "门缝传单", 0.),
        ("keyboard", 1.34, 3, "door", "隔门机械键盘", 0.),
        ("rental_keys", .72, 3, "near", "签约钥匙串", -3.)]
    cash = {"abacus", "abacus_clear", "rental_keys", "debit", "refund", "coin_change"}
    return {k: (d, n, money if k in cash else strike, at, text, g) for k,d,n,at,text,g in items}
