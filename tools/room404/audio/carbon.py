"""Production-only, pinned MiniMax Speech 2.8 HD dry dialogue and local masters.
No credential argument, voice cloning, live calls from Godot or fallback service.
"""
import argparse
import getpass
import json
import os
from pathlib import Path
import re
import ssl
import sys
import time

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from record import MODEL, request, load_json, digest, store

ROOT = HERE.parents[2] / "room404-zaohua"
SOURCE = HERE / "carbon.json"
DEST = ROOT / "room404/audio/carbon"
INDEX = ROOT / "data/story_cast.json"


def script():
    data = load_json(SOURCE)
    cast = data["cast"]
    assert data["model"] == MODEL
    for row in data["takes"]:
        name, text, actor = row["id"], row["read"], row["actor"]
        assert actor in cast and re.fullmatch(r"cc_[a-z0-9_]+", name)
        assert not re.search(r"[（【】）<>]|\([^)]*\)", text) and 0 < len(text) <= 140
        prompt = row.get("performance", text)
        assert re.sub(r"<#0\.\d{1,2}#>|\((breath|inhale|exhale|sighs|chuckle|sniffs|gasps|coughs)\)", "", prompt) == text
        voice = {"voice_id": cast[actor]["voice_id"], "speed": row["speed"],
                 "pitch": cast[actor]["pitch"], "vol": 1}
        if row["emotion"] != "auto":
            voice["emotion"] = row["emotion"]
        payload = {"model": MODEL, "stream": False, "text": prompt, "voice_setting": voice,
                   "audio_setting": {"sample_rate": 32000, "format": "wav", "channel": 1}}
        uid = digest(json.dumps([payload, row.get("take", 1)], ensure_ascii=False, sort_keys=True).encode())
        yield row, uid, payload


def collect(folder, count):
    jobs = [(row, uid, payload) for row, uid, payload in script() if not (folder / (uid + ".wav")).exists()][:count]
    if not jobs:
        print("Up to date")
        return
    key = os.environ.get("MINIMAX_API_KEY", "").strip()
    if not key:
        if not sys.stdin.isatty():
            raise SystemExit("Interactive terminal required")
        print("MiniMax Speech 2.8 HD / secure console", flush=True)
        key = getpass.getpass("MiniMax key (hidden): ").strip()
    if not key.isascii() or not key.isprintable() or len(key) < 15:
        raise SystemExit("Invalid credential format")
    units = 0
    for i, (row, uid, payload) in enumerate(jobs, 1):
        try:
            result = request(key, payload)
        except (OSError, ValueError, ssl.SSLError, KeyError) as err:
            print("Failed", row["id"], type(err).__name__, flush=True)
            return 2
        if not result:
            print("Stopped at", row["id"])
            return 3
        audio, seconds, cost = result
        units += cost
        (folder / (uid + ".wav")).write_bytes(audio)
        store(folder / "studio.jsonl", {"id": row["id"], "digest": uid, "sha256": digest(audio),
                                       "seconds": seconds, "units": cost})
        print(f"{i}/{len(jobs)} {row['id']} {seconds:.2f}s {units} billable", flush=True)
        time.sleep(1.1)


def trim_edges(x):
    import numpy as np
    # Keep initial air and the final consonant. The studio recording includes
    # two variable pads which would otherwise become dead air in a dialogue.
    hit = np.flatnonzero(np.abs(x) > max(.0009, np.max(np.abs(x)) * .003))
    if not len(hit):
        raise ValueError("No voiced content")
    return x[max(0, hit[0] - 2048):min(len(x), hit[-1] + 3392)]


def caught_tape(x):
    """The last syllable goes around twice before the loose roller stops."""
    import numpy as np
    from scipy.signal import resample_poly
    frag = x[round(6.345*32000):round(6.578*32000)].copy()
    assert len(frag) > 5600 and np.max(abs(frag)) > .02
    frag[:96] *= np.linspace(0, 1, 96)
    frag[-576:] *= np.linspace(1, 0, 576)
    return np.concatenate((x, np.zeros(2144), frag*.84, np.zeros(4000),
                           resample_poly(frag, 11, 9)*.58, np.zeros(1900)))


def glass_voice(dry, cue):
    """Preserve the actor up front. Before the handoff, a lower reflection
    drifts behind her consonants and a reversed, filtered room swells ahead
    of them. The room impulse is generated from noise, not another voice.
    """
    import numpy as np
    from scipy import signal
    from master import RATE
    danger = cue in ("cc_denied", "cc_starved")
    k = 1.16 if danger else 1.
    rng = np.random.default_rng(int(digest(cue.encode())[:8], 16))

    def band(x, lo, hi):
        return signal.sosfilt(signal.butter(2, [lo, hi], "bandpass", fs=RATE, output="sos"), x)

    def air(x, seconds, falloff):
        t = np.arange(round(seconds*RATE))/RATE
        impulse = band(rng.normal(size=len(t)), 220, 4700)*np.exp(-falloff*t)
        impulse[:220] *= np.linspace(0., 1., 220)
        return signal.fftconvolve(x, impulse/np.linalg.norm(impulse))

    # Horizon in seconds. Keep the entire dry syllable and dissolve the
    # reflected vowels into a tail, then let clean() measure the whole take.
    lead = round(.157*RATE)
    mix = np.pad(dry, (lead, round(.63*RATE)))
    t = np.arange(len(mix))/RATE
    offset = t - lead/RATE
    ticks = np.arange(len(dry))/RATE
    flutter = .0037*np.sin(t*8.2)+.0012*np.sin(t*14.1)
    shade = np.interp((offset-.058)*(.90 if danger else .935)+flutter, ticks, dry, left=0, right=0)
    trace = np.interp((offset-.161)*1.018-flutter, ticks, dry, left=0, right=0)
    mix += k*.41*band(shade, 117, 1860)+.145*band(trace, 550, 3800)
    wet = air(mix, .64, 7.8)[:len(mix)]
    pre = air(mix[::-1], .33, 13.)[:len(mix)][::-1]
    mix += k*(.245*wet+.215*pre)
    mix[-4800:] *= np.cos(np.linspace(0., np.pi/2, 4800))**2
    return mix


def master(folder, deliver):
    from master import read, write_json, fit, save, check_wav, clean
    directory = DEST if deliver else folder / "masters"
    directory.mkdir(exist_ok=True)
    selected = {}
    counts = {}
    jobs = list(script())
    proof = {line["digest"]: line for line in map(json.loads, (folder / "studio.jsonl").read_text("utf8").splitlines())}
    issues = []
    if deliver and not all((folder / (uid + ".wav")).is_file() for row, uid, _ in jobs):
        raise SystemExit("Incomplete script; delivery disabled")
    for row, uid, payload in jobs:
        path = folder / (uid + ".wav")
        if not path.exists() or (not deliver and uid not in proof):
            continue
        actor = row["actor"]
        counts[actor] = counts.get(actor, 0) + 1
        if digest(path.read_bytes()) != proof[uid]["sha256"]:
            raise ValueError("Source digest mismatch " + row["id"])
        raw = read(path)
        take = trim_edges(caught_tape(raw) if row["id"] == "cc_news2005" else raw)
        y, ratio = fit(take, row.get("limit", 0))
        if ratio is None:
            issues.append(row["id"])
            print("Timing", row["id"], round(len(y)/32000, 3), row["limit"])
        if actor == "tv" and (row["id"].startswith("cc_empty") or row["id"] in ("cc_denied", "cc_starved")):
            y = glass_voice(y, row["id"])
        data = clean(y, actor)
        output = directory / (actor + "-" + row["id"] + ".wav")
        save(output, data)
        info = check_wav(output)
        selected[row["id"]] = {"actor": actor, "source": uid, "tempo": ratio, **info}
        imp = output.with_name(output.name + ".import")
        if imp.is_file():
            imp.write_bytes(imp.read_bytes().replace(b"compress/mode=2", b"compress/mode=0"))
    write_json(folder / "delivery.json", selected)
    if deliver:
        if issues:
            raise SystemExit("Out-of-window lines " + str(issues))
        doc = load_json(SOURCE)
        index = {"lines": doc["lines"], "voices": {k: [row["actor"], row["seconds"]] for k, row in selected.items()}}
        write_json(INDEX, index)
        write_json(HERE / "carbon_masters.json", selected)
    print(len(selected), "recordings", sum(r["seconds"] for r in selected.values()), counts)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--session", required=True, type=Path)
    actions = parser.add_mutually_exclusive_group(required=True)
    actions.add_argument("--record", type=int)
    actions.add_argument("--master", action="store_true")
    actions.add_argument("--deliver", action="store_true")
    args = parser.parse_args()
    path = args.session.resolve()
    if path == HERE.parents[2] or HERE.parents[2] in path.parents:
        raise SystemExit("Keep raw sessions outside the repository")
    path.mkdir(parents=True, exist_ok=True)
    if args.record is not None:
        return collect(path, max(0, args.record))
    master(path, args.deliver)


if __name__ == "__main__":
    sys.exit(main())
