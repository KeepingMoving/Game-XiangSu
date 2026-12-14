"""Assertions on real Godot float32 mixer output. Never accepts an event as proof of sound."""
from pathlib import Path
import argparse
import json
import numpy as np
from scipy import signal


def level(x):
    if not x.size:
        raise ValueError("empty measurement window")
    return round(10 * np.log10(max(1.e-15, np.mean(np.square(x, dtype=np.float64)))), 2)


def match(x, y, radius):
    """Normalised target energy in the Master, allowing for limiter lookahead."""
    x = x.mean(axis=1).astype(float)
    y = y.mean(axis=1).astype(float)
    if not np.any(x) or not np.any(y):
        return 0.
    corr = signal.correlate(x, y, method="fft")
    return round(float(max(corr[len(y)-1-radius:len(y)+radius]) /
                       np.sqrt((x*x).sum()*(y*y).sum())), 3)


class Take:
    def __init__(self, folder):
        self.name = folder.name
        self.log = [json.loads(s) for s in (folder / "trace.jsonl").read_text(encoding="utf8").splitlines()]
        header = self.log[0]
        if header["driver"] == "Dummy" or header["display"] == "headless":
            raise ValueError("Non-audible test environment")
        self.hz = header["hz"]
        self.buffers = {k: np.memmap(folder / (k + ".f32"), mode="r", dtype="<f4").reshape(-1, 2)
                        for k in header["buses"]}
        stops = self.all("bus_stop")
        if (not self.all("finish") or {s["bus"] for s in stops} != set(self.buffers)
                or any(p["lost"] for p in stops)):
            raise ValueError("missing samples or incomplete capture")
        end = self.all("finish")[-1]
        if abs(end["wall"]-end["t"])>.35:
            raise ValueError("Discontinuous system clock. Repeat the take without standby.")
        # Early baseline sessions opened one file per bus during attachment.
        # The saved lanes end on a common block (+/- one render block at drain).
        # Only project their measured lead-in onto the Master clock, never
        # resample, trim, pad, or move Master itself.
        self.offsets = {k: len(self.buffers["Master"])-len(v) for k, v in self.buffers.items()}
        if header.get("synchronized") and (any(self.offsets.values()) or
                any(r["frames"] != len(self.buffers[r["bus"]]) for r in stops)):
            raise ValueError("Synchronized capture has unequal bus lengths")
        if max(abs(delay) for delay in self.offsets.values()) > self.hz*.12:
            raise ValueError("untrustworthy clock alignment")

    def all(self, event):
        return [e for e in self.log if e["event"] == event]

    def t(self, event):
        return self.all(event)[0]["t"]

    def read(self, bus, at, seconds):
        start = max(0, round(at * self.hz)-self.offsets[bus])
        return self.buffers[bus][start:start+round(seconds*self.hz)]

    def check_presence(self, stem, at, duration):
        voice = self.read(stem if stem in self.buffers else "ProbeVoice", at, duration)
        full = self.read("Master", at, duration)
        return level(voice), match(voice, full, round(.025*self.hz))


def run(folder):
    checks = []

    def require(test, name, **details):
        checks.append(dict(ok=bool(test), test=name, **details))

    a, b, c, d = [Take(folder/x) for x in ("first", "control", "inspection", "skip")]
    for take in [a, b, c, d]:
        master = take.buffers["Master"]
        require(np.isfinite(master).all() and np.max(abs(master)) < .999 and level(master) > -60,
                take.name + ".output", db=level(master))
    for take, targets in [(a, [("opening", "404BehindDoor", 3.1), ("sealed", "404BehindDoor", 4.3)] +
                          [("q"+str(i), "404BehindDoor", 4.4) for i in range(1, 4)]),
                          (c, [("answered", "404Phone", 3.25), ("drama", "404Television", 11.9)])]:
        for cue, stem, seconds in targets:
            db, r = take.check_presence(stem, take.t(cue)+.06, seconds)
            require(db > -41 and r > .26, cue, stem_db=db, master_correlation=r)
    for take in [a, c, d]:
        for event in take.all("door_path"):
            visitor = event["visitor"]
            name = take.name + ".door" + str(visitor)
            at = event["t"]
            src = "404Door" if "404Door" in take.buffers else "ProbeSpatial"
            door = take.read(src, at, 1.52)
            full = take.read("Master", at, 1.52)
            bed = take.read("Room404Background", at, 1.52)
            delta = level(door) - level(bed)
            r = match(door, full, round(.025 * take.hz))
            require(level(door) > -36 and delta > 6. and r > .33, name, door_db=level(door),
                    room_db=level(bed), master_correlation=r)
            if take == a:
                without = b.read("Master", b.t("door_path"), 1.52)
                require(level(full) - level(without) > 6., "first.ab",
                        normal_db=level(full), control_db=level(without))
            if visitor == 6:
                # Peak envelope in 10 ms bins, with aliases from panel rattle excluded.
                samples = np.max(abs(door), axis=1)
                peaks = samples[:len(samples)//(take.hz//100)*(take.hz//100)].reshape(-1, take.hz//100).max(1)
                hits = signal.find_peaks(peaks, height=max(.015, peaks.max()*.38), distance=22)[0]
                require(len(hits) == 3 and np.allclose(np.diff(hits), [39, 70], atol=5), "guard.cadence",
                        times=(hits/100.).tolist())
    return checks


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture", type=Path)
    args = parser.parse_args()
    tests = run(args.capture)
    print(json.dumps(tests, indent=2, ensure_ascii=False))
    raise SystemExit(0 if all(t["ok"] for t in tests) else 1)
