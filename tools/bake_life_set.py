"""Blender 5.1.2. From the repository root:

blender -b -t 4 --factory-startup --python-exit-code 1 -P tools/bake_life_set.py -- <external_sources> [--verify]

Each installation is in the old hamlet's world frame. Editable BLEND groups,
obstacle empties and effect pins travel together. Art uses only project geometry.
"""
import argparse
import hashlib
import json
import sys
from pathlib import Path

import bpy
from mathutils import Vector

TOOLS = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(TOOLS))
from life_set.grove import tree, verge
from life_set.shop import stall, shop
from life_set.sharing import kitchen, yard
from life_set.pond import pond, keeper
from life_set.outskirts import school, tower, cane, potatoes

DEST = TOOLS.parent / "像素" / "wu_village" / "life" / "scenery" / "set"
MODELS = {
    "scholar": (tree, "Bark", 12),
    "square": (verge, "Ledge", 17),
    "stall": (stall, "Awning", 8),
    "shop": (shop, "Market", 9),
    "kitchen": (kitchen, "Kettle", 8),
    "yard": (yard, "Pergola", 7),
    "pond": (pond, "Moorings", 13),
    "keeper": (keeper, "DryingNet", 5),
    "school": (school, "SchoolPorch", 10),
    "tower": (tower, "TowerSteps", 12),
    "cane": (cane, "Canes", 9),
    "potatoes": (potatoes, "ClimbingYams", 9),
}


def inspect(focus):
    bpy.context.view_layer.update()
    parts, pins, solids = {}, {}, {}
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            mesh = obj.data
            assert not mesh.validate(), obj.name
            assert len(mesh.materials) == 1 and mesh.materials[0].node_tree
            paint = mesh.color_attributes.active_color
            assert paint, obj.name
            palette = sorted({bytes(round(v*255) for v in c.color_srgb[:3]).hex() for c in paint.data})
            assert palette
            # Y in Godot is Z here. Use actual corners for each individual mesh.
            corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
            bounds = [fn(c[k] for c in corners) for fn in (min, max) for k in range(3)]
            parts[obj.name] = dict(material=mesh.materials[0].name, colours=palette,
                                   bounds=[round(v, 4) for v in bounds],
                                   triangles=sum(len(p.vertices)-2 for p in mesh.polygons))
        elif obj.name.startswith(("Pin_", "Plate_", "Solid_")):
            m = obj.matrix_world
            at = m.translation
            pos = [round(v, 4) for v in (at.x, at.z, -at.y)]
            if obj.name.startswith("Solid_"):
                dims = m.to_scale()
                solids[obj.name] = pos + [round(v, 4) for v in (dims.x, dims.z, dims.y)]
            else:
                pins[obj.name] = pos
    assert focus in parts
    if focus == "Bark":
        assert "ab3d32" in parts["Sash"]["colours"]
        bounds = parts[focus]["bounds"]
        assert bounds[0] < 0 < bounds[3] and 3 < bounds[1] < 5 < bounds[4] < 7
        assert bounds[2] == 0 and parts["Crown"]["bounds"][2] > 2.65
    if focus == "Kettle":
        assert pins["Pin_steam"][::2] == [27.8, -17.7]
        assert parts[focus]["bounds"][5] < 1.3
    return dict(parts=parts, pins=pins, solids=solids)


def digest(asset):
    return hashlib.sha256(asset.read_bytes()).hexdigest()


def assemble(name, source, dest, verify):
    make, focus, zoom = MODELS[name]
    blend, glb = source / (name + ".blend"), dest / (name + ".glb")
    if not verify:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.unit_settings.system = "METRIC"
        make()
        bpy.context.view_layer.update()
        bpy.ops.object.select_all(action="DESELECT")
        item = bpy.data.objects[focus]
        for area in bpy.context.screen.areas:
            if area.type == "VIEW_3D":
                view = area.spaces.active
                view.shading.color_type = "VERTEX"
                view.overlay.show_overlays = False
                view.region_3d.view_distance = zoom
                view.region_3d.view_location = item.matrix_world @ (sum(map(Vector, item.bound_box), Vector())/8)
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(blend), compress=True)
    bpy.ops.wm.open_mainfile(filepath=str(blend))
    original = inspect(focus)
    if not verify:
        bpy.ops.export_scene.gltf(filepath=str(glb), export_format="GLB", export_yup=True,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                                  export_animations=False, export_cameras=False, export_lights=False)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(glb))
    imported = inspect(focus)
    assert imported.keys() == original.keys()
    assert original["pins"] == imported["pins"] and original["solids"] == imported["solids"]
    assert original["parts"].keys() == imported["parts"].keys()
    for key, part in original["parts"].items():
        other = imported["parts"][key]
        assert other["triangles"] == part["triangles"], (name, key)
        assert other["material"] == part["material"], (name, key)
        assert max(abs(a-b) for a, b in zip(part["bounds"], other["bounds"])) < .0002, (name, key)
        assert other["colours"] == part["colours"], (name, key, part["colours"], other["colours"])
    tris = sum(p["triangles"] for p in imported["parts"].values())
    print(f"Checked {name}: {len(original['parts'])} meshes, {tris} triangles")
    return dict(asset=name, triangles=tris, blend_sha256=digest(blend), glb_sha256=digest(glb), **original)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("--destination", type=Path, default=DEST)
    parser.add_argument("--only", nargs="+", choices=MODELS)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    src, dest = args.source.resolve(), args.destination.resolve()
    src.mkdir(parents=True, exist_ok=True)
    dest.mkdir(parents=True, exist_ok=True)
    assets = [assemble(name, src, dest, args.verify) for name in (args.only or MODELS)]
    if not args.only:
        data = dict(blender=bpy.app.version_string, unit="metre", bounds="Blender XYZ",
                    pins_and_solids="Godot XYZ", origin="Project-authored voxel geometry, no external assets",
                    assets=assets)
        (src / "set.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf8")
    print(f"Checked {len(assets)} pairs, {sum(a['triangles'] for a in assets)} triangles")


if __name__ == "__main__":
    main()
