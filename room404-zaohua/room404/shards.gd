extends MultiMeshInstance3D
## Fixed step ballistic debris, stored in one GPU batch. No collision cost for the player.
const MAX_COUNT := 300
const LIFETIME := 2.5
var _poses: Array[Transform3D] = []
var _speed := PackedVector3Array()
var _spin := PackedVector3Array()
var _life := PackedFloat32Array()
var _n := 0
var reverse := false

func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var box := BoxMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://room404/enamel_3d.gdshader")
	paint.set_shader_parameter("pieces",true)
	box.material = paint
	multimesh.mesh = box
	multimesh.instance_count = MAX_COUNT
	multimesh.visible_instance_count = 0
	_poses.resize(MAX_COUNT)
	_speed.resize(MAX_COUNT)
	_spin.resize(MAX_COUNT)
	_life.resize(MAX_COUNT)
	cast_shadow = SHADOW_CASTING_SETTING_OFF

func reset() -> void:
	_n = 0
	multimesh.visible_instance_count = 0

func burst(pos: Vector3, count: int, tint: Color) -> void:
	if _n + count > MAX_COUNT:
		reset()
	for i in range(_n, _n + count):
		var offset := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
		_poses[i] = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * randf_range(0.035, 0.124)), pos + offset * 0.19)
		_speed[i] = offset * 3.7 + (Vector3.DOWN if reverse else Vector3.UP) * 3.55
		_spin[i] = offset.normalized()
		_life[i] = randf_range(1.55, LIFETIME)
		var c := tint if i % 3 else Color.from_hsv(randf(), 0.65, 1.0)
		multimesh.set_instance_color(i, c.lightened(randf_range(-0.2, 0.32)))
		multimesh.set_instance_transform(i, _poses[i])
	_n += count
	multimesh.visible_instance_count = _n

func _physics_process(delta: float) -> void:
	var alive := false
	for i in _n:
		if _life[i] <= 0:
			continue
		_life[i] -= delta
		alive = true
		var pose := _poses[i]
		var vel := _speed[i]
		vel.y += (17 if reverse else -17) * delta
		pose.origin += vel * delta
		for axis in 3:
			var limit := 3.91 if axis != 1 else 3.55
			var bottom := -3.91 if axis != 1 else 0.055
			if pose.origin[axis] < bottom or pose.origin[axis] > limit:
				pose.origin[axis] = clampf(pose.origin[axis], bottom, limit)
				vel[axis] *= -0.48
				vel *= 0.74
		pose.basis = pose.basis.rotated(_spin[i], delta * minf(vel.length()*2, 12.0))
		_speed[i] = vel
		_poses[i] = pose
		pose.basis = pose.basis.scaled(Vector3.ONE * clampf(_life[i]*2.5, 0.0, 1.0))
		multimesh.set_instance_transform(i, pose)
	if not alive and _n:
		reset()
