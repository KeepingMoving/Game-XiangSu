"""Independent first-night evidence for the Web export on a 48 kHz audio device.
Run on the folder from web_capture.cjs. Only real captured game PCM is read.
"""
import argparse
import json
from pathlib import Path
import sys

import numpy as np
from scipy import signal

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from inspect_output import meter, reference, through_device
from match_effects import wave


def locate(samples, rate, key, bus, offset, length):
    # Normalise each window separately. A foreground actor can be 30 dB
    # louder than a TV in the distance, so raw cross-power can pick the actor.
    if key.startswith("knock_normal"):
        raw = wave(key+".wav", rate)
    else:
        raw = through_device(reference(key, rate), rate, bus)
    ref = raw[round(offset*rate):round((offset+length)*rate)].astype(float)
    if len(ref) < rate*.35 or not np.any(ref) or len(samples) < len(ref):
        raise ValueError("Incomplete window "+key)
    dot = signal.correlate(samples, ref, mode="valid", method="fft")
    total = np.r_[0., np.cumsum(samples**2)]
    energy = np.maximum(total[len(ref):]-total[:-len(ref)], len(ref)*1.e-7)
    similarity = np.abs(dot)/(np.linalg.norm(ref)*np.sqrt(energy))
    pos = int(np.argmax(similarity))
    return dict(key=key, t=round(pos/rate-offset, 4), r=round(float(similarity[pos]), 4))


def inspect(folder):
    log = json.loads((folder/"log.json").read_text(encoding="utf8"))
    steps = {row["name"]: row for row in log["stats"]}
    last = steps["answer"]
    idx, = [row["idx"] for row in last["seen"] if row["type"] == "AudioWorkletNode"]
    path = folder/("stream%d.f32" % idx)
    if steps["menu"]["tracks"][idx][0] != "suspended" or steps["signed"]["tracks"][idx][0] != "running":
        raise ValueError("Click did not unlock the suspended web audio context")
    if log.get("errors") or any(row["errors"] for row in steps.values()):
        raise ValueError("Browser tap error")
    rate = last["tracks"][idx][2]
    if rate != 48000:
        raise ValueError("This test is calibrated at 48 kHz")
    x = np.fromfile(path, "<f4").reshape(-1, 2)
    if not np.isfinite(x).all() or np.max(abs(x)) >= .999 or len(x) < 20*rate:
        raise ValueError("Invalid, clipped or too short")
    mono = x.mean(axis=1, dtype=float)

    def test(ids, bus="", offset=.0, length=1.4):
        choices = [locate(mono, rate, key, bus, offset, length) for key in ids.split()]
        row = max(choices, key=lambda item: item["r"])
        if row["r"] < .55:
            raise ValueError("Weak match "+str(row))
        return row

    door = "404BehindDoor"
    knocks = " ".join(path.stem for path in sorted((HERE.parents[2]/"room404-zaohua/room404/audio/field").glob("knock_normal_*.wav")))
    anchors = [test("rent"), test("offer"), test("promise", length=1.05),
               test("dv_news_01", "404Television", .53, 1.42), test(knocks),
               test("v01_open", door), test("v01_q1"),
               test("v01_a1_wind v01_a1_rain v01_a1_dry v01_b1_notrain v01_b1_wet", door, .59, 1.10)]
    if any(b["t"] <= a["t"] for a, b in zip(anchors, anchors[1:])):
        raise ValueError("Events out of order "+str(anchors))
    tail = test("v01_open", door, 2.75, 1.2)
    if abs(tail["t"]-anchors[5]["t"]) > .12:
        raise ValueError("Discontinuous opening")
    # The forced blur, if present, falls inside the offer. The resumed ending
    # of the sentence must still match. Include this time in the report.
    recovery = test("offer", offset=2.58, length=.94)
    lost_focus = any(f[0] == "blur" for f in last["focus"])
    paused = recovery["t"] - anchors[1]["t"]
    if "continuous" in log and lost_focus == log["continuous"]:
        raise ValueError("Unexpected focus history")
    if (lost_focus and not (1.5 < paused < 3.1)) or (not lost_focus and abs(paused) > .12):
        raise ValueError("Unexpected pause duration "+str(paused))
    blocks = np.max(abs(x[:len(mono)//480*480].reshape(-1, 960)), axis=1) < 1.e-7
    holes = [[a/100, b/100] for a, b in np.flatnonzero(np.diff(np.r_[False, blocks, False])).reshape(-1, 2)
             if b-a >= 2 and a/100 > anchors[0]["t"]+.15]
    long_gaps = [(a, b) for a, b in holes if b-a > .12]
    if lost_focus:
        if len(long_gaps) != 1 or abs(long_gaps[0][1]-long_gaps[0][0]-paused) > .12:
            raise ValueError("Pause not isolated "+str(long_gaps))
    elif long_gaps:
        raise ValueError("Gap in programme "+str(long_gaps))
    volume = meter(path, rate)
    if volume["true_peak"] is None or volume["true_peak"] > -1.:
        raise ValueError("Peak level "+str(volume))
    return dict(browser=log["version"], seconds=round(len(x)/rate, 3), hz=rate, track=idx,
                markers=anchors, tail=tail, recovery=recovery, blur=lost_focus,
                paused_seconds=round(paused, 3), quiet_windows=holes, **volume)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    args = parser.parse_args()
    print(json.dumps(inspect(args.folder), indent=2))
