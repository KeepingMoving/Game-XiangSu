"""Render three looping arrangements of 1888 scores. No samples or external recordings.
Python + numpy + scipy. Pass the path to an FFmpeg build with libvorbis.
"""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from legacy_paths import stage
import argparse
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt

RATE = 32000
DEST = None
PI = np.pi


class Loop:
    def __init__(self, beats, bpm):
        self.seconds = 60 / bpm
        self.stereo = np.zeros((round(RATE * beats * self.seconds), 2))
        self.rand = np.random.default_rng(404)

    def add(self, start, audio, gain, pan):
        idx = (round(start * self.seconds * RATE) + np.arange(len(audio))) % len(self.stereo)
        self.stereo[idx] += audio[:, None] * gain * np.sqrt([.5 - pan * .5, .5 + pan * .5])

    def play(self, instrument, start, midi, beats, gain=1, pan=0):
        f = 440 * 2 ** ((midi - 69) / 12)
        release = dict(felt=1.48, bell=1.16, bass=.23, reed=.09, chip=.08, string=.8)[instrument]
        hold = self.seconds * beats
        t = np.arange(int((hold + release) * RATE)) / RATE
        wave = 2 * PI * (f * t + .0013 * f * np.sin(t * 21) / 18)
        tail = np.exp(-6.8 * np.maximum(t - hold, 0) / release)
        env = (1 - np.exp(-t * 165)) * tail
        if instrument == "felt":
            # Two detuned tines, a short hammer transient and damped upper partials.
            y = .55 * np.sin(wave) + .45 * np.sin(1.002 * wave)
            for n, a in [(2,.28), (3,.095), (4,.071), (6,.026)]:
                y += a * np.sin((n + .00019*n*n) * wave) * np.exp(-n*t*1.22)
            y += .024 * self.rand.normal(size=len(t)) * np.exp(-t*114)
            y *= np.exp(-t * (.84 + f / 1320))
        elif instrument == "bell":
            y = (np.sin(wave) + .19*np.sin(2.01*wave) + .21*np.sin(3.997*wave)*np.exp(-t*11))*np.exp(-3*t)
        elif instrument == "bass":
            y = (np.sin(wave) + .46*np.sin(2*wave) + .28*np.sin(3*wave)*np.exp(-7*t))*np.exp(-t*2.25)
        elif instrument == "string":
            y = (np.sin(wave) + np.sin(wave*.996) + .26*np.sin(wave*2.006)) * (1 - np.exp(-7*t)) * .48
        elif instrument == "reed":
            # Reedy double-reed colour with a short upward pitch scoop.
            wave += .004*f*np.exp(-t*82) + .004*f*np.sin(32*t)*np.minimum(t,.16)
            y = sum(a*np.sin(n*wave) for n,a in enumerate([0,.73,.52,.51,.46,.28,.21,.08,.095,.05,.055]))
            y = .81 * np.tanh(y*1.1) * (1 - .23*np.minimum(1,t*6))
        else:
            y = sum(np.sin(n*wave)*np.sin(n*PI*.32)/n for n in range(1, min(12, int(14000/f))))
            y = np.round(y*14)/14 * np.exp(-2.5*t)
        self.add(start, y*env, gain, pan)

    def drum(self, beat, kind, gain):
        t = np.arange(RATE//2) / RATE
        noise = self.rand.normal(size=len(t))
        if kind == "skin":
            y = np.sin(2*PI*78*t - 4.7*np.exp(-t*82))*np.exp(-t*13) + .34*noise*np.exp(-t*120)
        elif kind == "rim":
            y = (.59*np.sin(2*PI*418*t) + .47*np.sin(2*PI*656*t) + .3*noise)*np.exp(-t*42)
        else:
            y = np.diff(noise, prepend=0)*.23*np.exp(-t*19)
        self.add(beat, y, gain, -.27 if kind=="rim" else .1)

    def save(self, name, ffmpeg):
        path = DEST / (name + ".ogg")
        x = self.stereo
        # Circular early reflections and stereo tail. Loop boundaries retain the decays.
        dry = x.copy()
        for i, ms in enumerate((37,53,79,107,135,177,224,289,361,431,513,662,752)):
            x += np.roll(dry[:, ::-1] if i%2 else dry, round(ms*.001*RATE), axis=0) * (.113*.868**i)
        sos = butter(2, [37, 10100], fs=RATE, btype="bandpass", output="sos")
        x = sosfilt(sos, np.concatenate([x[-RATE:], x]), axis=0)[RATE:]
        x = np.tanh(x * .133 / np.sqrt(np.mean(x*x)))
        assert np.isfinite(x).all() and np.max(abs(x)) < .98
        subprocess.run([ffmpeg,"-loglevel","error","-y","-f","f32le","-ar",str(RATE),"-ac","2",
                        "-i","pipe:0","-c:a","libvorbis","-q:a","5",str(path)],
                       input=x.astype("<f4").tobytes(), check=True)
        print(name, round(len(x)/RATE,2), "seconds", round(20*np.log10(np.max(abs(x))),2), "peak dBFS")


def night(ffmpeg, bpm=67):
    # Erik Satie, Gymnopédie 1, opening, Paris 1888. Gmaj7 / Dmaj7 ostinato.
    loop = Loop(48, bpm)
    for bar in range(16):
        b = bar*3
        bass, chord = (43, [50,55,59,66]) if bar%2==0 else (38,[49,54,57,62])
        loop.play("felt", b, bass, 2.8, .76,-.28)
        for j, key in enumerate(chord):
            loop.play("felt", b+1+j*.015, key, 1.87, .34 if j==3 else .43, -.4+j*.15)
    for i, key in enumerate([78,81,79,78,73,71,73,74,69]):
        at = 12 + i
        length = 7.35 if i==8 else 1.06
        loop.play("felt", at, key, length, .94,.27)
        loop.play("string", at, key-12, length,.14,-.22)
    for i,key in enumerate([78,81,79,78,73,71,73,74,69]):
        loop.play("bell",36+i,key-12,1.07,.36,.14)
    loop.save("night",ffmpeg)


def audit(ffmpeg, bpm=152):
    # Edvard Grieg, Peer Gynt Suite No.1 Op.46, IV (Peters 1888), opening ostinato.
    loop = Loop(64, bpm)
    line = [59,61,62,64,66,62,66,None,65,61,65,None,64,60,64,None,
            59,61,62,64,66,62,66,71,69,66,62,66,69,None,None,None]
    for section in range(4):
        for i, note in enumerate(line):
            at = 16*section + .5*i
            if i%2==0:
                loop.drum(at,"skin",.94 if i%4==0 else .51)
                loop.play("bass",at,35 if i%4==0 else 42,.47,.68)
            if i%4==2 or section>1 and i%4==3:
                loop.drum(at,"rim",.45)
            if i%2 or i%8==0:
                loop.drum(at,"air",.25 if i%8 else .63)
            if note is None:
                continue
            length = .42 if i+1<len(line) and line[i+1] else .85
            loop.play("reed",at,note+(12 if section%2 else 0),length,.85,-.14)
            loop.play("felt",at,note-12,length,.53,.27)
            if section>=2:
                loop.play("chip",at,note+12,.22,.26,.33)
    loop.save("audit",ffmpeg)


def betrayal(ffmpeg):
    """The same opening from Grieg, Op. 46 IV, Peters 1888, with falling reeds."""
    loop = Loop(16, 126)
    notes = [59,61,62,64,66,62,66,None,65,61,65,None,64,60,64,None,
             59,61,62,64,66,62,66,71,69,66,62,66,69,None,None,None]
    for i, note in enumerate(notes):
        if note is None:
            continue
        at = .5*i
        if i % 2 == 0:
            loop.drum(at, "rim", .33)
        if i in (6,10,14,28):
            t = np.arange(round(RATE*loop.seconds*(1.8 if i==28 else .89)))/RATE
            hz = 440*2**((note-69)/12)
            phase = np.cumsum(hz*(1-.27*(t/t[-1])**3))*2*PI/RATE
            tone = np.sin(phase)+.42*np.sin(2*phase)+.41*np.sin(3*phase)
            env = (1-np.exp(-t*85))*(1-(t/t[-1])**4)
            loop.add(at, tone*env, .63, .12)
        else:
            loop.play("reed",at,note,.35,.52,-.12)
        loop.play("bass",at,note-24,.29,.5,-.1)
    loop.save("betrayal",ffmpeg)


def dawn(ffmpeg):
    # Grieg Op.46, I, Morning Mood, first flute/oboe call in E major.
    loop = Loop(48, 172)
    line = [71,68,66,64,66,68,71,68,71,73,68,73,71,68,66,64,66,68,71,68,66,64,None,None]
    for section in range(2):
        for i, note in enumerate(line):
            at = section*24+i
            if i%3==0:
                loop.play("bass",at,40 if i%6==0 else 47,2.7,.69)
                loop.drum(at,"rim",.19)
            if note:
                loop.play("chip",at,note+(12 if section else 0),.76,.6,.15)
                loop.play("bell",at,note,1.43,.68,-.18)
                loop.play("felt",at,note-12,1.34,.42,.2)
            if i%6==1:
                for key in [56,59,64]:
                    loop.play("string",at,key,3.6,.22,-.23)
    loop.save("dawn",ffmpeg)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--ffmpeg",default="ffmpeg")
    parser.add_argument("--watch",action="store_true",help="Render the separate 0.4 build")
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    DEST = stage(args.output)
    if args.watch:
        night(args.ffmpeg,85)
        audit(args.ffmpeg,142)
        betrayal(args.ffmpeg)
    else:
        for arrangement in (night,audit,dawn):
            arrangement(args.ffmpeg)
