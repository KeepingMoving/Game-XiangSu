"""Render only named Foley families, no filesystem discovery or deletion.

Run in the checkout with Python 3, NumPy and SciPy. This never touches legacy
assets, C# projects, voice work, existing imports or personal game data.
"""
import argparse
import hashlib
import json
from pathlib import Path
import sys

import numpy as np
from scipy.io import wavfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from acoustics import SR, Sound, energy, peak
import house
import equipment
import apartment
import climax
import gestures
import carbon_foley
from door import RHYTHMS, guard, hardware, knock


ROOT = HERE.parents[2] / "room404-zaohua"
FOLDER = ROOT / "room404/audio/field"
LIBRARY = ROOT / "data/foley.json"


def save(path, data):
    path.write_bytes((json.dumps(data, indent=2, ensure_ascii=False) + "\n").encode("utf-8"))


def db(x):
    return round(20*np.log10(x), 2)


def render(wanted):
    assert ROOT.name == "room404-zaohua" and (ROOT / "project.godot").is_file()
    assert FOLDER.resolve().is_relative_to(ROOT.resolve())
    FOLDER.mkdir(exist_ok=True)
    manifest = json.loads(LIBRARY.read_text(encoding="utf8")) if LIBRARY.exists() else {}
    hashes = []
    for name, spec in wanted.items():
        seconds, variations, renderer, origin, detail, gain, *options = spec
        loop = "loop" in options
        manifest[name] = {"seconds": seconds, "count": variations, "at": origin,
                          "level": gain, "loop": loop, "use": detail}
        for i in range(variations):
            if renderer == knock:
                samples = renderer(name, i)
            else:
                samples = renderer(Sound(name, i, seconds+(.5 if loop else 0.)))
            assert np.isfinite(samples).all() and .01 < peak(samples) < .985, name
            assert energy(samples) > .001, name
            if seconds:
                assert abs(len(samples)/SR - seconds) < .001, name
            if not seconds:
                times = manifest[name].setdefault("durations", [])
                times.append(round(len(samples)/SR, 6))
                manifest[name]["seconds"] = max(times)
            path = FOLDER / f"{name}_{i+1:02}.wav"
            wavfile.write(path, SR, np.rint(samples*32767).astype("<i2"))
            hashes.append(hashlib.sha256(path.read_bytes()).hexdigest())
            if i == 0:
                print(f"{name:20} x{variations}  pk {db(peak(samples)):5.1f} rms {db(energy(samples)):5.1f}")
    assert len(set(hashes)) == len(hashes)
    save(LIBRARY, dict(sorted(manifest.items())))
    print(len(wanted), "events", len(hashes), "unique renders")


def doors():
    specs = {name: (0, len(rhythm), knock, "door", "同一来访限一次，完整三敲", 0.)
             for name, rhythm in RHYTHMS.items()}
    groups = [
        ("guard_chalk", 1.38, "粉笔写规则"), ("guard_erase", 1.02, "擦五写四"),
        ("guard_rail", 1.18, "灭火器磕楼梯扶手"), ("guard_lamp", 1.09, "灯管与水珠"),
        ("guard_scratch", 1.26, "指甲划门"), ("guard_board", .51, "举黑板"),
        ("door_chain", .52, "扣紧门链"), ("door_unchain", .52, "松开门链"),
        ("lock_pick", .76, "门锁受力"), ("peephole_shift", .28, "贴近猫眼"),
        ("door_handle", .56, "门把手回弹")]
    for name, seconds, caption in groups:
        specs[name] = (seconds, 3 if name.startswith("guard_") else 4,
                       guard if name.startswith("guard_") else hardware, "door", caption,
                       -6. if name == "peephole_shift" else 0.)
    return specs


FAMILIES = {"doors": doors, "house": house.specs, "equipment": equipment.specs, "apartment": apartment.specs,
            "climax": climax.specs, "carbon": carbon_foley.specs}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("families", choices=list(FAMILIES)+["gestures", "all"], nargs="+")
    parser.add_argument("--session", type=Path, help="External actor dry takes for gestures only")
    args = parser.parse_args()
    names = args.families
    if "gestures" in names and not args.session:
        parser.error("Gestures require --session")
    specs = {}
    for name, build in FAMILIES.items():
        if name in names or "all" in names:
            batch = build()
            if set(batch) & set(specs):
                raise ValueError("Duplicate Foley family")
            specs.update(batch)
    if args.session and ("gestures" in names or "all" in names):
        specs.update(gestures.specs(args.session))
    render(specs)


if __name__ == "__main__":
    main()
