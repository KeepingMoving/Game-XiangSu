extends CharacterBody3D

const Parts := preload("res://pawn/actors/voxel_parts.gd")
const EYE_HEIGHT := 1.58
const WALK_SPEED := 4.8
const RUN_SPEED := 7.2
const TURN_RATE := 1.9

@export_range(0.0005, 0.008, 0.0001) var mouse_sensitivity := 0.0024
var controls_enabled := true
var _third_person := false
var _pitch := 0.0
var _jump_requested := false
var _walk_phase := 0.0
var _head: Node3D
var _arm: SpringArm3D
var _camera: Camera3D
var _avatar: Node3D
var _hand: Node3D
var _legs: Array[Node3D] = []
var _lenses: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _flame := Parts.paint("ffeaa7", 2.0)
var _unlit := Parts.paint("4c6868")
var _lamp_on := false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.22
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.72
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)
	_head = Parts.joint(self, Vector3.UP * EYE_HEIGHT)
	_arm = SpringArm3D.new()
	var clearance := SphereShape3D.new()
	clearance.radius = 0.19
	_arm.shape = clearance
	_arm.collision_mask = 1
	_arm.margin = 0.08
	_arm.spring_length = 0.0
	_arm.add_excluded_object(get_rid())
	_head.add_child(_arm)
	_camera = Camera3D.new()
	_camera.near = 0.06
	_camera.far = 220.0
	_camera.fov = 74.0
	_arm.add_child(_camera)
	_camera.current = true
	_build_trader()
	_hand = Parts.joint(_camera, Vector3(0.31, -0.32, -0.53))
	_build_lantern(_hand, 0.52)
	Parts.box(_hand, Vector3(0.02, 0.24, 0.03), Vector3(0.10, 0.085, 0.09), Parts.paint("d19366"))
	Parts.box(_hand, Vector3(0.045, 0.15, 0.10), Vector3(0.102, 0.11, 0.18), Parts.paint("3a6669"))
	_light = OmniLight3D.new()
	_light.position = Vector3(0.25, 1.25, -0.66)
	_light.light_color = Color("ffce81")
	_light.light_energy = 2.2
	_light.omni_range = 6.5
	_light.shadow_enabled = false
	add_child(_light)
	set_lamp(_lamp_on)
	_set_view(false)


func camera_node() -> Camera3D:
	return _camera


func is_third_person() -> bool:
	return _third_person


func set_lamp(active: bool) -> void:
	_lamp_on = active
	for lens in _lenses:
		lens.material_override = _flame if active else _unlit
	if _light != null:
		_light.visible = active


## Aim through the crosshair, then measure reach and check occlusion from the player's eyes.
func aim_hit(reach: float = 4.5) -> Dictionary:
	if _camera == null or not is_inside_tree() or reach <= 0.0:
		return {}
	var center := get_viewport().get_visible_rect().size * 0.5
	var origin := _camera.project_ray_origin(center)
	var direction := _camera.project_ray_normal(center)
	var look_end := origin + direction * (reach + _arm.spring_length + 0.6)
	var sight := _ray(origin, look_end)
	var focus: Vector3 = sight.get("position", look_end)
	var eye := to_global(Vector3.UP * EYE_HEIGHT)
	var offset := focus - eye
	if offset.length_squared() < 0.00001:
		return {}
	return _ray(eye, eye + offset.normalized() * minf(reach, offset.length() + 0.045))


func _ray(start: Vector3, end: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.exclude = [get_rid()]
	query.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(query)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.screen_relative.x * mouse_sensitivity)
		_set_pitch(_pitch - event.screen_relative.y * mouse_sensitivity)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_V:
				_set_view(not _third_person)
			KEY_SPACE:
				_jump_requested = true


func _set_pitch(value: float) -> void:
	_pitch = clampf(value, -1.32, 1.32)
	_head.rotation.x = _pitch


func _set_view(third: bool) -> void:
	_third_person = third
	_arm.position.y = 0.37 if third else 0.0
	_arm.spring_length = 3.1 if third else 0.0
	_avatar.visible = third
	_hand.visible = not third


func _physics_process(delta: float) -> void:
	var movement := Vector2.ZERO
	var speed := WALK_SPEED
	if controls_enabled:
		var yaw_axis := _key_axis(KEY_LEFT, KEY_RIGHT)
		rotate_y(-yaw_axis * TURN_RATE * delta)
		_set_pitch(_pitch + _key_axis(KEY_DOWN, KEY_UP) * TURN_RATE * 0.7 * delta)
		movement = Vector2(_key_axis(KEY_A, KEY_D), _key_axis(KEY_W, KEY_S)).normalized()
		if Input.is_physical_key_pressed(KEY_SHIFT):
			speed = RUN_SPEED
	var desired := transform.basis * Vector3(movement.x, 0.0, movement.y) * speed
	velocity.x = move_toward(velocity.x, desired.x, 34.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z, 34.0 * delta)
	if not is_on_floor():
		velocity.y -= 21.0 * delta
	elif controls_enabled and _jump_requested:
		velocity.y = 7.3
	_jump_requested = false
	move_and_slide()
	_animate_walk(delta)


func _key_axis(negative: Key, positive: Key) -> float:
	return float(Input.is_physical_key_pressed(positive)) - float(Input.is_physical_key_pressed(negative))


func _animate_walk(delta: float) -> void:
	var horizontal := Vector2(velocity.x, velocity.z).length()
	var weight := minf(horizontal / WALK_SPEED, 1.0) if is_on_floor() else 0.0
	_walk_phase = fmod(_walk_phase + delta * horizontal * 2.4, TAU)
	var step := sin(_walk_phase) * weight
	_legs[0].rotation.x = step * 0.56
	_legs[1].rotation.x = -step * 0.56
	_hand.position.y = -0.32 + absf(step) * 0.016
	_hand.rotation.z = step * 0.025
	_avatar.visible = _third_person and _arm.get_hit_length() > 0.65


func _build_trader() -> void:
	_avatar = Parts.joint(self, Vector3.ZERO)
	var coat := Parts.paint("386367")
	var hem := Parts.paint("244553")
	var cloth := Parts.paint("b85437")
	var leather := Parts.paint("583c39")
	var skin := Parts.paint("d19366")
	var brass := Parts.paint("e2b660")
	var dark := Parts.paint("332d38")
	for side in [-1.0, 1.0]:
		var leg := Parts.joint(_avatar, Vector3(side * 0.135, 0.71, 0))
		Parts.box(leg, Vector3(0, -0.29, 0), Vector3(0.205, 0.52, 0.22), hem)
		Parts.box(leg, Vector3(0, -0.60, -0.04), Vector3(0.22, 0.19, 0.31), leather)
		_legs.append(leg)
		Parts.box(_avatar, Vector3(side * 0.33, 1.12, 0), Vector3(0.17, 0.43, 0.26), coat)
		Parts.box(_avatar, Vector3(side * 0.33, 0.89, -0.02), Vector3(0.15, 0.13, 0.18), skin)
	Parts.box(_avatar, Vector3(0, 0.98, 0), Vector3(0.53, 0.63, 0.33), coat)
	Parts.box(_avatar, Vector3(0, 0.83, 0), Vector3(0.55, 0.085, 0.35), leather)
	Parts.box(_avatar, Vector3(0.13, 1.025, -0.175), Vector3(0.06, 0.44, 0.025), brass)
	Parts.box(_avatar, Vector3(0, 1.45, -0.012), Vector3(0.36, 0.36, 0.33), skin)
	Parts.box(_avatar, Vector3(0, 1.31, 0), Vector3(0.49, 0.13, 0.38), cloth)
	Parts.box(_avatar, Vector3(-0.20, 1.08, 0.19), Vector3(0.11, 0.44, 0.04), cloth)
	Parts.box(_avatar, Vector3(0, 1.645, 0), Vector3(0.49, 0.09, 0.45), dark)
	Parts.box(_avatar, Vector3(0, 1.72, 0.02), Vector3(0.34, 0.11, 0.29), hem)
	Parts.box(_avatar, Vector3(0, 1.04, 0.215), Vector3(0.38, 0.35, 0.15), leather)
	Parts.box(_avatar, Vector3(0, 1.12, 0.296), Vector3(0.12, 0.07, 0.026), brass)
	_build_lantern(Parts.joint(_avatar, Vector3(0.33, 0.47, -0.08)), 0.83)


func _build_lantern(parent: Node3D, size: float) -> void:
	var lantern := Parts.joint(parent, Vector3.ZERO)
	lantern.scale = Vector3.ONE * size
	var metal := Parts.paint("6d4732")
	var gold := Parts.paint("e4b76c")
	Parts.box(lantern, Vector3(0, 0.055, 0), Vector3(0.31, 0.085, 0.25), metal)
	_lenses.append(Parts.box(lantern, Vector3(0, 0.237, 0), Vector3(0.236, 0.30, 0.186), _unlit))
	for x in [-0.127, 0.127]:
		for z in [-0.107, 0.107]:
			Parts.box(lantern, Vector3(x, 0.235, z), Vector3(0.026, 0.33, 0.023), gold)
	Parts.box(lantern, Vector3(0, 0.42, 0), Vector3(0.315, 0.07, 0.25), metal)
	Parts.box(lantern, Vector3(0, 0.475, 0), Vector3(0.15, 0.045, 0.13), gold)
