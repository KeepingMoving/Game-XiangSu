extends CharacterBody3D

const Tuning = preload("res://wu_village/session/village_tuning.gd")
const Person = preload("res://wu_village/world/villager_model.gd")
const EXPLORATION_SHOULDER := 0.46

var camera: Camera3D
var yaw := 0.0
var pitch := deg_to_rad(-11.5)
var _resting_pitch := deg_to_rad(-11.5)
var tuning: Tuning
var _head: Node3D
var _arm: SpringArm3D
var _model: Person
var _observation_target: Node3D
var _observation_range := 0.0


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
	_arm.position.x = EXPLORATION_SHOULDER
	_arm.spring_length = tuning.camera_distance
	# The additional layer protects the view around dense scenery without changing walkability.
	_arm.collision_mask = 1 | 32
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
	_frame_observation(delta)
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


func push_from(center: Vector3) -> void:
	var offset := global_position - center
	var away := Vector3(offset.x, 0.0, offset.z).normalized()
	if away.is_zero_approx():
		away = -facing()
	move_and_collide(away * 0.95)


func pause_motion() -> void:
	velocity = Vector3.ZERO
	_model.animate(0.0, 0.0)


func relocate(at: Vector3, heading: float) -> void:
	position = at
	pause_motion()
	_arm.position = Vector3(EXPLORATION_SHOULDER,0.0,0.0)
	_arm.spring_length = tuning.camera_distance
	camera.rotation = Vector3.ZERO
	yaw = heading
	pitch = _resting_pitch
	_model.rotation.y = heading
	_apply_look()
	reset_physics_interpolation()


func set_resting_tilt(degrees_down: float) -> void:
	_resting_pitch = -deg_to_rad(degrees_down)
	pitch = _resting_pitch
	_apply_look()


func bind_observation_target(actor: Node3D, distance: float) -> void:
	_observation_target = actor
	_observation_range = distance


func _frame_observation(delta: float) -> void:
	if not is_instance_valid(_observation_target):
		return
	var flat := (_observation_target.global_position-global_position) * Vector3(1,0,1)
	var distance := flat.length()
	var close := 1.0 - smoothstep(_observation_range*0.78, _observation_range, distance)
	var facing_actor := smoothstep(0.48,0.86,facing().dot(flat.normalized()))
	# More space over the shoulder keeps a small animal clear of the tourist's silhouette.
	var observing := close*facing_actor
	var blend := 1.0-exp(-delta*16.0)
	_arm.position.x = lerpf(_arm.position.x, EXPLORATION_SHOULDER + observing*0.94, blend)
	_arm.position.y = lerpf(_arm.position.y, observing*0.38, blend)
	_arm.spring_length = lerpf(_arm.spring_length, lerpf(tuning.camera_distance,1.22,observing),blend)
	# Compensate for the shoulder movement while preserving the player's look input.
	camera.rotation.y = atan2(_arm.position.x-EXPLORATION_SHOULDER, maxf(0.50,distance+camera_clearance()))
	camera.rotation.x = -atan2(_arm.position.y, maxf(0.50,distance+camera_clearance())) - observing*0.065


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
