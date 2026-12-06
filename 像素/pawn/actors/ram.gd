extends CharacterBody3D

signal player_hit
signal wall_struck(point: Vector3)

const Parts := preload("res://pawn/actors/voxel_parts.gd")
enum Phase { PATROL, WARNING, CHARGING, STUNNED, RESTING }

@export_range(2.0, 14.0) var awareness := 8.0
@export_range(0.65, 2.0) var warning_seconds := 1.25
var target: CharacterBody3D
var _phase := Phase.PATROL
var _origin: Vector3
var _route_index := 0
var _time_left := 0.0
var _cooldown := 1.2
var _hit_recovery := 0.0
var _shell := 2
var _heading := Vector3.FORWARD
var _lure_point: Vector3
var _lure_left := 0.0
var _clock := 0.0
var _model: Node3D
var _neck: Node3D
var _feet: Array[Node3D] = []
var _eye_coat := Parts.paint("88d2be", 0.3)
var _alert_coat := Parts.paint("ff9d43", 1.3)
var _eyes: Array[MeshInstance3D] = []
var _voice: AudioStreamPlayer3D
var _warning_sound: AudioStreamWAV
var _impact_sound: AudioStreamWAV
var _collider: CollisionShape3D
var _ring: MeshInstance3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	floor_snap_length = 0.32
	_origin = global_position
	_collider = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.43
	shape.height = 1.05
	_collider.shape = shape
	_collider.position.y = 0.525
	add_child(_collider)
	_build_model()
	_build_call()


## A silver bell or exposed lamp can draw a charge toward a point. Once charging the ram cannot turn.
func distract(point: Vector3) -> void:
	if _phase == Phase.RESTING or _phase == Phase.CHARGING or global_position.distance_to(point) > 28.0:
		return
	_lure_left = 4.0
	_lure_point = point
	if _phase == Phase.PATROL:
		_start_warning(point)
	elif _phase == Phase.WARNING:
		_face_point(point)


func strike() -> void:
	if _phase == Phase.RESTING or _phase == Phase.CHARGING or _hit_recovery > 0.0:
		return
	_hit_recovery = 0.62
	_shell -= 1
	_play(_impact_sound)
	if _shell <= 0:
		_phase = Phase.RESTING
		_ring.hide()
		_collider.set_deferred("disabled", true)
		velocity = Vector3.ZERO
		_model.rotation.z = 1.12
		_model.position.y = -0.13
		_set_bright_eyes(false)
	else:
		_stun()


func _physics_process(delta: float) -> void:
	if _phase == Phase.RESTING:
		return
	_clock += delta
	_time_left -= delta
	_cooldown -= delta
	_hit_recovery -= delta
	_lure_left -= delta
	var speed := 0.0
	match _phase:
		Phase.PATROL:
			if _lure_left > 0.0:
				_start_warning(_lure_point)
			elif _cooldown <= 0.0 and _target_visible():
				_start_warning(target.global_position)
			else:
				speed = _patrol(delta)
		Phase.WARNING:
			if _time_left <= 0.0:
				_phase = Phase.CHARGING
				_time_left = 0.93
				_lure_left = 0.0
				_ring.hide()
				_play(_impact_sound)
		Phase.CHARGING:
			if _time_left <= 0.0:
				_stun()
			else:
				speed = 10.4
		Phase.STUNNED:
			if _time_left <= 0.0:
				_phase = Phase.PATROL
				_cooldown = 1.65
	velocity.x = _heading.x * speed
	velocity.z = _heading.z * speed
	if not is_on_floor():
		velocity.y -= 21.0 * delta
	move_and_slide()
	if _phase == Phase.CHARGING:
		_resolve_impact()
	if global_position.y < _origin.y - 5.0:
		global_position = _origin + Vector3.UP * 0.3
		velocity = Vector3.ZERO
		_stun()
	_animate(speed)


func _target_visible() -> bool:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return false
	if global_position.distance_squared_to(target.global_position) > awareness * awareness:
		return false
	var query := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 0.82, target.global_position + Vector3.UP * 0.92, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _patrol(delta: float) -> float:
	const STOPS := [Vector3(0.0, 0.0, -1.5), Vector3(1.6, 0.0, 0.5), Vector3(-1.35, 0.0, 1.2)]
	var mark: Vector3 = _origin + STOPS[_route_index]
	var flat := mark - global_position
	flat.y = 0.0
	if flat.length_squared() < 0.26 or is_on_wall():
		_route_index = (_route_index + 1) % STOPS.size()
		return 0.0
	var desired := atan2(-flat.x, -flat.z)
	rotation.y = lerp_angle(rotation.y, desired, clampf(delta * 4.2, 0.0, 1.0))
	_heading = -global_transform.basis.z.normalized()
	return 1.1


func _face_point(point: Vector3) -> void:
	var flat := point - global_position
	flat.y = 0.0
	if flat.length_squared() > 0.01:
		_heading = flat.normalized()
		rotation.y = atan2(-_heading.x, -_heading.z)


func _start_warning(point: Vector3) -> void:
	_face_point(point)
	_phase = Phase.WARNING
	_time_left = warning_seconds
	_set_bright_eyes(true)
	_ring.show()
	_play(_warning_sound)


func _resolve_impact() -> void:
	for index in range(get_slide_collision_count()):
		var contact := get_slide_collision(index)
		if absf(contact.get_normal().y) > 0.70:
			continue
		if contact.get_collider() == target:
			player_hit.emit()
		else:
			wall_struck.emit(contact.get_position() - contact.get_normal() * 0.08)
		_play(_impact_sound)
		_stun()
		return


func _stun() -> void:
	_phase = Phase.STUNNED
	_time_left = 1.6
	_lure_left = 0.0
	_ring.hide()
	_set_bright_eyes(false)


func _set_bright_eyes(active: bool) -> void:
	for eye in _eyes:
		eye.material_override = _alert_coat if active else _eye_coat


func _animate(speed: float) -> void:
	var step := sin(_clock * (16.0 if _phase == Phase.CHARGING else 7.5))
	var amplitude := minf(speed, 1.0) * 0.26
	_model.position.y = absf(step) * amplitude * 0.18
	_neck.rotation.x = 0.36 if _phase == Phase.WARNING or _phase == Phase.CHARGING else -0.06
	_neck.rotation.z = sin(_clock * 16.0) * 0.06 if _phase == Phase.STUNNED else 0.0
	for i in range(_feet.size()):
		_feet[i].rotation.x = step * amplitude * (1.0 if i == 1 or i == 2 else -1.0)
	if _phase == Phase.WARNING:
		_feet[0].rotation.x = sin(_clock * 18.0) * 0.40
		var pulse := 1.0 + 0.08 * sin(_clock * 12.0)
		_ring.scale = Vector3(0.16 * pulse, 0.035, 0.70 * pulse)


func _build_model() -> void:
	var basalt := Parts.paint("454958")
	var shale := Parts.paint("737a83")
	var silver := Parts.paint("aeb3a4")
	var hoof := Parts.paint("302e3b")
	var horn := Parts.paint("c49863")
	var horn_light := Parts.paint("f0cca0")
	_model = Parts.joint(self, Vector3.ZERO)
	Parts.box(_model, Vector3(0, 0.76, 0.06), Vector3(0.82, 0.61, 1.22), basalt)
	Parts.box(_model, Vector3(0, 1.08, 0.10), Vector3(0.70, 0.18, 0.94), shale)
	Parts.box(_model, Vector3(-0.30, 1.12, -0.12), Vector3(0.25, 0.16, 0.37), silver)
	Parts.box(_model, Vector3(0.27, 1.08, 0.34), Vector3(0.22, 0.17, 0.36), silver)
	Parts.box(_model, Vector3(0, 0.79, 0.72), Vector3(0.20, 0.34, 0.20), shale)
	for side in [-1.0, 1.0]:
		for z in [-0.34, 0.43]:
			var foot := Parts.joint(_model, Vector3(side * 0.26, 0.53, z))
			Parts.box(foot, Vector3(0, -0.22, 0), Vector3(0.19, 0.40, 0.22), shale)
			Parts.box(foot, Vector3(0, -0.44, -0.035), Vector3(0.22, 0.16, 0.30), hoof)
			_feet.append(foot)
	_neck = Parts.joint(_model, Vector3(0, 0.97, -0.50))
	Parts.box(_neck, Vector3(0, 0.09, -0.25), Vector3(0.53, 0.50, 0.48), shale)
	Parts.box(_neck, Vector3(0, -0.07, -0.53), Vector3(0.37, 0.25, 0.25), basalt)
	Parts.box(_neck, Vector3(0, -0.19, -0.51), Vector3(0.21, 0.12, 0.17), silver)
	for side in [-1.0, 1.0]:
		_eyes.append(Parts.box(_neck, Vector3(side * 0.18, 0.11, -0.503), Vector3(0.094, 0.075, 0.032), _eye_coat))
		# Angular horn curl: crown, sweep, heel and pale turned tip.
		Parts.box(_neck, Vector3(side * 0.32, 0.30, -0.20), Vector3(0.22, 0.22, 0.30), horn)
		Parts.box(_neck, Vector3(side * 0.40, 0.34, -0.02), Vector3(0.19, 0.16, 0.22), horn_light)
		Parts.box(_neck, Vector3(side * 0.44, 0.14, 0.06), Vector3(0.17, 0.29, 0.16), horn)
		Parts.box(_neck, Vector3(side * 0.46, -0.04, -0.05), Vector3(0.15, 0.14, 0.32), horn)
		Parts.box(_neck, Vector3(side * 0.465, 0.04, -0.23), Vector3(0.12, 0.19, 0.14), horn_light)
	# A warm marker just ahead of the hooves makes the locked charge heading readable from above.
	_ring = Parts.box(_model, Vector3(0, 0.037, -1.03), Vector3(0.16, 0.035, 0.70), _alert_coat)
	_ring.hide()


func _build_call() -> void:
	_voice = AudioStreamPlayer3D.new()
	_voice.position.y = 0.9
	_voice.unit_size = 4.2
	_voice.max_distance = 26.0
	_voice.volume_db = -11.0
	add_child(_voice)
	_warning_sound = _make_sound(true)
	_impact_sound = _make_sound(false)


func _make_sound(warning: bool) -> AudioStreamWAV:
	const RATE := 16000
	var duration := 0.42 if warning else 0.19
	var samples := int(duration * RATE)
	var raw := PackedByteArray()
	raw.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / RATE
		var value: float
		if warning:
			var beat := t if t < 0.20 else t - 0.20
			var envelope := minf(beat * 180.0, 1.0) * exp(-beat * 24.0)
			value = envelope * (sin(TAU * 390.0 * t) + sin(TAU * 587.0 * t) * 0.39) * 0.53
		else:
			value = sin(TAU * (121.0 * t - 142.0 * t * t)) * minf(t * 260.0, 1.0) * exp(-t * 22.0) * 0.74
		raw.encode_s16(i * 2, int(value * 32767.0))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	sample.data = raw
	return sample


func _play(sample: AudioStreamWAV) -> void:
	if _voice != null:
		_voice.stream = sample
		_voice.play()
