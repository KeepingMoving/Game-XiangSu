"""Non-musical physical Foley primitives, deterministic per material and take.

One second is 48000 samples. Ratios in MODES are measured relative to the
lowest structural resonance, not a tuning system. Each impact has a separate
excitation, a flexing body and a different settling time in the upper bands.
"""
import math
import zlib

import numpy as np
from scipy import signal

SR = 48000
TAU = math.tau
# frequency (Hz), relative pressure, decay constant (seconds)
MODES = {
    "panel": [(108, .51, .117), (182, 1, .097), (233, .81, .063), (342, .59, .054),
              (516, .48, .053), (704, .38, .052), (1041, .28, .032), (1710, .16, .021)],
    "lintel": [(72, 1, .142), (112, .73, .122), (164, .7, .071), (255, .35, .061),
               (351, .34, .033), (742, .26, .049), (1244, .15, .027)],
    "knuckle": [(381, .86, .027), (542, 1, .022), (772, .93, .023), (1127, .5, .015),
                (1601, .22, .012), (2071, .09, .007)],
    "iron": [(493, .5, .085), (811, .84, .095), (1422, 1, .072), (1886, .52, .053),
             (2503, .28, .074), (3297, .19, .042), (4475, .12, .024)],
    "brass": [(1118, .92, .108), (2047, 1, .07), (2610, .47, .071), (3960, .31, .054),
              (5322, .27, .034)],
    "chain": [(1463, .56, .025), (2140, .73, .034), (2712, 1, .033), (3830, .45, .022),
              (6288, .24, .025), (7113, .16, .019)],
    "wood": [(148, .42, .051), (282, 1, .055), (477, .46, .036), (684, .4, .023),
             (977, .34, .017), (1434, .28, .009)],
    "oak": [(85, .34, .074), (124, 1, .072), (172, .41, .059), (287, .57, .044),
            (387, .56, .03), (894, .32, .02)],
    "stick": [(670, 1, .018), (1101, .8, .022), (1827, .6, .013),
              (3087, .31, .011), (4507, .09, .007)],
    "plastic": [(265, .39, .041), (419, .85, .041), (635, 1, .037), (822, .57, .02),
                (1315, .36, .014), (2154, .19, .009), (3484, .15, .01)],
    "bakelite": [(310, .63, .045), (601, 1, .027), (801, .61, .012), (1287, .56, .017),
                 (1839, .24, .014), (3093, .17, .011)],
    "ceramic": [(695, .31, .052), (1318, 1, .093), (1889, .5, .073), (2321, .58, .041),
                (3528, .49, .054), (5211, .15, .046)],
    "glass": [(945, .37, .13), (1672, 1, .16), (2593, .69, .112), (4097, .36, .099),
              (4678, .22, .086), (6274, .23, .055)],
    "concrete": [(79, .81, .086), (137, 1, .074), (183, .69, .048), (288, .44, .028),
                 (414, .28, .02), (815, .2, .015)],
    "heel": [(112, .5, .058), (196, 1, .044), (264, .79, .031), (372, .33, .022),
             (604, .27, .015), (1010, .13, .011)],
    "card": [(243, .4, .023), (441, 1, .02), (564, .47, .018), (1181, .35, .011),
             (1931, .29, .007)],
    "chest": [(43, .7, .055), (62, 1, .031), (85, .84, .049), (123, .45, .036),
              (198, .29, .019), (279, .1, .014)],
}


def ticks(seconds):
    return round(seconds*SR)


def peak(y):
    return max(1e-8, float(np.abs(y).max()))


def energy(y):
    return max(1e-9, float(np.sqrt(np.mean(y*y))))


def band(y, low, high, order=2):
    return signal.sosfilt(signal.butter(order, [max(12., low), min(high, .46*SR)],
                                        btype="bandpass", fs=SR, output="sos"), y)


def random_curve(rng, n, rate, lo, hi):
    knots = max(2, round(n*rate/SR)+1)
    return np.interp(np.arange(n), np.linspace(0, n-1, knots), rng.uniform(lo, hi, knots))


def seed_for(name, index):
    return zlib.crc32((name + "." + str(index)).encode()) ^ 0x040405


class Sound:
    def __init__(self, name, index, seconds):
        self.name, self.index = name, index
        self.rng = np.random.default_rng(seed_for(name, index))
        self.x = np.zeros(ticks(seconds), dtype=float)
        self.duration = seconds

    def u(self, lo=.94, hi=1.06):
        return self.rng.uniform(lo, hi)

    def layer(self, offset, y, gain=1.):
        i = ticks(offset)
        if i < 0:
            y = y[-i:]
            i = 0
        n = min(len(self.x)-i, len(y))
        if n > 0:
            self.x[i:i+n] += y[:n]*gain

    def wash(self, at, seconds, gain, low, high, attack=.025, release=.07, rate=0,
             grit=0., shape=None, decay=0):
        """A band of surface noise with an explicit contact envelope."""
        n = ticks(seconds)
        if n < 4:
            return
        t = np.arange(n)/SR
        y = band(self.rng.standard_normal(n), low, high)
        y = y/(energy(y)*3.)
        env = (np.clip(np.minimum(t/max(.0001, attack), (seconds-t)/max(.0001, release)), 0, 1))
        if rate:
            env *= random_curve(self.rng, n, rate, 1.-grit, 1.+grit)
        if decay:
            env *= np.exp(-t/decay)
        if shape is not None:
            env *= shape
        self.layer(at, y*env, gain)

    def body(self, at, material, gain=1., scale=1., tail=1., spread=.03, hardness=1.):
        modes = MODES[material]
        end = min(self.duration-at, 6.5*max(m[2] for m in modes)*tail)
        if end <= 0:
            return
        t = np.arange(ticks(end))/SR
        if len(t) < 2:
            return
        onset = .00036/max(.02, hardness)
        sound = np.zeros_like(t)
        for freq, amount, decay in modes:
            f = freq*scale*self.u(1-spread, 1+spread)
            if f > 16000:
                continue
            length = min(len(t), ticks(6.5*decay*tail))
            z = t[:length]
            env = np.exp(-z/(decay*tail*self.u(.83, 1.15)))
            bend = f*.00021*np.exp(-z/.014)
            w = np.sin(TAU*(f*z-bend)+self.u(-1.35, 1.35))
            sound[:length] += w*env*amount*self.u(.72, 1.32)*(hardness**(min(1., f/2100.)))
        # Densely spaced less coherent resonances prevent isolated pure rings.
        tail_noise = band(self.rng.standard_normal(len(t)), modes[0][0]*.8*scale,
                          min(14800., modes[-1][0]*1.36*scale))
        tail_noise *= np.exp(-t/(modes[0][2]*tail*.85))
        sound += tail_noise*(.62*energy(sound)/energy(tail_noise))
        sound *= (1.-np.exp(-t/onset))
        self.layer(at, sound, gain/peak(sound))

    def hit(self, at, material, gain=1., scale=1., tail=1., hard=1.):
        self.body(at, material, gain, scale, tail, hardness=hard)
        self.wash(at, .039, gain*.91*hard, 260*scale, max(900*scale, 4160*scale*hard),
                  .00048, .009, decay=.008)

    def scatter(self, at, seconds, count, material, gain, scale=1., fall=.7, tail=.6):
        for t in np.sort(self.rng.uniform(0., seconds, count)):
            self.hit(at+t, material, gain*self.u(.32, 1.12)*math.exp(-t/seconds*fall),
                     scale*self.u(.78, 1.3), tail*self.u(.72, 1.3))

    def rub(self, at, seconds, gain, band_hz, tooth=36, softness=.12):
        """Stiction and grains at two scales. Vary the speed within each stroke."""
        n = ticks(seconds)
        y = band(self.rng.standard_normal(n), *band_hz)
        y /= 3.1*energy(y)
        texture = random_curve(self.rng, n, tooth, .11, 1.41)
        texture *= random_curve(self.rng, n, tooth*4.5, .28, 1.4)
        envelope = np.sin(np.pi*np.arange(n)/n)**softness
        self.layer(at, y*envelope*texture, gain)

    def squeal(self, at, seconds, hz, gain, end, rough=14, drift=.05, har=2):
        """Nonperiodic slipping friction with changing pressure."""
        n = ticks(seconds)
        t = np.arange(n)/n
        speed = random_curve(self.rng, n, rough, 1.-drift, 1.+drift)
        phase = np.cumsum((hz + (end-hz)*t)*speed)*TAU/SR
        mod = random_curve(self.rng, n, rough*2, .11, 1.09)
        env = np.sin(np.pi*t)**.7
        y = sum(np.sin(phase*i)/(i**1.4) for i in range(1, har+1))
        self.layer(at, y*mod*env, gain)

    def room(self, wet=.19, size=1., decay=.075):
        """A few asymmetric early reflections plus a short diffuse tail."""
        source = self.x.copy()
        for delay, amp in [(.0082, .85), (.0139, -.71), (.0211, .52), (.0294, .48), (.0468, -.39)]:
            self.layer(delay*size, source, wet*amp)
        t = np.arange(ticks(decay*5.5))/SR
        ir = self.rng.standard_normal(len(t))*np.exp(-t/decay)
        ir /= np.linalg.norm(ir)
        self.layer(.021*size, signal.fftconvolve(band(source, 100, 5400), ir), wet*.95)

    def finish(self, db=-4.5, drive=1.28, loop=False):
        y = self.x.copy()
        n = len(y)
        if loop:
            # Overlap a half-second of freshly generated continuation into the start.
            extra = min(ticks(.5), n//6)
            fade = np.linspace(0., np.pi/2., extra, endpoint=True)
            y[:extra] = y[:extra]*np.sin(fade) + y[-extra:]*np.cos(fade)
            y = y[:-extra]
        else:
            y = band(y, 29, 18100)
            k = min(ticks(.019), n//7)
            y[-k:] *= np.linspace(1., 0., k)**1.3
            y[:24] *= np.linspace(0., 1., 24)
        y -= np.mean(y)
        y = np.tanh(y*drive/peak(y))
        y *= 10**(db/20)/peak(y)
        return y
