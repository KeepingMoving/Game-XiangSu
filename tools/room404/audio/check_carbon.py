"""Verify the story cast, local masters, physical effects and loop boundaries.

Run offline after import. Does not call a voice service or modify media.
"""
import json
from pathlib import Path
import subprocess
import sys
import wave

import imageio_ffmpeg
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import carbon
import carbon_foley
from master import check_wav


def require(value, item):
    if not value:
        raise ValueError(item)


def check_cast():
    plan = carbon.load_json(carbon.SOURCE)
    cast = plan["cast"]
    book = carbon.load_json(carbon.INDEX)
    masters = carbon.load_json(HERE / "carbon_masters.json")
    require(plan["lines"] == book["lines"], "mismatched dialogue sheets")
    require(len({role["voice_id"] for role in cast.values()}) == len(cast) == 26, "role colors")
    audible = {i for lines in book["lines"].values() for ids in lines.values() for i in ids}
    require(audible == set(masters) == set(book["voices"]), "dangling subtitle or master")
    require(len(masters) == len(plan["takes"]) >= 280, "delivery count")
    cries = ["我好饿……", "我好饿……我好饿……", "还没好吗？水都凉了……", "我好饿……你听见没有？"]
    variants = [book["lines"]["tv"][line][0] for line in cries]
    require(len({masters[k]["source"] for k in variants}) == len(cries), "four distinct hunger takes")
    for line in cries + ["真烫……谢谢。最后十秒，我替你看。", "你这刘海，左长右短。别回头。",
                          "谁让你按的？我还没吃呢！", "那我……吃你吧。", "你请我吃了碗面。这回，换我请你看大结局。",
                          "到！面钱付过了，大结局也看完了！"]:
        take, = book["lines"]["tv"][line]
        require(masters[take]["actor"] == "tv", line)
    require("cc_meal" not in masters and not any("给她一碗热面" in line
            for line in book["lines"]["station"]), "no spoken instruction on the second channel")
    for role, profile in cast.items():
        require(role == profile["actor_id"] and profile["model"] == plan["model"], role)
        require(masters[profile["reference"]]["actor"] == role, role)
        require(all(profile[k] for k in ("source", "age", "accent", "direction", "pronunciation", "post")), role)
    files = set()
    for row, uid, _ in carbon.script():
        k, actor = row["id"], row["actor"]
        ref = masters[k]
        style = cast[actor]
        require(uid == ref["source"] and actor == ref["actor"], k)
        require(style["speed_range"][0] <= row["speed"] <= style["speed_range"][1], k)
        require(style["pitch_range"] == [style["pitch"]]*2 and row["emotion"] in style["emotions"], k)
        path = carbon.DEST / f"{actor}-{k}.wav"
        files.add(path)
        data = check_wav(path)
        for field in ("sha256", "seconds"):
            require(data[field] == ref[field], path)
        require(book["voices"][k] == [actor, data["seconds"]], k)
        require(data["peak_4x_db"] <= -2. and -20. < data["mono_lufs"] < -15., data)
        require("compress/mode=0" in Path(str(path)+".import").read_text("utf8"), path)
    require(files == set(carbon.DEST.glob("*.wav")), "unindexed take")
    print("CARBON", len(cast), "roles", len(files), "masters", round(sum(m["seconds"] for m in masters.values()), 3), "s")


def check_atmosphere():
    field = carbon.load_json(carbon.ROOT/"data/foley.json")
    bank = carbon.ROOT/"room404/audio"
    effects = 0
    loops = set()
    for name, (seconds, count, _, _, _, _) in carbon_foley.specs().items():
        require(field[name]["count"] == count, name)
        for idx in range(1, count+1):
            wav = bank/"field"/f"{name}_{idx:02}.wav"
            with wave.open(str(wav), "rb") as src:
                require(src.getsampwidth() == 2, wav)
                require(abs(src.getnframes()/src.getframerate()-seconds) < .002, wav)
                peak = np.max(np.abs(np.frombuffer(src.readframes(src.getnframes()), dtype="<i2").astype(float)))
                require(200 < peak < 32767, wav)
            require("compress/mode=0" in Path(str(wav)+".import").read_text("utf8"), wav)
            effects += 1
    for name, record in field.items():
        if not record["loop"]:
            continue
        for idx in range(1, record["count"]+1):
            path = bank/"air"/f"{name}_{idx:02}.ogg"
            loops.add(path)
            require("loop=true" in Path(str(path)+".import").read_text("utf8"), path)
            result = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-loglevel", "error", "-i", str(path),
                                     "-ac", "2", "-f", "f32le", "pipe:1"], check=True, stdout=subprocess.PIPE)
            x = np.frombuffer(result.stdout, dtype="<f4").reshape(-1, 2)
            require(len(x) > 24000 and 1.e-4 < np.abs(x).max() < 1., path)
            # Compare the joined edge with the strongest natural transients on each channel.
            jump = np.abs(x[0]-x[-1])
            ordinary = np.quantile(np.abs(np.diff(x, axis=0)), .999, axis=0)
            require(np.all(jump <= ordinary), (name, jump, ordinary))
    require(loops == set((bank/"air").glob("*.ogg")), "untracked loops")
    print("FOLEY", effects, "variants", len(loops), "decoded room loops")


if __name__ == "__main__":
    check_atmosphere()
    check_cast()
