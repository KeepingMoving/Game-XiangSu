"""Build articulated village models without add-ons or external assets.

    blender -b --factory-startup --python-exit-code 1 -P tools/bake_life_people.py -- <external_source_dir> [--verify]

The .blend files stay on the work drive. Each name corresponds to a single
editable .blend, a single .glb and a stable ID on pages 70–76 of the v7 manual.
"""
import argparse
import hashlib
import json
import sys
from pathlib import Path

import bpy
from mathutils import Vector

TOOLS = Path(__file__).resolve().parent
sys.dont_write_bytecode = True  # Blender may ignore PYTHONDONTWRITEBYTECODE.
sys.path.insert(0, str(TOOLS))
from life_people.cast import ROLES, person
from life_people.objects import reading, equipment

DESTINATION = TOOLS.parent / "像素" / "wu_village" / "life" / "people" / "models"
ACTOR_PARTS = {"Chest", "Head", "Eyes", "Mouth", "ThighL", "ThighR", "KneeL", "KneeR",
               "FootL", "FootR", "UpperArmL", "UpperArmR", "ElbowL", "ElbowR", "HandL", "HandR"}


def inspect_scene(name):
    bpy.context.view_layer.update()
    meshes = {o.name: o for o in bpy.context.scene.objects if o.type == "MESH"}
    for obj in meshes.values():
        assert obj.data.color_attributes.active_color is not None, obj.name
        assert len(obj.data.materials) == 1 and obj.data.materials[0].node_tree
        assert not obj.data.validate(), obj.name
    points = [o.matrix_world @ Vector(corner) for o in meshes.values() for corner in o.bound_box]
    bounds = [min(p[k] for p in points) for k in range(3)] + [max(p[k] for p in points) for k in range(3)]
    if name == "reading":
        assert {"CoilSteel", "Stool", "Newspaper", "Page", "Curtain", "Pillow"} <= meshes.keys()
        coil = meshes["CoilSteel"]
        assert not coil.ray_cast((0, 1, 0), (0, -1, 0))[0], "Solid bore"
        assert coil.ray_cast((0, 1, -1.09), (0, -1, 0))[0], "Missing rim"
        assert meshes["Page"].parent == meshes["Newspaper"]
    elif name == "equipment":
        assert {"Rod", "Ladle", "Broom", "ScaleBeam", "Wrench", "Linen", "Parcel",
                "Cup", "Tray", "Chalk", "Kite", "Can", "SmallCoil", "Creel", "Quilt",
                "Letter", "Fan", "Ball", "Bamboo", "Lantern", "Ticket", "LowBench"} <= meshes.keys()
        assert bpy.data.objects["RodTip"].parent == meshes["Rod"]
    else:
        assert ACTOR_PARTS <= meshes.keys(), (name, ACTOR_PARTS - meshes.keys())
        assert abs(bounds[2]) < 0.001 and 1.45 < bounds[5] < 2.1, (name, bounds)
        assert meshes["HandL"].matrix_world.translation.x < 0
        assert meshes["Eyes"].matrix_world.translation.y > .15
        assert meshes["FootR"].parent == meshes["KneeR"]
        assert meshes["HandL"].parent == meshes["ElbowL"]
    triangles = sum(len(p.vertices) - 2 for o in meshes.values() for p in o.data.polygons)
    return sorted(meshes.keys()), bounds, triangles


def build(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    if name == "reading":
        reading()
    elif name == "equipment":
        equipment()
    else:
        person(int(name[:2]))
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action="DESELECT")
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.color_type = "VERTEX"
            space.overlay.show_overlays = False
            space.region_3d.view_distance = 4.8 if name == "reading" else 2.7
            space.region_3d.view_location = (0, 0, 1.7 if name == "reading" else 0.9)


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def assemble(name, source, destination, verify):
    blend = source / (name + ".blend")
    glb = destination / (name + ".glb")
    if not verify:
        build(name)
        inspect_scene(name)
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(blend), compress=True)
    bpy.ops.wm.open_mainfile(filepath=str(blend))
    source_meshes, source_bounds, triangles = inspect_scene(name)
    if not verify:
        bpy.ops.export_scene.gltf(
            filepath=str(glb), export_format="GLB", export_yup=True,
            export_vertex_color="ACTIVE", export_all_vertex_colors=False,
            export_animations=False, export_cameras=False, export_lights=False,
        )
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(glb))
    imported_meshes, bounds, imported_triangles = inspect_scene(name)
    assert imported_meshes == source_meshes and imported_triangles == triangles, name
    assert max(abs(a-b) for a, b in zip(source_bounds, bounds)) < .0001
    print(f"Verified {name}: {len(imported_meshes)} parts, {triangles} triangles")
    return dict(asset=name, parts=imported_meshes, triangles=triangles,
                bounds_blender_m=[round(v, 4) for v in bounds],
                blend_sha256=sha256(blend), glb_sha256=sha256(glb))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("--destination", type=Path, default=DESTINATION)
    parser.add_argument("--verify", action="store_true", help="Reopen existing BLEND and GLB pairs")
    parser.add_argument("--only", nargs="+", help="Subset of asset names while iterating")
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    source, destination = options.source.resolve(), options.destination.resolve()
    source.mkdir(parents=True, exist_ok=True)
    destination.mkdir(parents=True, exist_ok=True)
    names = [f"{i:02d}_{role.key}" for i, role in enumerate(ROLES)] + ["reading", "equipment"]
    targets = options.only or names
    assert all(name in names for name in targets)
    manifest = [assemble(n, source, destination, options.verify) for n in targets]
    if not options.only:
        (source / "people.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf8")
    print(f"Checked {len(manifest)} pairs, {sum(m['triangles'] for m in manifest)} triangles")


if __name__ == "__main__":
    main()
