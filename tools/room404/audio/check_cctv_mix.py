"""Check the timed reveal and matching signal in a live cctv_reel capture."""
import argparse
import json
import wave
from pathlib import Path
import numpy as np

from check_mix import Take, level

# Simultaneous electrical cut and impact share the mix, hence separate lanes.
CUES = {
    "knock_normal": ("404Door", .86),
    "v02_open": ("404BehindDoor", 4.22),
    "v02_q3": ("404Voice", 1.04),
    "v02_b3": ("404BehindDoor", 3.56),
    "signal_drop": ("404Device", .41),
    "breach_crack": ("404Foley", .41),
    "forfeit_stamp": ("404Foley", .60),
}
PHASES = {"ink": 0., "cut": .40, "black": .56, "signal": .91, "copy": 1.16,
          "seal": 1.46, "ready": 1.64}


def require(ok, issue):
    if not ok:
        raise ValueError(issue)


def audit(path, wav):
    take = Take(path)
    start, = take.all("decision")
    finish, = take.all("finish")
    require(finish["errors"] == 0 and finish["captures"] == 1, "not a single complete ending")
    master = take.buffers["Master"]
    peak = float(np.max(np.abs(master)))
    require(np.isfinite(master).all() and 0.01 < peak < .999, "silent, invalid or clipped output")
    report = dict(driver=take.log[0]["driver"], rate=take.hz, frames=len(master),
                  peak_dbfs=round(20*np.log10(peak), 2), rms_dbfs=level(master),
                  phases={}, cues={})
    for name, target in PHASES.items():
        row, = take.all(name)
        elapsed = row["t"] - start["t"]
        require(abs(elapsed-target) <= .067, f"{name} at {elapsed:.3f}")
        require(row["time"] == "03:14" and row["left"] == start["left"] and row["guard"] == 100,
                "changed clock or meter during "+name)
        report["phases"][name] = round(elapsed, 4)
    for name, (stem, duration) in CUES.items():
        row, = [event for event in take.log if event.get("key", event.get("id")) == name]
        at = row["t"]
        db, correlation = take.check_presence(stem, at, duration)
        require(db > -41 and correlation > .35, f"inaudible {name} {db} dB r={correlation}")
        if name in ("signal_drop", "breach_crack", "forfeit_stamp"):
            target = 1.605 if name == "forfeit_stamp" else .4
            require(abs(at-start["t"]-target) < .067, "misplaced "+name)
        report["cues"][name] = dict(at=round(at, 4), bus=stem, rms_dbfs=db, correlation=correlation)
    for delay, duration in [(.12, .22), (2.85, 1.55)]:
        pause = take.read("Master", start["t"]+delay, duration)
        require(len(pause) == round(take.hz*duration) and level(pause) < -65, "sound after cut")
    if wav:
        if wav.resolve().is_relative_to(Path(__file__).resolve().parents[3]):
            raise ValueError("capture must stay outside the repository")
        with wave.open(str(wav), "wb") as handle:
            handle.setparams((2, 2, take.hz, len(master), "NONE", "not compressed"))
            handle.writeframes(np.rint(master*32767.).astype("<i2").tobytes())
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("path", type=Path)
    parser.add_argument("--wav", type=Path)
    options = parser.parse_args()
    print(json.dumps(audit(options.path, options.wav), indent=2))
