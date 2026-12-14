"""Render the existing arrangements of two 1888 public-domain works.

This uses the repository's own note/event tables in ../score.py. Only rendering,
instrumentation, tempo and room response change. No external recordings or
sound banks. Pass an external output folder to compare against a release.
"""
import argparse
from pathlib import Path
import subprocess
import sys

import numpy as np
from scipy import signal

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import score

SR = score.RATE
TAU = np.pi*2


def band(x, low, high):
    return signal.sosfilt(signal.butter(2, [low, high], fs=SR, output="sos", btype="bandpass"), x, axis=0)


def rms(x):
    return np.sqrt(np.mean(x*x))


def felt(f, hold, rng, muted=False):
    # String stiffness, paired strings, hammer contact and dampers. Different
    # decay rates within one note leave bass overtones audible on small speakers.
    t = np.arange(round((hold+2.13)*SR))/SR
    tone = np.zeros(len(t))
    width = rng.uniform(.99894, .99971)
    damp = np.maximum(0., t-hold*.953)
    detune = .000033*(1+(f/637)**2)
    for i in range(1, min(22, int(12240/f))):
        mode = f*i*np.sqrt((1+detune*i*i)/(1+detune))
        p = TAU*mode*t
        angle = rng.uniform(-1.57, 1.57)
        strings = np.sin(p+angle)+.71*np.sin(p*width+angle)
        if f > 190:
            strings += .43*np.sin(p*1.00093+.15)
        decay = (.71+f/1303.)*(.77+i*.206)+(i-1.)**1.35*.11
        if muted:
            decay *= 1.62
        # Impact point avoids the nodes of upper modes.
        strike = (.31+abs(np.sin(i*np.pi/8.5)))/(i**1.21)
        tone += strike*strings*np.exp(-t*decay-damp*(4.7+.36*i))
    noise = band(rng.standard_normal(len(t)), 138, 3300)
    tone *= 1.-np.exp(-t*rng.uniform(313, 602))
    tone += .14*noise*np.exp(-t*65)
    i = round(hold*.97*SR)
    tone[i:] += .015*noise[i:]*np.exp(-t[:-i]*28)
    tone *= np.exp(-.38*t) if muted else 1.
    return tone*.65


def bowed(f, hold, rng):
    t = np.arange(round((hold+1.37)*SR))/SR
    envelope = np.minimum(1., (1.-np.exp(-t*5.2)))*np.exp(-4.6*np.maximum(0.,t-hold))
    notes = np.zeros_like(t)
    for _ in range(4):
        phase = TAU*(t*f*rng.uniform(.996, 1.004)+f*.000115*np.sin(t*rng.uniform(28, 37)+rng.uniform(-2, 2)))
        for partial in range(1, 8):
            notes += np.sin(phase*partial+rng.uniform(-1., 1.))/partial**1.28
    return (notes*.177+.051*band(rng.normal(size=len(t)), 530, 3000))*envelope


def pipe(f, hold, rng, flute):
    t = np.arange(round((hold+.48)*SR))/SR
    air = band(rng.normal(size=len(t)), 400, 6290)
    glide = f*.00024*np.exp(-t*36.)
    phase = TAU*(f*t+f*.000157*np.sin(t*32.7)*np.minimum(1., t*3.7)+glide)
    phase += .003*np.cumsum(air)
    tone = np.zeros(len(t))
    # Smooth, rounded flute for Morning Mood and a lower, wooden reed in the hall.
    spectrum = [1., .245, .073, .039, .012] if flute else [.872, .41, .3, .154, .126, .081, .038, .026]
    for i, amplitude in enumerate(spectrum, 1):
        tone += amplitude*np.sin(phase*i+1.21*i*i)*(1.-np.exp(-t*(48.+i*17.)))
    env = np.exp(-np.maximum(0.,t-hold)*20.)
    air *= .095+.19*np.exp(-t*58.)
    return (tone*.66+air)*env*(1.+.117*np.sin(t*20.3))*(1.-np.exp(-t*144.))


def pluck(f, hold, rng):
    t = np.arange(round((hold+.7)*SR))/SR
    y = np.zeros_like(t)
    for k in range(1, 11):
        phase = TAU*t*f*k*(1.+.000022*k*k)
        y += np.sin(phase+.19)*np.exp(-t*(2.+2.2*k))*np.sin(k*.643)/(k**.88)
    return (y+.112*rng.standard_normal(len(t))*np.exp(-t*90.))*(1.-np.exp(-t*493.))*np.exp(-np.maximum(0.,t-hold)*11.)


def response(stereo, length, send):
    """Cyclic room convolution: the recorded decay wraps into measure one."""
    n = len(stereo)
    out = stereo.copy()
    for i, seed in enumerate([40405, 40406]):
        rng = np.random.default_rng(seed)
        t = np.arange(round(SR*length))/SR
        tail = band(rng.standard_normal(len(t)), 158, 5780)*np.exp(-t*6.51/length)
        tail *= np.minimum(1., t*21.)
        tail *= (.59*send)/np.linalg.norm(tail)
        ir = np.zeros(n)
        ir[round(.021*SR):round(.021*SR)+len(tail)] = tail
        for ms, val in [(21, .38), (32, -.331), (47, .244), (62, .199), (88, -.15), (122, .077)]:
            ir[round(SR*.001*(ms+2.3*i))] += val*send
        mixed = .51*stereo[:, 1-i]+.49*stereo[:, i]
        out[:, i] += np.fft.irfft(np.fft.rfft(ir)*np.fft.rfft(mixed), n)
    return out


class Recorded(score.Loop):
    folder: Path
    section: str

    def play(self, instrument, start, midi, beats, gain=1., pan=0.):
        f = 440*2**((midi-69)/12)
        hold = beats*self.seconds
        rng = self.rand
        intro = self.section == "night"
        if instrument == "felt":
            y = felt(f, hold, rng)
            gain *= .97 if intro else 1.12
            if intro and midi >= 69:
                gain *= .69
        elif instrument == "bell":
            y = felt(f, hold, rng, muted=True)
            gain *= 1.14 if intro else .69
        elif instrument == "string":
            y = bowed(f, hold, rng)
            gain *= 1.21
        elif instrument == "bass":
            y = pluck(f, hold, rng)
            gain *= 1.35
        elif instrument == "chip" and self.section == "dawn":
            y = pipe(f, hold, rng, True)
            gain *= .68
        elif instrument == "chip":
            y = pluck(f, hold, rng)
            gain *= .58
        elif instrument == "reed":
            y = pipe(f, hold, rng, False)
            gain *= .49 if self.section == "audit" else .63
        else:
            raise KeyError(instrument)
        # Keep event timing and all pitches tied to the source arrangement.
        y[-128:] *= np.linspace(1., 0., 128)
        self.add(start+rng.normal()*(.012 if intro else .007),
                 y, gain*rng.uniform(.917, 1.058), pan)

    def drum(self, beat, kind, gain):
        super().drum(beat, kind, gain*(.37 if kind == "air" else .79))

    def save(self, name, ffmpeg):
        assert name == self.section
        night = name == "night"
        x = response(self.stereo, 1.71 if night else 1.19, .72 if night else .48)
        rolled = np.vstack((x[-SR:], x))
        y = band(rolled, 33, 9520 if night else 7350)
        # Leave headroom in the speech presence band without filtering voices.
        y -= band(y, 1410, 3870)*(.094 if night else .189)
        x = y[SR:]
        x = .86*np.tanh(x*(.14/rms(x)))
        x *= min(.135/rms(x), .728/abs(x).max())
        # Put the codec splice in a very short low energy region. Ogg
        # decoders can round the final granule differently from the encoder.
        edge = round(SR*.007)
        fade = np.sin(np.linspace(0., np.pi/2, edge))**2
        x[:edge] *= fade[:, None]
        x[-edge:] *= fade[::-1, None]
        assert np.isfinite(x).all() and np.max(abs(x)) < .94
        output = self.folder/(name+".ogg")
        subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-y", "-f", "f32le",
                        "-ar", str(SR), "-ac", "2", "-i", "pipe:0", "-map_metadata", "-1",
                        "-c:a", "libvorbis", "-q:a", "6", str(output)],
                       input=x.astype("<f4").tobytes(), check=True)
        print(name, round(len(x)/SR, 3), "s", round(20*np.log10(abs(x).max()), 2), "sample peak")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--ffmpeg")
    args = parser.parse_args()
    if not args.ffmpeg:
        import imageio_ffmpeg
        args.ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    target = args.output.resolve()
    if target.is_relative_to(HERE.parents[2]) and target != HERE.parents[2]/"room404-zaohua/room404/audio":
        parser.error("Not the lease project")
    target.mkdir(exist_ok=True, parents=True)
    Recorded.folder = target
    old = score.Loop
    score.Loop = Recorded
    try:
        for fn, opts in [(score.night, [72]), (score.audit, [142]), (score.dawn, []), (score.betrayal, [])]:
            Recorded.section = fn.__name__
            fn(args.ffmpeg, *opts)
    finally:
        score.Loop = old


if __name__ == "__main__":
    main()
