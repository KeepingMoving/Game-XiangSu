"""Bake the ten P1 guests or re-export from the separately editable BLENDs.

blender -b --factory-startup --python-exit-code 1 -P tools/bake_life_classmates.py -- \
    --sources SOURCE_DIR [--models MODEL_DIR] [--reopen]
"""

import argparse
from pathlib import Path
import sys

import bpy
from mathutils import Euler

sys.dont_write_bytecode = True
TOOLS = Path(__file__).resolve().parent
sys.path[:0] = [str(TOOLS / name) for name in ("life_classmates", "life_visitors")]
from puppet import Puppet
from school import student, hiker, bell, rabbit
from tour import steamer, pup, carton, egg, blossom, jug

CAST = {"G07": student, "G08": hiker, "G09": bell, "G33": rabbit,
        "N01": steamer, "N03": pup, "N04": carton, "N08": egg, "N09": blossom, "N10": jug}


def bake(code, draw, source):
    actor = Puppet(code)
    draw(actor)
    actor.finish()
    scene = bpy.context.scene
    scene.name = code
    scene.unit_settings.system = "METRIC"
    scene["source"] = "Original painted characters for Wu Village v7"
    scene["coordinates"] = "Game metres, Y up, +Z forward"
    bpy.context.view_layer.objects.active = actor.root
    actor.root.select_set(True)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                view = area.spaces.active
                view.shading.color_type = "VERTEX"
                view.region_3d.view_rotation = Euler((1.28, 0, 0.46)).to_quaternion()
                view.region_3d.view_distance = 3.0 if code in ("G07", "G08") else 1.95
                view.region_3d.view_location = (0, 0, view.region_3d.view_distance * 0.24)
    bpy.ops.wm.save_as_mainfile(filepath=str(source))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sources", type=Path, required=True)
    parser.add_argument("--models", type=Path, default=TOOLS.parent / "像素/wu_village/life/classmates/models")
    parser.add_argument("--reopen", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    sources = [args.sources / (code.lower() + ".blend") for code in CAST]
    for path in sources:
        if args.reopen and not path.is_file():
            parser.error("Missing editable BLEND " + str(path))
        if not args.reopen and path.exists():
            parser.error("Editable BLEND already exists. Use --reopen or a fresh directory: " + str(path))
    args.sources.mkdir(parents=True, exist_ok=True)
    args.models.mkdir(parents=True, exist_ok=True)
    for code, draw in CAST.items():
        source = (args.sources / (code.lower() + ".blend")).resolve()
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version = 0
        if args.reopen:
            bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False)
        else:
            bake(code, draw, source)
        target = (args.models / (code.lower() + ".glb")).resolve()
        bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB",
                                  export_cameras=False, export_lights=False,
                                  export_animations=False, export_materials="EXPORT",
                                  export_vertex_color="ACTIVE")


if __name__ == "__main__":
    main()
