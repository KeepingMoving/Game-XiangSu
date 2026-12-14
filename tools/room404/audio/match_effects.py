"""Confirm a Foley fingerprint in both its assigned bus and the actual mix.

We do not re-mix the buses. Matched filtering compares a shipped waveform
with the recorded PCM at a known event and the same lag in the output.
The off-peak floor is a negative control for accidental similarity. A short
positive match proves presence, not audibility throughout a long interaction.
"""
import argparse
import csv
from functools import lru_cache
import json
from pathlib import Path
import sys

import numpy as np
from scipy import signal
from scipy.io.wavfile import read

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from check_mix import Take, level

BANK = HERE.parents[2]/"room404-zaohua/room404/audio/field"
BANK_INFO = json.loads((BANK.parents[2]/"data/foley.json").read_text(encoding="utf8"))


@lru_cache(32)
def wave(name, hz, rate=1.):
    sample_rate, raw = read(BANK/name)
    x = raw.astype(np.float32)/32768.
    if x.ndim == 2:
        x = x.mean(axis=1)
    if sample_rate != hz or rate != 1.:
        x = signal.resample(x, round(len(x)*hz/(sample_rate*rate)))
    return x


def whiten(x):
    # Avoid mistaking slow air rumble or a coincident bass impulse for a
    # specific paper texture. Keep most of the low midrange.
    return np.diff(x, prepend=x[0]*np.float32(1.)) + np.float32(.17)*x


def fingerprint(signal_in, template, search):
    if len(signal_in) < len(template) or not np.any(signal_in):
        return 0., 0., 0
    mono = signal_in.mean(axis=1)
    y = whiten(mono)
    scores = signal.correlate(y, template, mode="valid", method="fft")
    length = len(template)
    squares = np.cumsum(np.r_[0., y*y], dtype="float64")
    local = np.sqrt(np.maximum(1.e-13, squares[length:]-squares[:-length]))
    scores /= local*np.linalg.norm(template)+1.e-10
    before, after = search
    lo, hi = max(0, before), min(len(scores), after)
    if hi <= lo:
        return 0., 0., 0
    pos = int(scores[lo:hi].argmax()+lo)
    value = float(scores[pos])
    away = np.r_[scores[:max(0, pos-96)], scores[pos+97:]]
    floor = float(np.sqrt(np.mean(away**2))) if len(away) else 1.
    return round(value, 4), round(value/max(1.e-6, floor), 2), pos


def window(q, bus, x, time, margin, periodic=False, upper=False):
    hz = q.hz
    start = max(0., time-margin)
    end = time+margin+len(x)/hz
    region = q.read(bus, start, end-start)
    # A busy/dial tone is deliberately periodic: pitch alone correlates at
    # every cycle. Match the strong component AND the on/off envelope instead.
    def analysis(v):
        if not upper:
            return v
        return signal.sosfilt(signal.butter(3, 810, "highpass", fs=hz, output="sos"), v, axis=0)
    dry = whiten(analysis(x))
    a, fa, lag = fingerprint(analysis(region), dry, (0, len(region)))
    master = q.read("Master", start, end-start+.035)
    b, fb, lag2 = fingerprint(analysis(master), dry, (lag-hz//500, lag+int(hz*.033)))
    track = region[lag:lag+len(x)]
    pulse = None
    if periodic and len(track) == len(x):
        aligned = master[lag2:lag2+len(x)]
        def contour(v):
            block = hz//100
            return np.sqrt(np.mean(v[:len(v)//block*block].reshape(-1, block)**2, axis=1))
        shape = contour(x)
        if len(aligned) == len(x) and np.std(shape) > .001:
            pulse = min(float(np.corrcoef(shape, contour(z.mean(axis=1)))[0, 1]) for z in [track, aligned])
    strong = a>.14 and b>.065 and min(fa, fb)>5.
    if periodic:
        strong = a>.65 and b>.54 and pulse is not None and pulse>.77
    # Godot has positive gain on these sends. The output limiter adds lookahead.
    return dict(at=round(start+lag/hz, 5), length=round(len(x)/hz, 4),
                bus_r=a, output_r=b, bus_ratio=fa, output_ratio=fb,
                latency_ms=round(1000*(lag2-lag)/hz, 2), bus_db=level(track) if len(track) else -150.,
                envelope=round(pulse, 4) if pulse is not None else None, upper_r=None, upper_ratio=None,
                confirmed=strong and abs(lag2-lag)<.03*hz)


def shots(q, name, event):
    key = event["key"]
    if key not in BANK_INFO:
        return
    path = Path(event["path"]).name
    if not path.startswith(key+"_") or not path.endswith(".wav"):
        raise ValueError("Unexpected take for "+key)
    raw = wave(path, q.hz, round(event["rate"], 7))
    # Try the whole action and a shorter transient window. Short windows
    # are useful when the player's next input cancels a long object sound.
    if key in ("busy_line", "dial_tone"):
        offset = .32 if key == "dial_tone" else 0.
        # Include silence beyond the falling edge so an endless sinusoid
        # cannot pass for a dialing or disconnection event.
        ref = np.pad(raw[round(offset*q.hz):], (0, round(.08*q.hz)))
        row = window(q, event["bus"], ref, event["t"]+offset, .076, periodic=True)
        yield dict(case=name, key=key, sample=path, bus=event["bus"], **row)
        return
    sample = min(len(raw), int(.85*q.hz))
    lengths = [sample]
    if sample > q.hz*.23:
        lengths.append(int(q.hz*.18))
    for length in lengths:
        row = window(q, event["bus"], raw[:length], event["t"], .124)
        yield dict(case=name, key=key, sample=path, bus=event["bus"], **row)
        if row["confirmed"]:
            break


def layers(q, name, event):
    key, hz = event["key"], q.hz
    for i in range(BANK_INFO[key]["count"]):
        path = f"{key}_{i+1:02}.wav"
        x = wave(path, hz)
        pos = round(event["seek"]*hz)
        # An independent match at the first playback and on the next loop.
        for which in range(2):
            at = event["t"]+(event["duration"]-event["seek"] if which else 0.)
            start = 0 if which else pos
            template = x[start:start+round((.32 if which else 1.18)*hz)]
            row = window(q, event["bus"], template, at, .19)
            if key == "tube_idle":
                # Matching a 50 Hz hum alone is ambiguous. Require a strong
                # full-band match AND isolate its non-periodic flyback hiss.
                top = window(q, event["bus"], template, at, .19, upper=True)
                row.update(upper_r=top["output_r"], upper_ratio=top["output_ratio"],
                           confirmed=top["confirmed"] and abs(row["at"]-top["at"]) < .003 and
                           row["bus_r"] > .95 and row["output_r"] > .26)
            yield dict(case=name+("/wrap" if which else "/bed"), key=key, sample=path,
                       bus=event["bus"], **row)


def rank(row):
    return (int(row["confirmed"]), min(row["output_ratio"], row["bus_ratio"]),
            min(row["bus_r"], row["output_r"]))


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("folders", nargs="+", type=Path)
    cli.add_argument("--out", required=True, type=Path)
    cli.add_argument("--strict", action="store_true")
    args = cli.parse_args()
    if args.out.resolve().is_relative_to(HERE.parents[2]):
        cli.error("Evidence must be kept outside the checkout")
    best, wraps = {}, {}
    records = []
    for folder in args.folders:
        name = folder.parent.name+"/"+folder.name
        q = Take(folder)
        if q.all("finish")[-1]["errors"]:
            raise ValueError("Failed route "+name)
        for e in q.log:
            if e["event"] not in ["loop_start", "impact"]:
                continue
            group = shots if e["event"] == "impact" else layers
            for row in group(q, name, e):
                index = wraps if row["case"].endswith("/wrap") else best
                if row["key"] not in index or rank(row) > rank(index[row["key"]]):
                    index[row["key"]] = row
                records.append(row)
    args.out.mkdir(parents=True, exist_ok=True)
    for title, rows in (("matches", records), ("events", [best[k] for k in sorted(best)]),
                        ("wraps", [wraps[k] for k in sorted(wraps)])):
        if not rows:
            continue
        with (args.out/(title+".csv")).open("w", encoding="utf8", newline="") as f:
            writer = csv.DictWriter(f, list(rows[0]))
            writer.writeheader()
            writer.writerows(rows)
    absent = set(BANK_INFO)-set(best)
    weak = {k: (r["bus_r"], r["output_r"], r["output_ratio"]) for k,r in best.items() if not r["confirmed"]}
    loops = {k for k in BANK_INFO if BANK_INFO[k]["loop"]}
    breaks = loops-{k for k in wraps if wraps[k]["confirmed"]}
    print("Distinct Foley fingerprints", len(best)-len(weak), "of", len(BANK_INFO), "No event", sorted(absent))
    print("Check", weak, "unconfirmed wraps", sorted(breaks))
    if args.strict and (absent or weak or breaks):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
