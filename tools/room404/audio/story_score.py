"""Render the story score from the project's 1888 editions, without recordings.

python -I -B tools/room404/audio/story_score.py --output <external folder>
Optional --only opera incense --stems <external folder> for a listening pass.

All events, including every bass and inner voice, come from ../score.py.
Satie, Gymnopédie No. 1 (Paris, 1888) and Grieg, Peer Gynt Suite No. 1,
Op. 46 I and IV (Peters, 1888). See room404-zaohua/CREDITS.txt.
"""
import argparse
from dataclasses import dataclass
from functools import lru_cache
from pathlib import Path
import subprocess
import sys
import zlib

import imageio_ffmpeg
import numpy as np
from scipy.io import wavfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import score_instruments as instruments
import score_mix as studio

score = studio.score
SR = studio.SR


@dataclass(frozen=True)
class Edit:
    source: str
    first: float
    beats: int
    seconds: float
    shift: int
    hall: float
    parts: dict
    loop: bool = True


def satie(seconds, shift, hall, bass, chord, lead, lower, reply,
          first=0, beats=48, loop=True):
    return Edit("night", first, beats, seconds, shift, hall, dict(
        bass=bass, chord=chord, lead=lead, lower=lower, reply=reply), loop)


def grieg(source, seconds, shift, hall, beats, parts, loop=True):
    return Edit(source, 0, beats, seconds, shift, hall, parts, loop)


# Each part gets one instrument, trim and optional octave displacement.
# In Satie, "lower" is the existing string doubling, "reply" the existing
# second statement written one octave lower. Rotating a loop lets the solo
# enter on a game event instead of after twelve beats of introduction.
CUES = {
    "rain": satie(44, 0, .70, ("piano", .93), ("felt", .82), ("wire", .79),
                  ("bow", 1.24), ("piano", .84)),
    "cistern": satie(51, -3, .91, ("pluck", 1.07), ("bow", .43), ("felt", .85),
                     None, ("wire", 1.1), first=30),
    "glass": satie(41, 0, .84, ("felt", 1.1), ("wire", .65), ("bow", .38),
                   ("piano", 1.26), ("wire", .89), first=9),
    "porcelain": satie(45, -2, .54, ("piano", .85), ("piano", .64), ("flute", .46),
                       ("bow", .57), ("piano", 1.31), first=33),
    "blackout": grieg("audit", 32, -2, .79, 32, {
        "bass": ("bow", .67), "felt": ("felt", 1.08), "reed": ("pluck", .37)}),
    "carbon": satie(47, -4, .97, ("bow", .58), ("pluck", .88), ("erhu", .32),
                    ("wire", 1.37), ("piano", 1.02), first=10),
    "daybreak": satie(40, 0, .57, ("piano", 1.), ("felt", .76), ("piano", .6),
                      ("bow", .84), ("flute", .73), first=6),
    "threshold": grieg("audit", 29, -3, .63, 32, {
        "bass": ("pluck", .87), "felt": ("wire", .95), "reed": ("felt", .23, -1)}),
    "opera": satie(49, -5, .89, ("piano", .87), ("felt", .77), ("erhu", .46),
                   ("bow", .94), ("erhu", .82, 1), first=11),
    "incense": satie(47, -5, .96, ("bow", .45), ("wire", .75), ("suona", .32),
                     ("piano", 1.67), ("suona", .63, 1), first=11.5),
    "debt": grieg("audit", 26, -2, .48, 32, {
        "bass": ("piano", .61), "felt": ("pluck", .92), "reed": ("bow", .33, -1)}),
    "summons": grieg("audit", 36, -2, .69, 64, {
        "bass": ("pluck", .87), "felt": ("piano", .82), "reed": ("suona", .40),
        "chip": ("wire", .57, -1)}),
    "names": satie(37, 0, .63, ("piano", .94), ("bow", .53), ("piano", .63),
                   ("erhu", 1.73, 1), ("wire", .92), first=9),
    # The 6–48 s handover places the two statements at 16.5 and 37.5 s.
    "prologue": satie(42, 0, .69, ("piano", .98), ("piano", .71), ("wire", .76),
                      ("bow", .93), ("erhu", .98, 1), loop=False),
    "handover": grieg("dawn", 15, 0, .49, 24, {
        "bass": ("piano", .78), "string": ("bow", .65), "felt": ("piano", .78),
        "bell": ("flute", .44)}, False),
    "stairs": satie(16, -4, .73, ("felt", 1.), ("piano", .72), ("erhu", .45),
                    ("bow", .86), None, first=12, beats=15, loop=False),
    "witness": grieg("dawn", 15, -2, .57, 24, {
        "bass": ("piano", .8), "string": ("bow", .49), "felt": ("wire", .86),
        "bell": ("suona", .44)}, False),
    "keeper": grieg("audit", 14, -2, .79, 16, {
        "bass": ("bow", .60), "felt": ("piano", .89), "reed": ("suona", .50)}, False),
    "forfeit": satie(15, -5, .92, ("felt", 1.), ("pluck", .77), None,
                     None, ("piano", 1.), first=30, beats=15, loop=False),
    "renewal": satie(14, -3, .97, ("bow", .54), ("wire", .49), ("erhu", .29),
                     ("felt", 1.26), None, first=12, beats=12, loop=False),
    "hospital": satie(10, -2, .72, ("felt", .73), ("piano", .54), ("erhu", .36),
                      None, None, first=12, beats=9, loop=False),
    "station": satie(10, 0, .69, ("piano", .92), ("bow", .47), None,
                     None, ("wire", 1.24), first=36, beats=9, loop=False),
    "street": grieg("dawn", 10, 0, .45, 24, {
        "bass": ("pluck", .92), "string": ("bow", .57), "felt": ("piano", .83),
        "bell": ("flute", .47), "chip": ("wire", .42)}, False),
}


@lru_cache(maxsize=3)
def events(source):
    """Replay the old renderer's public play() calls, never generate new notes."""
    notes = []

    class Table:
        def __init__(self, beats, bpm):
            self.length = beats

        def play(self, voice, at, midi, beats, gain=1., pan=0.):
            role = voice
            if source == "night":
                if voice == "felt":
                    role = "lead" if midi >= 69 else ("bass" if at % 3 == 0 else "chord")
                else:
                    role = {"string": "lower", "bell": "reply"}[voice]
            notes.append((role, at, midi, beats, gain, pan, self.length))

        def drum(self, *args):
            pass  # Preserve the pitched score without the old drum kit.

        def save(self, *args):
            pass

    old = score.Loop
    try:
        score.Loop = Table
        {"night": score.night, "audit": score.audit, "dawn": score.dawn}[source](None)
    finally:
        score.Loop = old
    return tuple(notes)


def add(dest, y, start, loop):
    end = min(len(dest), start+len(y))
    dest[start:end] += y[:end-start]
    if loop and end < start+len(y):
        dest[:start+len(y)-end] += y[end-start:]


def perform(name, edit, stems):
    rng = np.random.default_rng(zlib.crc32(name.encode()) ^ 404)
    size = round(edit.seconds*SR)
    beat = edit.seconds / edit.beats
    dry = np.zeros((size, 2))
    previous, takes = {}, {}
    for role, at, note, length, gain, pan, period in events(edit.source):
        start = (at-edit.first) % period
        part = edit.parts.get(role)
        if not part or start >= edit.beats:
            continue
        timbre, trim = part[:2]
        key = note + edit.shift + (part[2]*12 if len(part) == 3 else 0)
        f = 440.*2.**((key-69)/12.)
        before, release = previous.get(role, (key, -1.))
        interval = before-key if 0. <= at-release+.11 < .20 else 0.
        previous[role] = key, at+length
        wave = instruments.sound(timbre, f, length*beat, rng, interval)
        wave[-128:] *= np.linspace(1., 0., 128)
        wave *= gain*trim*rng.uniform(.946, 1.039)
        stereo = wave[:, None]*np.sqrt([.5-.42*pan, .5+.42*pan])
        pos = round(start*beat*SR)
        add(dry, stereo, pos, edit.loop)
        if stems:
            if timbre not in takes:
                takes[timbre] = np.zeros_like(dry)
            add(takes[timbre], stereo, pos, edit.loop)
    for timbre, audio in takes.items():
        wavfile.write(stems/f"{name}-{timbre}.wav", SR, (audio*.25).astype("float32"))
    # Only looping tracks may wrap the tail into the first bar.
    wet = dry if edit.loop else np.pad(dry, ((0, SR*4), (0, 0)))
    wet = studio.response(wet, 1.19+edit.hall*1.76, edit.hall)[:size]
    padded = np.vstack([wet[-SR:], wet]) if edit.loop else wet
    x = studio.band(padded, 40., 8720.)
    x -= .26*studio.band(x, 1300., 3890.)
    x = x[-size:]
    # The old lease has very hot masters. Allow the solos more crest factor.
    x = .81*np.tanh(x*(.16/studio.rms(x)))
    x *= min(.128/studio.rms(x), .706/np.max(np.abs(x)))
    if edit.loop:
        fade = np.sin(np.linspace(0., np.pi/2, round(SR*.006)))**2
        x[:len(fade)] *= fade[:, None]
        x[-len(fade):] *= fade[::-1, None]
    else:
        t = np.arange(size)/SR
        tail = edit.seconds - (.15 if name != "renewal" else 2.8)
        x *= (instruments.ease(t/.064)*instruments.ease((tail-t)/1.43))[:, None]
    return x


def render(name, folder, stems):
    edit = CUES[name]
    x = perform(name, edit, stems)
    if name == "prologue":
        # Thunder, the postal stamp and the door echo belong to the film.
        # The last two bars are a return to Satie's printed opening.
        reel = np.zeros((65*SR, 2))
        reel[6*SR:48*SR] = x
        close = satie(7, 0, .89, ("felt", .61), ("wire", .62), None, None, None,
                      beats=6, loop=False)
        reel[58*SR:] = perform("calendar", close, stems)*.73
        x = reel
    if not np.isfinite(x).all() or np.max(np.abs(x)) >= .8:
        raise ValueError(name)
    source = {"night": "Satie, Gymnopedie No. 1", "audit": "Grieg, Op. 46 IV",
              "dawn": "Grieg, Op. 46 I"}[edit.source]
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-loglevel", "error", "-y",
                    "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "pipe:0",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-map_metadata", "-1",
                    "-metadata", f"title={source} (1888) - 404 / {name}",
                    "-c:a", "libvorbis", "-q:a", "5", str(folder/(name+".ogg"))],
                   input=x.astype("<f4").tobytes(), check=True)
    print(name, source, len(x)/SR, "s", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--stems", type=Path)
    parser.add_argument("--only", choices=CUES, nargs="+")
    args = parser.parse_args()
    folder = score.stage(args.output)
    stems = score.stage(args.stems) if args.stems else None
    for name in args.only or CUES:
        render(name, folder, stems)


if __name__ == "__main__":
    main()
