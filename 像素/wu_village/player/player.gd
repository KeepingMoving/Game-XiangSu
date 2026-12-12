extends CharacterBody3D

const Bounds = preload("res://wu_village/world/landscape/p1_bounds.gd")
const Movement = preload("movement.gd")
@export var settings: Movement
@onready var pivot: Node3D = $View
@onready var arm: SpringArm3D = $View/Arm
@onready var camera: Camera3D = $View/Arm/Camera
var model: Node3D
var keys := {}
var last_safe := Vector3.ZERO
var yaw := -2.18
var pitch := -0.125
var jump_pending := false
var _probe := PhysicsShapeQueryParameters3D.new()
var _close_clearance := SphereShape3D.new()
var _normal_clearance: Shape3D

func _ready() -> void:
	_probe.collision_mask = arm.collision_mask
	_close_clearance.radius = 0.23
	_normal_clearance = arm.shape
	arm.spring_length = settings.boom
	arm.position.x = settings.shoulder
	arm.add_excluded_object(get_rid())
	camera.fov = settings.fov
	camera.rotation.y = -0.181
	look(Vector2.ZERO)

func reset_at(point: Vector3) -> void:
	position = point
	clear_input()
	velocity = Vector3.ZERO
	last_safe = point
	yaw = -2.18
	pitch = -0.125
	look(Vector2.ZERO)
	if model:
		model.rotation.y = yaw

func look(relative: Vector2) -> void:
	yaw -= relative.x * settings.sensitivity
	pitch = clampf(pitch - relative.y * settings.sensitivity, -1.13, 0.48)
	pivot.rotation = Vector3(pitch,yaw,0)
	# Keep yaw on a separate axis from pitch, even looking behind the player.
	pivot.rotation_order = EULER_ORDER_YXZ

func _fit_shoulder() -> void:
	# SpringArm checks the backwards sweep. It cannot sweep out of a wall
	# that already surrounds its origin, so clear the lateral offset first.
	var space := get_world_3d().direct_space_state
	_probe.shape = _close_clearance
	_probe.transform = pivot.global_transform
	_probe.motion = pivot.global_basis.x * settings.shoulder
	var fraction := space.cast_motion(_probe)[0]
	arm.position.x = settings.shoulder * fraction
	_probe.motion = Vector3.ZERO
	_probe.transform = arm.global_transform
	_probe.shape = _normal_clearance
	arm.shape = _normal_clearance if space.intersect_shape(_probe, 1).is_empty() else _close_clearance

func press(key: int, down: bool) -> void:
	keys[key] = down
	if key == KEY_SPACE and down:
		jump_pending = true

func clear_input() -> void:
	keys.clear()
	velocity.x = 0
	velocity.z = 0
	jump_pending = false
	if model:
		model.set_motion(0)

func _held(key: int) -> int:
	return int(keys.get(key,false))

func step(delta: float) -> void:
	if not Bounds.contains(position):
		reset_at(Vector3.ZERO)
	elif position.y < -3.0:
		reset_at(last_safe)
	var move := Vector3(_held(KEY_D)-_held(KEY_A),0,_held(KEY_S)-_held(KEY_W))
	move = move.normalized().rotated(Vector3.UP, yaw)
	var speed := settings.run if _held(KEY_SHIFT) else settings.walk
	velocity.x = move.x * speed
	velocity.z = move.z * speed
	if is_on_floor():
		if position.y < 0.16:
			last_safe = position
		velocity.y = settings.jump if jump_pending else 0.0
	else:
		velocity.y -= settings.gravity * delta
	jump_pending = false
	move_and_slide()
	_fit_shoulder()
	if model:
		if move != Vector3.ZERO:
			model.rotation.y = lerp_angle(model.rotation.y,atan2(-move.x,-move.z),minf(1,delta * 17))
		model.set_motion(Vector2(velocity.x,velocity.z).length())
		model.visible = arm.get_hit_length() > 1.22
