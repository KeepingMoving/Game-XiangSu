"""Editable village director and cane farmer, using the tourist's 25 mm grid and gait pivots."""
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from street_characters import Part, vertex_material


def torso(farmer):
    body = Part("Torso")
    cloth = "a89885" if farmer else "acb6a5"
    seam = "998b79" if farmer else "969f93"
    light = "c2b7a4" if farmer else "c2cab8"
    body.chamfered(-9,9,-5,5,29,43,1,cloth)
    body.chamfered(-9,9,-5,6,42,48,2,cloth)
    body.chamfered(-8,8,-4,5,47,50,1,light)
    body.chamfered(-8,8,-5,5,26,31,1,"525052" if farmer else "47494b")
    body.box(-8,8,-5,5,30,32,"746452" if farmer else "685b50")
    body.box(-2,2,5,6,30,32,"a49673")
    body.box(-3,3,-2,3,49,55,"b17f65")
    body.box(-7,7,-6,-4,45,48,seam)
    body.box(-3,3,-6,-4,43,45,cloth)
    body.box(-1,1,-6,-5,37,44,seam)
    for side in (-1,1):
        body.mirrored(side,5,8,-5,-4,32,37,seam)
        body.mirrored(side,3,5,-5,-4,34,35,light)
        body.mirrored(side,1,4,3,6,48,50,light)
        body.mirrored(side,2,4,5,7,47,49,seam)
    if farmer:
        # The open, grey-beige work shirt hangs over the old sweat-washed singlet.
        body.box(-4,4,5,6,32,47,"d0c8ac")
        body.box(-2,2,5,6,46,49,"b78364")
        body.box(-8,-3,5,6,32,47,cloth)
        body.box(3,8,5,6,32,47,cloth)
        body.box(-4,-3,6,7,35,47,seam)
        body.box(3,4,6,7,32,46,light)
        body.box(4,8,5,7,39,42,seam)
        body.box(5,8,6,7,41,42,"b7ac98")
        body.box(-8,-5,4,6,32,33,"8d8174")
        body.box(4,7,4,6,34,35,"978d7e")
    else:
        body.box(-1,1,5,6,33,47,light)
        for h in (34,38,42,46):
            body.box(0,1,6,7,h,h+1,"847f70")
        body.box(4,8,5,6,39,45,seam)
        body.box(4,8,6,7,43,44,light)
        body.box(6,7,6,7,44,47,"4f5857")
        body.box(5,6,6,7,44,46,"ac986b")
    return body


def face(farmer):
    part = Part("Head",(0,0,52))
    c = part.chamfered
    b = part.box
    skin = "b98263" if farmer else "c59171"
    far = "aa745d" if farmer else "b68068"
    glow = "ca9775" if farmer else "d8a587"
    c(-5,5,-3,6,52,55,1,skin)
    c(-7,7,-5,7,54,58,2,skin)
    c(-8,8,-5,7,57,65,2,glow)
    c(-7,7,-5,6,64,67,2,skin)
    for s in (-1,1):
        part.mirrored(s,7,9,-1,3,56,60,skin)
        part.mirrored(s,8,9,0,2,57,59,far)
        part.mirrored(s,3,6,6,7,61,62,"65584f" if farmer else "524744")
        part.mirrored(s,3,6,6,7,58,59,"756555")
        part.mirrored(s,3,4,7,8,58,59,"403b39")
        part.mirrored(s,5,7,6,7,56,57,skin)
        part.mirrored(s,5,7,5,6,55,56,far)
        if not farmer:
            # Thin amber glasses: pupil and lower cheek remain uncovered.
            part.mirrored(s,1,6,7,8,60,61,"766954")
            part.mirrored(s,1,2,7,8,58,60,"766954")
            part.mirrored(s,6,7,6,7,58,60,"766954")
        else:
            part.mirrored(s,4,6,6,7,59,60,"d1a181")
    b(-1,1,7,8,56,60,skin)
    b(-1,2,7,8,56,57,far)
    b(-2,2,6,7,54,55,"976c5b")
    b(-1,2,5,6,53,54,glow)
    if farmer:
        c(-8,8,-6,5,63,67,2,"68615b")
        b(-7,7,-6,-3,61,66,"665e56")
        b(-4,5,-7,-4,59,62,"91887b")
        for s in (-1,1):
            part.mirrored(s,7,8,-3,2,58,63,"948c7b")
            part.mirrored(s,6,7,0,4,59,62,"b0a692")
        # Woven hat turns through three brim profiles; alternating straw ends stay sparse.
        c(-15,15,-12,14,65,66,5,"a9814c")
        c(-15,15,-11,14,66,67,5,"d1ab6b")
        c(-13,13,-10,12,67,68,5,"daba79")
        c(-9,9,-7,8,68,70,3,"776347")
        c(-8,8,-7,7,70,72,3,"c99f62")
        c(-6,6,-5,6,72,73,2,"d8b779")
        for x in range(-12,13,3):
            d = 11 if abs(x) < 9 else 9
            part.paint(x,x+1,d,d+3,66,68,"bc975e")
            part.paint(x+1,x+2,-d,-d+2,66,68,"e0c187")
        part.paint(-5,-3,5,8,69,71,"b89054")
    else:
        # Close haircut with high temples and a defined side part, grey at the ears.
        c(-8,8,-6,6,63,66,1,"494240")
        c(-7,8,-6,5,66,68,2,"514946")
        c(-6,6,-5,4,68,69,2,"5c514b")
        b(-7,7,-6,-4,58,66,"484340")
        b(-6,6,-7,-5,57,62,"5c5550")
        for s in (-1,1):
            part.mirrored(s,7,8,-4,3,60,64,"766a5f")
            part.mirrored(s,7,8,-2,2,59,61,"a59984")
        b(-6,-1,4,7,62,64,"514946")
        b(-3,1,4,6,64,65,"6d6158")
        b(1,2,1,6,66,68,"8a7967")
    return part


def arm(farmer, s, name):
    p = Part("Arm"+name,(10*s,0,47))
    def a(x0,x1,*rest):
        p.mirrored(s,x0,x1,*rest)
    shirt = "ac9d89" if farmer else "b3bcaa"
    skin = "bd8b6a" if farmer else "cc9879"
    a(9,14,-4,4,39,47,shirt)
    a(9,13,-3,4,46,49,shirt)
    a(10,15,-3,4,37,41,"c1b49d" if farmer else "bdc4b2")
    if not farmer and s == -1:
        a(9,15,-4,5,39,43,"9e4839")
        a(9,15,-4,5,42,43,"bc6250")
        a(14,15,0,2,40,41,"d9bd85")
    if farmer:
        a(10,14,-3,3,31,37,skin)
        a(11,15,-3,3,28,33,"b17c60")
        a(11,13,2,4,31,36,"cc9a73")
    else:
        a(10,15,-3,3,33,38,shirt)
        a(10,15,-3,4,32,34,"d2ccba")
        a(11,14,-2,3,29,32,skin)
    a(11,15,-2,4,26,30,skin)
    a(10,11,1,4,27,30,skin)
    a(12,15,2,4,26,27,"b98568")
    if farmer and s == 1:
        # A short working hoe trails behind his outside shoulder, clear of the player's capsule.
        for d in range(-24,18):
            h = 28 + (4-d)//2
            p.box(13,15,d,d+1,h,h+2,"886c4c" if d % 6 else "977653")
        p.box(11,17,-24,-21,40,43,"827c6c")
        p.box(11,18,-23,-21,37,41,"6b6b65")
        p.box(10,18,-22,-20,36,38,"a19a82")
    elif not farmer and s == -1:
        # Clipped olive document folder, its papers held against the left hip.
        a(12,14,3,13,24,39,"686e57")
        a(12,14,4,12,38,40,"ddd2b8")
        a(14,15,3,13,24,39,"798268")
        a(14,16,6,10,36,38,"b6a677")
        a(14,16,5,7,29,32,"d7c9a8")
    elif not farmer:
        # Enamel cup and its squared loop, with teal lip and a dark centre.
        a(11,17,4,10,24,30,"d4cdb3")
        a(12,16,5,9,23,24,"7e9180")
        a(11,17,4,10,30,31,"6a887c")
        a(12,16,5,9,30,31,"766754")
        a(16,19,5,7,28,29,"c4c4ad")
        a(18,19,5,7,25,29,"bcc2ae")
        a(16,19,5,7,25,26,"c4c4ad")
    return p


def leg(farmer, s, name):
    p = Part("Leg"+name,(s*4,0,29))
    def l(x0,x1,*rest):
        p.mirrored(s,x0,x1,*rest)
    shade = "55565a" if farmer else "45494d"
    l(1,8,-4,4,5,29,shade)
    l(1,7,-3,5,24,30,shade)
    l(2,7,-5,-3,18,24,"4b4d50")
    l(1,8,-4,5,5,8,"666463" if farmer else "53575a")
    l(2,6,3,5,14,15,"686467" if farmer else "54575a")
    if farmer:
        l(3,7,4,5,15,19,"74716a")
        l(3,4,4,5,15,16,"9a8972")
    l(1,8,-4,5,2,6,"544e45" if farmer else "57504c")
    l(1,8,3,8,2,5,"625d52" if farmer else "675d50")
    l(1,8,-4,8,0,2,"453f3a")
    l(2,7,6,8,1,2,"726857")
    l(3,6,3,6,5,6,"847663")
    return p


def build(name, farmer, models, sources):
    parts = [torso(farmer), face(farmer)]
    for side, label in ((-1, "Left"), (1, "Right")):
        parts += [arm(farmer, side, label), leg(farmer, side, label)]
    export_actor(name, parts, models, sources)


def export_actor(name, parts, models, sources):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    collection = bpy.data.collections.new("Actor")
    bpy.context.scene.collection.children.link(collection)
    root = bpy.data.objects.new(name,None)
    collection.objects.link(root)
    root.empty_display_size = .12
    objects = {}
    palette = vertex_material()
    for part in parts:
        part.instantiate(collection, root, objects, palette)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_location = (0,0,.94)
            area.spaces.active.region_3d.view_distance = 3.3
            area.spaces.active.shading.color_type = "VERTEX"
    source = sources / (name + ".blend")
    binary = models / (name + ".glb")
    bpy.ops.wm.save_as_mainfile(filepath=str(source), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(binary), export_format="GLB", export_animations=False,
                              export_yup=True, export_vertex_color="ACTIVE")
    bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False, use_scripts=False)
    pivots = {o.name: tuple(o.location) for o in bpy.context.scene.objects if o.type == "MESH"}
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(binary))
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    assert set(pivots) == {o.name for o in meshes}
    assert all(o.data.color_attributes and len(o.data.materials) == 1 for o in meshes)
    assert all((Vector(pivots[o.name])-o.location).length < .0001 for o in meshes)
    bounds = [o.matrix_world @ Vector(v) for o in meshes for v in o.bound_box]
    low, high = min(v.z for v in bounds), max(v.z for v in bounds)
    assert abs(low)<.0001 and 1.64<=high<=1.85 and len(meshes)==6
    print(f"VERIFIED {name}: {len(meshes)} rigid meshes, {sum(len(o.data.polygons) for o in meshes)} triangles, "
          f"height {high:.3f} m; source/runtime pivots within 0.1 mm.",flush=True)


if __name__ == "__main__":
    repo = Path(__file__).resolve().parents[2]
    model_dir = repo / "像素/wu_village/production/models"
    model_dir.mkdir(exist_ok=True, parents=True)
    for role, is_farmer in (("char_director",False),("char_farmer",True)):
        build(role,is_farmer,model_dir,repo / "tools/art/source")
