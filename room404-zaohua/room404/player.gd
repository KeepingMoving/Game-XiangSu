extends CharacterBody3D

signal stepped(kind: String)
signal reached_platform
signal fell

const SPEED := 4.8
var jump_multiplier: float = 1.0
const EYE := 1.60
const REACH := 2.48
const ASSIST := 0.25
const STEP := 1.58
var camera := Camera3D.new()
var inverted := false
var yaw := 0.0
var pitch := 0.0
var moving := false
var touch := Vector2.ZERO
var touch_turn := Vector2.ZERO
var _coyote := 0.0
var _stride := 0.0
var _bob := 0.0
var _sway := 0.0
var _jump := false
var _airborne := false
var _roll := 0.0
var _shock := 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := CapsuleShape3D.new()
	shape.radius = 0.30
	shape.height = 1.75
	var volume := CollisionShape3D.new()
	volume.shape = shape
	add_child(volume)
	volume.position.y = 0.875
	add_child(camera)
	camera.near = 0.035
	camera.fov = 70.0
	camera.far = 40.0
	floor_snap_length = 0.12
	floor_stop_on_slope = true

func spawn(reverse: bool) -> void:
	inverted = reverse
	up_direction = Vector3.DOWN if inverted else Vector3.UP
	position = Vector3(0, 3.59 if inverted else 0.01, 2.2)
	yaw = 0.0
	pitch = 0.018
	_coyote = 0
	_stride = 0
	_bob = 0
	_sway = 0
	_shock = 0
	_airborne = false
	_roll = PI if inverted else 0.0
	clear_input()
	_view()

func clear_input() -> void:
	touch = Vector2.ZERO
	touch_turn = Vector2.ZERO
	velocity = Vector3.ZERO
	_jump = false
	moving = false

func look(amount: Vector2, gain: float) -> void:
	yaw = wrapf(yaw - amount.x * gain * (-1 if inverted else 1), -PI, PI)
	pitch = clampf(pitch - amount.y * gain, -1.49, 1.49)
	_view()

func jump() -> void:
	_jump = true

func bump(strength: float) -> void:
	_shock = strength

func _view() -> void:
	basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, _roll)
	camera.position = Vector3(_sway * 0.35, EYE + _bob, 0)
	camera.rotation = Vector3(pitch + _shock, 0, _sway * 0.36 + _shock * 0.17)

func advance(dt: float, speed: float) -> void:
	var amount := touch_turn * (1.0 - exp(-24.0 * dt))
	touch_turn -= amount
	look(amount, 0.00265 * speed)
	var keys := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	var move := (touch + keys).limit_length()
	var dir := basis * Vector3(move.x, 0.0, move.y)
	var target := dir * SPEED
	velocity.x = move_toward(velocity.x, target.x, dt * 30.0)
	velocity.z = move_toward(velocity.z, target.z, dt * 30.0)
	_coyote = 0.12 if is_on_floor() else maxf(_coyote - dt, 0)
	if _jump and _coyote > 0:
		velocity.y = up_direction.y * (6.55 if inverted else 5.2 * jump_multiplier)
		_coyote = 0.0
		_airborne = true
		stepped.emit("jump")
	else:
		velocity.y = clampf(velocity.y - up_direction.y * 18.0 * dt, -20.0, 20.0)
	_jump = false
	move_and_slide()
	if position.y < -0.35 or position.y > 4.0:
		fell.emit()
		return
	if is_on_floor() and _airborne:
		_airborne = false
		stepped.emit("land")
		if inverted:
			for i in get_slide_collision_count():
				var hit := get_slide_collision(i)
				if hit.get_normal().dot(up_direction) > 0.8 and hit.get_collider().get_meta("platform", false):
					reached_platform.emit()
					break
	var distance := Vector2(velocity.x, velocity.z).length() * dt
	moving = distance > 0.002 and is_on_floor()
	if moving:
		var prev := floori(_stride / STEP)
		_stride += distance
		if floori(_stride / STEP) != prev:
			stepped.emit("step" + str(randi_range(1, 3)))
	_bob = lerpf(_bob, 0.028 * sin(_stride * TAU / STEP) if moving else 0.0, 0.28)
	_sway = lerpf(_sway, 0.018 * cos(_stride * PI / STEP) if moving else 0.0, 0.35)
	_shock *= exp(-20.0 * dt)
	_view()

# Interactions can reach the visible handle of a wide object, including the door
# from directly underneath its sign. A solid nearer prop always occludes the ray.
func focus(points: Dictionary, game: Variant) -> Dictionary:
	var eye := camera.global_position
	var forward := -camera.global_basis.z
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + forward * 14, 1))
	var length := eye.distance_to(hit.position) if hit else 14.0
	var direct := String(hit.collider.get_meta("tag", "")) if hit else ""
	var use_tag := ""
	var fire_tag := direct
	var best_score := -1.0
	var closest := 100.0
	var reach := 3.4 if inverted else REACH
	if length <= reach and not game.prompt(direct).is_empty():
		use_tag = direct
		best_score = 1.01
	for key: String in points:
		var offset: Vector3 = points[key] - eye
		var distance := offset.length()
		var along := offset.dot(forward)
		if along <= 0.02:
			continue
		var cosine := along / distance
		var radial := (offset - forward * along).length()
		var occluded := along > length + 0.52 and direct != key
		if not occluded and distance <= reach and cosine >= (0.966 if game.mobile else 0.972) and cosine > best_score:
			if not game.prompt(key).is_empty():
				use_tag = key
				best_score = cosine
		# Swept sphere around the sight line, restricted to the first surface.
		if not occluded and radial <= (ASSIST if game.mobile else 0.135) and along < closest:
			if direct.is_empty() or direct == "floor" or key in ["flyer", "contract", "ceiling"]:
				fire_tag = key
				closest = along
	return {"use":use_tag, "fire":fire_tag, "point":hit.position if hit else eye + forward * 8}
