"""Offline production only. Submit selected game dialogue to MiniMax's mainland T2A endpoint.

Requires an interactive console. Existing WAVs are never replaced. The key is
read without echo and never put in an argument, an environment variable or a file.
"""
import argparse
import getpass
import http.client
import io
import json
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from legacy_paths import BANK, stage
import re
import ssl
import time
import wave

LINES = json.loads((BANK/"rules/dialogue.json").read_text(encoding="utf-8"))
MODELS = ("speech-2.8-hd","speech-2.8-turbo","speech-2.6-hd")
HOST = "api.minimax.cn"
VOICES = {
    "tenant": "male-qn-daxuesheng-jingpin",
    "landlady": "Chinese (Mandarin)_Kind-hearted_Antie",
    "tv": "Chinese (Mandarin)_Crisp_Girl",
    "mirror": "male-qn-qingse-jingpin",
    "bed": "Chinese (Mandarin)_Unrestrained_Young_Man",
    "elder": "Chinese (Mandarin)_Humorous_Elder",
    "altar": "male-qn-badao",
    "guard": "Chinese (Mandarin)_Reliable_Executive",
    "aunt": "Chinese (Mandarin)_Kind-hearted_Elder",
}
# Direct each performance separately. The landlord becomes sharper on inspection.
READS = {
    "rent": ("calm",1.02), "offer": ("happy",1.04), "promise": ("calm",1.04),
    "vip": ("surprised",1.03), "green": ("calm",1.06), "flyers": ("fluent",1.06),
    "report": ("calm",1.06), "realize": ("surprised",1.0),
    "welcome": ("happy",1.03), "shy": ("sad",1.0), "noodles": ("calm",1.02),
    "gift": ("calm",1.), "debt": ("happy",1.03), "nuts": ("happy",1.01),
    "restored": ("happy",.97), "rounds": ("calm",.98), "bargain": ("happy",1.02),
    "bill": ("angry",1.07), "hide_it": ("fearful",1.08), "now": ("surprised",1.1),
    "deposit": ("happy",.95), "relief": ("happy",1.),
}


def payload(key, model):
    actor, words = LINES[key]
    emotion,speed = READS[key]
    return {"model":model, "stream":False, "text":words,
            "voice_setting":{"voice_id":VOICES[actor],"speed":speed,
                             "vol":1.0,"pitch":0,"emotion":emotion},
            "audio_setting":{"sample_rate":32000,"format":"wav","channel":1}}


def synthesize(token, request):
    # Direct TLS. Never follow redirects with credentials or persist raw responses.
    link = http.client.HTTPSConnection(HOST, timeout=55, context=ssl.create_default_context())
    try:
        link.request("POST","/v1/t2a_v2",json.dumps(request,ensure_ascii=False).encode(),
                     {"Authorization":"Bearer "+token,"Content-Type":"application/json"})
        reply = link.getresponse()
        raw = reply.read(8_000_000)
        print("HTTP",reply.status,flush=True)
    finally:
        link.close()
    doc = json.loads(raw)
    base = doc.get("base_resp",{})
    code = base.get("status_code")
    if reply.status!=200 or code!=0:
        msg = str(base.get("status_msg","")).replace(token,"[redacted]")
        msg = re.sub(r"[A-Za-z0-9_.-]{14,}","[redacted]",msg)
        raise SystemExit(f"MiniMax status {code}: {msg[:140]}")
    audio = bytes.fromhex(doc["data"]["audio"])
    with wave.open(io.BytesIO(audio)) as source:
        if source.getparams()[:3] != (1,2,32000) or source.getnframes()<6400:
            raise SystemExit("Expected a complete mono 32kHz PCM16 WAV")
        print(f"{source.getnframes()/32000:.3f}s",flush=True)
    return audio


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output",required=True,type=Path)
    parser.add_argument("--model",choices=MODELS,default=MODELS[0])
    parser.add_argument("lines",nargs="+",choices=[*LINES,"all"])
    parser.add_argument("--interactive",action="store_true",
                        help="Accept further line IDs at the prompt. Empty input exits.")
    args = parser.parse_args()
    if not sys.stdin.isatty():
        raise SystemExit("Use a local interactive terminal with echo disabled for key entry.")
    args.output = stage(args.output)
    token = getpass.getpass("MiniMax key (hidden): ").strip()
    if not token.isascii() or not token.isprintable() or len(token)<15:
        raise SystemExit("Missing or malformed key")
    selected = args.lines
    while selected:
        for key in dict.fromkeys(LINES if "all" in selected else selected):
            if key not in LINES:
                raise SystemExit("Unknown line")
            target = args.output / (LINES[key][0]+"-"+key+".wav")
            if target.exists():
                continue
            print("Take",key,args.model,flush=True)
            audio = synthesize(token,payload(key,args.model))
            with target.open("xb") as fp:
                fp.write(audio)
            time.sleep(.55)
        if not args.interactive:
            break
        selected = input("Next line IDs, all, or Enter to finish: ").strip().split()


if __name__ == "__main__":
    try:
        main()
    except (OSError,http.client.HTTPException,ValueError,KeyError,EOFError,wave.Error) as exc:
        # Never print response bodies or local credentials, even on gateway errors.
        raise SystemExit("No output for this take: "+type(exc).__name__) from None
