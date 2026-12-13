"""Build the P1 models and their editable Blender sources.

blender --background --factory-startup --python tools/bake_life_visitors.py -- --sources SOURCE_DIR
"""

import argparse
from pathlib import Path
import sys

import bpy


sys.dont_write_bytecode = True
PROJECT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(PROJECT / "tools" / "life_visitors"))
from cast import VISITORS


def bake(sources, models):
    sources.mkdir(parents=True, exist_ok=True)
    models.mkdir(parents=True, exist_ok=True)
    for build in VISITORS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version = 0
        actor = build()
        actor.finish()
        scene = bpy.context.scene
        scene.name = actor.asset_id
        scene.unit_settings.system = "METRIC"
        scene.unit_settings.scale_length = 1.0
        scene["source"] = "Original Game-XiangSu geometry painted for Wu Village v7"
        bpy.context.view_layer.objects.active = actor.root
        actor.root.select_set(True)
        for screen in bpy.data.screens:
            for area in screen.areas:
                if area.type == "VIEW_3D":
                    area.spaces.active.shading.color_type = "VERTEX"
                    area.spaces.active.region_3d.view_distance = 3.1
        stem = actor.asset_id.lower()
        bpy.ops.wm.save_as_mainfile(filepath=str(sources / f"{stem}.blend"))
        bpy.ops.export_scene.gltf(filepath=str(models / f"{stem}.glb"), export_format="GLB",
                                  export_cameras=False, export_lights=False, export_animations=False,
                                  export_materials="EXPORT", export_vertex_color="ACTIVE")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sources", type=Path, required=True)
    parser.add_argument("--models", type=Path,
                        default=PROJECT / "像素/wu_village/life/visitors/models")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    bake(args.sources.resolve(), args.models.resolve())


if __name__ == "__main__":
    main()
