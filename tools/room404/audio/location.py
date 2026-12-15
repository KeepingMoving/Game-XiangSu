"""Offline stereo room effects. No sampled recordings, speech or musical material.

Units are seconds, angles are stereo pan (-1 left, +1 right), levels are
RMS relative to full scale. The locked film clock owns the deliberate gaps.
"""
import argparse
from hashlib import sha256
from pathlib import Path
import subprocess

import imageio_ffmpeg
import numpy as np
from scipy import signal

PROJECT = Path(__file__).resolve().parents[3] / "room404-zaohua"
BANK = PROJECT / "room404/audio/location"
RATE = 32000
DURATION = {"outside": 65, "till": 15, "steps": 16, "rooftop": 15, "return": 14,
            "street": 15, "threshold": 14, "ward": 10, "microphone": 10, "steam": 10}


def ramp(x):
    x = x.clip(0., 1.)
    return x*x*(3.-2.*x)


def noise(rng, length, band):
    sos = signal.butter(3, band, btype="bandpass", fs=RATE, output="sos")
    y = signal.sosfilt(sos, rng.normal(size=length))
    return y / max(1.e-7, np.sqrt((y*y).mean()))


class Space:
    def __init__(self, label):
        self.rng = np.random.default_rng(int(sha256(label.encode()).hexdigest()[:8], 16))
        self.length = DURATION[label]
        self.samples = np.zeros((self.length*RATE, 2))

    def place(self, x, start, pan, gain):
        first = int(start*RATE)
        if first >= len(self.samples):
            return
        end = min(len(self.samples), first+len(x))
        x = x[:end-first]
        pan = np.broadcast_to(pan, (len(x),)) if np.ndim(pan) == 0 else pan[:len(x)]
        self.samples[first:end, 0] += x*gain*np.sqrt(1.-pan)
        self.samples[first:end, 1] += x*gain*np.sqrt(1.+pan)

    def air(self, start, length, band, rms, pan=0., attack=.23, release=.32, wander=.15):
        n = int(RATE*length)
        t = np.arange(n)/RATE
        env = ramp(t/attack)*ramp((length-t)/release)
        curve = self.rng.uniform(1.-wander, 1.+wander, max(2, int(length*5)))
        env *= np.interp(t, np.linspace(0., length, len(curve)), curve)
        pos = np.linspace(*pan, n) if isinstance(pan, tuple) else pan
        self.place(noise(self.rng, n, band)*env, start, pos, rms)

    def drops(self, start, length, density, rms):
        # Sparse impacts on corrugated tin and glass, each a separate damped
        # cavity excited by a broadband attack. No regular grid.
        n = int(RATE*length)
        t = np.arange(int(.077*RATE))/RATE
        for _ in range(self.rng.poisson(length*density)):
            at = start+self.rng.integers(0, n)/RATE
            ring = self.rng.uniform(550, 4570)
            life = self.rng.uniform(.0028, .016)
            impulse = self.rng.normal(size=len(t))*np.exp(-t/.0029)*.49
            impulse += np.sin(2.*np.pi*ring*t*(1.+self.rng.uniform(.39, 1.8)*t))*np.exp(-t/life)
            impulse *= ramp(t/.0004)*ramp((t[-1]-t)/.007)
            self.place(impulse, at, self.rng.uniform(-.91, .91), rms*self.rng.uniform(.17, 1.39))

    def pass_by(self, at, length, rms):
        self.air(at, length, (70, 267), rms, (-.9, .8), length*.58, length*.43, .33)
        self.air(at+.28, length*.88, (448, 2240), rms*.38, (-.7, .74), length*.51, length*.37)

    def finish(self):
        a = self.samples
        # A short, asymmetric alley throw. Keep a strong mono centre.
        for at, width in ((.029,.13),(.055,.099),(.083,.06),(.123,.035)):
            k = int(RATE*at)
            a[k:] += width*a[:-k, ::-1]
        a *= min(1., .51/np.max(abs(a)))
        a[:320] *= np.linspace(0.,1.,320)[:,None]
        # Leave the codec's last transform block fully decayed.
        a[-5440:-2048] *= np.linspace(1.,0.,3392)[:,None]
        a[-2048:] = 0.
        return (.62*np.tanh(a/.62)).astype("<f4")


def storm(s):
    for side in [-.82, .81]:
        s.air(0, 16.14, (300, 8580), .0098, side, .23, .49)
        s.air(.09, 15.9, (96, 610), .0076, side, .4, .51, .47)
    s.drops(.12, 5.48, 67, .031)
    s.drops(5.96, 9.87, 122, .038)
    s.pass_by(6.1, 4.95, .023)
    for at, amp, side in [(.54, .045, -.18), (5.626, .058, .38), (13.83, .022, -.64)]:
        s.air(at, .28, (122, 1723), amp*.79, side, .008, .24, .51)
        s.air(at+.04, .61, (38, 244), amp*1.25, side, .023, .56, .75)
        for i in range(4):
            s.air(at+.21+i*.28, 1.54-i*.13, (26, 93+i*14), amp/(1.75+i), -side, .15, .9, .85)
    # Rain behind a closed window. Near silence immediately after the door.
    s.air(15.97, 32.63, (67, 560), .0074, -.63, .19, .77, .53)
    s.air(15.97, 32.57, (560, 3160), .0036, -.78)
    s.drops(16.18, 30.3, 7, .007)
    s.air(28.29, 2.46, (55, 159), .013, (.33, -.23), .7, 1.01, .6)
    s.air(37.29, 4.63, (1368, 7251), .005, .67, .036, 2., .61)
    s.air(40.42, 5.1, (43, 207), .011, (-.66,.57), .46, 1.16, .81)
    s.air(47.932, 1.15, (30, 120), .052, .17, .015, 1.1, .65)
    s.air(52.77, 4.48, (36, 119), .019, (.62,-.1), 1.2, .77, .66)
    s.air(56.75, .71, (433, 3731), .017, -.27, .46, .16, .76)
    s.air(57.29, .47, (31, 189), .048, .0, .017, .376, .61)
    s.air(58.13, 6.65, (263, 3021), .0056, .42, .29, 1., .42)
    s.air(61.18, 2.32, (1140, 4250), .0066, .11, .12, .8, .83)


def scene(label):
    s = Space(label)
    if label == "outside":
        storm(s)
    else:
        s.air(0., s.length, (43, 226), .0048, -.18, .25, .68, .43)
        s.air(0., s.length, (240, 1470), .0038, .44)
    if label == "till":
        for i in range(9):
            at = .448+i*.35
            s.air(at, .167, (1312, 7103), .019, (-.41,.3), .039, .113, .54)
            s.air(at+.11, .099, (172, 501), .016, .21, .003, .086)
        s.air(10.87, 4.1, (203, 2790), .008, .61, .51, .63)
    elif label == "steps":
        for i in range(12):
            s.air(1.2+.63*i+.07, .39, (88,337), .017, .35*(-1)**i, .021, .337)
        s.pass_by(9.65, 5.3, .016)
    elif label == "rooftop":
        for at in [0., 3.72, 9.8]:
            s.air(at, 5.1, (62, 540), .015, (-.72,.75), 1.73, 1.82, .69)
        s.air(1.23, 2.01, (953, 6012), .014, (-.46,.73), .18, .13, .74)
        s.air(6.38, .79, (142, 1104), .021, .43, .14, .38, .49)
    elif label == "return":
        s.air(.14, 12.95, (74, 460), .011, .19, .88, 2.08, .36)
        s.air(6.63, .88, (1789, 5428), .016, (.1,-.47), .2, .42, .56)
    elif label in ("street", "steam"):
        s.pass_by(.19, 5., .019)
        at = 9.84 if label == "street" else 4.
        s.air(at, 3.81, (771, 5371), .018, .49, .07, 2.63, .42)
        s.drops(at+.06, 2.41, 16, .014)
    elif label == "threshold":
        s.air(2.38, 4.44, (35, 106), .019, (-.44,.34), 2., 1.22, .58)
        s.air(7.43, 1.17, (93, 760), .016, (.55,-.32), .13, .44)
        s.air(10.66, 1.06, (641, 3749), .012, -.28, .39, .57, .92)
    elif label == "ward":
        s.air(.19, 9.22, (680, 2182), .0038, -.58)
        s.air(1.02, 2.54, (134, 570), .008, (-.8,.66), .74, 1.28, .83)
    elif label == "microphone":
        s.air(2.47, 4.72, (892, 4355), .007, .14, .043, .049, .27)
        s.air(7.12, .25, (312, 4561), .022, .13, .011, .227)
    return s.finish()


def produce(deliver):
    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    if deliver:
        BANK.mkdir(exist_ok=True)
    for index, (tag, seconds) in enumerate(DURATION.items()):
        path = BANK/(tag+".ogg")
        if deliver:
            x = scene(tag)
            subprocess.run([ffmpeg, "-v", "error", "-y", "-nostdin", "-f", "f32le", "-ar", str(RATE),
                            "-ac", "2", "-i", "pipe:0", "-map_metadata", "-1", "-c:a", "libvorbis",
                            "-q:a", "5", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                            "-serial_offset", str(4040+index), str(path)], input=x.tobytes(), check=True)
        else:
            assert "loop=false" in Path(str(path)+".import").read_text("utf8"), tag
        pcm = subprocess.run([ffmpeg, "-v", "error", "-i", str(path), "-f", "f32le", "pipe:1"],
                             stdout=subprocess.PIPE, check=True).stdout
        y = np.frombuffer(pcm, "<f4").reshape(-1, 2)
        # The bundled ffmpeg may emit the unused, silent portion of the last
        # Vorbis block. The EOS page is the playback sample count in Godot.
        ogg = path.read_bytes()
        eos = ogg.rfind(b"OggS")
        length = int.from_bytes(ogg[eos+6:eos+14], "little")
        assert eos >= 0 and ogg[eos+5] & 4 and length == RATE*seconds, tag
        assert np.isfinite(y).all() and length <= len(y) <= length+1024, tag
        assert np.allclose(y[length:], 0., atol=1.e-5), tag
        y = y[:length]
        assert .013 < np.abs(y).max() < .66 and np.sqrt(np.mean(y*y)) > .002, tag
        assert np.max(abs(y.mean(axis=1))) > .009 and np.std(y[:,0]-y[:,1]) > .001, tag
        print(tag, seconds, round(10*np.log10(np.mean(y*y)), 2), round(20*np.log10(np.max(abs(y))), 2))
    assert {p.stem for p in BANK.glob("*.ogg")} == set(DURATION)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--deliver", action="store_true", help="Rebuild all ten stereo masters before checking")
    produce(parser.parse_args().deliver)
