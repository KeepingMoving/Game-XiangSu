"""Decode every story cue and optionally check a synchronized story_score_mix take.

python -I -B tools/room404/audio/check_score.py [--take <directory>] [--report <file>]
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

import imageio_ffmpeg
import numpy as np
from scipy import signal


HERE = Path(__file__).resolve().parent
BANK = HERE.parents[2] / "room404-zaohua/room404/audio/score"
LOOPS = {"rain", "cistern", "glass", "porcelain", "blackout", "carbon", "daybreak",
         "threshold", "opera", "incense", "debt", "summons", "names"}
FILMS = dict(prologue=65, handover=15, stairs=16, witness=15, keeper=14, forfeit=15,
             renewal=14, hospital=10, station=10, street=10)


def require(ok, why):
    if not ok:
        raise ValueError(why)


def db(amp):
    return round(20 * np.log10(max(1.e-8, float(amp))), 3)


def rms(x):
    return np.sqrt(np.mean(x*x))


def decode(path, hz):
    result = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-loglevel", "error", "-i", str(path),
                             "-ac", "2", "-ar", str(hz), "-f", "f32le", "pipe:1"],
                            check=True, stdout=subprocess.PIPE)
    return np.frombuffer(result.stdout, dtype="<f4").reshape(-1, 2)


def assets(folder):
    recordings = {p.stem for p in folder.glob("*.ogg")}
    require(recordings == LOOPS | set(FILMS), ("unaccounted cues", recordings ^ (LOOPS | set(FILMS))))
    results = {}
    hz = 32000
    for name in sorted(recordings):
        path = folder / (name+".ogg")
        x = decode(path, hz)
        require(len(x) > hz*6 and np.isfinite(x).all(), (name, "length or invalid PCM"))
        peak = np.abs(signal.resample_poly(x, 4, 1, axis=0)).max()
        level = db(rms(x))
        fold = db(rms(x.mean(axis=1))) - level
        edge = float(np.max(np.abs(x[0]-x[-1])))
        diff = float(np.quantile(np.abs(np.diff(x, axis=0)), .999))
        require(-24 < level < -15 and .16 < peak < .92 and fold > -3, (name, level, peak, fold))
        require(edge < diff, (name, "splice", edge, diff))
        if name in LOOPS:
            # Include the end and start of the next lap, even at weak beats.
            joined = np.concatenate([x[-hz//4:], x[:hz//4]])
            require(db(rms(joined)) > -42, (name, "hole at splice"))
            require(18 < len(x)/hz < 72, (name, "loop length"))
        else:
            require(abs(len(x)/hz - FILMS[name]) < .035 and rms(x[-hz//10:]) < .002,
                    (name, "bad picture edit or tail"))
        if name == "prologue":
            require(not np.any(x[:hz*5]) and not np.any(x[49*hz:57*hz]), "music under cold open or echo")
            for start in [7, 16, 28, 38, 59]:
                require(db(rms(x[hz*start:hz*(start+2)])) > -37, ("missed shot", start))
        results[name] = dict(seconds=round(len(x)/hz, 4), peak_db_4x=db(peak), rms_db=level,
                             mono_loss_db=round(fold, 3), splice_db=db(edge), natural_delta_db=db(diff),
                             sha256=hashlib.sha256(path.read_bytes()).hexdigest())
        print(name, results[name]["seconds"], "s,", level, "dB RMS,", db(peak), "dBTP", flush=True)
    require(len({r["sha256"] for r in results.values()}) == len(recordings), "duplicate file")
    return results


def match(x, y, lag):
    a, b = x.mean(axis=1), y.mean(axis=1)
    corr = signal.correlate(a, b, mode="full", method="fft")
    center = len(b)-1
    return round(float(corr[center-lag:center+lag].max() /
                       (np.linalg.norm(a)*np.linalg.norm(b)+1.e-9)), 4)


def tv_margin(tv, music, hz):
    """Only compare 100 ms blocks containing words, excluding breath gaps."""
    size = round(hz/10)
    n = len(tv)//size * size
    audible = np.mean(tv[:n].reshape(-1, size, 2)**2, axis=(1, 2)) > 10.**(-53./10.)
    gate = np.repeat(audible, size)
    require(gate.sum() > hz*.36, "missing TV call")
    margin = round(db(rms(tv[:n][gate]))-db(rms(music[:n][gate])), 3)
    require(margin >= 6., ("TV dialogue obscured by the music", margin))
    return margin


def source_match(path, captured, end_cursor, hz):
    """Identify the decoded Ogg in the live bus independently of its filename."""
    n = round(.56*hz)
    start = max(range(0, len(captured)-n, round(.15*hz)), key=lambda i: rms(captured[i:i+n]))
    probe = captured[start:start+n].mean(axis=1).astype(float)
    # Keep the comparison local to the playback cursor to avoid mistaking a
    # repeated phrase elsewhere in the score for the expected performance.
    origin = max(0, round((end_cursor-.25)*hz) - len(captured) + start)
    source = decode(path, hz)[origin:origin+n+round(.50*hz)].mean(axis=1).astype(float)
    require(len(source) >= n, ("cursor past source", path))
    corr = signal.correlate(source, probe, mode="valid", method="fft")
    total = np.r_[0., np.cumsum(source*source)]
    energy = (total[n:]-total[:-n])*np.dot(probe, probe)
    score = float(np.max(corr/np.sqrt(np.maximum(1.e-12, energy))))
    require(score > .74, ("wrong performance in mixer", path, score))
    return round(score, 4)


def take(folder, bank):
    rows = [json.loads(x) for x in (folder/"trace.jsonl").read_text("utf8").splitlines()]
    h = rows[0]
    require(h["synchronized"] and h["driver"] not in ("Dummy", "") and h["display"] != "headless",
            "need a real driver")
    hz = h["hz"]
    traces = {k: np.memmap(folder/(k+".f32"), mode="r", dtype="<f4").reshape(-1, 2) for k in h["buses"]}
    master, music = traces["Master"], traces["404Music"]
    stops = [r for r in rows if r["event"] == "bus_stop"]
    require(len(stops) == len(traces) and all(r["lost"] == 0 and
            len(master) == len(traces[r["bus"]]) == r["frames"] for r in stops), "incomplete capture")
    require(0 < np.abs(master).max() < .817 and np.isfinite(master).all(), "invalid master")
    starts = {r["name"]: r["t"] for r in rows if r["event"] == "cue"}
    results = {}
    splices = {}
    sources = {}
    for row in rows:
        if row["event"] == "splice":
            name = row["name"]
            point = round((row["t"]+.44)*hz)
            edge = music[point-round(.12*hz):point+round(.12*hz)]
            delta = np.max(np.abs(np.diff(edge, axis=0)))
            require(db(rms(edge)) > -73 and delta < .10, ("game splice", name, db(rms(edge)), delta))
            splices[name] = dict(music_db=db(rms(edge)), max_delta_db=db(delta))
            continue
        if row["event"] != "state":
            continue
        name = row["name"]
        silent = name in ("pause", "slider", "pressure", "closet", "cassette", "breach", "hold")
        # Compare the whole cue after the crossfade. Several films deliberately
        # leave the last bars empty, or start with a quiet line of dialogue.
        start = starts[name]+(.23 if silent else 1.2)
        region = slice(round(start*hz), round((row["t"]-.045)*hz))
        x, y = music[region], master[region]
        require(len(x) > hz*.15, (name, "test window too small"))
        level = db(rms(x))
        r = match(x, y, round(.065*hz))
        results[name] = dict(music_db=level, master_db=db(rms(y)), master_r=r, track=row["track"])
        print(name, results[name], flush=True)
        if silent:
            require(not np.any(x), (name, "music leaked", level))
            if name == "slider":
                require(np.any(y), "the music slider also muted the room")
        else:
            require(level > -59 and r > .07, (name, "music missing from bus or master", level, r))
            key = row["track"]
            if key in LOOPS | set(FILMS) and key not in sources and len(x) > hz*.7:
                sources[key] = source_match(bank/(key+".ogg"), x, row["at"]-.045, hz)
        if name == "prologue":
            # The first exterior shader may take longer than a render frame.
            # Check against actual picture cuts, not elapsed wall time.
            cuts = {r["anchor"]: r for r in rows if r["event"] == "cut"}
            require(set(cuts) == {6., 16., 37.26, 48., 58.}, "missing film clock anchors")
            skew = max(abs(r["age"]-r["at"]) for r in cuts.values())
            require(skew < .23, ("music lost sync with the cut", skew))
            results[name]["max_drift_ms"] = round(skew*1000, 1)
            for a, b in ((starts[name]+.32, cuts[6.]["t"]-.30),
                         (cuts[48.]["t"]+.35, cuts[58.]["t"]-.30)):
                quiet = slice(round(a*hz), round(b*hz))
                require(not np.any(music[quiet]), ("music over the cold open or echo", a))
        if name in ("opera", "hunger", "fed"):
            calls = slice(round((starts[name]+.16)*hz), region.stop)
            results[name]["tv_margin_db"] = tv_margin(traces["404Television"][calls], music[calls], hz)
    require(set("night"+str(i) for i in range(1, 8)) <= set(results) and
            set("film"+str(i) for i in range(1, 7)) <= set(results) and
            {"epilogue1", "epilogue2", "epilogue3", "slider", "inner", "hold", "opera", "hunger", "fed",
             "incense", "audit", "roll", "pause", "pressure", "breach", "album",
             "recovery", "closet", "outside", "cassette", "unspool"} <= set(results),
            "incomplete route")
    clocks = [r for r in rows if r["event"] == "reel_clock"]
    expected = {f"film{i}" for i in range(1, 7)} | {f"epilogue{i}" for i in range(1, 4)}
    require(len(clocks) == 9 and {r["name"] for r in clocks} == expected, "incomplete film clock set")
    for point in clocks:
        skew = abs(point["age"] - point["at"])
        require(skew < .23, ("ending synchronization", point["name"], skew))
        results[point["name"]]["drift_ms"] = round(1000*skew, 2)
    finish, = [r for r in rows if r["event"] == "finish"]
    require(not finish["errors"] and 0 < finish["max_overlap"] < 1.1, "failed run")
    require(set(splices) == LOOPS, ("missing game loop", LOOPS ^ set(splices)))
    require(set(sources) == LOOPS | set(FILMS), "not all performances heard")
    return dict(driver=h["driver"], hz=hz, duration=len(music)/hz, peak_db=db(np.abs(master).max()),
                max_overlap=finish["max_overlap"], source_r=sources, splices=splices, cues=results)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--assets", default=BANK, type=Path)
    parser.add_argument("--take", type=Path)
    parser.add_argument("--report", type=Path)
    args = parser.parse_args()
    results = {}
    if args.take:
        results["take"] = take(args.take, args.assets)
    results["assets"] = assets(args.assets)
    if args.report:
        if args.report.resolve().is_relative_to(HERE.parents[2]):
            parser.error("Report belongs outside the project")
        args.report.write_text(json.dumps(results, indent=2), "utf8")


if __name__ == "__main__":
    main()
