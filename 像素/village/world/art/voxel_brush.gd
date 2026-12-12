extends RefCounted
## Art coordinates use the north-positive map. Each box is centered in X/Z and sits on y.
## A single colored cube mesh is instanced in 32 m batches near the route; distant
## silhouettes occupy coarser batches. Physical proxies stay outside VisualRoot.

const CELL := 32.0
const FACING := Vector3.UP
var rng := RandomNumberGenerator.new()
var _visual: Node3D
var _walls: StaticBody3D
var _local := Transform3D.IDENTITY
var _ink: Dictionary = {}
var _type := SystemFont.new()
var _groups: Dictionary = {}


func _init(visual: Node3D, walls: StaticBody3D, seed_value: int) -> void:
	_visual = visual
	_walls = walls
	rng.seed = seed_value
	_type.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "PingFang SC", "SimHei"])
	_type.font_weight = 800


func origin(x: float = 0, z: float = 0, yaw: float = 0) -> void:
	_local = Transform3D(Basis(FACING, yaw), Vector3(x, 0, -z))


func box(x: float, y: float, z: float, width: float, height: float, depth: float,
		color: String, tilt: float = 0.0, yaw: float = 0.0) -> void:
	var shape := Basis.from_scale(Vector3(width, height, depth))
	if tilt != 0:
		shape = Basis(Vector3.BACK, tilt) * shape
	if yaw != 0:
		shape = Basis(FACING, yaw) * shape
	var tr := _local * Transform3D(shape, Vector3(x, y + height * 0.5, -z))
	var key := Vector2i(floori(tr.origin.x / CELL), floori(tr.origin.z / CELL))
	if absf(tr.origin.x) > 48 or tr.origin.z < -48 or tr.origin.z > 240:
		key = Vector2i(100 + floori(tr.origin.x / 144), floori(tr.origin.z / 144))
	if not _groups.has(key):
		_groups[key] = []
	if not _ink.has(color):
		_ink[color] = Color.from_string(color, Color.MAGENTA)
	var group: Array = _groups[key]
	group.push_back(tr)
	group.push_back(_ink[color])


func wall(x: float, z: float, width: float, height: float, depth: float, y: float = 0) -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, height, depth)
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = _local * Transform3D(Basis.IDENTITY, Vector3(x, y + height * 0.5, -z))
	_walls.add_child(node)


func sign_text(x: float, y: float, z: float, words: String, size: float, ink: String,
		far: float = 50.0) -> void:
	var text := Label3D.new()
	text.text = words
	text.font = _type
	text.modulate = Color(ink)
	text.font_size = 72
	text.pixel_size = size / 72.0
	text.outline_size = 0
	text.line_spacing = -14
	text.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	text.visibility_range_end = far
	text.visibility_range_end_margin = 2.0
	text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	text.transform = _local * Transform3D(Basis.IDENTITY, Vector3(x, y, -z))
	_visual.add_child(text)


func bake() -> void:
	var surface := StandardMaterial3D.new()
	surface.vertex_color_use_as_albedo = true
	surface.vertex_color_is_srgb = true
	surface.roughness = 1.0
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	cube.material = surface
	for key: Vector2i in _groups:
		var entries: Array = _groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = cube
		mm.instance_count = entries.size() / 2
		for i in mm.instance_count:
			mm.set_instance_transform(i, entries[i * 2])
			mm.set_instance_color(i, entries[i * 2 + 1])
		var batch := MultiMeshInstance3D.new()
		batch.name = "Voxels_%d_%d" % [key.x, key.y]
		batch.multimesh = mm
		if key.x > 90:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(batch)
	_groups.clear()
