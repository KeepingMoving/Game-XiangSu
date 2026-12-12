extends CharacterBody3D

const Avatar = preload("res://village/actors/avatar.gd")
@export_range(2.5, 7.0) var camera_distance: float = 4.5
@export_range(45, 90) var camera_fov: float = 75
@export_range(0.0, 2.5) var shoulder: float = 2.05
@export var sensitivity: float = 0.0028
@onready var pivot: Node3D = $Pivot
@onready var arm: SpringArm3D = $Pivot/Arm
@onready var camera: Camera3D = $Pivot/Arm/Camera3D
var body := Avatar.new()
var stamina: float = 1.0
var resting: float = 0.0
var held: Dictionary = {}
var jump: bool = false
var tuning: Dictionary

func _ready() -> void:
	add_child(body)
	body.setup(false)
	arm.add_excluded_object(get_rid())
	arm.spring_length = camera_distance
	camera.fov = camera_fov
	camera.current = true

func look(delta: Vector2) -> void:
	pivot.rotation.y = wrapf(pivot.rotation.y - delta.x * sensitivity, -PI, PI)
	arm.rotation.x = clampf(arm.rotation.x - delta.y * sensitivity, -1.05, 0.52)

func accept(event: InputEventKey) -> void:
	for action: StringName in [&"forward", &"back", &"left", &"right", &"sprint"]:
		if event.is_action(action):
			if event.pressed:
				held[action] = true
			else:
				held.erase(action)
	if event.is_action_pressed(&"leap"):
		jump = true

func direction() -> Vector2:
	return Vector2(int(held.has(&"right")) - int(held.has(&"left")),
		int(held.has(&"back")) - int(held.has(&"forward"))).normalized()

func stop() -> void:
	held.clear()
	jump = false
	velocity.x = 0.0
	velocity.z = 0.0

func advance(delta: float) -> void:
	_frame_targets()
	var input := direction()
	var move := pivot.basis * Vector3(input.x, 0.0, input.y)
	var sprint: bool = held.has(&"sprint") and stamina > 0.0 and not move.is_zero_approx()
	var speed: float = tuning.sprint_speed if sprint else tuning.walk_speed
	if sprint:
		stamina = maxf(0.0, stamina - delta / tuning.sprint_seconds)
	resting = resting + delta if input.is_zero_approx() else 0.0
	if resting >= tuning.stamina_rest:
		stamina = 1.0
	var plane := Vector2(velocity.x, velocity.z).move_toward(Vector2(move.x, move.z) * speed, tuning.acceleration * delta)
	velocity.x = plane.x
	velocity.z = plane.y
	if is_on_floor():
		velocity.y = tuning.jump_speed if jump else -0.1
	else:
		velocity.y -= tuning.gravity * delta
	jump = false
	move_and_slide()
	if not move.is_zero_approx():
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-move.x, -move.z), minf(1.0, delta * 17.0))
	body.set_motion(plane.length(), not is_on_floor())

func _frame_targets() -> void:
	# The road stays centred. At the square look over the right shoulder.
	var near_square := 1.0 - smoothstep(32.0, 58.0, position.z)
	var offset := shoulder * near_square
	if offset > 0.0:
		var center := pivot.global_position
		var end := center + pivot.global_basis.x * (offset + 0.28)
		var ray := PhysicsRayQueryParameters3D.create(center,end,1)
		var wall := get_world_3d().direct_space_state.intersect_ray(ray)
		if not wall.is_empty():
			offset = maxf(0.0, center.distance_to(wall.position) - 0.28)
	arm.position.x = offset
	# Keep the horizon level even when the spring arm pitches over the shoulder.
	camera.basis = Basis.looking_at(Vector3(-offset, 0, -8.0), arm.global_basis.inverse() * Vector3.UP)
