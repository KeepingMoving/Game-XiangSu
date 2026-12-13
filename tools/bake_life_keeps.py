"""Build the original v7 keeps as editable Blender sources and runtime GLBs.

blender -b --factory-startup --python tools/bake_life_keeps.py -- --sources SOURCE_DIR
blender -b --factory-startup --python tools/bake_life_keeps.py -- --sources SOURCE_DIR --from-sources
"""

import argparse
from pathlib import Path
import sys

import bpy
from mathutils import Euler


sys.dont_write_bytecode = True
TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS / "life_visitors"))
sys.path.insert(0, str(TOOLS / "life_keeps"))
from yard import YARD
from matinee import MATINEE
from return_visit import RETURN_VISIT


BUILDERS = YARD + MATINEE + RETURN_VISIT
MODELS = TOOLS.parent / "像素/wu_village/life/residents/keeps/models"


def save_source(artist, path):
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.scene.name = artist.asset_id
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene["provenance"] = "Original Game-XiangSu geometry, Wu Village v7, PDF pp. 70–76"
    bpy.context.view_layer.objects.active = artist.root
    artist.root.select_set(True)
    min_z, max_z = 0, 0
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            min_z = min(min_z, *(obj.matrix_world.translation.z + corner[2] for corner in obj.bound_box))
            max_z = max(max_z, *(obj.matrix_world.translation.z + corner[2] for corner in obj.bound_box))
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                view = area.spaces.active
                view.shading.color_type = "VERTEX"
                view.region_3d.view_rotation = Euler((1.05, 0, 0.35)).to_quaternion()
                view.region_3d.view_location.z = (min_z + max_z) * 0.5
                view.region_3d.view_distance = max(1.0, max_z * 2.1)
    bpy.ops.wm.save_as_mainfile(filepath=str(path))


def bake(sources, models, from_sources):
    sources.mkdir(parents=True, exist_ok=True)
    models.mkdir(parents=True, exist_ok=True)
    for i, build in enumerate(BUILDERS, start=1):
        stem = f"k{i:02}"
        source_path = sources / f"{stem}.blend"
        if from_sources:
            bpy.ops.wm.open_mainfile(filepath=str(source_path))
        else:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            artist = build(stem.upper())
            artist.finish()
            bpy.context.view_layer.update()
            save_source(artist, source_path)
        bpy.ops.export_scene.gltf(
            filepath=str(models / f"{stem}.glb"), export_format="GLB",
            export_cameras=False, export_lights=False, export_animations=False,
            export_materials="EXPORT", export_vertex_color="ACTIVE"
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sources", type=Path, required=True)
    parser.add_argument("--models", type=Path, default=MODELS)
    parser.add_argument("--from-sources", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    bake(args.sources.resolve(), args.models.resolve(), args.from_sources)


if __name__ == "__main__":
    main()
