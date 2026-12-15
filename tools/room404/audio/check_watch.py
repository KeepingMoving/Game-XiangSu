"""Check a Godot night_watch capture and export its unmodified master as PCM16.

Run with a recording directory outside the repository. 'before' taps are
post-door-filter but pre-gain. The previous 404Door trim was +3 dB.
"""
import argparse
import json
import math
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile


def require(value, label):
    if not value:
        raise ValueError(label)


def db(value):
    return round(20 * math.log10(max(value, 1.e-9)), 3)


def rms(value):
    return float(np.sqrt(np.mean(value * value, dtype=float)))


def measure(path):
    trace = [json.loads(line) for line in (path / "trace.jsonl").read_text("utf8").splitlines()]
    header = trace[0]
    hz = header["hz"]
    require(header["driver"] not in ("", "Dummy") and header["display"] != "headless", "no real output")
    data = {k: np.memmap(path / (k + ".f32"), "<f4", "r").reshape(-1, 2) for k in header["buses"]}
    master = data["Master"]
    stops = [x for x in trace if x["event"] == "bus_stop"]
    require(len(stops) == len(data) and all(x["frames"] == len(master) == len(data[x["bus"]])
                                             and not x["lost"] for x in stops), "dropped samples")
    require([x["errors"] for x in trace if x["event"] == "end"] == [0], "unfinished exercise")
    require(all(np.isfinite(v).all() for v in data.values()), "non-finite stream")
    true_peak = db(np.abs(signal.resample_poly(master, 4, 1, axis=0)).max())
    require(-50 < true_peak < 0, ("master peak", true_peak))
    result = dict(driver=header["driver"], hz=hz, frames=len(master), true_peak_db=true_peak,
                  master_peak_db=db(np.abs(master).max()), gain={}, output=[])

    def window(key, start, seconds):
        return data[key][round(start * hz):round((start + seconds) * hz)].astype(float)

    def presence(name, bus, start, duration, floor):
        x = window(bus, start, duration).mean(axis=1)
        y = window("Master", start, duration).mean(axis=1)
        require(len(x) >= .97 * duration * hz, (name, "short window"))
        a = signal.correlate(x, y, "full", method="fft")
        lag = round(hz * .073)
        strength = float(np.max(a[len(y)-1-lag:len(y)+lag]) / (np.linalg.norm(x)*np.linalg.norm(y)+1.e-12))
        row = dict(name=name, t=start, bus=bus, db=db(rms(x)), master_db=db(rms(y)), match=round(strength, 4))
        require(row["db"] > -50 and strength > floor, row)
        result["output"].append(row)

    for key, old, ratio in [("404Door", 3., 2.), ("404Music", 0., 1.3)]:
        wet, dry = data[key], data["before_" + key]
        measured = rms(wet) / rms(dry) / 10 ** (old / 20)
        require(abs(measured-ratio) < .0001, (key, measured))
        residual = rms(wet - dry * (ratio * 10 ** (old / 20)))
        require(residual < 1.e-6, (key, "wrong transfer", residual))
        result["gain"][key] = dict(linear=round(measured, 5), change_db=db(measured))

    knocks = ("knock_normal", "knock_heavy", "knock_guard")
    sequence = ["lie_down", "inner_knock", "door_handle", "door_chain", "furniture_split",
                "corridor_step", "terrazzo_step", "terrazzo_step", "breach_crack", "forfeit_stamp"]
    seen = []
    for row in trace:
        marker = row["event"]
        if marker in ("room", "voice", "restart"):
            bus = "404BehindDoor" if marker == "voice" else "404Music"
            presence(marker, bus, row["t"]+.33, 1.5, .25)
        if marker != "fx":
            continue
        key = row["key"]
        require(key != "morning_alarm", "the sleeper heard an alarm")
        if key in knocks or key in sequence:
            seen.append(key)
            if key in knocks:
                require(row["bus"] == "404Door", key)
            presence(key, row["bus"], row["t"], .78 if key in knocks else .22, .55 if key in knocks else .16)
    require(seen == [knocks[0], *sequence, *knocks[1:]], ("unexpected cues", seen))
    require(all(sum(r["name"] == key for r in result["output"]) == 1
                for key in ("room", "voice", "restart")), "missing pre/post checks")
    return result, master


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("take", type=Path)
    folder = parser.parse_args().take.resolve()
    if folder.is_relative_to(Path(__file__).resolve().parents[3]):
        parser.error("Store captures outside the repository")
    report, pcm = measure(folder)
    (folder / "night-watch.json").write_text(json.dumps(report, indent=2) + "\n", "utf8")
    wavfile.write(folder / "night-watch.wav", report["hz"], np.rint(pcm * 32767).astype("<i2"))
    print(report["gain"], report["true_peak_db"], len(report["output"]), "measurements")
