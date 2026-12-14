"""Rebuild the 404 apartment's non-musical Foley. No external samples or network."""
import wave
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from legacy_paths import stage
import argparse
import numpy as np

SR = 24000
DEST = None
rng = np.random.default_rng(404005)


class Take:
    def __init__(self, name, duration):
        self.name = name
        self.samples = np.zeros(round(SR * duration))

    def add(self, when, data, gain=1.0):
        offset = round(when * SR)
        length = min(len(data), len(self.samples) - offset)
        if length > 0:
            self.samples[offset:offset + length] += gain * data[:length]

    def rub(self, when, duration, low, high, gain, shape=1.0, grain=1.0):
        """Band-limited contact noise with an independently varying pressure envelope."""
        n = round(SR * duration)
        hz = np.fft.rfftfreq(n, 1 / SR)
        spectrum = np.fft.rfft(rng.normal(size=n))
        spectrum *= (hz / low) ** 2 / (1 + (hz / low) ** 2)
        spectrum /= 1 + (hz / high) ** 4
        sound = np.fft.irfft(spectrum, n)
        env = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, 13), rng.uniform(0.27, 1.05, 13))
        env = (1 - grain + grain * env) * np.sin(np.linspace(0, np.pi, n)) ** shape
        self.add(when, sound * env / max(.001, sound.std()), gain)

    def tick(self, when, seconds, center, decay, gain, scrape=.17, stretch=0.):
        t = np.arange(round(SR * seconds)) / SR
        phase = t * center + t**2 * stretch * .5
        y = np.sin(2 * np.pi * phase + .1) + .29 * np.sin(2 * np.pi * phase * 2.27)
        y += scrape * rng.normal(size=len(t))
        y *= np.exp(-decay * t) * np.minimum(1, 2100 * t) * np.minimum(1, 900 * (seconds - t))
        self.add(when, y, gain)

    def save(self, peak=.67, echo=True):
        raw = self.samples.copy()
        if echo:
            for ms, gain in [(14, .16), (27, .12), (61, .05), (89, .024)]:
                delay = round(ms * SR / 1000)
                if delay < len(raw):
                    self.samples[delay:] += raw[:-delay] * gain
        y = np.tanh(self.samples)
        y[:72] *= np.linspace(0, 1, 72)
        y[-720:] *= np.linspace(1, 0, 720)
        y *= peak / max(.0001, np.max(np.abs(y)))
        with wave.open(str(DEST / (self.name + ".wav")), "wb") as f:
            f.setparams((1, 2, SR, 0, "NONE", "none"))
            f.writeframes(np.round(y * 32767).astype("<i2").tobytes())
        print(self.name, len(y), "samples", round(float(np.max(np.abs(y))), 2))


def paper():
    for name, scale, peak in (("pencil", 1, .23), ("paper_tick", .54, .24)):
        clip = Take(name, .64 * scale)
        for delay, length in ((.02, .072), (.127, .162), (.311, .055), (.413, .124)):
            clip.rub(delay * scale, length * scale, rng.uniform(2500, 3500), 7400, .16)
            clip.tick(delay * scale, .03, 1240, 146, .05, .7)
        clip.save(peak)
    for name, base, length, peak in (("pickup", 187, .26, .40), ("stamp_light", 281, .3, .35), ("receiver", 165, .42, .59), ("glass_tap", 1264, .41, .44), ("tube_crack", 741, .29, .25)):
        clip = Take(name, length)
        clip.tick(.019, length * .63, base, 32, .67, .14, -base * 1.3)
        clip.tick(.03, length * .66, 3.826 * base, 52, .14, .29)
        clip.tick(.087, length * .42, base * .84, 34, .28, .26)
        clip.rub(.002, .085, 580, 5300, .19, 1.3)
        clip.save(peak)


def household():
    for name, seconds, low, high, level in (("wind", 4.2, 170, 450, .25), ("steam", 1.32, 2471, 6769, .19),
        ("cloth", .24, 730, 3422, .20), ("scratch", .55, 921, 2700, .32),
        ("eat", .87, 163, 930, .43), ("tape_hiss", 1.99, 2870, 5670, .10),
        ("trash_bag", .91, 3214, 7440, .33), ("curtain", .86, 500, 3800, .36)):
        clip = Take(name, seconds)
        clip.rub(0, seconds * .95, low, high, .12, .7)
        if name == "curtain":
            for i in range(12):
                clip.tick(.04 + .039 * i + .001 * i*i, .033, rng.uniform(710, 1202), 109, .17, .46)
        if name in ("eat", "trash_bag"):
            for _ in range(37):
                clip.rub(rng.uniform(.02, .74), .045, low * 1.42, high * 1.26, .1, 1.6)
        clip.save(level)
    clip = Take("rain", 4.25)
    clip.rub(0, 4.18, 355, 4373, .081, .42)
    for _ in range(403):
        clip.tick(rng.uniform(0, 4.12), .047, rng.uniform(460, 3890), 104, rng.uniform(.01, .091), .82)
    clip.save(.27)
    clip = Take("pour", 1.23)
    clip.rub(.126, .96, 451, 5343, .136, .45)
    for _ in range(166):
        a = rng.uniform(.12, 1.052)
        clip.tick(a, .05, rng.uniform(272, 2027) * (1 + a * .62), 103, rng.uniform(.014, .134), .058, 7600)
    for a in (.059, .293, .598, .86):
        clip.tick(a, .136, rng.uniform(114, 291), 23, .216, .027, 1872)
    clip.save(.5)
    clip = Take("scrub", 1.39)
    for i, at in enumerate((.013, .474, .887)):
        clip.rub(at, .427, 173, 1877, .32, 1.14)
        clip.tick(at + .249, .157, rng.uniform(135, 215), 31, .064, .167, 709)
    clip.save(.41)
    clip = Take("yawn", 1.48)
    clip.rub(.0, .74, 160, 585, .084, 1.61)
    clip.rub(.491, .884, 234, 327, .132, 1.18, .2)
    clip.rub(1., .361, 86, 1026, .103)
    clip.save(.223)
    clip = Take("draw_slide", .864)
    clip.tick(.0, .24, 124, 39, .522, .24, -91)
    clip.rub(.04, .502, 265, 1473, .224, 1.2)
    clip.tick(.474, .306, 102, 28, .67, .15, -122)
    clip.tick(.543, .173, 971, 67, .224, .482)
    clip.save(.491)


def hardware():
    for kind in ("phone_ring", "bed_chime"):
        clip = Take(kind, 1.41)
        for j in range(15 if kind == "phone_ring" else 3):
            start = j*.064
            for partial, decay, gain in ((1164, 14, .23), (1839, 12, .18), (3568, 27, .16), (4318, 34, .065)):
                clip.tick(start, .39, partial * (1 if kind == "phone_ring" else 1.28), decay, gain, .041)
            clip.tick(start, .041, 278, 98, .126, .5)
        clip.save(.57 if kind == "phone_ring" else .28)
    for name, length, ticks, hz in (("turn_screw", .73, 12, 830), ("dial", .393, 8, 342), ("tune", .302, 3, 607)):
        clip = Take(name, length)
        for j in range(ticks):
            at = .01 + j * .78 * length / ticks
            clip.tick(at, .043, hz * rng.uniform(.91, 1.1), 61, .29, .37)
            clip.tick(at + .009, .032, hz * 2.4, 84, .12, .52)
        clip.rub(.003, length * .82, 2351 if name == "tune" else 539, 4200, .1)
        clip.save(.42)
    clip = Take("short_circuit", .874)
    clip.tick(.0, .562, 93, 8.6, .482, .66, -125)
    for _ in range(17):
        clip.rub(rng.uniform(.0, .483), rng.uniform(.01, .074), 1317, 6426, .46)
    clip.save(.644)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, type=Path)
    DEST = stage(parser.parse_args().output)
    paper()
    household()
    hardware()
