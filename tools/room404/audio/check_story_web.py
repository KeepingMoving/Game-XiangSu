"""Identify the 11 opening speeches in the exported game's real browser PCM."""
import argparse
import json
from pathlib import Path
import sys

import numpy as np
from scipy.io import wavfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from check_story_mix import BANK, ROOT, envelope, correlate
from inspect_output import meter

CUTS = {"child": .49, "announce": 3.44, "price": 16., "week": 22.71, "received": 32.55,
        "worry": 34.23, "default": 37.26, "previous": 41.61, "coat": 44.56, "keys": 50.87, "echo": 54.2}


def check_continuity(stereo, rate, after):
    """Measure consecutive silent stereo samples, including partial 10 ms bins."""
    quiet = np.max(np.abs(stereo), axis=1) < 1.e-7
    runs = np.flatnonzero(np.diff(np.r_[False, quiet, False])).reshape(-1, 2)
    spans = [(int(a), int(b)) for a, b in runs if (b-a)*1000 >= 20*rate and a > after*rate]
    windows = [[a/rate, b/rate] for a, b in spans]
    if any((b-a)*1000 > 120*rate for a, b in spans):
        raise ValueError("Web output dropped "+str(windows))
    return windows


def inspect(folder):
    doc = json.loads((folder/"log.json").read_text("utf8"))
    if doc.get("handoff") != dict(covered=True, inert=True, focused=False, leaked=False, interactive=True):
        raise ValueError("Unverified launch focus")
    steps = {row["name"]: row for row in doc["stats"]}
    last = steps["notebook"]
    if (not doc.get("story") or doc.get("errors") or any(r["errors"] for r in steps.values())
            or not steps["room"]["pointer"] or not steps["room_after_r"]["pointer"] or last["pointer"]):
        raise ValueError("Browser capture, pointer routing or application error")
    idx, = [n["idx"] for n in last["seen"] if n["type"] == "AudioWorkletNode"]
    if steps["menu"]["tracks"][idx][0] != "suspended" or steps["notice"]["tracks"][idx][0] != "running":
        raise ValueError("Initial click did not unlock audio")
    rate = last["tracks"][idx][2]
    stream = folder/f"stream{idx}.f32"
    stereo = np.fromfile(stream, "<f4").reshape(-1, 2)
    if len(stereo) < 65*rate or not np.isfinite(stereo).all() or np.max(np.abs(stereo)) >= .999:
        raise ValueError("Incomplete or invalid browser output")
    volume = meter(stream, rate)
    if volume["true_peak"] is None or volume["true_peak"] > -1.:
        raise ValueError("Browser peak "+str(volume))
    # Compare measured peaks every 10 ms. Search forward from the previous
    # observed delay, preserving the exact order and relative duration.
    bank = json.loads((ROOT/"data/story_cast.json").read_text("utf8"))["voices"]
    start = steps["lease"]["tracks"][idx][3]*4096/rate
    mono = envelope(stereo.mean(axis=1), rate)
    markers = []
    for name, expected in CUTS.items():
        key = "cc_"+name
        actor, duration = bank[key]
        freq, dry = wavfile.read(BANK/"carbon"/f"{actor}-{key}.wav")
        begin = int(round((start+expected-.4)*100))
        reference = envelope(dry, freq)
        score, offset = correlate(mono[begin:begin+len(reference)+240], reference, 240)
        position = (begin+offset)/100.
        if score < .58 or (markers and position < markers[-1]["t"]+markers[-1]["duration"]-.12):
            raise ValueError("Broken or overlapping cue "+str((key, position, score, markers)))
        markers.append(dict(key=key, t=position, r=score, duration=duration))
        start = position-expected
    # Inside this prologue and the quiet first room there is a continuous
    # environmental bed. Ignore leading silence before the first spoken line.
    gaps = check_continuity(stereo, rate, markers[0]["t"]+.15)
    return dict(browser=doc["version"], quiet_windows=gaps, seconds=round(len(stereo)/rate, 3), hz=rate, track=idx,
                markers=markers, **volume)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    print(json.dumps(inspect(parser.parse_args().folder), indent=2))
