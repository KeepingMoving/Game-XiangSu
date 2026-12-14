"""Master the approved mono dialogue takes. Local files only; --check never calls TTS."""
import argparse
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from legacy_paths import BANK, PROJECT, separate, stage
import json
import wave

import numpy as np
from scipy import signal, ndimage

ROOT = BANK
DIALOGUE = json.loads((ROOT/"rules/dialogue.json").read_text(encoding="utf-8"))
DEST = ROOT / "audio" / "voices"
RATE = 32000


def load(path):
    with wave.open(str(path), 'rb') as f:
        if f.getparams()[:3] != (1,2,RATE):
            raise ValueError(f"Expected mono 32 kHz PCM16: {path}")
        return np.frombuffer(f.readframes(f.getnframes()),dtype="<i2").astype(float)/32768


def save(path, data):
    with wave.open(str(path), "wb") as f:
        f.setparams((1,2,RATE,0,"NONE",""))
        f.writeframes(np.rint(data * 32767).astype("<i2").tobytes())


def filt(x, band, kind):
    return signal.sosfilt(signal.butter(2, band, btype=kind,fs=RATE,output="sos"), x)


def db(x):
    return 20*np.log10(max(x,1e-10))


def loudness(x):
    # Mono gated loudness with K-weighting and 75% overlapping 400 ms blocks.
    k = np.tan(np.pi*1681.97445/RATE)
    q = .707175
    g = 10**(3.99984/20)
    s = g ** .499667
    y = signal.lfilter([g+s*k/q+k*k, 2*(k*k-g), g-s*k/q+k*k],
                       [1+k/q+k*k, 2*(k*k-1), 1-k/q+k*k], x)
    k = np.tan(np.pi*38.13547/RATE)
    q = .500327
    a = 1+k/q+k*k
    y = signal.lfilter([1,-2,1], [1, 2*(k*k-1)/a,(1-k/q+k*k)/a], y)
    size = round(RATE*.4)
    blocks = np.lib.stride_tricks.sliding_window_view(y,size)[::size//4]
    power = np.mean(blocks**2,axis=1)
    power = power[power>1.18e-7]
    if not len(power):
        raise ValueError("Empty dialogue")
    return -.691+10*np.log10(power[power>=power.mean()*.1].mean())


def peak(x):
    return np.max(np.abs(signal.resample_poly(x,4,1)))


def master(x, actor):
    # Remove only quiet head/tail padding. Keep breaths, soft syllables and line endings.
    active = np.flatnonzero(abs(x)>np.max(abs(x))*.009)
    start = max(0,active[0]-int(RATE*.085))
    stop = active[-1]+int(RATE*.145)
    x = x[start:stop].copy()
    x = filt(x, 77, "highpass")
    x += .117*filt(x,[1420,4500],"bandpass")
    if actor in ("guard","aunt","bed"):
        # Keep a dry path for intelligible consonants through the door.
        x = .68*x + .32*filt(x, 3700, "lowpass")
    if actor in ("tv","mirror","guard","aunt","altar"):
        ms,gain = {"tv":(44,.071),"mirror":(28,.059),"guard":(37,.067),
                   "aunt":(35,.064),"altar":(68,.094)}[actor]
        d = ms * RATE//1000
        x[d:] += filt(x[:-d], 4050,"lowpass")*gain
    # Soft-knee leveling followed by a 4x oversampled peak check.
    power = ndimage.uniform_filter1d(x*x, int(RATE*.085))
    level = np.sqrt(power.clip(0)) / (10**(loudness(x)/20))
    x *= (1+(level/1.25)**4)**(-.095)
    x *= 10**((-16-loudness(x))/20)
    x = .84*np.tanh(x/.84)
    x[:128] *= np.linspace(0,1,128)
    x[-256:] *= np.linspace(1,0,256)
    x *= min(10**((-16-loudness(x))/20),.775/peak(x))
    return x


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--input",type=Path,help="Local original WAV directory")
    source.add_argument("--check",action="store_true")
    parser.add_argument("--output",type=Path,default=DEST)
    parser.add_argument("--demo",type=Path,help="Optional cast audition outside the game")
    args = parser.parse_args()
    if args.demo:
        args.demo = separate(args.demo)
    if args.input:
        args.output = stage(args.output)
        if {x.name for x in args.output.glob("*.wav")} - {v[0]+"-"+k+".wav" for k,v in DIALOGUE.items()}:
            parser.error("This staging folder includes unrelated audio")

    parts, expected = [], set()
    for key, (actor,words) in DIALOGUE.items():
        path = args.output / f"{actor}-{key}.wav"
        expected.add(path.name)
        if args.input:
            if args.input.resolve()==args.output.resolve():
                raise ValueError("Keep original takes separate")
            save(path, master(load(args.input / path.name),actor))
        data = load(path)
        duration = len(data)/RATE
        measured = loudness(data)
        maximum = db(peak(data))
        print(f"{key:10s} {duration:.3f}s  {measured:.2f} LUFS  {maximum:.2f} dBTP")
        if not (.7<duration<8 and -18.5<measured<-15.4 and maximum<-2.0):
            raise ValueError("Check master for "+key)
        if data[0]!=0 or data[-1]!=0:
            raise ValueError("Missing fade "+key)
        parts.extend([data,np.zeros(int(.32*RATE))])
    if args.check and args.output.resolve()==DEST.resolve():
        additions = json.loads((PROJECT/"data/recordings.json").read_text(encoding="utf8"))
        expected.update(v[0]+"-"+k+".wav" for k,v in additions.items())
    if {p.name for p in args.output.glob("*.wav")}!=expected:
        raise ValueError("Dialogue and WAV set differ")
    if args.demo:
        save(args.demo, np.concatenate(parts))
    print(f"ROOM404 DIALOGUE PASS | {len(DIALOGUE)} lines, {len({v[0] for v in DIALOGUE.values()})} actors")


if __name__=="__main__":
    main()
