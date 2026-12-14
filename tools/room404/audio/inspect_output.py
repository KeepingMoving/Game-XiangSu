"""Independent measurements from the apartment's native AudioEffectCapture taps.

Identify the authored sample in each *recorded* speech bus and its contribution
to Master. Bus taps are upstream of the fader. Do not sum the stems, and do
not treat a callback, a non-zero unrelated sound, or a file hash as audible.
Interrupted and partly masked windows require scenario-specific review.
"""
import argparse
from functools import lru_cache
import json
from pathlib import Path
import re
import subprocess
import sys

import imageio_ffmpeg
import numpy as np
from scipy import signal
from scipy.io.wavfile import read

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from check_mix import Take, level, match

BANK = HERE.parents[2]/"room404-zaohua"/"room404"/"audio"
FILES = {x.stem.split("-", 1)[1]: x for x in (BANK/"voices").glob("*-*.wav")}


@lru_cache(24)
def reference(key, hz):
    fs, dry = read(FILES[key])
    return signal.resample_poly(dry.astype(np.float32)/32768., hz, fs)


# Mirror the five named listening paths in spatial_mix.gd.  A microphone or
# handset shifts phase strongly enough to reject real lines against dry PCM.
# These fixed causal filters never fit a capture or change the acceptance gates.
BANDS = {"404BehindDoor": (92, 3080), "404Phone": (273, 3710),
         "404Television": (135, 6680), "404Radio": (214, 4750), "404Tape": (161, 5120)}


def through_device(source, hz, bus):
    if bus not in BANDS:
        return source
    low, high = BANDS[bus]
    sections = np.vstack([signal.butter(2, low, "highpass", fs=hz, output="sos"),
                          signal.butter(2, high, "lowpass", fs=hz, output="sos")])
    return signal.sosfilt(sections, source).astype(np.float32)


def meter(master, hz):
    proc = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-nostdin", "-hide_banner",
                           "-f", "f32le", "-ar", str(hz), "-ac", "2", "-i", str(master),
                           "-af", "ebur128=peak=true", "-f", "null", "-"],
                          capture_output=True, check=True)
    text = proc.stderr.decode("utf8", "replace").split("Summary:")[-1]
    def metric(pattern):
        value = re.search(pattern, text)
        if not value:
            raise RuntimeError(text)
        return None if "inf" in value[1] else float(value[1])
    return dict(lufs=metric(r"\bI:\s+(\S+) LUFS"), true_peak=metric(r"\bPeak:\s+(\S+) dBFS"))


def line(q, event):
    hz, at = q.hz, event["t"]
    key = event["key"]
    bus = event.get("route", event.get("bus"))
    # Find the dry PCM in the live, potentially filtered and panned signal.
    source = through_device(reference(key, hz), hz, bus)
    stem = q.read(bus, at, len(source)/hz+.131)
    n = min(len(source), len(stem))
    if n == 0:
        raise ValueError("Cue after end of recording")
    mono = stem.mean(axis=1)
    corr = signal.correlate(mono, source, method="fft")
    origin = len(source)-1
    lag = round(.099*hz)
    region = abs(corr[origin-lag:origin+lag])
    shift = int(np.argmax(region))-lag
    # Do not inflate the score of an interrupted line by trimming its tail.
    denom = np.linalg.norm(source)*np.linalg.norm(mono)
    similarity = round(float(np.max(region)/denom), 4) if denom > 1.e-7 else 0.
    delta = round(1000*shift/hz, 2)
    offset = max(0., at+shift/hz)
    length = len(source)/hz
    full = q.read("Master", offset, length)
    stem = q.read(bus, offset, length)
    n = min(len(full), len(stem))
    master_r = match(stem[:n], full[:n], round(.035*hz)) if n > hz*.1 else 0.
    # Separately correlate the ends to detect truncation behind unrelated speech.
    ends = []
    useful = np.flatnonzero(abs(source) > max(.005, abs(source).max()*.07))
    for lo, hi in [(useful[0], useful[0]+hz//2), (max(0, useful[-1]-hz//2), useful[-1]+1)]:
        y = stem[lo:hi].mean(axis=1)
        x = source[lo:hi]
        if len(y) < 16 or not np.any(y):
            ends.append(0.)
            continue
        local = signal.correlate(y, x, method="fft")
        center = len(x)-1
        peak = max(abs(local[center-96:center+97]))
        ends.append(round(float(peak/(np.linalg.norm(y)*np.linalg.norm(x)+1.e-8)), 3))
    return dict(time=round(at, 3), key=key, actor=event["actor"], bus=bus, length=round(length, 3),
                db=level(stem), master_r=master_r, source_r=similarity, shift_ms=delta, edges=ends,
                supported=bool(similarity>.53 and min(ends)>.42 and master_r>.26 and level(stem)>-44.))


def door(q, event):
    at, hz = event["t"], q.hz
    end = at+1.55
    x, y = [q.read(stem, at, end-at) for stem in ("404Door", "Master")]
    chunk = hz//100
    bars = abs(x[:len(x)//chunk*chunk]).reshape(-1, chunk*2).max(axis=1)
    hits = signal.find_peaks(bars, height=max(.015, bars.max()*.38), distance=22)[0]
    channel = [level(x[:, k]) for k in (0, 1)]
    return dict(key=event.get("key"), time=round(at, 3), visitor=event.get("visitor"),
                db=level(x), master_r=match(x,y,round(.03*hz)), master_db=level(y),
                room_db=level(q.read("Room404Background", at, 1.55)), channels=channel,
                hits=[round(float(t)*.01, 3) for t in hits])


def inspect(folder):
    q = Take(folder)
    if q.all("finish")[-1]["errors"]:
        raise ValueError("game route failed: "+folder.name)
    master = q.buffers["Master"]
    peak = float(np.max(abs(master)))
    if not np.isfinite(peak) or peak >= .999:
        raise ValueError("invalid or clipped master in "+folder.name)
    summary = dict(name=q.name, seconds=round(len(master)/q.hz, 3), hz=q.hz,
                   peak=round(20*np.log10(max(1.e-8, peak)), 2), rms=level(master),
                   mono_rms=level(master.mean(axis=1)), profile=q.all("profile")[-1],
                   **meter(folder/"Master.f32",q.hz))
    summary["voices"] = [line(q, e) for e in q.log if e["event"] in ["spoken", "on_air"]]
    summary["doors"] = [door(q, e) for e in q.all("door_path")]
    summary["impacts"] = sorted(set(e["key"] for e in q.all("impact")))
    return summary


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folders", type=Path, nargs="+")
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()
    if args.out.resolve().is_relative_to(HERE.parents[2]):
        parser.error("Store capture analysis outside this repository")
    if args.out.suffix != ".json":
        parser.error("Specify a JSON report file")
    results = {}
    for f in args.folders:
        if f.name in results:
            raise ValueError("Duplicate take "+f.name)
        row = inspect(f)
        results[f.name] = row
        v = row["voices"]
        print(f.name, row["seconds"], "LUFS", row["lufs"], "dBTP", row["true_peak"],
              "verified / started", sum(clip["supported"] for clip in v), "/", len(v), flush=True)
    args.out.write_text(json.dumps(results, ensure_ascii=False, indent=2)+"\n", encoding="utf8")


if __name__ == "__main__":
    main()
