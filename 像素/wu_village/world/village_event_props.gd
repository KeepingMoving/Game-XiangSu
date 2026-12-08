extends Node3D

signal chicken_pose_changed(charging: bool, releasing: bool)

const Voxels = preload("res://wu_village/world/voxel_batch.gd")
const ROPE_RED := Color("#ab3d32")
const WOOD := Color("#654537")
const DARK_WOOD := Color("#4c3831")
const STONE := Color("#958d7e")
const FEATHER := Color("#e8d8b5")
const WING_FEATHER := Color("#ba966a")
const CHICKEN_COMB := Color("#aa4337")
const CHICKEN_FOOT := Color("#c48b48")
const WARNING_AMBER := Color("#f9bc61")
const WARNING_RELEASE := Color("#d2abf4")
const RELEASE_TIME := 0.28

var _chicken: Node3D
var _chicken_body: Node3D
var _chicken_head: Node3D
var _chicken_wings: Array[Node3D] = []
var _warning: MeshInstance3D
var _warning_material: StandardMaterial3D
var _release_remaining := 0.0
var _warning_radius := 1.0
var _chicken_charging := false
var _chicken_releasing := false
var _idle_seconds := 0.0


func build(tree_at: Vector3, chicken_at: Vector3, hall_at: Vector3, scroll_at: Vector3,
		material: StandardMaterial3D, use_authored_rope := false) -> void:
	var static_props := Voxels.new()
	if not use_authored_rope:
		_red_rope(static_props, tree_at)
	_temple_front(static_props, hall_at, scroll_at)
	static_props.attach(self, material)
	_build_chicken(chicken_at, material)
	_build_warning()


func bind_authored_chicken(actor: Node3D) -> void:
	_chicken = actor
	_build_warning()


func show_warning(center: Vector3, radius: float) -> void:
	_place_ring(center, radius)
	_warning_material.albedo_color = WARNING_AMBER
	_release_remaining = 0.0
	_chicken_charging = _is_chicken_center(center)
	_chicken_releasing = false
	chicken_pose_changed.emit(_chicken_charging, false)


func pulse_warning(center: Vector3, radius: float) -> void:
	_place_ring(center, radius)
	_warning_material.albedo_color = WARNING_RELEASE
	_release_remaining = RELEASE_TIME
	_chicken_charging = false
	_chicken_releasing = _is_chicken_center(center)
	chicken_pose_changed.emit(false, _chicken_releasing)


func hide_warning() -> void:
	_warning.hide()
	_release_remaining = 0.0
	_chicken_charging = false
	_chicken_releasing = false
	chicken_pose_changed.emit(false, false)


func _place_ring(center: Vector3, radius: float) -> void:
	_warning_radius = radius
	_warning.global_position = Vector3(center.x, center.y + 0.105, center.z)
	_warning.scale = Vector3(radius, 0.17, radius)
	_warning.show()


func _is_chicken_center(center: Vector3) -> bool:
	return Vector2(center.x, center.z).distance_squared_to(
		Vector2(_chicken.global_position.x, _chicken.global_position.z)) < 0.01


func _process(delta: float) -> void:
	if _chicken == null:
		return
	_idle_seconds += delta
	if _release_remaining > 0.0:
		_release_remaining = maxf(0.0, _release_remaining - delta)
		var progress := 1.0 - _release_remaining / RELEASE_TIME
		var color := WARNING_RELEASE
		color.a = 1.0 - progress
		_warning_material.albedo_color = color
		var spread := _warning_radius * lerpf(0.58, 1.07, progress)
		_warning.scale = Vector3(spread, 0.17, spread)
		if _release_remaining <= 0.0:
			hide_warning()
	if not _chicken_body:
		return

	var peck := pow(maxf(0.0, sin(_idle_seconds * 2.75)), 6.0)
	var body_height := 0.0
	var head_pitch := -0.82 * peck
	var wing_angle := 0.0
	if _chicken_charging:
		body_height = -0.075
		head_pitch = 0.20
		wing_angle = 0.38
	elif _chicken_releasing:
		body_height = sin(_release_remaining / RELEASE_TIME * PI) * 0.22
		head_pitch = 0.30
		wing_angle = 1.04
	var blend := minf(delta * 14.0, 1.0)
	_chicken_body.position.y = lerpf(_chicken_body.position.y, body_height, blend)
	_chicken_head.rotation.x = lerpf(_chicken_head.rotation.x, head_pitch, blend)
	_chicken_wings[0].rotation.z = lerpf(_chicken_wings[0].rotation.z, -wing_angle, blend)
	_chicken_wings[1].rotation.z = lerpf(_chicken_wings[1].rotation.z, wing_angle, blend)


func _red_rope(mesh: Voxels, tree_at: Vector3) -> void:
	# The broad knot and two uneven ends read from the plaza approach.
	var at := tree_at + Vector3(0.08, 1.53, 0.0)
	mesh.box(at + Vector3(0.0, 0.0, 0.36), Vector3(0.76, 0.115, 0.055), ROPE_RED,
		Basis(Vector3.BACK, 0.10))
	for side: float in [-1.0, 1.0]:
		mesh.box(at + Vector3(side * 0.366, 0.0, 0.04), Vector3(0.055, 0.105, 0.67),
			ROPE_RED.darkened(0.18))
	mesh.box(at + Vector3(0.12, -0.005, 0.401), Vector3(0.23, 0.18, 0.10), ROPE_RED.lightened(0.12))
	mesh.box(at + Vector3(0.025, -0.30, 0.413), Vector3(0.13, 0.59, 0.052), ROPE_RED,
		Basis(Vector3.BACK, -0.18))
	mesh.box(at + Vector3(0.232, -0.21, 0.411), Vector3(0.115, 0.43, 0.048), ROPE_RED.darkened(0.12),
		Basis(Vector3.BACK, 0.26))
	for offset: Vector3 in [Vector3(-0.82, 3.45, 0.10), Vector3(0.74, 3.58, 0.09)]:
		mesh.box(tree_at + offset, Vector3(0.125, 0.71, 0.052), ROPE_RED,
			Basis(Vector3.BACK, offset.x * 0.15))


func _temple_front(mesh: Voxels, hall_at: Vector3, scroll_at: Vector3) -> void:
	var door := hall_at + Vector3(0, 0, 3.14)
	# A shallow landing and closed door overlay the existing colliding wall.
	mesh.box(door + Vector3(0, 0.035, 0.34), Vector3(3.70, 0.070, 0.80), STONE.darkened(0.16))
	mesh.box(door + Vector3(0, 0.078, 0.13), Vector3(3.45, 0.066, 0.55), STONE)
	mesh.box(door + Vector3(0, 1.19, 0.025), Vector3(2.48, 2.29, 0.155), DARK_WOOD)
	mesh.box(door + Vector3(0, 2.34, 0.12), Vector3(2.88, 0.19, 0.22), WOOD)
	for side: float in [-1.0, 1.0]:
		mesh.box(door + Vector3(side * 1.16, 1.21, 0.13), Vector3(0.18, 2.35, 0.22), WOOD)
		mesh.box(door + Vector3(side * 0.55, 1.16, 0.115), Vector3(1.01, 2.06, 0.10), Color("#795241"))
		for slat in 4:
			var slot_x := 0.17 + 0.23 * slat
			mesh.box(door + Vector3(side * slot_x, 1.16, 0.175), Vector3(0.021, 1.99, 0.023), DARK_WOOD)
		mesh.box(door + Vector3(side * 0.18, 1.15, 0.20), Vector3(0.09, 0.14, 0.05), Color("#b89b5b"))
		_lantern(mesh, door + Vector3(side * 1.68, 2.36, 0.30))
	_lectern(mesh, scroll_at)


func _lantern(mesh: Voxels, at: Vector3) -> void:
	mesh.box(at + Vector3(0, 0.28, -0.09), Vector3(0.14, 0.08, 0.30), DARK_WOOD)
	mesh.box(at + Vector3(0, 0.12, 0), Vector3(0.045, 0.34, 0.045), DARK_WOOD)
	mesh.box(at + Vector3(0, -0.14, 0), Vector3(0.36, 0.32, 0.29), ROPE_RED)
	mesh.box(at + Vector3(0, -0.14, 0.026), Vector3(0.29, 0.24, 0.28), Color("#cf6849"))
	mesh.box(at + Vector3(0, 0.034, 0), Vector3(0.25, 0.046, 0.22), DARK_WOOD)
	mesh.box(at + Vector3(0, -0.304, 0), Vector3(0.24, 0.05, 0.22), DARK_WOOD)
	mesh.box(at + Vector3(0, -0.38, 0), Vector3(0.045, 0.105, 0.05), Color("#cda054"))


func _lectern(mesh: Voxels, at: Vector3) -> void:
	mesh.box(at + Vector3(0, 0.068, 0), Vector3(0.60, 0.14, 0.49), STONE)
	mesh.box(at + Vector3(0, 0.49, -0.04), Vector3(0.35, 0.82, 0.32), WOOD)
	var deck_angle := Basis(Vector3.RIGHT, -0.26)
	mesh.box(at + Vector3(0, 0.96, -0.02), Vector3(0.78, 0.086, 0.55), DARK_WOOD, deck_angle)
	mesh.box(at + Vector3(0, 1.013, -0.034), Vector3(0.55, 0.055, 0.36), Color("#e4c796"), deck_angle)
	mesh.box(at + Vector3(0, 1.043, -0.033), Vector3(0.016, 0.016, 0.32), Color("#a89069"), deck_angle)
	for row in 4:
		mesh.box(at + Vector3(-0.12, 1.05 - row * 0.015, -0.14 + row * 0.056),
			Vector3(0.16, 0.014, 0.012), Color("#a28a64"), deck_angle)
	mesh.box(at + Vector3(0.18, 1.053, -0.083), Vector3(0.076, 0.019, 0.062), ROPE_RED, deck_angle)


func _build_chicken(at: Vector3, material: StandardMaterial3D) -> void:
	_chicken = Node3D.new()
	_chicken.name = "Chicken"
	_chicken.position = at
	_chicken.rotation.y = -2.49
	add_child(_chicken)
	var legs := Voxels.new()
	for side: float in [-1.0, 1.0]:
		legs.box(Vector3(side * 0.113, 0.15, 0.035), Vector3(0.055, 0.25, 0.057), CHICKEN_FOOT)
		legs.box(Vector3(side * 0.113, 0.047, -0.031), Vector3(0.108, 0.055, 0.15), CHICKEN_FOOT)
	legs.attach(_chicken, material)
	_chicken_body = Node3D.new()
	_chicken_body.name = "Body"
	_chicken.add_child(_chicken_body)
	var body := Voxels.new()
	body.box(Vector3(0, 0.41, 0.045), Vector3(0.37, 0.37, 0.51), FEATHER)
	body.box(Vector3(0, 0.48, -0.17), Vector3(0.29, 0.34, 0.24), FEATHER.lightened(0.14))
	body.box(Vector3(0, 0.59, 0.31), Vector3(0.27, 0.20, 0.25), WING_FEATHER)
	body.box(Vector3(0, 0.69, 0.394), Vector3(0.19, 0.15, 0.19), WING_FEATHER.darkened(0.15))
	body.attach(_chicken_body, material)
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "LeftWing" if side < 0.0 else "RightWing"
		wing.position = Vector3(side * 0.18, 0.54, 0.05)
		_chicken_body.add_child(wing)
		var feathers := Voxels.new()
		feathers.box(Vector3(side * 0.038, -0.093, 0.018), Vector3(0.080, 0.20, 0.35), WING_FEATHER)
		feathers.box(Vector3(side * 0.057, -0.075, 0.060), Vector3(0.068, 0.12, 0.25), FEATHER)
		feathers.attach(wing, material)
		_chicken_wings.append(wing)
	_chicken_head = Node3D.new()
	_chicken_head.name = "Head"
	_chicken_head.position = Vector3(0, 0.58, -0.23)
	_chicken_body.add_child(_chicken_head)
	var head := Voxels.new()
	head.box(Vector3(0, 0.12, -0.053), Vector3(0.24, 0.24, 0.25), FEATHER.lightened(0.14))
	head.box(Vector3(0, 0.133, -0.198), Vector3(0.115, 0.070, 0.083), CHICKEN_FOOT)
	head.box(Vector3(0, 0.064, -0.172), Vector3(0.075, 0.059, 0.05), CHICKEN_COMB)
	head.box(Vector3(0, 0.271, -0.053), Vector3(0.070, 0.070, 0.21), CHICKEN_COMB)
	head.box(Vector3(0, 0.316, -0.088), Vector3(0.060, 0.052, 0.069), CHICKEN_COMB)
	for side: float in [-1.0, 1.0]:
		head.box(Vector3(side * 0.119, 0.153, -0.107), Vector3(0.026, 0.044, 0.049), DARK_WOOD)
	head.attach(_chicken_head, material)


func _build_warning() -> void:
	var ring := TorusMesh.new()
	ring.outer_radius = 1.0
	ring.inner_radius = 0.945
	ring.rings = 32
	ring.ring_segments = 8
	_warning_material = StandardMaterial3D.new()
	_warning_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_warning_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_warning_material.albedo_color = WARNING_AMBER
	_warning = MeshInstance3D.new()
	_warning.name = "WarningRing"
	_warning.mesh = ring
	_warning.material_override = _warning_material
	_warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_warning.hide()
	add_child(_warning)
