"""Test rendered stereo audio. Timing markers select windows, never stand in for PCM."""
import argparse
import json
import sys
from pathlib import Path

import numpy as np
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


def validate(folder, dest, library):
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
        check("all masters", len(lines)==len(cast) and set(r["id"] for r in lines)==set(cast))
    else:
        essential = ["cc_liu0","cc_askliu00","cc_ansliu00","cc_rich","cc_milk","cc_wall4",
                     "cc_phone03","cc_notice22","cc_news2005","cc_tape","cc_courtans0","cc_yes","cc_dumplings"]
        check("story coverage",set(essential).issubset({r["id"] for r in lines}))
        for key in ["knock_normal","enamel_tap","pipe_return","knock_heavy","inner_knock","wall_ring"]:
            hit = next(r for r in doc if r["event"]=="fx" and r["id"]==key)
            if hit["route"] not in data:
                check(key,False,missing=hit["route"])
                continue
            db, mix = presence(hit["route"],hit["t"],.25 if "knock" not in key else .68)
            check(key,db>-45 and mix>.19, bus=hit["route"], level=db, in_master=mix)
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
    parser.add_argument("--library", action="store_true")
    args = parser.parse_args()
    if args.output.resolve().is_relative_to(HERE.parents[2]):
        parser.error("Choose an output folder outside the project")
    args.output.mkdir(exist_ok=True, parents=True)
    raise SystemExit(0 if validate(args.input, args.output, args.library) else 1)
