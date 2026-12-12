extends RefCounted
## A local frame lets roof tiles, timber joints and windows share one draw.
## Bake each address separately so hidden streets can be culled.

var frame := Transform3D.IDENTITY
var _placements: Array[Transform3D] = []
var _colors := PackedColorArray()
var _root: Node3D
var _shell: StaticBody3D
var _material := StandardMaterial3D.new()
var _brick := BoxMesh.new()
var _letters: Font

func _init(root: Node3D) -> void:
	_root = root
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 0.96
	_material.metallic_specular = 0.1
	_brick.material = _material
	var font_path := "res://wu_village/ui/village.ttf"
	if ResourceLoader.exists(font_path):
		_letters = load(font_path)
	else:
		var fallback := SystemFont.new()
		fallback.font_names = PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","WenQuanYi Micro Hei","SimHei"])
		fallback.font_weight = 800
		_letters = fallback
	_shell = StaticBody3D.new()
	_shell.name = "ProtectedTerrain"
	_shell.collision_mask = 0
	root.add_child(_shell)

func box(at: Vector3, size: Vector3, paint: Color, turn := Basis.IDENTITY) -> void:
	var axes := turn * Basis.from_scale(size)
	_placements.append(frame * Transform3D(axes, at))
	_colors.append(paint)

func beam(a: Vector3, b: Vector3, width: float, paint: Color) -> void:
	var v := a - b
	var axis := Vector3.RIGHT if absf(v.normalized().y) > 0.99 else Vector3.UP
	box((a+b)*0.5, Vector3(width,width,v.length()), paint, Basis.looking_at(v, axis))

func solid(at: Vector3, size: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	collider.transform = frame * Transform3D(Basis.IDENTITY, at)
	_shell.add_child(collider)

func signboard(at: Vector3, copy: String, ink: Color, pixel_size: float) -> void:
	var letters := Label3D.new()
	letters.font = _letters
	letters.font_size = 72
	letters.text = copy
	letters.pixel_size = pixel_size
	letters.modulate = ink
	letters.outline_size = 0
	letters.double_sided = false
	letters.transform = frame * Transform3D(Basis.IDENTITY,at)
	_root.add_child(letters)

func bake(title: String, parent: Node3D = null, shadows := true, flat := false) -> void:
	if _placements.is_empty():
		return
	var blocks := MultiMesh.new()
	blocks.transform_format = MultiMesh.TRANSFORM_3D
	blocks.use_colors = true
	blocks.mesh = _brick
	blocks.instance_count = _placements.size()
	for i in _placements.size():
		blocks.set_instance_transform(i, _placements[i])
		blocks.set_instance_color(i, _colors[i])
	var mesh := MultiMeshInstance3D.new()
	mesh.name = title
	mesh.multimesh = blocks
	if flat:
		var matte := _material.duplicate() as StandardMaterial3D
		matte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = matte
	if not shadows:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent == null:
		parent = _root
	parent.add_child(mesh)
	_placements.clear()
	_colors.clear()
	frame = Transform3D.IDENTITY
