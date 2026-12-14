"""Rebuild only the legacy 0.2.1 vocal reactions, outside the current dialogue bank.
Run with Python, NumPy and SciPy. --check reads the committed mono PCM files.
"""
import argparse
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from legacy_paths import BANK, separate, stage
import wave
from zlib import crc32

import numpy as np
from scipy import signal

from foley import RATE, band, loudest, rms, time, verify, write

DEST = BANK / "audio" / "voices"

# Vocal tract length multiplier (in frequency), aspiration, glottal roughness.
CAST = {
    "tenant":   (1.00, .10, .015),
    "landlady": (1.12, .07, .032),
    "tv":       (1.20, .30, .021),
    "mirror":   (1.01, .15, .022),
    "bed":      (.90, .16, .053),
    "elder":    (.94, .11, .062),
    "guard":    (.93, .081, .018),
    "aunt":     (1.16, .082, .030),
    "altar":    (.84, .065, .031),
}

# Vowel trajectories through four vocal tract resonances. m and n damp upper
# resonances to approximate a closed mouth. An initial h is aspirated.
TRACT = {
    "a": (785, 1310, 2530, 3650),
    "e": (550, 1840, 2470, 3470),
    "i": (297, 2250, 3050, 3670),
    "o": (490, 890, 2480, 3430),
    "u": (325, 710, 2250, 3210),
    "v": (540, 1190, 2490, 3520),
    "m": (245, 1010, 2140, 3200),
    "n": (325, 1650, 2410, 3550),
}

# Each gesture gives onset and duration in ms, articulation, speech inflection
# (start / stress / release, Hz) and relative pressure. Pauses are intentional.
TAKES = {
    # The lease, the handover, one living tenant, the advertisement and exits.
    "rent": ("tenant", [
        (0, 395, "hai", 158, 132, 90, .87),
        (464, 142, "hm", 87, 94, 85, .38)]),
    "offer": ("landlady", [
        (0, 193, "ei", 180, 243, 271, .84),
        (168, 321, "iou", 285, 232, 158, 1),
        (692, 252, "hm", 163, 213, 172, .62),
        (1160, 185, "ha", 279, 242, 193, .75),
        (1338, 164, "ha", 264, 222, 163, .58),
        (1492, 225, "hv", 236, 187, 142, .37)]),
    "promise": ("landlady", [
        (0, 147, "en", 205, 171, 154, .62),
        (158, 174, "na", 167, 218, 250, .76),
        (371, 345, "hao", 252, 187, 129, 1)]),
    "vip": ("tv", [
        (0, 135, "i", 206, 257, 299, .75),
        (135, 222, "ia", 310, 382, 249, 1),
        (473, 116, "e", 264, 317, 320, .68),
        (586, 128, "e", 270, 316, 329, .62),
        (717, 416, "hei", 327, 258, 169, .72)]),
    "green": ("landlady", [
        (0, 132, "m", 155, 188, 210, .63),
        (117, 277, "hao", 221, 246, 173, .94)]),
    "flyers": ("landlady", [
        (0, 215, "ai", 212, 295, 208, 1),
        (245, 185, "ia", 235, 167, 148, .78)]),
    "report": ("landlady", [
        (0, 148, "hen", 226, 192, 161, .78),
        (178, 246, "na", 258, 217, 136, .99)]),
    "realize": ("tenant", [
        (0, 313, "vm", 97, 85, 174, .91),
        (698, 341, "ha", 135, 218, 247, .90)]),
    # Apartment responses. Keep these short so the player can move on.
    "welcome": ("landlady", [
        (0, 198, "hai", 155, 241, 272, .84),
        (187, 320, "ia", 201, 183, 131, .87)]),
    "shy": ("tv", [
        (0, 179, "ii", 272, 254, 210, .52),
        (177, 371, "ium", 191, 229, 152, .77)]),
    "noodles": ("mirror", [
        (0, 169, "mm", 102, 131, 121, .79),
        (204, 263, "en", 159, 145, 97, 1)]),
    "gift": ("bed", [
        (0, 232, "hei", 94, 138, 119, .78),
        (332, 304, "na", 129, 106, 69, .95)]),
    "nuts": ("elder", [
        (0, 221, "ai", 179, 218, 141, .9),
        (201, 308, "io", 173, 112, 82, .82),
        (581, 153, "he", 109, 96, 88, .49)]),
    "restored": ("altar", [
        (0, 377, "hm", 86, 113, 78, .91),
        (419, 223, "ho", 110, 89, 65, .76)]),
    "rounds": ("guard", [
        (0, 126, "hm", 114, 105, 92, .72),
        (181, 155, "an", 117, 128, 146, .90),
        (314, 273, "hao", 157, 122, 90, 1)]),
    "bargain": ("aunt", [
        (0, 273, "uei", 174, 270, 305, .92),
        (370, 190, "ai", 273, 263, 217, .8),
        (536, 197, "ia", 171, 238, 284, .76),
        (780, 415, "ma", 235, 214, 263, .86)]),
    "bill": ("landlady", [
        (0, 159, "hei", 212, 329, 278, 1),
        (221, 212, "ei", 272, 299, 223, .93),
        (408, 214, "ia", 204, 287, 183, .93),
        (733, 247, "ha", 283, 214, 144, 1)]),
    "hide_it": ("bed", [
        (0, 113, "ei", 111, 176, 160, .81),
        (107, 154, "ei", 172, 205, 136, .89),
        (296, 274, "ou", 141, 106, 88, .67)]),
    "now": ("elder", [
        (0, 146, "ho", 129, 176, 160, .83),
        (148, 254, "ia", 156, 199, 136, 1)]),
    "deposit": ("landlady", [
        (0, 167, "he", 209, 251, 185, .86),
        (155, 138, "he", 225, 187, 155, .67),
        (302, 128, "hv", 201, 174, 153, .48),
        (474, 246, "hm", 170, 158, 125, .65)]),
    "relief": ("tenant", [
        (0, 328, "hu", 142, 109, 80, .67),
        (493, 148, "ha", 157, 152, 106, .85),
        (673, 171, "ha", 139, 125, 102, .58)]),
}


def curve(t, values):
    return np.interp(t, np.linspace(0, 1, len(values)), values)


def utter(actor, rng, length, shape, onset, accent, tail, pressure):
    """Aperture pulse train plus turbulent air, filtered by moving formants."""
    scale, air, rough = CAST[actor]
    aspirate = shape.startswith("h")
    shape = shape.lstrip("h")
    t = time(length)
    u = t / length
    stress = np.interp(u, [0, .12, .4, .71, .95, 1],
                       [onset, onset * 1.013, accent, .58*accent + .42*tail, tail, tail*.97])
    jitter = curve(u, rng.normal(0, rough, 2 + int(length*105)))
    f0 = stress * (1 + jitter + .015*np.sin(33*t+rng.uniform(0,6)))
    phase = np.cumsum(f0)/RATE
    pulse = np.mod(phase, 1)
    wavefront = np.exp(-.5*((pulse-.38) / (.00029 * f0))**2)
    grain = 1 - rough*5*np.cos(np.pi*phase)
    source = grain * (wavefront - .000727*f0)
    source *= np.interp(u, [0, .36 if aspirate else .063, .69, 1], [0, 1, 1, .09])
    air_pressure = air + (1.8 if aspirate else .06)*np.exp(-((u-.16)/.164)**2) + .31*u**4
    source += rng.normal(0,.32,len(t)) * air_pressure * (1 + .34*wavefront)
    # Overlapping 32 ms windows allow continuous movement between vowels.
    f, at, spec = signal.stft(source, fs=RATE, nperseg=1024, noverlap=896)
    progress = np.clip((at / length-.10)/.77, 0, 1)
    nasal = curve(progress, [float(s in "mn") for s in shape])
    res = np.zeros_like(spec.real)
    for i, (width, level) in enumerate(((93,1.0), (129,.53), (157,.29), (218,.15))):
        center = scale*curve(progress,[TRACT[k][i] for k in shape])
        amp = level * (1 - (.86 if i else .17)*nasal)
        res += amp / (1 + ((f[:,None]-center)/(width+f0.mean()*.15))**2)
    spec *= (res+.018) / np.sqrt(1+(f[:,None]/2410)**2)
    y = signal.istft(spec, fs=RATE, nperseg=1024, noverlap=896)[1][:len(t)]
    envelope = np.interp(u,[0,.046,.24,.43,.73,.90,1],[0,.39,.96,1,.82,.49,0])
    amplitude = curve(u, rng.uniform(.86, 1.15, 2 + int(length*31)))
    voice = amplitude * y / max(rms(y), .001)
    if aspirate:
        voice += .24*band(rng.standard_normal(len(t)), 580, 4600)*np.exp(-((u-.113)/.19)**2)
    return pressure * envelope * voice


def echo(x, delay, strength):
    n = round(RATE * delay)
    x[n:] += strength * x[:-n].copy()


def render(key, actor, gestures):
    rng = np.random.default_rng(crc32(key.encode()))
    duration = max(g[0] + g[1] for g in gestures) / 1000 + .18
    x = np.zeros(round(RATE * duration))
    for start, ms, *args in gestures:
        segment = utter(actor, rng, ms/1000, *args)
        at = round(RATE*start/1000)
        x[at:at+len(segment)] += segment
    # A drawn breath just before a startled interjection or a chuckle.
    if key in ("realize", "offer", "bargain", "bill", "relief"):
        at = round(RATE * {"realize": .31, "offer": .91, "bargain": .24, "bill": .58, "relief": .29}[key])
        t = time(.245 if key=="realize" else .163)
        air = band(rng.standard_normal(len(t)), 760, 4100)
        x[at:at+len(t)] += .029 * air * np.sin(np.pi*t/t[-1])**2
    if actor == "tv":
        # Loose speaker cone, small pitch smear, one short tube reflection.
        tick = np.arange(len(x))
        x = np.tanh(x*.88) + .25*np.interp(tick*.965, tick, x)
        x = band(x, 410, 4750)
        echo(x,.068,.26)
        echo(x,.117,.12)
    elif actor in ("guard","aunt"):
        x = band(x, 177, 2250 if actor=="aunt" else 1400)
        echo(x,.031,.32)
        echo(x,.074,.19)
    elif actor in ("elder","altar"):
        x = .82*x + .20*band(x, 184, 1740)
        echo(x,.044,.29)
        echo(x,.093,.17)
    elif actor == "bed":
        x = band(x, 95, 1720)
        echo(x,.011,.21)
    elif actor == "mirror":
        echo(x,.022,.31)
        echo(x,.049,.18)
    if actor != "tenant":
        echo(x,.019,.115)
        echo(x,.038,-.082)
        tail = time(.153)
        room = band(rng.standard_normal(len(tail)), 284, 5620)*np.exp(-tail/.043)
        x += .14 * signal.fftconvolve(x,room/np.linalg.norm(room))[:len(x)]
    x = signal.sosfilt(signal.butter(2, 76, fs=RATE, btype="highpass", output="sos"),x)
    x[:128] *= np.linspace(0,1,128)
    x[-768:] *= np.linspace(1,0,768)
    x *= .18 / loudest(x)
    x = np.tanh(x*1.82)
    x *= 10 ** (-17 / 20) / loudest(x)
    return np.rint(x * 32767).astype("<i2")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--demo", type=Path, help="Optional isolated audition, outside the game bank")
    args = parser.parse_args()
    if args.output.resolve()==DEST.resolve():
        parser.error("Choose a separate legacy folder to avoid overwriting the dubbed dialogue.")
    if args.demo:
        args.demo = separate(args.demo)
    if not args.check:
        args.output = stage(args.output)
    demo = []
    expected = set()
    for key, (actor, gestures) in TAKES.items():
        path = args.output / (actor + "-" + key + ".wav")
        expected.add(path.name)
        duration = max(g[0]+g[1] for g in gestures)/1000+.18
        pcm = render(key,actor,gestures)
        if not args.check:
            write(path, pcm, False)
        verify(path,duration,-17)
        with wave.open(str(path),"rb") as stream:
            recorded = np.frombuffer(stream.readframes(stream.getnframes()),"<i2")
            assert np.max(np.abs(pcm.astype(float)-recorded))<=1, path
            demo.extend([recorded,np.zeros(RATE//4,dtype="<i2")])
    assert {p.name for p in args.output.glob("*.wav")} == expected
    if args.demo:
        write(args.demo,np.concatenate(demo),False)
    print(f"ROOM404 REACTIONS PASS | {len(TAKES)} clips, {len(CAST)} characters")


if __name__=="__main__":
    main()
