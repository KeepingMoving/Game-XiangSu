"""Check the exact exported Room404 EXE, PCK or Android preview (no extraction)."""
import argparse
from collections import Counter
from hashlib import md5, sha256
from pathlib import Path, PurePosixPath
import re
import struct
from zipfile import ZipFile

REPO = Path(__file__).resolve().parents[3]
PROJECT = REPO/"room404-zaohua"
TESTS = ["tests/audio/contracts.gd", "tests/audio/contracts.tscn",
         "tests/integration.gd", "tests/integration.tscn", "tests/scene_teardown.gd",
         "tests/cctv.gd", "tests/cctv.tscn", "tests/cctv_layout.gd", "tests/cctv_layout.tscn",
         "tests/cctv_inputs.gd", "tests/cctv_inputs.tscn", "tests/inputs.gd", "tests/targets.gd"]
TESTS.extend(f"tests/{stem}.{suffix}"
             for stem in ("story", "story_matrix", "story_stage", "story_walk", "tenant", "lease_switch",
                          "physical_ui", "calendar_ui", "story_kit", "story_kit_stage", "story_threads", "story_supper",
                          "end_reels", "story_boot", "story_cinema", "story_conversation", "story_replies", "audio/story_score", "appliance_faces")
             for suffix in ("gd", "tscn"))
TESTS.extend(["tests/story_parcel.gd", "tests/audio/mix_tap.gd"])
INSETS = {f"room404/assets/story/{key}.png.import" for key in ("portrait", "alley", "epilogue")}
INSETS.update({"room404/assets/boot/enamel.png.import", "room404/assets/boot/hinge.png.import"})
FONTS = {"room404/assets/archive_"+weight+".otf.import" for weight in ("bold", "semibold")}
FONTS.update({"room404/assets/song.ttf.import", "room404/assets/sans.ttf.import"})


def check(value, name):
    if not value:
        raise ValueError(name)


def pck(binary):
    if binary[:2] == b"MZ":
        length, magic = struct.unpack_from("<Q4s", binary, len(binary)-12)
        check(magic == b"GDPC" and length+12 < len(binary), "EXE trailer")
        binary = binary[-length-12:-12]
    check(binary[:4] == b"GDPC" and struct.unpack_from("<4I", binary, 4)==(4,4,7,2), "Godot PCK version")
    base, pos = struct.unpack_from("<QQ", binary, 24)
    count, = struct.unpack_from("<I", binary, pos)
    pos += 4
    for _ in range(count):
        size, = struct.unpack_from("<I", binary, pos)
        pos += 4
        name = binary[pos:pos+size].rstrip(b"\0").decode()
        pos += size
        offset, length, digest, flags = struct.unpack_from("<QQ16sI", binary, pos)
        pos += 36
        chunk = binary[base+offset:base+offset+length]
        check(len(chunk)==length and md5(chunk, usedforsecurity=False).digest()==digest, name)
        yield name, chunk


def entries(path):
    if path.suffix.lower() != ".apk":
        yield from pck(path.read_bytes())
        return
    with ZipFile(path) as files:
        check(files.testzip() is None, "APK CRC")
        for item in files.infolist():
            name = item.filename
            if name.startswith("assets/") and name != "assets/assets.sparsepck" and not item.is_dir():
                yield name[7:], files.read(item)


def verify(path, probe_dir):
    check(path.suffix.lower() in [".apk", ".exe", ".pck"], path)
    hashes, remaps, uids, fonts = {}, {}, set(), {}
    images = {}
    probe = None
    if probe_dir:
        target = probe_dir/("probe-"+path.suffix[1:]+".zip")
        check(not target.resolve().is_relative_to(REPO), "external output required")
        probe_dir.mkdir(exist_ok=True, parents=True)
        probe = ZipFile(target, "w")
    try:
        for name, content in entries(path):
            check(not PurePosixPath(name).is_absolute() and ".." not in PurePosixPath(name).parts
                  and "\\" not in name and ":" not in name and name not in hashes, name)
            check(not re.search(r"(^|/)(tests|test_[^/]*\.gd\w*|dist|\.game-builder|wu_village|"
                                r"export_credentials\.cfg|[^/]+\.keystore)(/|$)", name), name)
            hashes[name] = sha256(content).hexdigest()
            if name == "project.binary":
                check(b"res://scenes/Story.tscn" in content and b"0.7.0" in content, name)
            if name in INSETS or name in FONTS or (name.startswith("room404/audio/") and name.endswith((".wav.import", ".ogg.import"))):
                text = content.rstrip(b"\0").decode()
                dest, = re.findall('^path="res://([^"]+)"', text, re.M)
                uid, = re.findall('^uid="([^"]+)"', text, re.M)
                check(uid not in uids and dest.startswith(".godot/imported/"), name)
                uids.add(uid)
                check(uid in (PROJECT/name).read_text(encoding="utf8"), name)
                if name in FONTS:
                    fonts[name] = dest
                elif name in INSETS:
                    images[name] = dest
                else:
                    remaps[name] = dest
            if probe:
                probe.writestr(name, content)
        check(set(images) == INSETS and len(set(images.values())) == len(INSETS), "Missing story stills")
        for dest in images.values():
            check(dest in hashes and dest.endswith(".ctex"), dest)
        for src in (PROJECT/"scripts/story").rglob("*.gd"):
            check(src.relative_to(PROJECT).as_posix()+"c" in hashes, src)
        for src in (PROJECT/"scripts/story").rglob("*.gdshader"):
            check(src.relative_to(PROJECT).as_posix() in hashes, src)
        for key in ["scripts/story/boot/power_on.tscn.remap", "room404/audio/story_score.gdc", "room404/audio/score_player.gdc",
                    "scripts/ui/calendar_page.gdc", "scripts/ui/calendar_print.gdc", "scripts/ui/paper_hit.gdc",
                    "scripts/ui/paper_ink.gdshader", "scripts/ui/paper_fold.gdshader",
                    "scenes/Story.tscn.remap", "scripts/apartment/tenant_model.gdc",
                    "scenes/MainMenu.tscn.remap", "project.binary", "scripts/main.gdc",
                    "autoload/EndingDatabase.gdc", "scenes/ui/EndingScreen.tscn.remap",
                    "scripts/ui/EndingScreen.gdc", "scripts/ui/cctv.gdshader",
                    "scripts/story/paper_trail.gdc", "scripts/story/room_findings.gdc",
                    "scripts/story/appliance_faces.gdc", "scripts/story/physical_surfaces.gdc",
                    "scripts/story/room_display.gdc", "scripts/ui/telecast.gdshader",
                    "scripts/story/puddle.gdshader", "scripts/ui/fibre.gdshader", "scripts/ui/tenancy.gdc", "scripts/ui/electrics.gdc",
                    "scripts/ui/door_surface.gdshader", "scripts/ui/verdict_ink.gdshader",
                    "scripts/ui/archive_grain.gdshader", "scripts/lease/door_responses.gdc",
                    "autoload/AudioManager.gdc", "autoload/GlobalState.gdc", "room404/audio/lines.gdc",
                    "room404/audio/field_bank.gdc", "room404/audio/voice_cache.gdc",
                    "room404/audio/program_speakers.gdc", "room404/audio/spatial_mix.gdc"]:
            check(key in hashes, key)
        check(set(fonts) == FONTS and len(set(fonts.values())) == len(FONTS), "Different camera and paper fonts")
        for dest in fonts.values():
            check(dest in hashes and dest.endswith(".fontdata"), dest)
        for file in [*sorted((PROJECT/"data").glob("*.json")), PROJECT/"room404/rules/dialogue.json",
                     *sorted((PROJECT/"room404/assets").glob("*.txt"))]:
            check(hashes.get(file.relative_to(PROJECT).as_posix())==sha256(file.read_bytes()).hexdigest(), file)
        expected = {p.relative_to(PROJECT).as_posix()+".import" for p in (PROJECT/"room404/audio").rglob("*")
                    if p.suffix in (".wav", ".ogg")}
        check(expected==set(remaps), "Different audio inventories")
        check(len(set(remaps.values()))==len(remaps), "Repeated import destination")
        for name, dest in remaps.items():
            check(dest in hashes, name)
        if probe:
            for item in TESTS:
                probe.write(PROJECT/item, item)
        print(path.name, len(hashes), "files", dict(Counter(x.split("/")[2] if x.endswith(".wav.import")
                                                         else "OGG" for x in remaps)), "SHA256",
              sha256(path.read_bytes()).hexdigest())
        return {name: hashes[dest] for name, dest in remaps.items()}
    finally:
        if probe:
            probe.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs="+", type=Path)
    parser.add_argument("--probe-dir", type=Path, help="Outside repository. Writes extra test copies only.")
    args = parser.parse_args()
    reference = verify(args.files[0], args.probe_dir)
    for path in args.files[1:]:
        actual = verify(path, args.probe_dir)
        check(actual==reference, "Different exported audio for "+path.name)


if __name__ == "__main__":
    main()
