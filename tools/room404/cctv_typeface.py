"""Build or check the renamed, offline Source Han Serif CN subsets for the camera UI."""
import argparse
import hashlib
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

from typeface_v5 import BASE, charset

REVISION = "7889f11bf31170b5d092a083b357c8c8130f89e0"
SOURCE = f"https://github.com/adobe-fonts/source-han-serif/tree/{REVISION}/SubsetOTF/CN"
SOURCES = {
    "SemiBold": "50d3f12201ce2dd840650b6bfa47ebb8572ecf767eec0e5ccb20a247b5bfa805",
    "Bold": "4ee555ae58b3d22f6a95c2c494f2c36b7cccfc1d2224635f6461a03756f0e3c1",
}
ASSETS = BASE / "room404/assets"


def verified(path, sha):
    content = path.read_bytes()
    if hashlib.sha256(content).hexdigest() != sha:
        raise ValueError(f"Unexpected {path.name}. Fetch matching release from {SOURCE}")
    return content


def build(directory: Path, weight: str, output: Path, chars: set[int]):
    source = directory / f"SourceHanSerifCN-{weight}.otf"
    verified(source, SOURCES[weight])
    font = TTFont(source, recalcTimestamp=False)
    keep = subset.Subsetter()
    keep.populate(unicodes=chars)
    keep.subset(font)
    # The original OFL reserves “Source”. Keep copyright/license records intact.
    family = "Room 404 Archive"
    full = f"{family} {weight}"
    ps = f"Room404Archive-{weight}"
    names = {1: family, 2: weight, 3: ps, 4: full, 6: ps, 16: family, 17: weight}
    for record in font["name"].names:
        if record.nameID in names:
            record.string = names[record.nameID].encode(record.getEncoding())
    cff = font["CFF "].cff
    cff.fontNames[0] = ps
    cff[0].FullName = full
    cff[0].FamilyName = family
    for index, fd in enumerate(cff[0].FDArray):
        if hasattr(fd, "FontName"):
            fd.FontName = f"{ps}-{index}"
    font.save(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, help="Directory of pinned OTFs and LICENSE.txt")
    args = parser.parse_args()
    license_file = ASSETS / "OFL-Archive.txt"
    digest = "9ff5bb567e1b92c801fc1069e5fbf992ff8efccacb9db94e5959a5b3ba9bb903"
    if args.source:
        license_file.write_bytes(verified(args.source / "LICENSE.txt", digest))
    if hashlib.sha256(license_file.read_bytes().replace(b"\r\n", b"\n")).hexdigest() != digest:
        raise ValueError("Missing or changed OFL")
    chars = charset() | set(map(ord, "〔〕◆〇监控中断心理戒备重新入驻离开凶宅禁忌"))
    for weight in SOURCES:
        target = ASSETS / f"archive_{weight.lower()}.otf"
        if args.source:
            build(args.source, weight, target, chars)
        if not target.is_file():
            raise FileNotFoundError(target)
        with TTFont(target) as font:
            actual = font.getBestCmap()
            missing = sorted(chars - actual.keys())
            if missing:
                raise ValueError(f"{weight} missing {''.join(map(chr, missing))}")
            assert font["name"].getDebugName(1) == "Room 404 Archive"
            print(target.name, len(actual), "glyphs", target.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
