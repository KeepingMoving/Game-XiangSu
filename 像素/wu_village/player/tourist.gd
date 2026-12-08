extends CharacterBody3D

const Tuning = preload("res://wu_village/session/village_tuning.gd")
const Person = preload("res://wu_village/world/villager_model.gd")

var camera: Camera3D
var yaw := 0.0
var pitch := deg_to_rad(-11.5)
var _resting_pitch := deg_to_rad(-11.5)
var tuning: Tuning
var _head: Node3D
var _arm: SpringArm3D
var _model: Person


func build(values: Tuning, visual: Script = null) -> void:
	tuning = values
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.27
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.70
	capsule.radius = 0.35
	collider.shape = capsule
	collider.position.y = 0.85
	add_child(collider)
	_model = Person.new()
	add_child(_model)
	if visual:
		_model.bind_player_rig(visual.build_player(_model))
	else:
		_model.build(&"player")
	_head = Node3D.new()
	_head.position.y = 1.52
	add_child(_head)
	_arm = SpringArm3D.new()
	_arm.position.x = 0.46
	_arm.spring_length = tuning.camera_distance
	_arm.collision_mask = 1
	_arm.margin = 0.13
	var spring_shape := SphereShape3D.new()
	spring_shape.radius = 0.18
	_arm.shape = spring_shape
	_head.add_child(_arm)
	camera = Camera3D.new()
	camera.fov = tuning.camera_fov
	camera.near = 0.08
	camera.far = 133
	_arm.add_child(camera)
	camera.make_current()
	_apply_look()


func turn(radians: Vector2) -> void:
	yaw = wrapf(yaw - radians.x, -PI, PI)
	pitch = clampf(pitch - radians.y, deg_to_rad(-55), deg_to_rad(48))
	_apply_look()


func tick(delta: float, stick: Vector2, sprint: bool, jumping: bool, boosted := false) -> void:
	var direction := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	var speed := tuning.sprint_speed if sprint else tuning.walk_speed
	var target := direction * (tuning.drink_speed if boosted else speed)
	var rate := tuning.acceleration if not stick.is_zero_approx() else tuning.braking
	var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2(target.x, target.z), rate * delta)
	velocity.x = flat.x
	velocity.z = flat.y
	if is_on_floor():
		velocity.y = tuning.jump_speed if jumping else -0.1
	else:
		velocity.y -= tuning.gravity * delta
	move_and_slide()
	var actual := Vector2(get_real_velocity().x, get_real_velocity().z)
	if actual.length_squared() > 0.10:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-actual.x, -actual.y), minf(delta * 14.0, 1.0))
	_model.animate(delta, actual.length(), not is_on_floor())


func pause_motion() -> void:
	velocity = Vector3.ZERO
	_model.animate(0.0, 0.0)


func relocate(at: Vector3, heading: float) -> void:
	position = at
	pause_motion()
	yaw = heading
	pitch = _resting_pitch
	_model.rotation.y = heading
	_apply_look()
	reset_physics_interpolation()


func set_resting_tilt(degrees_down: float) -> void:
	_resting_pitch = -deg_to_rad(degrees_down)
	pitch = _resting_pitch
	_apply_look()


func display_cane(value: bool) -> void:
	_model.carried.visible = value


func drink(energy: bool) -> void:
	_model.play_drink(energy)


func facing() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, yaw)


func body_facing() -> Vector3:
	return -_model.global_transform.basis.z


func camera_clearance() -> float:
	return _arm.get_hit_length()


func _apply_look() -> void:
	_head.rotation.y = yaw
	_arm.rotation.x = pitch
