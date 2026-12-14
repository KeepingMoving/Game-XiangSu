"""Steel gate, chain, lock and peephole. A visit plays one complete recording."""
from acoustics import Sound

RHYTHMS = {
    "knock_normal": [(0, .237, .692), (0, .317, .723), (0, .256, .573),
                     (0, .292, .809), (0, .35, .752)],
    "knock_heavy": [(0, .482, 1.036), (0, .508, .964), (0, .419, 1.12),
                    (0, .545, 1.192), (0, .413, .89)],
    "knock_guard": [(0, .39, 1.09)] * 3,
}


def knock(name, index):
    rhythm = RHYTHMS[name][index]
    heavy = name == "knock_heavy"
    s = Sound(name, index, rhythm[-1]+.54)
    # A fixed door with a different contact patch and loose hardware per hit.
    for j, offset in enumerate(rhythm):
        t = offset+.023
        force = [1., .87, .95][j]*s.u(.93, 1.06)
        s.body(t+.001, "knuckle", force*(.84 if heavy else 1.),
               s.u(.75, .86) if heavy else s.u(.93, 1.08), 1.)
        s.wash(t, .043, 1.18*force, 420, 3420 if heavy else 4240, .00055, .011, decay=.009)
        s.wash(t+.003, .089, .85*force, 131, 1505, .0022, .027, decay=.024)
        s.body(t+.002, "panel", force*(1.07 if heavy else .72), 1., .97 if heavy else .83, .007)
        s.body(t+.008, "lintel", force*(.85 if heavy else .34), 1., 1.1, .012)
        s.body(t+.009, "iron", .155*force, .77, .73, .028)
        s.scatter(t+.031, .102 if heavy else .07, 7 if heavy else 4, "chain",
                  .178 if heavy else .104, scale=.78)
        if heavy:
            s.hit(t+.045, "wood", .26, .85)
            s.body(t+.051, "panel", .39, 1., .91, .009)
    s.room(.35, size=1.11, decay=.108)
    return s.finish(-2.7 if heavy else -3.4, drive=1.81)


def guard(s):
    if s.name == "guard_chalk":
        for i in range(6):
            at = .035+.208*i+s.u(-.028, .028)
            s.hit(at, "stick", .23, .84, .63)
            s.rub(at+.006, s.u(.099, .175), .62, (1050, 7000), 82)
            if i in (1, 4):
                s.squeal(at+.013, .089, 2420, .25, 1708, 59, .15)
    elif s.name == "guard_erase":
        for t in (.006, .235):
            s.rub(t, .197, .48, (200, 2100), 29, .75)
        s.hit(.549, "stick", .26)
        for t in (.561, .721, .829):
            s.rub(t, .087, .52, (1100, 7000), 62)
        s.squeal(.712, .153, 1680, .14, 2273, 26)
    elif s.name == "guard_rail":
        s.hit(.035, "iron", .73, .64, 2.42)
        s.body(.038, "panel", .88, 1.64, 2.01)
        s.scatter(.064, .19, 4, "chain", .16)
        s.room(.21, size=1.8, decay=.17)
    elif s.name == "guard_lamp":
        for t in (.012, .165, .43):
            s.wash(t, .115, .35, 450, 7560, .002, .04, 188, 1.)
            s.squeal(t, .105, 115, .23, 94, 72, .19, 6)
        for t in (.656, .875):
            s.squeal(t, .023, 915, .115, 1333, 290, .31)
            s.wash(t, .047, .23, 680, 5200, .001, .02, decay=.014)
            s.body(t, "panel", .32, 1., .59)
    elif s.name == "guard_scratch":
        for t, d in ((.018, .32), (.415, .18), (.68, .47)):
            s.hit(t, "panel", .37, 1., .54)
            s.rub(t, d, .47, (620, 4560), 106)
            s.squeal(t, d, s.u(840, 1380), .24, s.u(447, 1835), 47, .2, 3)
    elif s.name == "guard_board":
        s.rub(.029, .19, .41, (190, 1420), 33)
        s.hit(.208, "wood", .58, 1.3)
        s.scatter(.217, .115, 4, "stick", .27)
    else:
        raise KeyError(s.name)
    s.room(.18)
    return s.finish(-5.8)


def hardware(s):
    if s.name in ("door_chain", "door_unchain"):
        opened = s.name == "door_unchain"
        t = .04 if opened else .28
        s.hit(t, "iron", .63, .73, .91)
        s.body(t+.005, "panel", .57, 1., .65)
        s.hit(t+.054, "bakelite", .39, .93)
        s.scatter(.08 if opened else .011, .27, 19, "chain", .55, fall=.56)
        s.rub(.116, .145, .27, (850, 4030))
    elif s.name == "lock_pick":
        for t in (.02, .184, .276, .564):
            s.hit(t, "iron", .48, s.u(.72, .92), .63)
            s.body(t, "panel", .29, 1., .6)
            s.scatter(t, .086, 4, "brass", .19)
        s.squeal(.276, .179, 792, .09, 730, 77, .36)
        s.rub(.28, .227, .19, (443, 1955))
    elif s.name == "peephole_shift":
        s.rub(.006, .188, .4, (145, 1520), 32, .7)
        s.rub(.074, .138, .12, (820, 6470), 98, .75)
        s.hit(.106, "brass", .093, .82, .47)
        s.body(.121, "plastic", .13, .63)
    elif s.name == "door_handle":
        s.hit(.023, "iron", .41, .77)
        s.squeal(.035, .118, 471, .058, 383, 86, .25, 4)
        s.hit(.147, "wood", .38, .73)
        s.hit(.26, "iron", .28, .84)
        s.body(.276, "panel", .52)
    else:
        raise KeyError(s.name)
    s.room(.13)
    return s.finish(-5.1)
