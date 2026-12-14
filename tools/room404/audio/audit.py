"""Publish a portable audio inventory and check the delivery, offline.

Optional inputs add the director's 10 CSVs, local take hashes, and independent
measurements from inspect_output.py. This tool never calls a speech service.
"""
import argparse
from collections import Counter, defaultdict
import csv
import hashlib
import json
from pathlib import Path
import re
import struct
import subprocess
import sys
import warnings

import imageio_ffmpeg
import numpy as np
from scipy import signal
from scipy.io import wavfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from kit_index import crosswalk
from record import load_json, script

REPO = HERE.parents[2]
ROOT = REPO/"room404-zaohua"
BANK = ROOT/"room404/audio"
MUSIC = {"night": "萨蒂 · 第一号吉姆诺佩迪 · 菜单/交房",
         "audit": "格里格 · 山魔王的宫殿 · 查房",
         "betrayal": "格里格 · 山魔王的宫殿 · 倒戈",
         "dawn": "格里格 · 晨景 · 清晨/结局 01–04"}
TRIGGERS = {"offer": "交房·押金", "promise": "交房·一个活人", "vip": "电视异常",
            "shy": "林晓雪", "noodles": "镜中周明", "gift": "床底孙建国", "nuts": "陈大爷·核桃",
            "restored": "关二爷恢复", "bargain": "王阿姨敲门", "now": "合同三印解除",
            "deposit": "违约/倒戈"}
ROOT_TEST = "tests/audio/contracts.tscn"
SPEECH = "MiniMax 系统音色 · 经项目方授权随游戏分发"
GESTURES = {"gasp": "tenant", "ready_yawn": "tenant", "bed_cough": "bed"}


def ensure(value, reason):
    if not value:
        raise ValueError(reason)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def save(folder, name, items):
    if not folder:
        return
    with (folder/(name+".csv")).open("w", newline="", encoding="utf-8-sig") as f:
        sink = csv.DictWriter(f, list(items[0]))
        sink.writeheader()
        sink.writerows(items)


def db(amplitude):
    return round(20.*np.log10(max(1.e-8, float(amplitude))), 3)


def decode(path, kind):
    if kind == "music":
        header = path.read_bytes()[:96]
        pos = header.index(b"\x01vorbis")+11
        channels, hz = struct.unpack_from("<BI", header, pos)
        ensure(channels == 2 and hz >= 32000, path)
        raw = subprocess.check_output([imageio_ffmpeg.get_ffmpeg_exe(), "-nostdin", "-v", "error",
                                       "-xerror", "-i", str(path), "-f", "f32le", "pipe:1"])
        x = np.frombuffer(raw, "<f4").reshape((-1, 2))
    else:
        with warnings.catch_warnings():
            # Old FFmpeg masters include an optional LIST/INFO chunk.
            warnings.filterwarnings("ignore", "Chunk \\(non-data\\) not understood", wavfile.WavFileWarning)
            hz, pcm = wavfile.read(path)
        channels = 2 if kind == "field" and path.stem.startswith("room_hum_") else 1
        ensure(pcm.ndim == channels and pcm.dtype == np.int16, path)
        if channels == 2:
            ensure(pcm.shape[1] == 2 and not np.array_equal(pcm[:, 0], pcm[:, 1]), path)
        ensure(hz in {"voice": [32000], "legacy": [24000, 32000], "field": [48000]}[kind], path)
        x = pcm.astype(np.float32)/32768.
    top = abs(x).max()
    ensure(np.isfinite(x).all() and .001 < top < 1. and len(x) > .015*hz, path)
    rms = float(np.sqrt(np.mean(x*x)))
    # Keep filter context on both sides of every block to avoid inventing
    # inter-sample overshoots at the boundaries of the analysis windows.
    high = 0.
    for i in range(0, len(x), hz*3):
        lo, hi = max(0, i-64), min(len(x), i+hz*3)
        over = signal.resample_poly(x[lo:hi+64], 4, 1, axis=0)
        high = max(high, abs(over[4*(i-lo):4*(hi-lo)]).max())
    ensure(rms > .0001 and high < 1., "clipped or silent " + path.name)
    active = np.flatnonzero(abs(x).reshape((len(x), -1)).max(axis=1) >= top*.018)
    return dict(rate=hz, channels=channels, seconds=round(len(x)/hz, 6),
                rms_db=db(rms), peak_db=db(top), peak_4x_db=db(high),
                lead_ms=round(1000*active[0]/hz, 1), tail_ms=round(1000*(len(x)-active[-1]-1)/hz, 1),
                seam_db=db(abs(x[0]-x[-1]).max()), sha256=sha(path),
                pcm_sha256=hashlib.sha256(x.tobytes()).hexdigest())


def imported(path, kind, ids):
    text = Path(str(path)+".import").read_text(encoding="utf8")
    source = "res://"+path.relative_to(ROOT).as_posix()
    ensure('source_file="'+source+'"' in text, source)
    uid, = re.findall(r'^uid="(uid://\w+)"', text, re.MULTILINE)
    ensure(uid not in ids, "duplicate UID "+source)
    ids.add(uid)
    if kind == "music":
        ensure('type="AudioStreamOggVorbis"' in text, source)
        return "Vorbis"
    mode = "0" if kind == "voice" else "2"
    for param in ['type="AudioStreamWAV"', "compress/mode="+mode, "force/8_bit=false",
                  "edit/loop_mode=0", "edit/normalize=false", "edit/trim=false", "force/max_rate=false"]:
        ensure(param in text.splitlines(), "import "+param+" "+source)
    return "PCM16" if mode == "0" else "QOA"


def checks(proofs):
    voices, impacts = defaultdict(list), defaultdict(list)
    for path in proofs:
        for case, route in load_json(path).items():
            ensure(route["true_peak"] is not None and route["true_peak"] <= -1., "true peak "+case)
            label = path.stem+"/"+case
            for cue in route["voices"]:
                if cue["supported"]:
                    voices[cue["key"]].append((min(cue["edges"])*cue["master_r"],
                                                label+" @%.3fs"%cue["time"], cue["actor"], cue["bus"]))
            for key in route["impacts"]:
                impacts[key].append(label)
    return voices, impacts


def profiles(cast, lines, masters, takes, session):
    ensure(set(lines) == set(masters), "different master/binding IDs")
    requests = script()
    ledger = {}
    if session:
        log = (session/"ledger.jsonl").read_text(encoding="utf8")
        ledger = {x["digest"]: x for x in map(json.loads, log.splitlines()) if "file" in x}
        for key, (actor, _, fingerprint) in requests.items():
            item = ledger[fingerprint]
            ensure(sha(session/item["file"]) == item["sha256"], key)
            if key in masters:
                ensure(masters[key]["source_sha256"] == item["sha256"], "unselected "+key)
    owners = {}
    for actor, meta in cast.items():
        ensure(meta["actor_id"] == actor and meta["model"] == "speech-2.8-hd", actor)
        owner = meta.get("representative", actor)
        ensure(owners.setdefault(meta["voice_id"], owner) == owner, "shared voice "+actor)
        ensure(cast[owner]["voice_id"] == meta["voice_id"], actor)
        ensure(len(set(meta["references"])) == 3, actor)
        for cue in meta["references"]:
            fingerprint = meta["reference_sha256"][cue]
            if cue in masters:
                ensure(masters[cue]["sha256"] == fingerprint, cue)
                ensure(masters[cue]["actor_id"] in [actor, owner], cue)
            else:
                ensure(takes[cue]["reference_only"] and takes[cue]["actor"] == owner, cue)
                if session:
                    ensure(fingerprint == ledger[requests[cue][2]]["sha256"], cue)
    for key, take in takes.items():
        if not (take.get("gesture") or take.get("reference_only")):
            ensure(lines[key][:2] == [take["actor"], take["caption"]], key)
        ensure(take["emotion"] in cast[take["actor"]]["emotions"], key)
    ensure(len(set((v[0], v[1]) for v in lines.values())) == len(lines), "duplicate cue")
    return len(owners)

def placement(key, actor):
    if key.startswith(("dv_rule_", "dv_news_")):
        return "电视/收音机", "格位切换或断电"
    if key.startswith("dv_tape_"):
        return "收音机", "换台/开灯/磁带结束"
    if key.startswith(("dv_out_", "dv_call_")):
        return ("近讲" if actor == "tenant" else "墙机"), "通话 94，挂机取消"
    if key.startswith("dv_"):
        return "电视", "格位切换或断电"
    if re.match(r"v\d\d_", key) or key == "bargain":
        return ("近讲" if actor == "tenant" else "门外"), "问答 84，换问/离开/来电取消"
    return "人物前景", "本地提醒/支援队列/过场独占，按场景释放"


def groups_from_output(folder, groups):
    if not folder:
        return {}
    found = {}
    for title in ("events", "wraps"):
        with (folder/(title+".csv")).open(encoding="utf8", newline="") as f:
            rows = {r["key"]: r for r in csv.DictReader(f)}
        expected = set(groups) if title=="events" else {k for k,g in groups.items() if g["loop"]}
        ensure(set(rows)==expected, "incomplete effect report: "+title)
        for key, row in rows.items():
            ensure(row["confirmed"]=="True" and row["sample"].startswith(key+"_"), key)
            if title=="events":
                found[key] = "组波形 {} @{}s · {}".format(row["case"], row["at"], row["sample"])
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--kit", type=Path)
    parser.add_argument("--session", type=Path)
    parser.add_argument("--proof", nargs="+", default=[], type=Path)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--foley-proof", type=Path, help="Directory from match_effects.py --strict")
    parser.add_argument("--require-voices", action="store_true")
    args = parser.parse_args()
    if args.out:
        ensure(not args.out.resolve().is_relative_to(REPO), "write the audit to a separate directory")
        args.out.mkdir(parents=True, exist_ok=True)
    cast = load_json(HERE/"cast.json")
    masters = load_json(HERE/"masters.json")
    takes = load_json(HERE/"takes.json")
    original = load_json(ROOT/"room404/rules/dialogue.json")
    more = load_json(ROOT/"data/recordings.json")
    ensure(not original.keys() & more.keys(), "two scripts for the same ID")
    lines = original | more
    owners = profiles(cast, lines, masters, takes, args.session)
    groups = load_json(ROOT/"data/foley.json")
    matches, impacts = checks(args.proof)
    effects = groups_from_output(args.foley_proof, groups)
    rows, ids, hashes, states = [], set(), set(), {}

    def add(path, kind, event, use, state, source, version, location, priority, *,
            actor="", line="", text="", reading="", loop=False, evidence="", voice_id=""):
        metrics = decode(path, kind)
        ensure(metrics["pcm_sha256"] not in hashes, "duplicated PCM "+path.name)
        hashes.add(metrics["pcm_sha256"])
        codec = imported(path, kind, ids)
        uri = "res://"+path.relative_to(ROOT).as_posix()
        states[event] = state
        rows.append(dict(event_id=event, line_id=line, variation=path.stem if kind=="field" else "",
                         actor_id=actor, voice_id=voice_id, text=text, reading=reading, trigger=use,
                         current_path=uri, target_path=uri, category=kind, origin_scope=source,
                         version=version, loop_at_runtime=loop, location=location, policy=priority,
                         subtitles=text, test=ROOT_TEST, status=state, evidence=evidence, import_codec=codec,
                         **metrics))
        return metrics

    missing = []
    for key, value in lines.items():
        actor, text = value[:2]
        master, take = masters[key], takes.get(key, {})
        ensure(actor == master["actor_id"], key)
        ensure(master.get("legacy") or take, "missing direction "+key)
        position, rule = placement(key, actor)
        state = "存档保留" if master.get("archive") else "应发声"
        proof = ""
        if matches[key]:
            _, label, who, bus = max(matches[key])
            ensure(all(match[2] == actor for match in matches[key]) and who == actor, key)
            ensure(not master.get("archive"), "obsolete dialogue played "+key)
            proof = "PCM "+label+" "+bus
        elif not master.get("archive"):
            missing.append(key)
        path = BANK/"voices"/(actor+"-"+key+".wav")
        stats = add(path, "voice", key, take.get("trigger", TRIGGERS.get(key, state)), state, SPEECH,
                    cast[actor]["model"]+" / "+cast[actor]["post"], position, rule, actor=actor, line=key,
                    text=text, reading=take.get("read", text), evidence=proof, voice_id=cast[actor]["voice_id"])
        ensure(stats["sha256"] == master["sha256"] and abs(master["seconds"]-stats["seconds"]) < .001, key)
        ensure(stats["peak_4x_db"] < -1., "speech overload "+key)
        if len(value) == 3:
            ensure(abs(stats["seconds"]-value[2]) < .001, key)
    for key, group in groups.items():
        for i in range(group["count"]):
            actor = GESTURES.get(key, "")
            note = "项目物理建模/合成" + (" + "+SPEECH if actor else "")
            evidence = effects.get(key, "组触发 "+impacts[key][0] if impacts.get(key) else "")
            where = {"hall_light": "楼道灯实际位置", "hall_dark": "楼道灯实际位置",
                     "bowl_drop": "402 门口", "mirror_turn": "合约右印", "seal_release": "合同三印/结局",
                     "ad_jam": "电视或查房走廊", "walnut_roll": "楼梯口红叉"}.get(key, group["at"])
            stats = add(BANK/"field"/f"{key}_{i+1:02}.wav", "field", key, group["use"], "应发声", note,
                        "render/48k + "+cast[actor]["model"] if actor else "render/48k",
                        where, "来访独占" if key.startswith("knock_") else
                        ("持续状态边沿" if group["loop"] else "动作作用域/轮换池"),
                        actor=actor, voice_id=cast[actor]["voice_id"] if actor else "",
                        loop=group["loop"], evidence=evidence)
            seconds = group["durations"][i] if "durations" in group else group["seconds"]
            ensure(abs(seconds-stats["seconds"]) < .001, key)
    for path in sorted((BANK/"fx").glob("*.wav")):
        event = path.stem
        add(path, "legacy", "fx/"+event, event, "兼容库", "原工程程序拟音", "legacy",
            "按事件", "轮换池", loop=event in ["hum", "crt"], evidence="组触发 "+impacts[event][0]
            if impacts.get(event) else "")
    for name, use in MUSIC.items():
        add(BANK/(name+".ogg"), "music", name, use, "应发声", "1888 公版谱·项目内渲染",
            "score_mix", "立体声", "按场景渐变/对白让位", loop=True)
    installed = {p.relative_to(ROOT).as_posix() for p in BANK.rglob("*") if p.suffix.lower() in (".wav", ".ogg")}
    ensure(installed == {r["current_path"][6:] for r in rows}, "unindexed asset")
    ensure(len(list(BANK.rglob("*.wav.import")))+len(list(BANK.rglob("*.ogg.import"))) == len(rows),
           "orphaned import")
    save(args.out, "inventory", rows)
    print("Assets", dict(Counter(r["category"] for r in rows)), "unique PCM", len(hashes),
          "cast", len(cast), "distinct voice IDs", owners, "original", len(original), "added", len(more))
    print("Groups", len(groups), "loops", sum(int(g["loop"]) for g in groups.values()),
          "retained", sum(1 for x in masters.values() if x.get("archive")))
    if args.kit:
        xref = list(crosswalk(args.kit, lines, states))
        save(args.out, "kit-index", xref)
        print("Reference rows", len(xref), dict(Counter(x["status"] for x in xref)))
    if args.proof or args.require_voices:
        print("Voices with full recording evidence", len({r["line_id"] for r in rows if r["line_id"] and r["evidence"]}),
              "unconfirmed", len(missing), missing)
    if args.require_voices:
        ensure(not missing, "missing voice output evidence")


if __name__ == "__main__":
    main()
