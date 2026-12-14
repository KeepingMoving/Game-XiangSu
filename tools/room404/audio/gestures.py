"""Use only the selected nonverbal actor sessions. Never calls a provider."""
import json
import wave
import numpy as np
from scipy import signal
from acoustics import band, peak
from record import digest, script


def specs(dry):
    shots = script()
    log = {entry["digest"]: entry for entry in
           map(json.loads, (dry/"ledger.jsonl").read_text(encoding="utf8").splitlines()) if "file" in entry}

    def generate(s):
        use = {"bed_cough": ["coughs", "coughs2", "coughs3", "clearthroat2"],
               "ready_yawn": ["sighs", "sighs2", "sighs3"],
               "gasp": ["gasps", "breath2", "breath3"]}[s.name][s.index]
        actor, _, sha = shots["fx_"+use]
        path = dry/(actor+"-fx_"+use+"-"+sha[:16]+".wav")
        if digest(path.read_bytes()) != log[sha]["sha256"]:
            raise ValueError("Unexpected nonverbal source "+use)
        with wave.open(str(path)) as audio:
            assert audio.getparams()[:3] == (1, 2, 32000)
            x = np.frombuffer(audio.readframes(audio.getnframes()), dtype="<i2")/32768
        region = np.flatnonzero(abs(x)>.008*peak(x))
        x = x[max(0,region[0]-1344):region[-1]+2380]
        x = band(signal.resample_poly(x, 3, 2), 78, 10700)
        if s.name == "bed_cough":
            s.body(.052, "oak", .126, .71, 1.6)
            s.wash(.039, .136, .21, 433, 2867, .014, .052, 26, .68)
            s.wash(.169, .231, .109, 239, 1967, .035, .181)
            s.layer(.017, x, .67/peak(x))
            s.room(.22, .53)
        elif s.name == "ready_yawn":
            s.wash(.003, .213, .126, 439, 2040, .095, .064, 61, .35)
            s.layer(.108, x, .58/peak(x))
            s.wash(.46, .497, .141, 258, 1327, .111, .232, 45, .32)
        else:
            s.layer(.014, x, .58/peak(x))
            s.wash(.031, .382, .133, 568, 2537, .043, .221, 33, .29)
        return s.finish(-5.3, 1.24)

    return {"bed_cough": (.79, 4, generate, "bed", "孙建国轻咳", -1.),
            "ready_yawn": (1.03, 3, generate, "near", "主角困倦叹气", -3.),
            "gasp": (.77, 3, generate, "near", "主角倒吸一口气", -5.)}
