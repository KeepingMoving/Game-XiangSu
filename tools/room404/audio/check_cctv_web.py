"""Match a complete first WebGL interruption against the actual browser output."""
import argparse
import json
from pathlib import Path

import numpy as np
from scipy import signal

from check_mix import level
from check_web import locate
from inspect_output import meter
from match_effects import BANK, wave


def strongest(pcm, rate, key, origin):
    """Find the real take, allowing an unknown start time and the other concurrent hit."""
    x = pcm[origin:]
    energy = np.r_[0., np.cumsum(x*x)]
    matches = []
    for file in sorted(BANK.glob(key+"_*.wav")):
        ref = wave(file.name, rate).astype(float)
        corr = signal.correlate(x, ref, mode="valid", method="fft")
        power = np.maximum(energy[len(ref):]-energy[:-len(ref)], len(ref)*1.e-7)
        corr /= np.linalg.norm(ref)*np.sqrt(power)
        i = int(np.argmax(corr))
        matches.append((float(corr[i]), file.stem, origin+i))
    r, take, begin = max(matches)
    return dict(key=take, sample=begin, seconds=round(begin/rate, 4), r=round(r, 5))


def longest_silence(samples):
    zero = np.max(np.abs(samples), axis=1) < 1.e-6
    regions = np.flatnonzero(np.diff(np.r_[0, zero, 0])).reshape(-1, 2)
    return max((int(b-a) for a, b in regions), default=0)


def audit(folder):
    log = json.loads((folder/"log.json").read_text(encoding="utf8"))
    rows = {event["name"]: event for event in log["stats"]}
    end = rows["file"]
    index, = [s["idx"] for s in end["seen"] if s["type"] == "AudioWorkletNode"]
    rate = end["tracks"][index][2]
    if rate != 48000 or log.get("errors") or any(row["errors"] for row in rows.values()):
        raise ValueError("Need a valid 48 kHz WebAudio capture")
    if (rows["menu"]["tracks"][index][0] != "suspended" or
            any(record["tracks"][index][0] != "running" for key, record in rows.items() if key != "menu")):
        raise ValueError("Expected a suspended menu and a continuous take after signing")
    path = folder/f"stream{index}.f32"
    pcm = np.fromfile(path, "<f4").reshape(-1, 2)
    if len(pcm) != end["tracks"][index][3]*4096:
        raise ValueError("Missing or extra 4096-frame chunks")
    if not np.isfinite(pcm).all() or np.abs(pcm).max() >= .999 or len(pcm) < 12*rate:
        raise ValueError("Invalid, short or clipped output")
    # Worklet times may begin at the click or at page load. Align against
    # the captured tail, excluding the menu and the handover tape.
    last = end["tracks"][index][1]
    origin = max(0, len(pcm)-round((last-rows["apartment"]["tracks"][index][1]+.7)*rate))
    mono = pcm.mean(axis=1, dtype=float)
    knock, signal_loss, impact, stamp = [
        strongest(mono, rate, name, origin)
        for name in ("knock_normal", "signal_drop", "breach_crack", "forfeit_stamp")
    ]
    greeting = locate(mono, rate, "v01_open", "404BehindDoor", 0., 1.44)
    start = signal_loss["sample"]
    # Silence between the click and the blackout is intentional. No full
    # zero-valued audio blocks may be inserted inside the two cut sounds.
    both = pcm[start+round(.025*rate):start+round(.49*rate)]
    gap = longest_silence(both)
    door = pcm[knock["sample"]:round((greeting["t"]+1.44)*rate)]
    opening_gap = longest_silence(door)
    cues = [knock, greeting, signal_loss, impact, stamp]
    volume = meter(path, rate)
    print(json.dumps(dict(version=log["version"], rate=rate, frames=len(pcm), **volume,
                          peak_dbfs=round(float(20*np.log10(np.abs(pcm).max())), 3),
                          rms_dbfs=level(pcm), cues=cues, zero_run=gap,
                          opening_gap_ms=round(1000*opening_gap/rate, 2)), indent=2))
    if gap >= 128:
        raise ValueError(f"Dropout of {gap} frames within the interruption")
    if opening_gap > .12*rate:
        raise ValueError("Dropout between the knock and the first visitor")
    if volume["true_peak"] is None or volume["true_peak"] > -1.:
        raise ValueError("High or missing true peak")
    if (min(knock["r"], greeting["r"], stamp["r"]) < .55 or
            min(signal_loss["r"], impact["r"]) <= .40):
        raise ValueError("Weak match for one or more camera cues")
    if not knock["seconds"] < greeting["t"] < signal_loss["seconds"]:
        raise ValueError("Unexpected event order")
    if abs(impact["sample"]-start) > .067*rate or not 1.05 < (stamp["sample"]-start)/rate < 1.47:
        raise ValueError("Cut and seal are out of time")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    audit(parser.parse_args().folder)
