"""Check the actual picture and decoded stereo mix of Room 404 MP4 exports.

The capture ledger supplies time windows, not a substitute for the audio.
Requires numpy, scipy and ffmpeg or imageio-ffmpeg. Does not alter the clips.
"""
import argparse
import hashlib
from itertools import groupby
import json
from pathlib import Path
import re
import subprocess
import sys

import numpy as np
from scipy import signal
from scipy.io import wavfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
from render_films import CLIPS, DURATION, FPS, PROJECT, ffmpeg

HZ = 48000
EXPECTED = (
    "child announce price week received worry default previous coat keys echo",
    "end10", "end20 end21 end22", "end30 end31 dad yes together dumplings",
    "end40", "end50", "end60"
)


def read_stream(path, *args):
    result = subprocess.run([ffmpeg(), "-nostdin", "-hide_banner", "-i", path,
                             *args, "pipe:1"], capture_output=True, check=True)
    return result.stdout, result.stderr.decode(errors="replace")


def run_length(mask):
    return max((len(list(b)) for flag, b in groupby(mask) if flag), default=0)


def voice_in_mix(mono, cue, actor, at):
    rate, sample = wavfile.read(PROJECT/"room404/audio/carbon"/f"{actor}-{cue}.wav")
    sample = sample.astype(float)
    if sample.ndim == 2:
        sample = sample.mean(axis=1)
    ref = signal.resample_poly(sample, HZ, rate)
    # Remove room rumble and low strings. Retain the phase of consonants.
    high = signal.butter(2, 390, fs=HZ, btype="highpass", output="sos")
    ref = signal.sosfilt(high, ref)
    start = round((at - .23) * HZ)
    fragment = mono[max(0, start):start+len(ref)+round(.46*HZ)]
    x = signal.sosfilt(high, fragment)
    if len(x) < len(ref) or not np.any(ref):
        raise ValueError(f"{cue} out of bounds or silent")
    dots = signal.correlate(x, ref, mode="valid", method="fft")
    energy = np.r_[0., np.cumsum(x*x)]
    scores = dots / np.sqrt(np.maximum(1.e-14, (energy[len(ref):]-energy[:-len(ref)])*(ref@ref)))
    i = int(np.argmax(scores))
    delay = (max(0, start)+i)/HZ - at
    return dict(id=cue, at=round(at, 4), correlation=round(float(scores[i]), 4),
                offset_ms=round(delay*1000., 3))


def evaluate(args, index, cast):
    tag = CLIPS[index]
    file = args.movies/(tag+".mp4")
    clip = json.loads((args.work/tag/"movie.json").read_text("utf8"))
    sha = hashlib.sha256(file.read_bytes()).hexdigest()
    sec = DURATION[index]
    frames = sec*FPS
    if (clip["sha256"] != sha or clip["seconds"] != sec or clip["frame_count"] != frames
            or [v[0] for v in clip["speech"]] != ["cc_"+k for k in EXPECTED[index].split()]
            or [int(c[1]) for c in clip["chapters"]] != ([3, 7, 8, 9] if index == 3 else [index])):
        raise ValueError(f"{tag}: wrong file, duration, chapters or take list")
    pixels, log = read_stream(file, "-map", "0:v:0", "-an", "-vf", "scale=160:90,format=gray",
                              "-vsync", "0", "-f", "rawvideo")
    if not re.search(r"Video: h264[^\n]+1920x1080[^\n]+30 fps", log):
        raise ValueError(f"{tag}: unexpected input format")
    luma = np.frombuffer(pixels, dtype=np.uint8).reshape(-1, 160*90)
    if len(luma) != frames:
        raise ValueError(f"{tag}: decoded {len(luma)} expected {frames} frames")
    flat = run_length(luma.std(axis=1) < 1.5)
    frozen = run_length(np.all(luma[:-1] == luma[1:], axis=1))
    buf, log = read_stream(file, "-map", "0:a:0", "-vn", "-ar", str(HZ), "-f", "f32le")
    if not re.search(r"Audio: aac[^\n]+stereo", log):
        raise ValueError(f"{tag}: missing stereo track")
    pcm = np.frombuffer(buf, dtype="<f4").reshape(-1, 2)
    if not np.isfinite(pcm).all() or abs(len(pcm)-sec*HZ) > 1024:
        raise ValueError(f"{tag}: invalid audio track")
    mono = pcm.mean(axis=1)
    peak = float(np.max(np.abs(pcm)))
    lines = [voice_in_mix(mono, key, cast[key][0], float(t)) for key, t in clip["speech"]]
    broken = [row["id"] for row in lines if row["correlation"] < .20 or abs(row["offset_ms"]) > 120.]
    result = dict(label=tag, sha256=sha, frames=frames, seconds=sec, longest_blank=flat,
                  longest_freeze=frozen, peak_db=round(20*np.log10(max(1.e-9, peak)), 3),
                  speech=lines, errors=broken)
    if not .01 < peak < 1.:
        broken.append("peak")
    if flat > FPS or frozen > FPS//2:
        broken.append("picture")
    print(tag, frames, "frames", flat, frozen, "peak", result["peak_db"], "min r",
          min(row["correlation"] for row in lines), "max ms",
          max(abs(row["offset_ms"]) for row in lines), "failures", broken, flush=True)
    return result


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--movies", type=Path, required=True)
    cli.add_argument("--work", type=Path, required=True)
    cli.add_argument("--report", type=Path, required=True)
    cli.add_argument("--reels", type=int, choices=range(7), nargs="+", default=list(range(7)))
    args = cli.parse_args()
    cast = json.loads((PROJECT/"data/story_cast.json").read_text("utf8"))["voices"]
    reports = [evaluate(args, k, cast) for k in dict.fromkeys(args.reels)]
    args.report.write_text(json.dumps(reports, ensure_ascii=False, indent=2), encoding="utf8")
    if any(row["errors"] for row in reports):
        raise SystemExit("Review failed cues/picture before delivery")


if __name__ == "__main__":
    main()
