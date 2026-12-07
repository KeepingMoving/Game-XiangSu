extends Node3D
## Batches the boxes of one set by lighting mode. Physics remains cheap and separate.

const MATTE := 0
const FIXTURE := 1
const BEACON := 2
const SHELL := 3
const UPPER := 4
const Cutaway := preload("res://remnant/world/cutaway.gdshader")
var _cutaway: ShaderMaterial

var _poses: Array = [[], [], [], [], []]
var _colors: Array = [[], [], [], [], []]
var _batches: Array[MultiMeshInstance3D] = []
var _body: StaticBody3D
var _sign_font: Font


func b(x: float, y: float, z: float, width: float, height: float, depth: float, tint: String, solid := false, mode := MATTE) -> void:
	box(Vector3(x, y, z), Vector3(width, height, depth), Color(tint), solid, mode)


func box(at: Vector3, size_m: Vector3, tint: Color, solid := false, mode := MATTE, basis := Basis.IDENTITY) -> void:
	_poses[mode].append(Transform3D(basis.scaled_local(size_m), at))
	_colors[mode].append(tint)
	if solid:
		add_collision(at, size_m, basis)


func add_collision(at: Vector3, size_m: Vector3, basis := Basis.IDENTITY) -> void:
	if _body == null:
		_body = StaticBody3D.new()
		_body.name = "Architecture"
		_body.collision_layer = 1
		_body.collision_mask = 0
		add_child(_body)
	var shape := BoxShape3D.new()
	shape.size = size_m
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = Transform3D(basis, at)
	_body.add_child(collider)


func finish() -> void:
	for mode in range(_poses.size()):
		var instance := MultiMeshInstance3D.new()
		_batches.append(instance)
		if _poses[mode].is_empty():
			add_child(instance)
			continue
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		if mode == FIXTURE or mode == BEACON:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if mode != MATTE:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mesh := BoxMesh.new()
		if mode == UPPER:
			_cutaway = ShaderMaterial.new()
			_cutaway.shader = Cutaway
			mesh.material = _cutaway
		else:
			mesh.material = material
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = mesh
		batch.instance_count = _poses[mode].size()
		for i in range(batch.instance_count):
			batch.set_instance_transform(i, _poses[mode][i])
			batch.set_instance_color(i, _colors[mode][i])
		instance.multimesh = batch
		add_child(instance)
	_poses = [[], [], [], [], []]
	_colors = [[], [], [], [], []]


func fixtures_on(enabled: bool) -> void:
	if _batches.size() > FIXTURE:
		_batches[FIXTURE].visible = enabled


func letter(at: Vector3, words: String, height_m: float, ink: String, yaw := 0.0) -> Label3D:
	var text := Label3D.new()
	if _sign_font == null:
		_sign_font = ThemeDB.fallback_font
	text.font = _sign_font
	text.text = words
	text.font_size = 48
	text.pixel_size = height_m / 48.0
	text.outline_size = 0
	text.double_sided = false
	text.modulate = Color(ink)
	text.position = at
	text.rotation.y = yaw
	add_child(text)
	return text


func set_font(font: Font) -> void:
	_sign_font = font


func light(at: Vector3, tint: String, power: float, radius: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color(tint)
	lamp.light_energy = power
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.4
	lamp.shadow_enabled = false
	add_child(lamp)
	return lamp

func set_focus(world_position: Vector3) -> void:
	if _cutaway:
		_cutaway.set_shader_parameter("subject",world_position + Vector3.UP * 0.95)
