"""Offline speech mastering and binding. Reads only the takes selected by SHA.

No network or credentials. The only delivery root is room404-zaohua. Source
recordings and unused audition lines are kept outside the checkout.
"""
import argparse
import json
from pathlib import Path
import subprocess
import sys
import wave

import numpy as np
from scipy import ndimage, signal

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from record import script, load_json, digest

ROOT = HERE.parents[2]/"room404-zaohua"
DEST = ROOT/"room404/audio/voices"
RATE = 32000
CAPS = {
    "st_door": 4.10, "st_supper": 4.85, "st_desk": 4.43, "st_breaker": 4.54,
    "st_bed": 4.05, "st_escape": 2.39, "st_slides": 2.84, "st_spot": 2.82, "st_bonus": 4.77,
}
SKIP = {"green", "flyers", "report", "welcome", "rounds", "bill", "hide_it", "debt"}


def cap_for(key):
    if key in ("rent", "realize"):
        return 3.48 if key == "rent" else 3.24
    if key.startswith(("st_close", "st_fail")):
        return 1.87
    if key.startswith(("dv_ad_", "dv_news_", "dv_show_")):
        return 3.83
    if key.startswith("dv_tape_"):
        return 3.52
    if key.startswith("dv_rule_"):
        return 4.86
    return CAPS.get(key, 0)


def write_json(path, obj):
    path.write_bytes((json.dumps(obj, ensure_ascii=False, indent=2)+"\n").encode())


def read(path):
    with wave.open(str(path), "rb") as f:
        assert f.getparams()[:3] == (1, 2, RATE), path
        x = np.frombuffer(f.readframes(f.getnframes()), "<i2").astype(float)/32768
    if len(x) < RATE*.4 or np.max(abs(x)) < .01:
        raise ValueError("Empty take " + path.name)
    return x


def save(path, x):
    with wave.open(str(path), "wb") as f:
        f.setparams((1, 2, RATE, 0, "NONE", ""))
        f.writeframes(np.rint(x*32767).astype("<i2").tobytes())


def db(x):
    return round(float(20*np.log10(max(1e-9, x))), 2)


def peak(x):
    return np.max(np.abs(signal.resample_poly(x, 4, 1)))


def loudness(x):
    # Same mono K weighting and overlapping blocks as the original dub.
    k = np.tan(np.pi*1681.97445/RATE)
    q, g = .707175, 10**(3.99984/20)
    s = g ** .499667
    y = signal.lfilter([g+s*k/q+k*k, 2*(k*k-g), g-s*k/q+k*k],
                       [1+k/q+k*k, 2*(k*k-1), 1-k/q+k*k], x)
    k = np.tan(np.pi*38.13547/RATE)
    q = .500327
    a = 1+k/q+k*k
    y = signal.lfilter([1, -2, 1], [1, 2*(k*k-1)/a, (1-k/q+k*k)/a], y)
    size = round(RATE*.4)
    blocks = np.lib.stride_tricks.sliding_window_view(y, size)[::size//4]
    power = np.mean(blocks**2, axis=1)
    power = power[power > 1.18e-7]
    if not len(power):
        raise ValueError("Empty dialogue")
    return round(float(-.691+10*np.log10(power[power >= power.mean()*.1].mean())), 2)


def trim(x):
    # Retain breath and unvoiced consonants; never crop to the slot boundary.
    voiced = np.flatnonzero(abs(x) > np.max(abs(x))*.008)
    return x[max(0, voiced[0]-int(.06*RATE)):voiced[-1]+int(.092*RATE)].copy()


def fit(x, limit):
    if not limit or len(x)/RATE <= limit:
        return x, 1.
    # Remove only the middle of sustained near-digital-silence pauses.
    span = RATE//100
    frame = abs(x[:len(x)//span*span]).reshape(-1, span).max(axis=1)
    gaps = np.diff(np.r_[0, (frame < abs(x).max()*.009).astype(int), 0])
    for a, b in reversed(list(zip(np.where(gaps == 1)[0], np.where(gaps == -1)[0]))):
        spare = min((b-a-14)*span, len(x)-round(limit*RATE))
        if spare > 0:
            start = (a+7)*span
            x = np.concatenate((x[:start], x[start+spare:]))
    if len(x)/RATE <= limit:
        return x, 1.
    ratio = round(len(x)/(RATE*(limit-.036)), 5)
    if ratio > 1.105:
        return x, None
    # Small pitch-preserving edit only for a short overrun; larger ones need direction.
    import imageio_ffmpeg
    fmt = ["-f", "f32le", "-ar", str(RATE), "-ac", "1"]
    proc = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-loglevel", "error", "-nostdin",
                           *fmt, "-i", "pipe:0", "-af", f"atempo={ratio}", *fmt, "pipe:1"],
                          input=x.astype("<f4").tobytes(), stdout=subprocess.PIPE, check=True)
    return np.frombuffer(proc.stdout, "<f4").astype(float), ratio


def clean(x, actor):
    def filtered(y, hz, kind="bandpass"):
        return signal.sosfilt(signal.butter(2, hz, btype=kind, fs=RATE, output="sos"), y)

    # These are near-mic masters. Device and door treatment belong to the game.
    x = filtered(x, 65 if actor in ("bed", "meter", "altar", "guard") else 79, "highpass")
    x += .112*filtered(x, [1190, 4050])
    high = filtered(x, [5100, 9400])
    power = ndimage.uniform_filter1d(x*x, int(.024*RATE)).clip(1e-8)
    ess = ndimage.uniform_filter1d(high*high, int(.024*RATE)).clip(0)
    x -= high*np.clip((ess/power-.21)*.5, 0, .28)
    power = ndimage.uniform_filter1d(x*x, int(.076*RATE))
    level = np.sqrt(power.clip(0))/10**(loudness(x)/20)
    x *= (1+(level/1.25)**4)**(-.109)
    x *= 10**((-16.5-loudness(x))/20)
    x = .865*np.tanh(x/.865)
    x[:128] *= np.linspace(0, 1, 128)
    x[-256:] *= np.linspace(1, 0, 256)
    x *= min(10**((-16.5-loudness(x))/20), .766/peak(x))
    return x


def check_wav(path):
    x = read(path)
    return {"sha256": digest(path.read_bytes()), "seconds": round(len(x)/RATE, 4),
            "mono_lufs": loudness(x), "peak_4x_db": db(peak(x))}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--session", required=True, type=Path)
    parser.add_argument("--deliver", action="store_true")
    parser.add_argument("--imports", action="store_true")
    args = parser.parse_args()
    assert ROOT.name == "room404-zaohua" and DEST.resolve().is_relative_to(ROOT.resolve())
    if args.imports:
        for path in DEST.glob("*.wav.import"):
            src = path.read_text(encoding="utf-8")
            if "compress/mode=2" in src:
                path.write_bytes(src.replace("compress/mode=2", "compress/mode=0").encode())
        return
    takes = load_json(HERE/"takes.json")
    cast = load_json(HERE/"cast.json")
    bank = load_json(ROOT/"room404/rules/dialogue.json")
    original = set(bank)
    source = {row["digest"]: row for row in
              map(json.loads, (args.session/"ledger.jsonl").read_text(encoding="utf-8").splitlines())
              if "file" in row}
    records, refs, errors, ready, edits = {}, {}, [], {}, {}
    for key, (actor, *_rest, sha) in script().items():
        if sha not in source:
            errors.append((key, "missing take"))
            continue
        path = args.session / (actor+"-"+key+"-"+sha[:16]+".wav")
        if source[sha]["sha256"] != digest(path.read_bytes()):
            errors.append((key, "source mismatch"))
            continue
        if takes[key].get("reference_only") or takes[key].get("gesture"):
            refs[key] = source[sha]["sha256"]
            continue
        x = trim(read(path))
        limit = cap_for(key)
        x, ratio = fit(x, limit)
        if limit and (ratio is None or len(x)/RATE > limit):
            errors.append((key, round(len(x)/RATE, 3), limit))
            continue
        if ratio != 1.:
            edits[key] = ratio
        if key in bank and bank[key] != [actor, takes[key]["caption"]]:
            raise ValueError("Duplicate line ID " + key)
        bank[key] = [actor, takes[key]["caption"]]
        ready[key] = (actor, x, sha, ratio)
    print("Bound", len(bank), "new", len(ready), "audition only", len(refs), "small tempo edits", edits)
    if errors:
        print("Requires retake", errors)
        raise SystemExit(1)
    if not args.deliver:
        return
    for key, (actor, text) in bank.items():
        path = DEST / f"{actor}-{key}.wav"
        if key in ready:
            _, x, sha, ratio = ready[key]
            save(path, clean(x, actor))
        meta = check_wav(path)
        refs[key] = meta["sha256"]
        meta["actor_id"] = actor
        if key in ready:
            meta.update(source_sha256=source[sha]["sha256"], tempo=ratio)
        else:
            meta.update(legacy=True, archive=key in SKIP)
        records[key] = meta
    if len(set(refs.values())) != len(refs):
        raise ValueError("Repeated audio across distinct line IDs")
    for actor, profile in cast.items():
        profile["reference_sha256"] = {k: refs[k] for k in profile["references"]}
        profile["emotions"] = sorted(set(profile["emotions"]) |
                                     {t["emotion"] for t in takes.values() if t["actor"] == actor})
    write_json(HERE/"cast.json", cast)
    write_json(HERE/"masters.json", records)
    write_json(ROOT/"data/recordings.json",
               {key: [actor, text, records[key]["seconds"]] for key, (actor, text) in bank.items()
                if key in ready and key not in original})
    print("Local PCM16 masters:", len(records), "archived:", len(SKIP))


if __name__ == "__main__":
    main()
