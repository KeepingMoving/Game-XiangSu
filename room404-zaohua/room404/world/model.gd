extends RefCounted
## One mesh batch per independently movable assembly. Coordinates in metres.
const PAINT := 1
const FLOOR_TILE := 2
const WOOD := 3
const STEEL := 4
const PLAID := 5
const CRT := 6
const NEON := 7
const BULB := 8
const LED := 9
const GLASS := 10
const ENAMEL := 11
const FLORAL := 12
const WATER := 13
const BRASS := 14
const SKIN := 15

var root: Node3D
var material: ShaderMaterial
var font: Font
var transforms: Array[Transform3D]
var finishes: Array[Color]
var _origin := Vector3.ZERO


func _init(parent: Node3D, model_name: String, mat: ShaderMaterial, typeface: Font,
		at: Vector3 = Vector3.ZERO, angle: float = 0.0) -> void:
	root = Node3D.new()
	root.name = model_name
	parent.add_child(root)
	root.position = at
	root.rotation.y = deg_to_rad(angle)
	material = mat
	font = typeface


## A moving visual batch with a real hinge. Its geometry still uses the parent's
## authoring coordinates. Static bodies stay on the stationary assembly.
func joint(id: String, pivot: Vector3) -> RefCounted:
	var part: Variant = get_script().new(root,id,material,font,pivot-_origin)
	part._origin = pivot
	part.root.set_meta("fade",root.get_meta("fade"))
	return part


func b(x: float, y: float, z: float, w: float, h: float, d: float,
		tint: String, surface := 0, roll := 0.0, yaw := 0.0, pitch := 0.0) -> void:
	var axes := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll)))
	transforms.append(Transform3D(axes * Basis.from_scale(Vector3(w,h,d)), Vector3(x,y,z)-_origin))
	var color := Color(tint)
	color.a = float(surface)
	finishes.append(color)


func post(a: Vector3, end: Vector3, thickness: float, tint: String, surface := 0) -> void:
	var direction := end - a
	var align := Quaternion(Vector3.UP, direction.normalized())
	transforms.append(Transform3D(Basis(align) * Basis.from_scale(
		Vector3(thickness, direction.length(), thickness)), (a+end)*.5-_origin))
	var color := Color(tint)
	color.a = float(surface)
	finishes.append(color)


func disk(x: float, y: float, z: float, radius: float, h: float, tint: String, surface := 0, segments := 13) -> void:
	for i in segments:
		var t := float(2*i+1-segments)/segments
		b(x,y,z+t*radius,2.*radius*sqrt(1.-t*t),h,2.*radius/segments,tint,surface)


func label(content: String, x: float, y: float, z: float, height: float, tint: String,
		lit := false, angle := 0.0) -> Label3D:
	var caption := Label3D.new()
	caption.font = font
	caption.font_size = 64
	caption.text = content
	caption.pixel_size = height / 64.0
	caption.outline_size = 0
	caption.modulate = Color(tint)
	caption.shaded = not lit
	caption.position = Vector3(x,y,z)-_origin
	caption.rotation_degrees.y = angle
	caption.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(caption)
	return caption


func collider(tag: String, x: float, y: float, z: float, w: float, h: float, d: float,
		platform := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w,h,d)
	shape.shape = box
	body.set_meta("tag",tag)
	if platform:
		body.set_meta("platform", true)
	body.add_child(shape)
	root.add_child(body)
	body.position = Vector3(x,y,z)
	return body


func flush(shadow := true) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_custom_data(i, finishes[i])
	var geometry := MultiMeshInstance3D.new()
	geometry.multimesh = mm
	geometry.material_override = material
	if not shadow:
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(geometry)
	transforms.clear()
	finishes.clear()


## Soft contact shadow or a pool of light, with no dependency on post processing.
func pool(at: Vector3, size: Vector2, tint: String, strength: float,
		billboard := false) -> MeshInstance3D:
	var patch := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = size
	patch.mesh = plane
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = Color(tint, strength)
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if billboard else BaseMaterial3D.BLEND_MODE_MIX
	if billboard:
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	else:
		patch.rotation.x = -PI*.5
	paint.albedo_texture = root.get_meta("fade")
	patch.material_override = paint
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.position = at-_origin
	root.add_child(patch)
	return patch
