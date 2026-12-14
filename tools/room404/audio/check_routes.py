"""Check lifecycle boundaries in actual stereo output. Folders may span runs."""
import argparse
from collections import Counter
import json
from pathlib import Path
import sys

import numpy as np
from scipy import signal

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from check_mix import Take, level, match
from match_effects import wave, window


def verify(folder):
    q = Take(folder)
    if q.all("finish")[-1]["errors"]:
        raise ValueError("Scenario failed: "+folder.name)
    report = []

    def require(condition, name, **values):
        report.append(dict(test=name, passed=bool(condition), **values))

    def quiet(bus, t, duration, title):
        x = q.read(bus, t, duration)
        # A returning filter can leave denormals as small as 1e-45. Preserve
        # their exact float count and peak. Test digital silence at PCM24,
        # and require bitwise float silence too for the unfiltered music bus.
        integers = np.rint(x.astype(np.float64)*(2**23))
        require(len(x)==round(duration*q.hz) and not np.any(integers) and
                (bus!="404Music" or not np.any(x)), title, start=t, frames=len(x),
                float_nonzero=int(np.count_nonzero(x)), pcm24_nonzero=int(np.count_nonzero(integers)),
                peak=float(np.max(abs(x))) if len(x) else None)

    def hits(key):
        return [e["t"] for e in q.all("impact") if e["key"] == key]

    def panels(name):
        return [e["t"] for e in q.all("panel") if e["panel"] == name]

    if q.name == "calibration":
        from inspect_output import line
        probes = q.all("calibration")
        buses = ["404Voice", "404BehindDoor", "404Phone", "404Television", "404Radio", "404Tape"]
        expected = [(key, bus) for key in ("dv_call_5", "dv_out_accepted") for bus in buses]
        require([(v["key"], v["bus"]) for v in probes] == expected, "same takes on six signal paths")
        for event in probes:
            row = line(q, dict(event, actor="liu" if event["key"] == "dv_call_5" else "hotline"))
            require(row["supported"], "filtered signal through Master", sample=row)
    elif q.name == "handover":
        from inspect_output import door, line
        lines = q.all("spoken")
        expected = ["rent", "offer", "promise", "st_door", "st_supper", "st_desk", "vip",
                    "st_breaker", "st_bed", "realize"]
        require([v["key"] for v in lines[:10]] == expected and len(lines) == 18 and
                lines[10]["key"] == "v01_open", "uninterrupted handover and three exchanges")
        for event in lines:
            row = line(q, event)
            require(row["supported"], "complete speech in output", sample=row)
        knocks = [door(q, event) for event in q.all("door_path")]
        require([e["visitor"] for e in knocks] == [0, 1] and
                all(len(e["hits"]) == 3 for e in knocks), "one demo, one live visit", knocks=knocks)
        require(len(knocks) == 2 and knocks[0]["time"] < q.t("handover_complete") <
                q.t("E.pickup") <= knocks[1]["time"] and knocks[1]["master_r"] > .65 and
                knocks[1]["db"] > -35., "live door after the thermos")
    elif q.name == "end6":
        start = panels("finale")[0]
        finish = panels("menu")[-1]
        quiet("404Music", start, finish-start, "no music from first frame of sixth ending through win")
        notes = hits("pencil_sign")
        require(len(notes)==6 and np.allclose(np.diff(notes), .98, atol=.06) and
                hits("spring_back")[0] < min(notes), "six distinct pencil strokes", at=notes)
        for i, at in enumerate(notes):
            stem = q.read("404Foley", at, .42)
            mix = q.read("Master", at, .42)
            r = match(stem, mix, q.hz//40)
            require(r>.7 and level(mix)>-52, "pencil "+str(i+1), r=r, db=level(mix))
    elif q.name == "liu":
        require(len(hits("lift"))==len(hits("hang"))==1, "one lift and one drop", at=hits("hang"))
        quiet("404BehindDoor", hits("lift")[0]+.15, 2.52, "no visitor under caller")
        quiet("404Phone", hits("hang")[0]+.095, .32, "no caller after drop")
    elif q.name == "phone":
        require(len(hits("hang"))==len(hits("lift"))==4, "three outgoing, one missed, no duplicate drop")
        for row in q.all("hung"):
            quiet("404Phone", row["t"]+.09, .27, "on hook")
        quiet("404Phone", q.t("miss")+.12, 10., "no caller PCM before answer")
    elif q.name == "focus":
        quiet("Master", q.t("focus_lost")+.08, .54, "frozen master")
        t = q.t("focus_resumed")
        require(level(q.read("404Television", t, .67)) > -45, "unpaused programme")
    elif q.name == "replay":
        pause, resume = q.all("paused")[0], q.all("resumed")[0]
        quiet("Master", pause["t"]+.10, .48, "frozen visitor")
        dt = resume["frozen"]-pause["position"]
        require(abs(dt)<.1 and resume["position"]>resume["frozen"]+.12, "resume position", slip=dt)
        quiet("404BehindDoor", q.t("read_again")+.04, .36, "rereading text does not speak")
    elif q.name == "mixers":
        for label in q.all("levels"):
            start = label["t"]+.32
            for bus, field in [("404Television","voice"), ("Room404Background","sound"), ("404Device","sound")]:
                if not label[field]:
                    quiet(bus, start, 1.07, "muted "+bus)
                else:
                    db = level(q.read(bus, start, 1.07))
                    require(db>-58, "audible lane "+bus, db=db)
            if not label["voice"] and not label["sound"]:
                quiet("Master", start, 1.07, "apartment mute")
        for label in q.all("music_volume"):
            start = label["t"]+.32
            if not label["gain"]:
                quiet("404Music", start, 1.07, "muted menu music")
            else:
                require(level(q.read("404Music", start, 1.07))>-45, "menu music")
    elif q.name == "default_save":
        quiet("Master", .55, 2.91, "migrated intentional mute in play")
    elif q.name == "tv":
        quiet("404Television", q.t("tv_cut")+.12, .79, "power-off programme cut")
        cctv, snow = q.all("channel")[1:3]
        quiet("404Television", cctv["t"]+.15, snow["t"]-cctv["t"]-.28, "camera does not speak")
        require(len(hits("tube_snap"))>0 and hits("tube_snap")[0]>=q.t("allow_sparks")-.035,
                "controlled interference")
        require(len([r for r in q.all("on_air") if r["key"]=="dv_xiaoxue"])==1, "no spurious cameo")
    elif q.name == "tv_edge":
        keys = [r["key"] for r in q.all("on_air") if r["t"]>q.t("late_power_cut")]
        require(keys==["dv_show_0","dv_show_1","dv_xiaoxue"], "power restore and late friendship", keys=keys)
    elif q.name == "radio":
        start = q.t("full_tape")
        last = [e for e in q.all("on_air") if e["t"]>start and e["key"].startswith("dv_tape_")]
        require([r["key"] for r in last]==["dv_tape_"+str(i) for i in range(4)] and
                np.allclose(np.diff([e["t"] for e in last]), 3.65, atol=.13), "real tape slots",
                offsets=[round(e["t"]-start, 3) for e in last])
        quiet("404Tape", q.t("abort_tape")+.13, .4, "illumination cancels tape")
    elif q.name == "week":
        require(len(q.all("evening"))==6 and len(hits("morning_alarm"))==6 and
                len(q.all("morning_7"))==1 and len(hits("audit_entry"))==1, "six mornings and one entry")
    elif q.name == "intro":
        complete = [e["key"] for e in q.all("last_word") if e["t"] < panels("play")[0]]
        require(len(complete)==10 and len(set(complete))==10, "ten distinct handover lines complete", keys=complete)
        quiet("Master", q.t("pause_intro")+.15, .5, "frozen handover")
    elif q.name == "stress":
        pans = []
        for e in q.all("door_path"):
            dry = q.read("404Door", e["t"], 1.5)
            room = q.read("Room404Background", e["t"], 1.5)
            master = q.read("Master", e["t"], 1.5)
            pans.append(level(dry[:, 1])-level(dry[:, 0]))
            band = signal.butter(3, [320, 4150], fs=q.hz, btype="bandpass", output="sos")
            x, y, z = (signal.sosfilt(band, a.mean(axis=1)) for a in [dry, room, master])
            r = match(x[:, None], z[:, None], q.hz//40)
            require(level(x)-level(y)>6 and r>.42, "mono 320–4150 Hz knock", snr=round(level(x)-level(y),2), r=r)
        require(pans[0]>2. and pans[1]<-2., "left/right follow listener", pan=pans)
    elif q.name == "cycling":
        cycles = q.all("cycle")
        require(len(cycles)==16 and len(set((e["nodes"],e["buses"]) for e in cycles))==1,
                "bounded pool and buses", growth=cycles[-1]["ram"]-cycles[3]["ram"])
    elif q.name == "board":
        times = q.all("patrol")
        for r in q.all("door_path"):
            if r["visitor"] != 6:
                continue
            knock = q.read("404Door", r["t"], 1.63)
            blocks = abs(knock[:(q.hz//100)*163]).reshape(163, -1).max(axis=1)
            peaks = signal.find_peaks(blocks, distance=24, height=blocks.max()*.38)[0]
            require(len(peaks)==3 and np.allclose(np.diff(peaks), [39,70], atol=4),
                    "patrol cadence", ticks=peaks.tolist())
        quiet("404BehindDoor", times[0]["t"]+.15, times[1]["t"]-times[0]["t"]-.67, "silent patrol")
        require(len(hits("guard_scratch"))==len(hits("guard_lamp"))==1, "impostor gestures")
    elif q.name == "holds":
        active, canceled, done = {}, Counter(), Counter()
        for row in q.all("hold_audio"):
            stage, identity, key, _ = json.loads(row["id"])
            if stage=="start":
                active[identity] = (key, row["t"])
                continue
            key, at = active.pop(identity)
            counts = sum(abs(t-at)<.06 for t in hits(key))
            require(counts==1, "one start "+key, event_id=identity)
            if stage == "cancel":
                cue, = (r for r in q.all("impact") if r["key"]==key and abs(at-r["t"])<.06)
                raw = wave(Path(cue["path"]).name, q.hz)
                onset = window(q, cue["bus"], raw[:round(.16*q.hz)], cue["t"], .085)
                # Look specifically for what would have followed if the hold
                # had kept playing, even when a clock tick covers the release.
                after = row["t"]+.068
                offset = round((after-onset["at"])*q.hz)
                segment = raw[offset:offset+round(q.hz*.133)]
                tail = window(q, cue["bus"], segment, after, .032)
                require(onset["confirmed"] and not tail["confirmed"] and tail["bus_r"]<.15,
                        "cancel PCM "+key, event_id=identity, onset=onset["output_r"],
                        continuation=tail["output_r"], stem_after=tail["bus_r"])
            (done if stage=="finish" else canceled)[key] += 1
        require(not active and len(done)==5 and len(canceled)==5 and set(done.values())=={1},
                "all holds have separate cancel and completion", completed=done, canceled=canceled)
    else:
        raise ValueError("Unknown measurement "+q.name)
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folders", type=Path, nargs="+")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    if args.out.resolve().is_relative_to(HERE.parents[2]):
        parser.error("Keep evidence outside the checkout")
    tests = {p.parent.name+"/"+p.name: verify(p) for p in args.folders}
    args.out.write_text(json.dumps(tests, indent=2, ensure_ascii=False)+"\n", encoding="utf8")
    issues = [(k, x) for k, v in tests.items() for x in v if not x["passed"]]
    print("Boundary measurements", sum(map(len, tests.values())), "failures", len(issues))
    for case, issue in issues:
        print(case, issue)
    if issues:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
