"""One additional day-five traveller, outside the numbered 21-person roster."""
import argparse
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import bake_life_people as bodies
from life_people import cast
from life_people.geometry import shade, CREAM, INK


def cap(part, role):
    part.group = "BusExcursionCap"
    b = part.box
    for y, w, depth in ((33,48,6),(38,45,5),(42,41,4),(45,35,3),(47,23,2)):
        b(0, y, 0, w, depth, w-3, shade("e2622c", y-39))
    b(0, 49, 0, 6, 3, 6, "eea42e")
    b(0, 31, -24, 43, 3, 19, "ea7634")
    b(0, 31, -34, 32, 2.8, 4, "f5aa43")
    b(0, 36, -22, 13, 8, 3, CREAM)
    b(-3, 36, -24, 4, 3, 1.7, "318486")
    b(2, 37, -24, 5, 3.5, 1.7, "318486")
    for s in [-1, 1]:
        b(s*24, 35, 0, 1.3, 3, 43, "ffb946")
        b(s*23, 38, 3, 1.3, 3, 3, INK)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("directory", type=Path)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    source = args.directory.resolve()
    source.mkdir(parents=True, exist_ok=True)
    model = "22_newcomer"
    assert len(cast.ROLES) == 22
    cast.ROLES.append(cast.Role("newcomer",.99,41,"f3ad7e","372737","tail","238580","edb953","39455e","satchel","cap",True))
    cast.hat = cap
    destination = bodies.DESTINATION.parent.parent / "activities" / "delivery"
    result = bodies.assemble(model, source, destination, args.verify)
    (source / "visitor.json").write_text(json.dumps(result, indent=2)+"\n", encoding="utf-8")


if __name__ == "__main__":
    main()
