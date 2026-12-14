"""Optional production console. Never imported or included in the game.

Only named takes from the director's ledger may be sent. The session ledger
reserves two units per Unicode character *before* I/O, even for a lost reply.
Keep using the same session directory when resuming. A retake changes 'take'.
"""
import argparse
import getpass
import hashlib
import http.client
import io
import json
import os
from pathlib import Path
import re
import ssl
import sys
import time
import warnings
import wave

MODEL = "speech-2.8-hd"
DEFAULT_LIMIT = 18000
SOURCE = Path(__file__).resolve().parent
HOST = "api.minimax.cn"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def load_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def script(auditions=None):
    cast = load_json(SOURCE / "cast.json")
    lines = load_json(SOURCE / "takes.json")
    if auditions and auditions.is_file():
        trials = load_json(auditions)
        for key, entry in trials.items():
            if not key.startswith("aud_") or key in lines:
                raise ValueError("Invalid audition ID")
            lines[key] = entry
    requests = {}
    for key, row in lines.items():
        if not re.fullmatch(r"[a-z][a-z0-9_]+", key):
            raise ValueError("Invalid cue")
        actor = row["actor"]
        style = cast[actor]
        if style["model"] != MODEL or not style["speed"][0] <= row["speed"] <= style["speed"][1]:
            raise ValueError("Invalid direction for " + key)
        text = row["read"]
        # Only documented, non-musical Speech 2.8 interjections and short
        # pauses. Author directions and bracketed action text are never read.
        prompt = row.get("performance", text)
        bare = re.sub(r"<#0\.\d{1,2}#>|\((breath|inhale|exhale|pant|sighs|sniffs|chuckle|coughs|clear-throat|gasps|groans)\)", "", prompt)
        if bare != text or len(prompt) > 140:
            raise ValueError("Unexpected prompt " + key)
        if (not text and not row.get("gesture")) or len(text) > 80 or re.search(r"[（()）【】<>]", text):
            raise ValueError("Check spoken text " + key)
        payload = {"model": MODEL, "stream": False, "text": prompt,
                   "voice_setting": {"voice_id": style["voice_id"], "speed": row["speed"],
                                     "vol": 1, "pitch": style["pitch"][0], "emotion": row["emotion"]},
                   "audio_setting": {"sample_rate": 32000, "format": "wav", "channel": 1}}
        if row["emotion"] == "auto":
            payload["voice_setting"].pop("emotion")
        if key.startswith("aud_"):
            payload["voice_setting"]["voice_id"] = row["voice_id"]
            payload["voice_setting"]["pitch"] = row.get("pitch", 0)
        version = json.dumps([payload, actor, row.get("take", 1)], ensure_ascii=False, sort_keys=True)
        requests[key] = (actor, payload, digest(version.encode()))
    return requests


def request(key, data):
    conn = http.client.HTTPSConnection(HOST, timeout=60, context=ssl.create_default_context())
    try:
        conn.request("POST", "/v1/t2a_v2", json.dumps(data, ensure_ascii=False).encode(),
                     {"Authorization": "Bearer " + key, "Content-Type": "application/json"})
        reply = conn.getresponse()
        status = reply.status
        raw = reply.read(8000000)
    finally:
        conn.close()
    print("HTTP", status, end=" ", flush=True)
    doc = json.loads(raw)
    code = doc.get("base_resp", {}).get("status_code")
    if status != 200 or code != 0:
        message = str(doc.get("base_resp", {}).get("status_msg", "")).replace(key, "***")
        safe = re.sub(r"[A-Za-z0-9_.@-]{12,}", "[…]", message)
        print("MiniMax", code if isinstance(code, int) else "error", safe[:90])
        return None
    audio = bytes.fromhex(doc["data"]["audio"])
    units = int(doc.get("extra_info", {}).get("usage_characters", 0))
    with wave.open(io.BytesIO(audio)) as source:
        if source.getparams()[:3] != (1, 2, 32000) or source.getnframes() < 4800:
            raise ValueError("Unexpected output")
        duration = round(source.getnframes() / 32000, 3)
        if len(source.readframes(source.getnframes())) != 2 * source.getnframes():
            raise ValueError("Truncated WAV")
    return audio, duration, units


def store(log, event):
    with log.open("a", encoding="utf8") as fp:
        fp.write(json.dumps(event, ensure_ascii=False) + "\n")
        fp.flush()
        os.fsync(fp.fileno())


def record(output, secret, limit):
    log = output / "ledger.jsonl"
    used = sum(json.loads(s)["reserved"] for s in log.read_text(encoding="utf8").splitlines()) if log.exists() else 0
    while True:
        line = input("Reserved %s/%s | take ids or Enter to close > " % (used, limit))
        if not line:
            return
        batch = list(dict.fromkeys(line.split()))
        shots = script(output/"auditions.json")
        if not set(batch).issubset(shots):
            print("Unknown cue IDs")
            continue
        for cue in batch:
            actor, payload, sha = shots[cue]
            fp = output / f"{actor}-{cue}-{sha[:16]}.wav"
            if fp.exists():
                continue
            reserve = 2 * len(payload["text"])
            if used + reserve > limit:
                raise SystemExit("Session budget reached")
            store(log, {"reserved": reserve, "cue": cue, "digest": sha})
            used += reserve
            print(cue, actor, reserve, flush=True)
            try:
                result = request(secret, payload)
            except (OSError, ValueError, http.client.HTTPException, wave.Error, KeyError) as error:
                print("Request stopped:", type(error).__name__)
                break
            if result is None:
                break
            data, length, units = result
            extra = max(0, units-reserve)
            store(log, {"cue": cue, "digest": sha, "reserved": extra, "reported": units,
                        "seconds": length, "sha256": digest(data), "file": fp.name})
            used += extra
            with fp.open("xb") as wav:
                wav.write(data)
            print(length, "sec, reported", units, "reserved total", used, flush=True)
            if extra:
                raise SystemExit("Provider count exceeded the estimate. Review billing before proceeding.")
            time.sleep(1.15)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--session", type=Path, required=True)
    parser.add_argument("--record", action="store_true", help="Actually submit named takes")
    parser.add_argument("--limit", type=int, default=DEFAULT_LIMIT, help="Session character budget including retries")
    args = parser.parse_args()
    if args.limit <= 0:
        parser.error("Specify a positive character limit")
    requests = script()
    print(len(requests), "cues", 2*sum(len(r[1]["text"]) for r in requests.values()), "units before auditions")
    if not args.record:
        return
    folder = args.session.resolve()
    if not args.session.is_absolute() or folder.is_relative_to(SOURCE.parents[2]):
        raise SystemExit("Use an absolute external production folder")
    if not sys.stdin.isatty():
        raise SystemExit("Interactive terminal required")
    folder.mkdir(parents=True, exist_ok=True)
    warnings.simplefilter("error", getpass.GetPassWarning)
    secret = os.environ.get("MINIMAX_API_KEY", "").strip() or getpass.getpass("MiniMax key (hidden): ").strip()
    if not secret.isascii() or not secret.isprintable() or len(secret) < 15:
        raise SystemExit("Invalid credential format")
    with (folder / "active.lock").open("x") as handle:
        try:
            record(folder, secret, args.limit)
        finally:
            handle.close()
            (folder / "active.lock").unlink()


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, EOFError, getpass.GetPassWarning):
        raise SystemExit("Session closed") from None
