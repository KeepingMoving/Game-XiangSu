"""Test rendered stereo audio. Timing markers select windows, never stand in for PCM."""
import argparse
import json
import sys
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from check_mix import level, match

ROOT = HERE.parents[2] / "room404-zaohua"
BANK = ROOT / "room404/audio"


def envelope(data, sr):
    size = sr // 100
    x = np.asarray(data[:len(data)//size*size], dtype=float).reshape(-1, size)
    return np.sqrt((x*x).mean(axis=1))


def correlate(x, y, radius):
    score = -1.
    position = -1
    for shift in range(0, radius+1):
        a, b = x[shift:shift+len(y)], y
        n = min(len(a), len(b))
        if n < len(y)*.78 or n < 10:
            continue
        a, b = a[:n]-a[:n].mean(), b[:n]-b[:n].mean()
        r = float(a@b / max(1e-16, np.linalg.norm(a)*np.linalg.norm(b)))
        if r > score:
            score, position = r, shift
    return round(score, 4), position


def identify_foley(key, route, master, hz):
    """Find the actual random take on its isolated bus, then check that same take at output."""
    def scores(stereo, ref):
        x = stereo.mean(axis=1).astype(np.float64)
        denom = np.linalg.norm(x) * np.linalg.norm(ref)
        if denom == 0:
            return np.zeros(1)
        # The marker is issued on the main thread. The driver and limiter
        # may add several buffers before the rendered waveform appears.
        start = len(ref) - 1
        lags = signal.correlate(x, ref, mode="full", method="fft")
        return lags[start:start+round(.085*hz)] / denom

    best = (0., 0., "")
    for file in sorted((BANK/"field").glob(key+"_*.wav")):
        rate, clip = wavfile.read(file)
        ref = clip.astype(np.float64)
        if ref.ndim == 2:
            ref = ref.mean(axis=1)
        if rate != hz:
            ref = signal.resample_poly(ref, hz, rate)
        ref = ref[:round(.24*hz)]
        bus = scores(route, ref)
        i = int(bus.argmax())
        if bus[i] > best[0]:
            mixed = scores(master, ref)
            lo, hi = max(0, i-round(.004*hz)), i+round(.025*hz)
            best = (float(bus[i]), float(mixed[lo:hi].max(initial=0.)), file.stem)
    return best


def validate(folder, dest, library, former_only=False, supper=False, part=None, porch=False, receiver=False):
    doc = [json.loads(x) for x in (folder/"trace.jsonl").read_text(encoding="utf8").splitlines()]
    header = doc[0]
    hz = header["hz"]
    if header["driver"] in ("Dummy", "") or header["display"] == "headless" or not header["synchronized"]:
        raise ValueError("Expected a real graphics process with a real audio driver")
    data = {k: np.memmap(folder/(k+".f32"), mode="r", dtype="<f4").reshape(-1, 2) for k in header["buses"]}
    record = [r for r in doc if r["event"]=="bus_stop"]
    names = {r["name"]:r["t"] for r in doc if r["event"]=="cue"}
    checks = []

    def check(name, condition, **values):
        checks.append({"case": name, "passed": bool(condition), **values})
        if not condition:
            print("FAIL", name, values)

    def region(bus, start, seconds):
        i = int(round(start*hz))
        return data[bus][i:i+round(seconds*hz)]

    def presence(bus, at, length):
        a = region(bus, at, length)
        b = region("Master", at, length)
        return level(a), match(a,b,round(.025*hz))

    check("complete", "complete" in names and not any(row["event"]=="failed" for row in doc))
    check("synchronized taps", len(record)==len(header["buses"]) and {r["bus"] for r in record}==set(data)
          and all(r["lost"]==0 and r["frames"]==len(data[r["bus"]])==len(data["Master"]) for r in record))
    if not record:
        return False
    check("continuous output", abs(record[-1]["wall"]-record[-1]["t"]) < .35)
    peak = 0.
    for k in range(0, len(data["Master"]), 5*hz):
        chunk = data["Master"][k:k+5*hz]
        if not np.all(np.isfinite(chunk)):
            raise ValueError("Nonfinite master PCM")
        peak = max(peak, float(np.abs(chunk).max()))
    check("limiter", 0 < peak < .817, peak_db=round(20*np.log10(max(1.e-8,peak)),3))
    cast = json.loads((ROOT/"data/story_cast.json").read_text("utf8"))["voices"]
    lines = [r for r in doc if r["event"]=="line"]
    for i, row in enumerate(lines):
        key = row["id"]
        who, duration = cast[key]
        route = row["route"]
        sr, dry = wavfile.read(BANK/"carbon"/(who+"-"+key+".wav"))
        size = duration
        if not library and key in ("cc_liu1", "cc_news20", "cc_exchange"):
            size = .62  # Deliberate pause/retune. Check only the part before the interruption.
        x = region(route,row["t"],size+.26).mean(axis=1)
        y = dry[:round(sr*size)].astype(float)/32768.
        corr, offset = correlate(envelope(x,hz),envelope(y,sr),25)
        db, mix = presence(route,row["t"]+max(0.,offset/100.),size)
        check(key,who==row["actor"] and db>-43. and mix>.24 and corr>.58,
              at=round(row["t"],3), actor=who, bus=route, level=db, source_envelope=corr, in_master=mix)
    if library:
        expected = sorted(cast)
        if part is not None:
            span = (len(expected)+3)//4
            expected = expected[part*span:(part+1)*span]
            check("selected part", [x["part"] for x in doc if x["event"] == "cast"] == [part])
        check("all masters", len(lines)==len(expected) and set(r["id"] for r in lines)==set(expected))
    elif receiver:
        call = [(r["id"], r["route"]) for r in lines]
        check("two voices and the reply", call == [("cc_net", "404BehindDoor"), ("cc_office", "404Phone"),
              ("cc_askdouble02", "404Voice"), ("cc_ansdouble02", "404Phone")], calls=call)
        check("one actor in two places", [r["actor"] for r in lines] == ["liu", "liu", "tenant", "liu"])
        check("the caller waits", all(a["t"]+a["duration"] <= b["t"]+.02 for a,b in zip(lines, lines[1:])))
        check("ring stops", all(r["t"] < lines[0]["t"] for r in doc
              if r["event"]=="fx" and r["id"]=="wall_ring") and any(r["event"]=="fx" and r["id"]=="wall_ring" for r in doc))
        audio = region("Master", names["double"], names["on_hook"]-names["double"])
        wavfile.write(dest/"receiver.wav",hz,np.rint(audio*32767).clip(-32768,32767).astype("<i2"))
    elif porch:
        order = ("chen0 askchen01 anschen01 chen1 askchen10 anschen10 chen2 anschen20 "
                 "copy0 askcopy01 anscopy01 copy1").split()
        check("the whole exchange", [r["id"] for r in lines]==["cc_"+key for key in order])
        check("same speaker across the threshold", all(r["actor"]=="elder" and r["route"]=="404BehindDoor"
              if "ask" not in r["id"] else r["actor"]=="tenant" and r["route"]=="404Voice" for r in lines))
        check("the neighbour waits", all(a["t"]+a["duration"] <= b["t"]+.02 for a,b in zip(lines, lines[1:])))
        for name in ("knock_normal","knock_heavy","enamel_tap","pipe_return"):
            hits = [r for r in doc if r["event"]=="fx" and r["id"]==name]
            hit = hits[0] if hits else None
            if not hit or hit["route"] not in data:
                check(name, False)
                continue
            db, mix = presence(hit["route"],hit["t"],.6 if "knock" in name else .25)
            check(name,db>-46 and mix>.19, bus=hit["route"],level=db,in_master=mix)
        for key, stop in (("elder", "receipt"), ("stranger", "echo")):
            audio = region("Master",names[key], names[stop]-names[key])
            wavfile.write(dest/(key+".wav"),hz,np.rint(audio*32767).clip(-32768,32767).astype("<i2"))
    elif supper:
        tv = [r for r in lines if r["actor"] == "tv"]
        calls = [r["id"] for r in tv]
        routes = sorted({r["route"] for r in tv})
        check("TV dialogue bus", routes == ["404Television"], routes=routes)
        pleas = ["cc_empty1", "cc_empty2", "cc_empty1", "cc_empty4", "cc_empty1"]
        check("skip threat", calls[:2] == ["cc_empty1", "cc_denied"])
        check("hunger only", calls[2:] == pleas + ["cc_starved"], calls=calls)
        check("no overlapping cries", all(a["t"]+a["duration"] < b["t"] for a,b in zip(tv,tv[1:])))
        check("breath before expiry", len(tv) >= 2 and tv[-2]["t"]+tv[-2]["duration"]+.38 < tv[-1]["t"])
        for key, start, offset in (("cc_starved", "hungry", 30.), ("cc_denied", "denied", 0.)):
            heard = [r for r in tv if r["id"] == key]
            check(key+" time", len(heard)==1 and abs(heard[0]["t"]-names[start]-offset)<.28)
        for name, start, end in (("denied","skipping","hungry"),("expired","hungry","complete")):
            audio = region("Master",names[start],names[end]-names[start])
            wavfile.write(dest/(name+".wav"),hz,np.rint(audio*32767).clip(-32768,32767).astype("<i2"))
    else:
        essential = ["cc_liu0","cc_askliu00","cc_ansliu00","cc_rich","cc_milk","cc_wall4",
                     "cc_phone03","cc_notice22","cc_news2005","cc_tape","cc_courtans0","cc_yes","cc_dumplings"]
        former = ["cc_askliu22","cc_crowd0","cc_crowd1","cc_crowd2","cc_lu3","cc_anslu30"]
        begin = names["former"]
        end = names.get("table", names["complete"])
        segment = [r for r in doc if begin <= r["t"] < end]
        if not former_only:
            check("story coverage", set(essential).issubset({r["id"] for r in lines}))
        check("night six testimony", [r["id"] for r in segment if r["event"]=="line"]==former)
        effects = [] if former_only else ["knock_normal","enamel_tap","pipe_return","knock_heavy","wall_ring"]
        for key in effects + ["inner_knock","door_chain","channel_cut"]:
            source = doc if key in effects else segment
            hits = [r for r in source if r["event"]=="fx" and r["id"]==key]
            if not hits or (key not in effects and len(hits)!=1):
                check(key, False, triggers=len(hits))
                continue
            hit = hits[0]
            if hit["route"] not in data:
                check(key,False,missing=hit["route"])
                continue
            db, mix = presence(hit["route"],hit["t"],.25 if "knock" not in key else .68)
            check(key,db>-45 and mix>.19, bus=hit["route"], level=db, in_master=mix)
            if key in ("inner_knock","door_chain","channel_cut"):
                src, out, take = identify_foley(key, region(hit["route"],hit["t"],.25),
                                                  region("Master",hit["t"],.25), hz)
                check("source "+key, src>.35 and out>.14,
                      take=take, source_in_bus=round(src,3), source_in_master=round(out,3))
        if not former_only:
            bed = level(region("Room404Background",names["silence"]+.4,.6))
            check("pressure cuts background",bed<-95,room_db=bed)
        check("bounded playback",max(r["voices"] for r in doc if r["event"]=="sample")<=24)
        times = sorted(names.items(),key=lambda pair:pair[1])
        for (name, start), (_, end) in zip(times,times[1:]):
            if name in ("menu","silence"):
                continue
            data_out = region("Master",start,end-start)
            wavfile.write(dest/(name+".wav"),hz,np.rint(data_out*32767).clip(-32768,32767).astype("<i2"))
    rows = [r for r in doc if r["event"]=="sample"]
    result = {"driver":header["driver"],"rate":hz,"seconds":len(data["Master"])/hz,"peak_db":checks[3]["peak_db"],
              "frame_distribution":next(r for r in doc if r["event"]=="frames"),
              "max_cached":max(r["voices"] for r in rows),"max_nodes":max(r["nodes"] for r in rows),
              "max_memory":max(r["memory"] for r in rows),"validated_lines":len(lines),"checks":checks}
    (dest/"measurements.json").write_text(json.dumps(result,indent=2,ensure_ascii=False)+"\n",encoding="utf8")
    print(json.dumps({k:v for k,v in result.items() if k!="checks"}))
    print("MIX",len(checks),"checks",sum(not r["passed"] for r in checks),"failed")
    return all(r["passed"] for r in checks)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--library", action="store_true")
    mode.add_argument("--receiver", action="store_true", help="the two versions of Liu at night five")
    mode.add_argument("--porch", action="store_true", help="Chen and the subsequent caller")
    mode.add_argument("--supper", action="store_true", help="real time deadline and skipped programme")
    mode.add_argument("--former", action="store_true", help="only the isolated night six recording")
    parser.add_argument("--part", type=int, choices=range(4), help="one of four disjoint, alphabetic library parts")
    args = parser.parse_args()
    if args.part is not None and not args.library:
        parser.error("Only the cast coverage test is partitioned")
    if args.output.resolve().is_relative_to(HERE.parents[2]):
        parser.error("Choose an output folder outside the project")
    args.output.mkdir(exist_ok=True, parents=True)
    raise SystemExit(0 if validate(args.input, args.output, args.library, args.former, args.supper, args.part, args.porch, args.receiver) else 1)
