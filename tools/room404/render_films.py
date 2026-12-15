"""Capture the playable Room 404 opening and endings in Godot Movie Maker.

Uses a private copy, high-quality captures and the engine's own stereo mix.
For a lossless intermediate use --png. Keep the frames for inspection.
Keep generated frames, logs, previews and movies outside the source checkout.
Requires Godot's desktop renderer and ffmpeg (or imageio-ffmpeg).
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys

PROJECT = Path(__file__).resolve().parents[2] / "room404-zaohua"
CLIPS = ["00-opening", "01-keyring", "02-stairs", "03-roll-call", "04-counter",
         "05-buns", "06-slippers"]
DURATION = (65, 15, 16, 45, 14, 15, 14)
FPS = 30


def run(args, log):
    with log.open("w", encoding="utf-8") as out:
        code = subprocess.run([str(x) for x in args], stdout=out, stderr=subprocess.STDOUT,
                              stdin=subprocess.DEVNULL, check=False).returncode
    trace = log.read_text("utf-8", errors="replace")
    if code or re.search(r"(SCRIPT ERROR|ERROR:|WARNING:|Parse Error)", trace):
        raise RuntimeError(f"{args[0]} failed ({code}) in {log}\n{trace[-1600:]}")
    return trace


def ffmpeg():
    binary = shutil.which("ffmpeg")
    if not binary:
        import imageio_ffmpeg
        binary = imageio_ffmpeg.get_ffmpeg_exe()
    return binary


def prepare(godot, work, width):
    # Copy only editable content. Never use the player's save path or
    # change project/override settings inside the actual checkout.
    if work == PROJECT or PROJECT in work.parents:
        raise ValueError("Choose a work directory outside the game")
    project = work / "stage"
    work.mkdir(exist_ok=True, parents=True)
    shutil.copytree(PROJECT, project, ignore=shutil.ignore_patterns(
        ".git", ".godot", ".game-builder", "override.cfg", "build", "exports", "__pycache__"))
    height = width * 9 // 16
    (project / "override.cfg").write_text(
        f'[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir="Room404Post"\n'
        f'[display]\nwindow/size/window_width_override={width}\nwindow/size/window_height_override={height}\n'
        '[rendering]\nanti_aliasing/quality/msaa_3d=2\n'
        '[editor]\nmovie_writer/mjpeg_quality=0.979\n', encoding="utf-8")
    run([godot, "--path", project, "--headless", "--log-file", work / "import-engine.log",
         "--import"], work / "import.log")
    return project


def render(godot, project, work, destination, index, width, sample, png):
    tag = CLIPS[index]
    path = work / tag
    path.mkdir()
    length = min(sample or DURATION[index], DURATION[index])
    target = destination / (tag + ("-sample" if sample else "") + ".mp4")
    if target.exists():
        raise FileExistsError(target)
    frames = FPS * length
    capture = path / ("image.png" if png else "print.avi")
    print("Capturing", tag, frames, "frames", flush=True)
    log = run([godot, "--path", project, "--windowed", "--no-focus", "--disable-vsync",
               "--resolution", f"{width}x{width*9//16}", "--fixed-fps", FPS, "--quit-after", frames + 210,
               "--log-file", path / "engine.log", "--write-movie", capture,
               "res://tests/cinema_recorder.tscn", "--", index, length], path / "take.log")
    match = re.search(r"NEGATIVE frames=(\d+) voices=(\d+) errors=0", log)
    if not match or int(match[1]) != frames:
        raise ValueError(f"{tag} incomplete. See {path / 'take.log'}")
    # The game clock can advance while an obscured native window is not
    # rendered. Never let constant-rate encoding fill those gaps with duplicates.
    written = re.search(r"^(\d+) frames at (\d+) FPS", log, re.M)
    if not written or int(written[1]) < frames or int(written[2]) != FPS:
        raise ValueError(f"{tag} Movie Maker dropped frames. See {path / 'take.log'}")
    if png:
        files = sorted(path.glob("*.png"))
        if len(files) < frames:
            raise ValueError(f"Missing frames {len(files)} / {frames}")
        first = re.match(r"^(.*?)([0-9]+)\.png$", files[0].name)
        if not first:
            raise ValueError(files[0])
        fmt = first[1] + "%0" + str(len(first[2])) + "d.png"
        if any(p.name != fmt % (i+int(first[2])) for i,p in enumerate(files[:frames])):
            raise ValueError("Discontinuous PNG sequence")
        with files[0].open("rb") as source:
            size = struct.unpack(">II", source.read(24)[16:])
        wav, = path.glob("*.wav")
        inputs = ["-framerate", FPS, "-start_number", first[2], "-i", path / fmt, "-i", wav]
        sound = "1:a"
    else:
        with capture.open("rb") as source:
            header = source.read(128)
        if header[:4] != b"RIFF" or header[8:12] != b"AVI ":
            raise ValueError("The intermediate is not an AVI")
        size = struct.unpack_from("<II", header, header.index(b"avih") + 40)
        inputs = ["-i", capture]
        sound = "0:a"
    if size != (width, width * 9 // 16):
        raise ValueError(f"Unexpected movie resolution {size}")
    print("Encoding", size, "from", path, flush=True)
    run([ffmpeg(), "-v", "error", "-nostdin", *inputs, "-t", length,
         "-map", "0:v", "-map", sound, "-vf",
         "scale=1920:1080:flags=lanczos+accurate_rnd:out_color_matrix=bt709,setsar=1",
         "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709",
         "-color_trc", "bt709", "-c:v", "libx264", "-preset", "slow", "-threads", "6",
         "-crf", "15", "-c:a", "aac", "-b:a", "256k", "-ar", "48000", "-ac", "2",
         "-movflags", "+faststart", "-n", target], path / "encode.log")
    sha = hashlib.sha256(target.read_bytes()).hexdigest()
    summary = dict(label=tag, frame_count=frames, input=size, output=[1920, 1080], seconds=length,
                   speech=re.findall(r"^DUB (\w+) ([\d.]+)", log, re.M), sha256=sha,
                   chapters=re.findall(r"^CUT (\d+) / (\d+)", log, re.M))
    (path / "movie.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print("Movie", target.name, sha, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN"), required=not os.environ.get("GODOT_BIN"))
    parser.add_argument("--work", type=Path, required=True)
    parser.add_argument("--destination", type=Path, required=True)
    parser.add_argument("--png", action="store_true", help="Use lossless image sequences")
    parser.add_argument("--width", type=int, choices=[1920, 2560, 3840], default=2560)
    parser.add_argument("--reels", type=int, nargs="+", choices=range(7), default=list(range(7)))
    parser.add_argument("--sample", type=int, help="Only render the first N seconds, write a separate preview")
    p = parser.parse_args()
    work, dest = p.work.resolve(), p.destination.resolve()
    if (p.sample is not None and p.sample <= 0) or dest == PROJECT or PROJECT in dest.parents:
        parser.error("Use a positive length and an external destination")
    dest.mkdir(parents=True, exist_ok=True)
    stage = prepare(p.godot, work, p.width)
    for reel in dict.fromkeys(p.reels):
        render(p.godot, stage, work, dest, reel, p.width, p.sample, p.png)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, RuntimeError) as err:
        sys.exit(str(err))
