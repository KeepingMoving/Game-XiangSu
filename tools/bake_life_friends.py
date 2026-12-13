"""Bake original Wu Village companions using game metre coordinates.

blender --background --factory-startup --python tools/bake_life_friends.py -- --sources SOURCE_DIR
Add --reopen to open every saved source in a fresh factory session and re-export.
"""

import argparse
from pathlib import Path
import sys

import bpy
from mathutils import Euler


sys.dont_write_bytecode = True
PROJECT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(PROJECT / "tools" / name) for name in ("life_friends", "life_visitors")]
from animals import pomelo, lotus
from land_sky import whale, dog
from trike import trike

MODELS = {"pomelo": pomelo, "lotus": lotus, "whale": whale, "dog": dog, "trike": trike}


def bake_source(stem, build, path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    asset = build()
    scene = bpy.context.scene
    scene.name = stem
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene["source"] = "Original Game-XiangSu painted voxel geometry for Wu Village v7"
    scene["coordinates"] = "Game X east, Y up, Z south, metres"
    bpy.context.view_layer.objects.active = asset.root
    asset.root.select_set(True)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.shading.color_type = "VERTEX"
                space.region_3d.view_rotation = Euler((1.06, 0, -0.54)).to_quaternion()
                space.region_3d.view_distance = 6.6 if stem == "whale" else 4.0
                space.region_3d.view_location = asset.preview_at
    bpy.ops.wm.save_as_mainfile(filepath=str(path))


def export_model(path):
    bpy.ops.export_scene.gltf(
        filepath=str(path), export_format="GLB", export_cameras=False, export_lights=False,
        export_animations=False, export_materials="EXPORT", export_vertex_color="ACTIVE",
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sources", type=Path, required=True)
    parser.add_argument("--models", type=Path, default=PROJECT / "像素/wu_village/life/companions/models")
    parser.add_argument("--reopen", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    args.sources.mkdir(parents=True, exist_ok=True)
    args.models.mkdir(parents=True, exist_ok=True)
    for stem, build in MODELS.items():
        source = args.sources / f"{stem}.blend"
        if args.reopen:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            bpy.ops.wm.open_mainfile(filepath=str(source.resolve()), load_ui=False)
        else:
            bake_source(stem, build, source.resolve())
        export_model((args.models / f"{stem}.glb").resolve())


if __name__ == "__main__":
    main()
