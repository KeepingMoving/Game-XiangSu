extends Node3D

const Voxels = preload("res://wu_village/world/voxel_batch.gd")
const GOLD := Color("#b08445")
const TAN := Color("#d8a25a")
const CREAM := Color("#e9cc91")
const DARK := Color("#493426")
const COLLAR := Color("#985b46")
const RELEASE_TIME := 0.24

var _tail: Node3D
var _head: Node3D
var _age := 0.0
var _fed_animation := 0.0
var _base_heading := 0.0
var _charging := false
var _release_remaining := 0.0


func bind_rig(parts: Array[Node3D]) -> void:
	assert(parts.size() == 2)
	_head = parts[0]
	_tail = parts[1]


func build() -> void:
	var material := Voxels.palette_material()
	var body := Voxels.new()
	body.box(Vector3(0, 0.36, 0.03), Vector3(0.35, 0.34, 0.66), GOLD)
	body.box(Vector3(0, 0.43, -0.20), Vector3(0.30, 0.26, 0.27), TAN)
	body.box(Vector3(0, 0.31, -0.23), Vector3(0.26, 0.23, 0.18), CREAM)
	body.box(Vector3(0, 0.49, -0.25), Vector3(0.32, 0.06, 0.23), COLLAR)
	body.box(Vector3(0, 0.435, -0.38), Vector3(0.085, 0.082, 0.048), Color("#e1ae5f"))
	for side: float in [-1.0, 1.0]:
		body.box(Vector3(side * 0.125, 0.125, -0.22), Vector3(0.105, 0.25, 0.13), TAN)
		body.box(Vector3(side * 0.125, 0.067, -0.285), Vector3(0.118, 0.118, 0.156), CREAM)
		body.box(Vector3(side * 0.125, 0.135, 0.265), Vector3(0.16, 0.25, 0.23), GOLD)
	body.attach(self, material)

	_head = Node3D.new()
	_head.position = Vector3(0, 0.59, -0.30)
	add_child(_head)
	var face := Voxels.new()
	face.box(Vector3.ZERO, Vector3(0.32, 0.29, 0.30), TAN)
	face.box(Vector3(0, -0.082, -0.19), Vector3(0.20, 0.133, 0.23), CREAM)
	face.box(Vector3(0, -0.05, -0.30), Vector3(0.12, 0.078, 0.032), DARK)
	for side: float in [-1.0, 1.0]:
		face.box(Vector3(side * 0.098, 0.034, -0.156), Vector3(0.052, 0.045, 0.021), DARK)
		face.box(Vector3(side * 0.126, 0.17, 0.015), Vector3(0.083, 0.20, 0.12), GOLD)
		face.box(Vector3(side * 0.143, 0.274, 0.018), Vector3(0.058, 0.058, 0.083), TAN)
	face.attach(_head, material)

	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.47, 0.34)
	add_child(_tail)
	var curls := Voxels.new()
	curls.box(Vector3(0, 0.04, 0.065), Vector3(0.11, 0.13, 0.18), GOLD)
	curls.box(Vector3(0, 0.14, 0.134), Vector3(0.105, 0.15, 0.12), TAN)
	curls.box(Vector3(0, 0.224, 0.075), Vector3(0.098, 0.088, 0.15), CREAM)
	curls.attach(_tail, material)


func reset_pose(heading: float) -> void:
	_base_heading = heading
	_fed_animation = 0.0
	set_charging(false)
	rotation.y = heading
	_head.rotation = Vector3.ZERO


func feed(toward: Vector3) -> void:
	face_observer(toward)
	_fed_animation = 2.8


func face_observer(toward: Vector3) -> void:
	var direction := toward - global_position
	if Vector2(direction.x, direction.z).length_squared() > 0.05:
		_base_heading = atan2(-direction.x, -direction.z)


func set_charging(value: bool) -> void:
	_charging = value
	_release_remaining = 0.0


func release_charge() -> void:
	_charging = false
	_release_remaining = RELEASE_TIME


func tick(delta: float) -> void:
	_age += delta
	_fed_animation = maxf(0.0, _fed_animation - delta)
	_release_remaining = maxf(0.0, _release_remaining - delta)
	rotation.y = lerp_angle(rotation.y, _base_heading, minf(delta * 7.0, 1.0))
	var eating := _fed_animation > 1.2
	var pitch := (0.26 + cos(_age * 19.0) * 0.10) if eating else sin(_age * 1.8) * 0.05
	if _charging:
		pitch = 0.32
	elif _release_remaining > 0.0:
		pitch = -0.32 * sin(_release_remaining / RELEASE_TIME * PI)
	_head.rotation.x = lerpf(_head.rotation.x, pitch, minf(delta * 10.0, 1.0))
	var wag_speed := 15.0 if _fed_animation > 0.0 else 2.9
	var amplitude := 0.79 if _fed_animation > 0.0 else 0.23
	var tail_heading := 0.06 if _charging else sin(_age * wag_speed) * amplitude
	_tail.rotation.y = lerpf(_tail.rotation.y, tail_heading, minf(delta * 16.0, 1.0))
