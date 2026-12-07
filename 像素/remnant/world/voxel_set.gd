extends Node3D
## Batches the boxes of one set by lighting mode. Physics remains cheap and separate.

const MATTE := 0
const FIXTURE := 1
const BEACON := 2
const SHELL := 3
const UPPER := 4
const PAVERS := 5
const Cutaway := preload("res://remnant/world/cutaway.gdshader")
const Paving := preload("res://remnant/world/station_paving.gdshader")
const Weathering := preload("res://remnant/world/aged_voxels.gdshader")
var _cutaway: ShaderMaterial

## Separate rooms receive their nearest lights even on the per-draw WebGL light budget.
var batch_by_room := false
var _cells: Dictionary = {}
var _fixtures: Array[MultiMeshInstance3D] = []
var _body: StaticBody3D
var _sign_font: Font
var _footprints: Array[Rect2] = []


func b(x: float, y: float, z: float, width: float, height: float, depth: float, tint: String, solid := false, mode := MATTE) -> void:
	box(Vector3(x, y, z), Vector3(width, height, depth), Color(tint), solid, mode)


func box(at: Vector3, size_m: Vector3, tint: Color, solid := false, mode := MATTE, basis := Basis.IDENTITY) -> void:
	var key := Vector3i(floori(at.x/12.0), mode, floori(at.z/12.0)) if batch_by_room else Vector3i(0,mode,0)
	if not _cells.has(key):
		_cells[key] = [[], []]
	_cells[key][0].append(Transform3D(basis.scaled_local(size_m), at))
	_cells[key][1].append(tint)
	if solid:
		add_collision(at, size_m, basis)


func add_collision(at: Vector3, size_m: Vector3, basis := Basis.IDENTITY) -> void:
	if batch_by_room and size_m.y>=0.90 and maxf(size_m.x,size_m.z)>=0.4:
		var half := (basis.x.abs()*size_m.x+basis.y.abs()*size_m.y+basis.z.abs()*size_m.z)*0.5
		var corner := Vector2(at.x-half.x,at.z-half.z)
		_footprints.append(Rect2(corner,Vector2(half.x,half.z)*2.0))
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

func map_walls() -> Array[Rect2]:
	return _footprints

func finish() -> void:
	var meshes: Dictionary = {}
	for key: Vector3i in _cells:
		var mode := key.y
		var instance := MultiMeshInstance3D.new()
		if mode == FIXTURE:
			_fixtures.append(instance)
		if mode != MATTE and mode != SHELL:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not meshes.has(mode):
			meshes[mode] = _cube_for(mode)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = meshes[mode]
		var poses: Array = _cells[key][0]
		var colors: Array = _cells[key][1]
		batch.instance_count = poses.size()
		for i in range(batch.instance_count):
			batch.set_instance_transform(i, poses[i])
			batch.set_instance_color(i, colors[i])
		instance.multimesh = batch
		add_child(instance)
	_cells.clear()

func _cube_for(mode: int) -> BoxMesh:
	var mesh := BoxMesh.new()
	if mode in [UPPER,PAVERS] or (mode==MATTE and batch_by_room):
		var surface := ShaderMaterial.new()
		surface.shader = {UPPER:Cutaway,PAVERS:Paving,MATTE:Weathering}[mode]
		mesh.material = surface
		if mode==UPPER: _cutaway=surface
	else:
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.82
		if mode in [FIXTURE,BEACON]:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = material
	return mesh

func fixtures_on(enabled: bool) -> void:
	for fixture in _fixtures:
		fixture.visible = enabled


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
