"""Physical events peculiar to the new lease, plus compressed room-tone loops.

Render WAV with render.py carbon. Run this file to encode only the named
nonmusical ambience loops from the local field bank. No media downloads.
"""
import json
import math
from pathlib import Path
import subprocess
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from acoustics import SR, TAU, ticks, band


def street(s):
    # The changing pitch of an emergency vehicle heard a few blocks over.
    # A quiet, asymmetric sweep behind wind, engine noise and a torn loudhailer.
    s.wash(0., 5.7, .25, 80, 478, .24, .54, 1.2, .64)
    s.wash(0., 4.7, .09, 1300, 3260, .12, 1.14, 3., .31)
    s.wash(.19, 4.71, .23, 183, 278, .17, 2.23)
    t = np.arange(ticks(4.95)) / SR
    freq = 606. + 226.*np.sin(1.62*t-.68) - 48.5*np.tanh(t-2.)
    phase = TAU*np.cumsum(freq) / SR
    envelope = np.exp(-((t-1.07)/1.83)**2)*np.minimum(1., t*3.)
    s.layer(.04, envelope*(np.sin(phase) + .063*np.sin(phase*2)), .16)
    for at in [.28, 3.31, 5.39]:
        s.hit(at, "bakelite", .18, .84, .86)
        s.wash(at, .109, .19, 540, 6500, .004, .088)
    s.room(.39, 4.31, .28)
    return s.finish(-11.)


def insert(s):
    if s.name == "stitch":
        s.rub(.01, .49, .49, (610, 3460), 84)
        s.squeal(.06, .398, 1414, .18, 2463, rough=64)
        s.hit(.463, "card", .19, 1.74, .72)
        s.hit(.479, "plastic", .32, 1.52, .61)
        s.rub(.52, .16, .32, (310, 1350), 113)
    if s.name == "carbon_drag":
        s.rub(.009, .73, .31, (1250, 4260), 155)
        s.rub(.14, .27, .56, (215, 1011), 78)
        s.rub(.38, .353, .73, (450, 2700), 92)
        s.hit(.75, "card", .24, 1.4, .53)
    if s.name == "pencil_piece":
        for at, gain in [(.03, .7), (.175, .52), (.267, .345), (.323, .18)]:
            s.hit(at*s.u(), "stick", gain, 1.38, .72)
            s.body(at, "concrete", .14*gain)
        s.rub(.35, .48, .19, (390, 2020), 39)
    if s.name == "inner_knock":
        s.hit(.012, "panel", .85, .98, 1.19, 1.06)
        s.hit(.013, "knuckle", .93, 1.08, 1.)
        s.body(.041, "chest", .61)
        s.hit(.113, "chain", .15)
    if s.name == "enamel_tap":
        s.hit(.015, "ceramic", .66, 1.46, 1.31)
        s.body(.017, "iron", .97, 1.23, 1.2)
        s.hit(.029, "stick", .39)
        s.body(.022, "wood", .15, 1.2, .4)
    if s.name == "pipe_return":
        s.body(.011, "iron", 1.1, .72, 1.89)
        s.hit(.013, "concrete", .84, 1.3, .68)
        s.body(.059, "ceramic", .32, .91, .82)
        s.x = band(s.x, 83., 1990.)
        s.room(.34, 1.47, .14)
    if s.name == "reel_drag":
        s.hit(.009, "bakelite", .39)
        s.rub(.038, .805, .41, (513, 1905), 44)
        s.squeal(.166, .58, 1598, .29, 370, 31, .053)
        s.hit(.801, "plastic", .28)
    s.room(.14)
    return s.finish(-5.8)


def specs():
    return {"street_air": (5.96, 1, street, "outside", "开场巷外风声与远处警笛", -3.),
            "stitch": (.73, 3, insert, "near", "棉线穿过衣扣", -8.),
            "carbon_drag": (.85, 3, insert, "table", "蓝色复写纸挪行", -4.),
            "pencil_piece": (.9, 2, insert, "coat", "短铅芯触地", -5.),
            "enamel_tap": (.591, 4, insert, "table", "搪瓷杯沿轻击", -3.),
            "pipe_return": (1.04, 4, insert, "ceiling", "楼板内管道传回敲击", -1.),
            "inner_knock": (.91, 2, insert, "door", "最后一声拍门来自屋内", -.7),
            "reel_drag": (.978, 2, insert, "radio", "旧快讯磁带打滑", -3.)}


def loops():
    import imageio_ffmpeg
    import hashlib
    root = HERE.parents[2] / "room404-zaohua"
    bank = root / "room404/audio"
    dst = bank / "air"
    dst.mkdir(exist_ok=True)
    data = json.loads((root / "data/foley.json").read_text("utf8"))
    for key, row in data.items():
        if not row["loop"]:
            continue
        for j in range(row["count"]):
            slug = f"{key}_{j+1:02}"
            path = dst / (slug + ".ogg")
            original = bank / "field" / (slug + ".wav")
            # Stable stream serial independent of local paths.
            serial = int(hashlib.sha256(slug.encode()).hexdigest()[:6], 16)
            subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-loglevel", "error", "-nostdin",
                            "-i", str(original), "-map_metadata", "-1", "-acodec", "libvorbis",
                            "-q:a", "5", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                            "-serial_offset", str(serial), str(path)], check=True)
            imp = Path(str(path)+".import")
            if imp.is_file():
                imp.write_bytes(imp.read_bytes().replace(b"loop=false", b"loop=true"))
            print(slug, path.stat().st_size)


if __name__ == "__main__":
    loops()
