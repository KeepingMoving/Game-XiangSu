"""Rebuild Room 404's mono effects with NumPy and SciPy. No sample library.

    python tools/room404/foley.py --output EXTERNAL_DIRECTORY [--check]

Times are seconds. Modal frequencies model individual props. Each cue gets a
stable seed so that an edit to one surface never changes an unrelated sound.
"""
import argparse
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from legacy_paths import BANK as BANK_DIR, stage
from struct import pack
import wave
from zlib import crc32

import numpy as np
from scipy import signal

RATE = 32_000
DEST = BANK_DIR / "audio" / "fx"
LOOPS = {"hum": 8.0, "crt": 3.0}
# Duration, loudest 100 ms RMS in dBFS, early-reflection level.
CUES = {
    "step1": (.35, -24, .15), "step2": (.35, -24, .15), "step3": (.35, -24, .15),
    "jump": (.39, -23, .14), "land": (.47, -20, .21),
    "paper": (.42, -20, .05), "click": (.12, -20, .02), "door": (1.15, -19, .23),
    "knock": (1.28, -16, .32), "glass": (.96, -19, .22), "tap": (.54, -18, .21),
    "switch": (.45, -17, .18), "cabinet": (.85, -19, .22), "cough": (1.27, -19, .23),
    "crt": (LOOPS["crt"], -25, .00), "crack": (1.50, -16, .26), "thud": (.55, -16, .24),
    "kick": (1.35, -15, .35), "stamp": (.42, -16, .09), "fragments": (.85, -20, .17),
    "pulse": (.29, -19, .13), "coin": (.76, -21, .12), "flutter": (1.05, -21, .09),
    "hum": (LOOPS["hum"], -25, .00), "clock": (.14, -23, .14), "breath": (2.1, -22, .04),
    "alarm": (.48, -21, .05), "sparkle": (.94, -22, .16),
    "keys": (.84, -19, .12), "unlock": (.72, -18, .18), "sign": (1.07, -22, .05),
    "startup": (1.30, -19, .17), "zap": (.47, -21, .10), "slurp": (1.08, -21, .12),
    "slide": (.71, -21, .16), "tear": (.81, -19, .13), "rumble": (1.67, -17, .32),
    "whisper": (.78, -22, .18), "whoosh": (.53, -21, .05), "latch": (.60, -18, .25),
    "spark": (.68, -23, .19), "shatter": (1.25, -18, .28),
}
# Inharmonic decay modes of each object, relative to its strongest mode.
WOOD = (1, 1.53, 2.83, 5.43, 7.72)
TIN = (1, 1.36, 2.46, 3.53, 5.72, 8.76)
GLASS = (1, 1.72, 2.22, 3.21, 4.01)


def rms(x):
    return np.sqrt(np.mean(x * x))


def band(x, low, high):
    filt = signal.butter(2, (low, high), "bandpass", fs=RATE, output="sos")
    y = signal.sosfilt(filt, x)
    return y / max(1e-9, rms(y))


def time(length):
    return np.arange(round(RATE * length)) / RATE


def sweep(frequency):
    return np.sin((2 * np.pi / RATE) * np.cumsum(frequency))


def loudest(x):
    # 100 ms windows at 10 ms intervals, without peak-normalising quiet tails.
    s = np.cumsum(np.r_[0, x * x])
    n = RATE // 10
    return np.sqrt(np.max(s[n::320] - s[:-n:320]) / n)


class Take:
    def __init__(self, name, length):
        self.name = name
        self.length = length + (.25 if name in LOOPS else 0)
        self.x = np.zeros(round(RATE * self.length))
        self.rng = np.random.default_rng(crc32(name.encode("ascii")))

    def add(self, start, values, fade=.002):
        offset = round(start * RATE)
        y = values[:len(self.x) - offset].copy()
        n = min(len(y) // 2, round(RATE * fade))
        if n:
            y[-n:] *= np.linspace(1, 0, n)
        self.x[offset:offset + len(y)] += y

    def air(self, start, length, low, high, gain, peak=.1, decay=3.5):
        t = time(length)
        shape = np.minimum(t / (length * peak), 1) * np.exp(-decay * (t / length - peak).clip(0))
        grain = self.rng.standard_normal(len(t))
        self.add(start, gain * band(grain, low, high) * shape, min(.018, length * .15))

    def body(self, start, hz, decay, gain, modes=WOOD, attack=.0008, bend=.04):
        t = time(min(5 * decay, self.length - start))
        fundamental = hz * (1 + bend * np.exp(-t / .012))
        y = np.zeros_like(t)
        for i, ratio in enumerate(modes):
            if hz * ratio * (1 + bend) < 14500:
                tail = decay / (1 + i * .18)
                y += sweep(fundamental * ratio) * np.exp(-t / tail) / (1 + .6 * i)
        self.add(start, gain * y * (1 - np.exp(-t / attack)))

    def rattle(self, start, length, count, low, high, gain, modes=WOOD):
        for _ in range(count):
            u, v, w = self.rng.random(3)
            pos = start + length * u * u
            amp = gain * (.15 + .85 * (1 - u * u)) * (.4 + .6 * w)
            self.body(pos, low + (high - low) * v, .005 + w * .018, amp, modes)
            self.air(pos, .018, 1700, 9900, .24 * amp, .03)

    def finish(self, goal, wet):
        x = self.x
        if wet:
            # Decorrelated short reflections give an old, tiled room a hard edge.
            t = time(.36)
            ir = band(self.rng.standard_normal(len(t)), 180, 3900) * np.exp(-t / .061)
            ir[:round(.026 * RATE)] = 0
            ir /= np.linalg.norm(ir)
            for delay, gain in ((.0102, .54), (.0183, -.35), (.0277, .26), (.0432, -.29)):
                ir[round(delay * RATE)] += gain
            x = x + wet * signal.fftconvolve(x, ir)[:len(x)]
        filt = signal.butter(2, (41, 13400), "bandpass", fs=RATE, output="sos")
        x = signal.sosfilt(filt, x)
        if self.name in LOOPS:
            n = RATE // 4
            a = np.linspace(0, np.pi / 2, n)
            x[:n] = x[:n] * np.sin(a) + x[-n:] * np.cos(a)
            x = x[:-n]
        else:
            x[-640:] *= np.linspace(1, 0, 640)
            x[:16] *= np.linspace(0, 1, 16)
        x = np.tanh(.95 * x * 10 ** (goal / 20) / loudest(x))
        x *= min(.75 / np.max(abs(x)), 10 ** (goal / 20) / loudest(x))
        # 16-bit TPDF dither.
        return np.round(32767 * x + self.rng.triangular(-1, 0, 1, len(x))).astype("<i2")


def movement(s):
    if s.name.startswith("step"):
        hz, spacing, grit = [(105, .081, .13), (118, .063, .08), (99, .097, .11)][int(s.name[-1])-1]
        s.body(.006, hz, .037, .75, bend=.32)
        s.air(.001, .078, 200, 1100, .28, .05)
        s.air(.010, .120, 1200, 5200, grit, .13)
        s.body(spacing, hz * 1.36, .024, .50)
        s.air(spacing, .11, 320, 2600, .18, .07)
        s.rattle(spacing, .086, 11, 720, 2500, .049)
    elif s.name == "jump":
        s.body(.008, 138, .042, .51)
        s.air(.000, .162, 250, 2100, .36, .23)
        s.air(.047, .27, 900, 4500, .12, .31)
        s.air(.056, .28, 72, 390, .38, .43)
    else:
        for at, weight in [(.003, 1), (.050, .74)]:
            s.body(at, 83, .061, weight, bend=.56)
            s.air(at, .23, 73, 820, .57 * weight, .03)
            s.air(at, .142, 1350, 4300, .22 * weight, .11)
        s.rattle(.057, .17, 18, 340, 2020, .09)


def paper(s):
    if s.name == "paper":
        s.air(.000, .32, 580, 5400, .51, .28, 3)
        s.air(.04, .24, 105, 1400, .65, .35)
        s.rattle(.026, .23, 23, 900, 4000, .19)
        s.air(.198, .12, 940, 10300, .62, .04)
        s.body(.20, 205, .035, .52)
    elif s.name == "flutter":
        for i in range(9):
            at = i * .098 + s.rng.uniform(0, .020)
            s.air(at, .125, 810, 6200, .47, .16)
            s.air(at + .012, .098, 230, 990, .61, .17)
            s.body(at + .031, s.rng.uniform(180, 270), .017, .54)
        s.rattle(.042, .74, 33, 810, 2900, .21)
    elif s.name == "stamp":
        s.air(.00, .052, 670, 4900, .16, .77)
        s.air(.042, .135, 340, 2150, .59, .02)
        s.body(.042, 118, .058, 1.4, bend=.42)
        s.body(.043, 290, .028, .69)
        s.air(.160, .128, 910, 5500, .12, .17)
    elif s.name == "clock":
        s.body(.002, 1697, .011, .73, TIN)
        s.air(.002, .037, 1200, 6400, .43, .02)
        s.body(.016, 897, .012, .42)
    elif s.name == "click":
        s.body(.002, 575, .011, .77)
        s.air(.002, .042, 810, 7200, .47, .02)
        s.body(.032, 931, .012, .45, TIN)
        s.air(.032, .028, 630, 3130, .31, .03)
    else:  # One hollow wooden percussion strike.
        s.body(.002, 519, .079, 1.14, (1, 1.45, 2.92, 3.65, 4.04), bend=.018)
        s.body(.003, 288, .022, .83)
        s.air(.001, .081, 930, 6600, .49, .024)


def fixtures(s):
    if s.name == "knock":
        for at, amp in [(.005, .90), (.213, 1.08), (.687, 1.24)]:
            s.body(at, 133, .071, amp, TIN)
            s.body(at + .01, 217, .042, .38 * amp)
            s.air(at, .123, 170, 1910, .53 * amp, .045)
            s.rattle(at + .018, .14, 7, 785, 1310, .05 * amp, TIN)
    elif s.name == "glass":
        for at, strength in ((.004, .77), (.139, .92), (.375, 1), (.523, .72)):
            s.body(at, 1434, .134, .43 * strength, GLASS, bend=.003)
            s.body(at, 362, .053, .64 * strength, GLASS, bend=.012)
            s.air(at, .071, 740, 8100, .66 * strength, .035)
            s.rattle(at + .009, .099, 6, 2400, 5300, .21 * strength, GLASS)
    elif s.name == "switch":
        s.body(.002, 760, .030, .89, TIN)
        s.air(.003, .068, 880, 8100, .54, .05)
        s.air(.022, .106, 710, 4400, .23, .43)
        s.body(.073, 180, .058, 1.16, TIN)
        s.air(.075, .098, 215, 2950, .59, .035)
        s.rattle(.08, .11, 7, 950, 1600, .12, TIN)
    elif s.name == "cabinet":
        # A shaky sliding panel scrapes the bent metal channel, then hits the stop.
        s.body(.004, 292, .038, .47, TIN)
        s.body(.042, 640, .044, .34, TIN)
        s.air(.024, .087, 450, 4200, .31, .05)
        s.air(.065, .427, 150, 1160, .38, .40, 1.2)
        s.air(.081, .386, 1250, 3310, .19, .35, 1.3)
        s.rattle(.085, .33, 19, 630, 1590, .23, TIN)
        s.body(.427, 223, .087, 1.24, TIN)
        s.air(.427, .108, 242, 2950, .64, .03)
        s.body(.483, 144, .068, .70, TIN)
        s.rattle(.455, .227, 13, 435, 1650, .30, TIN)
    else:
        # Irregular stick-slip motion of rusty hinges.
        end = .72
        s.body(.004, 361, .051, .78, TIN)
        s.air(.002, .086, 490, 4180, .44, .07)
        t = time(end)
        f = 194 + 370 * np.sin(np.pi * t / end)
        f *= 1 + .08 * np.sin(49 * t) + .012 * s.rng.standard_normal(len(t))
        motion = np.sin(np.pi * t / end) ** .65
        friction = (.65 + .35 * np.cos(t * 180 + 6 * np.sin(19 * t)))
        y = sweep(f) + .41 * sweep(f * 2.09) + .12 * sweep(f * 3.19)
        s.add(.055, motion * friction * y * .41)
        s.air(.047, end, 310, 1520, .18, .44, 1.5)
        s.rattle(.052, end, 21, 670, 2300, .14, TIN)
        s.body(end, 111, .069, 1.3, TIN, bend=.13)
        s.air(end, .165, 113, 2140, .43, .02)
        s.rattle(end + .033, .119, 9, 650, 1660, .28, TIN)


def impacts(s):
    if s.name == "crack":
        for at in [.003, .021, .056, .11, .176, .205]:
            s.body(at, s.rng.uniform(190, 540), .029, .93)
            s.air(at, .090, 670, 9100, .47, .024)
        s.air(.118, .87, 62, 390, .72, .11)
        s.body(.192, 78, .154, 1.35, bend=.47)
        s.rattle(.19, .97, 76, 150, 2220, .49)
        s.air(.282, 1.06, 680, 3410, .14, .07)
    elif s.name == "thud":
        s.body(.004, 84, .097, 1.47, bend=.77)
        s.air(.002, .192, 150, 760, .58, .016)
        s.body(.005, 260, .028, .67)
        s.air(.004, .087, 700, 3000, .32, .04)
        s.body(.178, 163, .046, .52)
    elif s.name == "kick":
        s.air(.000, .094, 210, 1500, .43, .57)
        s.body(.055, 66, .163, 1.73, bend=1.05)
        s.body(.059, 146, .135, .89, TIN)
        s.air(.056, .335, 120, 2370, 1.13, .021)
        s.air(.067, .205, 800, 6200, .51, .04)
        s.rattle(.076, .67, 39, 390, 1850, .46, TIN)
        s.body(.513, 120, .110, .92, TIN)
        s.air(.509, .237, 51, 810, .54)
        s.rattle(.524, .59, 27, 110, 1680, .42)
    elif s.name == "fragments":
        s.air(.003, .185, 960, 6380, .27, .07)
        for _ in range(18):
            u = s.rng.uniform(0, 1)
            hz = s.rng.uniform(290, 1600)
            bounce = s.rng.uniform(.07, .16)
            start = .008 + u * u * .33
            for j in range(3):
                a = (.59 ** j) * (.97 - .45 * u)
                s.body(start, hz, .017, .37 * a, WOOD)
                s.air(start, .037, 1180, 6720, .19 * a)
                start += bounce
                bounce *= .65
    else:  # Small brass coin bounces, wobbles and settles.
        for at, gain in [(.004, 1), (.183, .62), (.277, .43), (.338, .32), (.371, .25)]:
            s.body(at, 1542, .123, .51 * gain, (1, 1.58, 2.41, 3.66, 5.73), bend=.002)
            s.air(at, .074, 970, 6690, .31 * gain, .027)
            s.body(at, 436, .028, .51 * gain)
        for i in range(11):
            s.body(.385 + .18 * (1 - .78 ** i), 2250, .020, .14 * (1 - .08 * i), TIN)


def powered(s):
    if s.name == "pulse":
        # An imaginary property's suction tool: short vacuum gulp and vent.
        t = time(.20)
        f = 106 + 2010 * np.exp(-t * 41)
        y = sweep(f) + .21 * sweep(1.87 * f)
        s.add(.009, y * np.minimum(t / .004, 1) * np.exp(-t * 18))
        s.body(.023, 153, .039, .94, bend=.68)
        s.air(.001, .086, 1540, 8800, .37, .15)
        s.air(.036, .216, 390, 2090, .31, .22)
    elif s.name == "alarm":
        t = time(.31)
        phase = (912 + 29 * np.exp(-t * 33)) * (1 + .012 * np.sin(t * 107))
        y = np.tanh(sweep(phase) * 1.8 + sweep(phase * 1.12) * .86)
        s.add(.001, y * np.minimum(1, t / .017) * (.78 + .22 * np.sin(77 * t)), .055)
        s.air(.003, .286, 680, 1750, .29, .052, 1.5)
        s.body(.306, 242, .024, .23, TIN)
    elif s.name == "sparkle":
        s.air(.003, .49, 350, 2460, .51, .22)
        s.air(.078, .83, 2600, 8500, .26, .14)
        s.air(.125, .34, 850, 1720, .28, .12)
        s.rattle(.127, .68, 94, 2600, 8200, .19, GLASS)
    else:
        t = time(s.length)
        white = s.rng.standard_normal(len(t))
        flutter = band(s.rng.standard_normal(len(t)), 2, 11)
        y = .25 * band(white, 210, 1250) + .52 * band(white, 1300, 9600)
        y += .31 * np.sin(2 * np.pi * 100 * t) + .11 * np.sin(2 * np.pi * 350 * t)
        scan = .83 + .09 * flutter + .10 * np.sin(2 * np.pi * 50 * t)
        s.x += y * scan
        for _ in range(47):
            s.air(s.rng.uniform(0, 3.20), .011, 930, 8800, .62, .04)


def living(s):
    if s.name == "hum":
        # Rain on sheet metal, distant road wash, a tired mains transformer.
        t = time(s.length)
        rng = s.rng
        drift = band(rng.standard_normal(len(t)), .8, 2.3)
        traffic = band(rng.standard_normal(len(t)), 64, 230)
        rain = band(rng.standard_normal(len(t)), 580, 3350)
        s.x += (.42 + .065 * drift) * traffic
        s.x += (.23 + .047 * drift) * rain
        s.x += .094 * band(rng.standard_normal(len(t)), 3370, 7900)
        s.x += (.15 + .019 * drift) * np.sin(2 * np.pi * 100 * t)
        s.x += .072 * np.sin(2 * np.pi * 150 * t)
        s.air(1.1, 6.17, 80, 480, .22, .43, 1.6)
        for _ in range(420):
            at = rng.uniform(0, 8.18)
            gain = rng.uniform(.04, .37)
            s.air(at, .054, 670, 6150, gain, .06)
            s.body(at, rng.uniform(500, 1720), .011, gain * .65, TIN)
    elif s.name == "breath":
        for at, duration, strength in [(.017, .64, .72), (.810, 1.16, 1.0)]:
            s.air(at, duration, 370, 1050, .65 * strength, .44, 2.2)
            s.air(at, duration, 1380, 2500, .29 * strength, .36, 2.4)
            s.air(at, duration, 198, 380, .38 * strength, .27, 2.3)
    else:
        # Short formant-filtered, non-verbal cough from below the bed.
        s.air(.003, .198, 550, 1420, .16, .46)
        for at, duration, gain in [(.18, .36, 1.0), (.639, .32, .77)]:
            t = time(duration)
            rough = band(s.rng.standard_normal(len(t)), 12, 55)
            voiced = sweep(121 + 65 * np.exp(-t / .085) + 14 * rough)
            source = .64 * s.rng.standard_normal(len(t)) + 2.3 * np.maximum(0, voiced) ** 6
            y = (band(source, 395, 820) + .68 * band(source, 1170, 1710)
                 + .39 * band(source, 2150, 3310))
            env = np.minimum(t / .018, 1) * np.exp(-t / .123) * (.91 + .13 * rough)
            s.add(at, y * env * gain, .043)
            s.air(at, .065, 1150, 4720, gain * .43, .07)
            s.air(at + .107, duration, 610, 1460, .31 * gain, .14)
        s.air(.953, .246, 300, 1160, .13, .17)


def tenancy(s):
    if s.name == "keys":
        # Several loose brass keys, their steel ring and the board underneath.
        s.air(.005, .197, 330, 1700, .13, .55)
        for at, mass in ((.012, .31), (.078, .36), (.160, .94), (.235, .55), (.316, .26)):
            for _ in range(5):
                start = at + s.rng.uniform(0, .044)
                shape = s.rng.uniform(1200, 4430)
                s.body(start, shape, s.rng.uniform(.024, .077), mass * .22, TIN, bend=.002)
                s.air(start, .018, 1930, 10600, mass * .11, peak=.025)
        s.body(.16, 133, .063, .92, WOOD, bend=.1)
        s.body(.164, 359, .025, .41, WOOD)
        s.air(.161, .108, 270, 2230, .35, peak=.019)
        s.air(.216, .19, 910, 3950, .084, .12)
        s.body(.39, 2441, .067, .11, TIN, bend=.001)
    elif s.name == "unlock":
        s.rattle(.004, .129, 8, 650, 2670, .35, TIN)
        s.air(.006, .198, 1120, 4500, .21, .33)
        for at, freq in ((.092, 391), (.17, 784), (.209, 425), (.276, 501)):
            s.body(at, freq, .023, .36, TIN)
        s.air(.218, .174, 140, 1940, .18, .61)
        s.body(.36, 270, .067, 1.04, TIN)
        s.body(.363, 1347, .042, .55, TIN)
        s.air(.36, .098, 560, 6860, .41, peak=.018)
        s.rattle(.395, .156, 10, 865, 2420, .29, TIN)
    else:  # A heavier metal gate followed by a much smaller bolt.
        s.body(.004, 128, .067, 1.32, TIN, bend=.14)
        s.air(.003, .134, 177, 2250, .41, peak=.035)
        s.rattle(.019, .093, 6, 365, 753, .28, TIN)
        s.air(.139, .167, 650, 3340, .22, .45, 1.2)
        s.body(.279, 407, .057, .87, TIN)
        s.body(.284, 179, .032, .55, WOOD)
        s.air(.277, .074, 930, 5350, .39, peak=.028)
        s.rattle(.299, .077, 6, 770, 2510, .11, TIN)


def contract(s):
    if s.name == "sign":
        # Individual turns of the pen nib. Fast strokes hiss, slow ones scratch.
        s.body(.005, 438, .023, .75)
        s.air(.004, .041, 1300, 6830, .35, .03)
        for at, duration, weight in ((.025, .109, .79), (.159, .046, .64), (.219, .074, .84),
                                     (.288, .116, 1), (.452, .056, .86), (.496, .114, .94),
                                     (.605, .059, .75), (.682, .171, .89)):
            t = time(duration)
            speed = np.sin(np.pi * t / duration) ** .53
            scratch = band(s.rng.standard_normal(len(t)), 75, 420)
            drag = band(s.rng.standard_normal(len(t)), 760, 2400)
            hiss = band(s.rng.standard_normal(len(t)), 2300, 6800)
            s.add(at, weight * speed * (.48 * drag + .33 * speed * hiss) * (1 + .29 * scratch))
            s.body(at, s.rng.uniform(320, 590), .015, .32 * weight)
        s.air(.84, .083, 1950, 6100, .19, .13)
        s.body(.886, 744, .024, .41)
    elif s.name == "slide":
        # Folded flyer forced through the draught strip, then skidding to a stop.
        s.air(.002, .125, 750, 3940, .22, .26)
        s.body(.062, 273, .029, .56)
        s.air(.097, .325, 240, 861, .39, .40, 1.1)
        s.air(.116, .375, 1050, 5460, .34, .46, 1.2)
        s.rattle(.197, .20, 14, 550, 1450, .23)
        s.body(.35, 185, .035, .61)
        s.air(.351, .216, 710, 2750, .44, .11)
        s.air(.426, .166, 2100, 8400, .16, .07)
        s.body(.485, 383, .014, .29)
    else:
        # Fracture noise follows an accelerating rip across a thick sheet.
        s.air(.0, .16, 280, 3100, .28, .44)
        s.body(.071, 274, .041, .61)
        s.air(.105, .441, 680, 6400, .38, .22, .92)
        s.air(.122, .368, 241, 870, .34, .54, .68)
        for u in np.sort(s.rng.random(57)):
            pos = .087 + .445 * (1 - (1 - u) ** 1.38)
            mass = s.rng.uniform(.29, 1.30)
            s.body(pos, s.rng.uniform(330, 1350), .006, mass * .42)
            s.air(pos, s.rng.uniform(.009, .029), 1400, 8000, .57 * mass, .032)
        s.body(.528, 203, .039, .84)
        s.air(.531, .171, 900, 7570, .35, .11)


def television(s):
    if s.name == "startup":
        # Mechanical switch, degaussing coil, scan bloom and decaying snow.
        s.body(.002, 454, .031, .68)
        s.air(.002, .045, 1300, 6140, .46, .05)
        s.body(.06, 161, .037, .89, TIN)
        t = time(1.08)
        coil = np.tanh(1.6 * np.sin(2 * np.pi * 100 * t) + .5 * np.sin(2 * np.pi * 50 * t))
        power = (1 - np.exp(-t * 18)) * np.exp(-t * 4.1)
        s.add(.072, power * (coil + .54 * band(s.rng.standard_normal(len(t)), 95, 450)))
        s.air(.14, .364, 2120, 7750, .16, .55)
        s.air(.311, .932, 920, 6050, .51, .039)
        s.air(.318, .37, 155, 840, .34, .079)
        for _ in range(19):
            s.air(s.rng.uniform(.27, .79), .006, 1360, 9600, s.rng.uniform(.06, .33))
    else:
        # A failing signal gets frozen progressively longer, then drops out.
        for i, (at, length) in enumerate(((.005, .063), (.096, .054), (.166, .118), (.295, .108))):
            t = time(length)
            block = s.rng.standard_normal(24 + i * 11)
            held = np.resize(np.repeat(block, 2 + i * 2), len(t))
            buzz = band(held, 180, 2400)
            fuzz = band(s.rng.standard_normal(len(t)), 1100, 7900)
            gate = np.minimum(t / .002, 1) * (1 - .41 * t / length)
            s.add(at, (.35 * fuzz + .53 * buzz) * gate)
            s.body(at, 115 + i * 17, .024, .51, TIN)


def roommates(s):
    if s.name == "slurp":
        # Thin ceramic bowl, moist suction, small air pockets and a lip closure.
        s.body(.004, 973, .039, .26, GLASS)
        s.body(.045, 1870, .053, .18, GLASS)
        t = time(.657)
        u = t / t[-1]
        opening = np.minimum(u * 9, 1) * (1 - np.minimum((u - .83).clip(0) * 6, 1))
        flutter = band(s.rng.standard_normal(len(t)), 15, 43)
        source = s.rng.standard_normal(len(t))
        rasp = band(source, 680, 1680) * (1 - .63 * u) + band(source, 1600, 3220) * u
        s.add(.089, .31 * opening * rasp * (1 + .38 * flutter))
        for _ in range(49):
            at = s.rng.uniform(.103, .712)
            t = time(s.rng.uniform(.008, .039))
            bubble = sweep(s.rng.uniform(365, 1310) * (1 + .41 * t / t[-1]))
            s.add(at, s.rng.uniform(.17, .69) * bubble * np.sin(np.pi * t / t[-1]) ** 2)
        s.body(.684, 341, .019, .58, bend=.79)
        s.air(.685, .052, 1060, 4040, .28)
        s.air(.771, .202, 320, 960, .13, .17)
    else:  # A swallowed gasp. No words.
        s.air(.009, .061, 680, 2570, .25, .13)
        t = time(.522)
        u = t / t[-1]
        source = s.rng.standard_normal(len(t))
        airflow = (band(source, 460, 820) + .74 * band(source, 1300, 1640)) * (1 - u)
        airflow += (band(source, 870, 1145) + .67 * band(source, 1770, 2490)) * u
        tension = .84 + .16 * band(s.rng.standard_normal(len(t)), 7, 32)
        shape = np.minimum(u * 6, 1) * np.exp(-u * 2.8) * tension
        s.add(.029, shape * airflow, .041)
        s.air(.078, .359, 2360, 5920, .12, .23)
        s.air(.441, .229, 370, 1160, .11, .12)


def spectacle(s):
    if s.name == "rumble":
        t = time(1.47)
        earth = band(s.rng.standard_normal(len(t)), 51, 93)
        pipes = band(s.rng.standard_normal(len(t)), 125, 261)
        shake = .68 + .22 * band(s.rng.standard_normal(len(t)), 3, 10)
        s.add(.004, shake * (.70 * earth + .39 * pipes) * np.sin(np.pi * t / 1.47) ** 1.15)
        for at, gain in ((.024, .67), (.177, .79), (.391, .32), (.67, 1), (.986, .52)):
            s.body(at, 84, .111, gain, bend=.43)
            s.air(at, .247, 117, 670, gain * .53, .053)
            s.rattle(at, .283, 9, 358, 1280, .153 * gain, TIN)
        s.air(.715, .802, 590, 2260, .13, .075)
    elif s.name == "whoosh":
        s.air(.0, .41, 1090, 6100, .19, .42, 2.8)
        s.air(.021, .42, 360, 1430, .36, .43, 3.8)
        s.air(.080, .428, 83, 360, .75, .35, 3.3)
        s.air(.195, .205, 170, 630, .27, .18, 3.7)
    elif s.name == "spark":
        s.air(.005, .286, 1540, 6610, .15, .17)
        s.rattle(.005, .343, 28, 2600, 6260, .28, GLASS)
        for _ in range(20):
            at = s.rng.uniform(.047, .52)
            s.body(at, s.rng.uniform(2250, 7590), .026, .16 * (1 - at), GLASS, bend=.007)
        s.air(.05, .559, 620, 2930, .067, .34)
    else:
        # Mirror impact, stress front across the pane and scattered shards.
        s.body(.003, 178, .077, 1.63, TIN, bend=.25)
        s.body(.004, 791, .068, .97, GLASS)
        s.air(.002, .135, 405, 6680, .92, .027)
        s.air(.016, .37, 2240, 11300, .45, .079)
        s.rattle(.021, .188, 39, 890, 3160, .69, GLASS)
        for _ in range(54):
            at = s.rng.uniform(.092, .73)
            hz = s.rng.uniform(925, 4880)
            mass = s.rng.uniform(.21, .84) * (1 - at * .71)
            bounce = s.rng.uniform(.064, .185)
            for i in range(3):
                weight = mass * .56 ** i
                s.body(at, hz, .031, weight, GLASS, bend=.003)
                s.air(at, .031, 1750, 9300, .19 * weight)
                at += bounce
                bounce *= .64


BANK = {
    movement: ["step1", "step2", "step3", "jump", "land"],
    paper: ["paper", "flutter", "stamp", "clock", "click", "tap"],
    fixtures: ["knock", "glass", "switch", "cabinet", "door"],
    impacts: ["crack", "thud", "kick", "fragments", "coin"],
    powered: ["pulse", "alarm", "sparkle", "crt"],
    living: ["hum", "breath", "cough"],
    tenancy: ["keys", "unlock", "latch"],
    contract: ["sign", "slide", "tear"],
    television: ["startup", "zap"],
    roommates: ["slurp", "whisper"],
    spectacle: ["rumble", "whoosh", "spark", "shatter"],
}


def write(path, pcm, loop):
    data = pcm.tobytes()
    chunks = pack("<4sIHHIIHH", b"fmt ", 16, 1, 1, RATE, RATE * 2, 2, 16)
    if loop:
        # One forward loop, including the last sample. Godot reads it in Auto mode.
        smpl = pack("<15I", 0, 0, round(1e9 / RATE), 60, 0, 0, 0, 1, 0,
                    0, 0, 0, len(pcm) - 1, 0, 0)
        chunks += pack("<4sI", b"smpl", len(smpl)) + smpl
    chunks += pack("<4sI", b"data", len(data)) + data
    path.write_bytes(pack("<4sI4s", b"RIFF", len(chunks) + 4, b"WAVE") + chunks)


def verify(path, seconds, target):
    with wave.open(str(path), "rb") as f:
        assert f.getparams()[:4] == (1, 2, RATE, round(RATE * seconds)), path
        x = np.frombuffer(f.readframes(f.getnframes()), "<i2").astype(float) / 32768
    peak = float(np.max(abs(x)))
    active = 20 * np.log10(loudest(x))
    assert .01 < peak < .752 and target - 3.0 <= active <= target + .1, (path, active)
    assert abs(x.mean()) < .001, (path, x.mean())
    if path.stem in LOOPS:
        assert b"smpl" in path.read_bytes()[:100]
        assert abs(x[-1] - x[0]) < 5 * rms(np.diff(x)), path
    else:
        assert abs(x[0]) < .0001 and abs(x[-1]) < .0001, path
    print(f"{path.stem:10s} {seconds:4.2f} s | peak {20*np.log10(peak):5.1f} dBFS | active {active:5.1f} dBFS")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--check", action="store_true", help="Inspect existing WAVs only")
    args = parser.parse_args()
    assert sorted(CUES) == sorted(name for names in BANK.values() for name in names)
    args.output = (args.output or DEST) if args.check else stage(args.output)
    for build, names in BANK.items():
        for name in names:
            duration, level, wet = CUES[name]
            path = args.output / (name + ".wav")
            if not args.check:
                cue = Take(name, duration)
                build(cue)
                write(path, cue.finish(level, wet), name in LOOPS)
            verify(path, duration, level)


if __name__ == "__main__":
    main()
