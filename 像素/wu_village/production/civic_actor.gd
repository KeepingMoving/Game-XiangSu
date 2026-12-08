extends "res://wu_village/world/villager_model.gd"

const DIRECTOR := preload("res://wu_village/production/models/char_director.glb")
const FARMER := preload("res://wu_village/production/models/char_farmer.glb")
const CaneFarmer := preload("res://wu_village/incident/cane_farmer.gd")

var _role: StringName
var _head: Node3D
var _clock := 0.0
var _look_up := 0.0
var _caught_pose := 0.0


func build(role: StringName) -> void:
	assert(role == &"director" or role == &"farmer")
	_role = role
	var scene := (FARMER if role == &"farmer" else DIRECTOR).instantiate()
	add_child(scene)
	var actor := scene.get_node("char_farmer" if role == &"farmer" else "char_director")
	_head = actor.get_node("Head")
	for joint in ["ArmLeft", "LegLeft", "ArmRight", "LegRight"]:
		_limbs.append(actor.get_node(joint))
	if role == &"farmer":
		var controller := get_parent() as CaneFarmer
		if controller:
			controller.chase_started.connect(_raise_head)
			controller.player_captured.connect(_show_capture)
		set_process(false)
	else:
		_limbs[0].rotation.x = 0.38
		_limbs[2].rotation.x = 0.56


func _process(delta: float) -> void:
	# The stationary director periodically looks up from the folder and offers the papers.
	_clock = fmod(_clock + delta, 7.4)
	var gesture := smoothstep(3.9, 4.6, _clock) * (1.0 - smoothstep(5.4, 6.1, _clock))
	_head.rotation.x = -0.08 + sin(_clock * 2.55) * 0.035 + gesture * 0.16
	_head.rotation.y = sin(_clock * TAU / 7.4) * 0.10
	_limbs[0].rotation.x = 0.38 + gesture * 0.27
	_limbs[2].rotation.x = 0.56 + sin(_clock * 1.52) * 0.042


func _raise_head() -> void:
	_look_up = 1.0


func _show_capture() -> void:
	_caught_pose = 0.78
	_limbs[0].rotation.x = 1.03
	_head.rotation.x = 0.03


func animate(delta: float, speed: float, airborne := false) -> void:
	# The same gait, speed and home/target orientation as the original farmer.
	super.animate(delta, speed, airborne)
	_clock = fmod(_clock + delta, TAU)
	_look_up = move_toward(_look_up, 0.0, delta * 0.9)
	_caught_pose = move_toward(_caught_pose, 0.0, delta)
	_head.rotation.x = lerpf(-0.105, 0.045, maxf(_look_up, clampf(speed / 3.1, 0.0, 1.0)))
	_head.rotation.y = sin(_clock) * (0.065 if speed < 0.2 else 0.018)
	_limbs[2].rotation.x = _limbs[2].rotation.x * 0.54 + 0.19
	if _caught_pose > 0.0:
		_limbs[0].rotation.x = lerpf(_limbs[0].rotation.x, 1.03, smoothstep(0.0, 0.26, _caught_pose))
