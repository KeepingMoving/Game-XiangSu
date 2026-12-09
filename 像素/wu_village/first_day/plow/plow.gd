extends "res://wu_village/first_day/morning_activity.gd"

enum Phase { WAITING, GUIDING, TURNING, FULL, HALF }

@export_range(1.0, 3.0, 0.05) var reach := 1.85
@export_range(0.5, 2.0, 0.05) var plant_radius := 1.05
@export_range(1.0, 5.0, 0.1) var turn_duration := 2.2
@export_range(480, 720, 1) var closing_minute := 600

@onready var _animal: Node3D = $Art/Fanshan
@onready var _head: Node3D = $Art/Fanshan/Head
@onready var _share: Node3D = $Art/Share
@onready var _flag: Node3D = $Art/Flag
@onready var _flag_start: Marker3D = $FlagStake
@onready var _wide: Marker3D = $WideStone
@onready var _narrow: Marker3D = $NarrowBank
@onready var _legs: Array[Node3D] = [
	$Art/Fanshan/LeftFore, $Art/Fanshan/RightFore, $Art/Fanshan/LeftHind, $Art/Fanshan/RightHind]
@onready var _tail: Node3D = $Art/Fanshan/Tail0
@onready var _shoots: Array[Node3D] = [$Art/Shoot0, $Art/Shoot1, $Art/Shoot2]
@onready var _hook: Node3D = $Art/Fanshan/TraceHook
@onready var _hitch: Node3D = $Art/Share/Hitch
@onready var _animal_start := _animal.position

var _phase := Phase.WAITING
var _elapsed := 0.0
var _turn_time := 0.0
var _guide := 0.0
var _blade_guide := 0.0
var _leaf_brush := 0.0
var _called_stop := false
var _traces: Array[MeshInstance3D] = []


func _ready() -> void:
	$Art/OuterFurrow.hide()
	$Art/Seeds.hide()
	$Art/Hoe.hide()
	_flag.position = _flag_start.position
	_flag.rotation.y = 1.08
	var fiber := StandardMaterial3D.new()
	fiber.albedo_color = Color("#a58b58")
	fiber.roughness = 0.98
	var rope := CylinderMesh.new()
	rope.top_radius = 0.049
	rope.bottom_radius = 0.049
	rope.height = 1.0
	rope.radial_segments = 5
	rope.rings = 0
	rope.material = fiber
	for index in 2:
		var trace := MeshInstance3D.new()
		trace.name = "HempTrace%d" % index
		trace.mesh = rope
		add_child(trace)
		_traces.append(trace)
	_pose(0.0, _flag_start.global_position)


func _hold_flag(at: Vector3) -> void:
	if is_instance_valid(hand_socket):
		_flag.global_position = hand_socket.global_position - Vector3.UP*0.28
	else:
		_flag.position = to_local(at) + Vector3(0.25,0.66,0)


func tick_activity(delta: float, minute: int, at: Vector3) -> void:
	if _phase == Phase.WAITING or _phase == Phase.GUIDING:
		var absent := _phase == Phase.GUIDING and _distance(at, _flag_start.global_position) > 8.0
		if minute >= closing_minute or absent:
			var was_guiding := _phase == Phase.GUIDING
			_finish(false)
			if was_guiding:
				feedback.emit("大爷敲了两下犁梁。苗保住了，外侧半垄明早再翻。")
	elif _phase == Phase.TURNING:
		_turn_time += delta
		if _turn_time >= turn_duration:
			_finish(true)
			feedback.emit("外半垄也翻齐了！大爷按下豆种。“沿北岔一直走，建国在大河边等漂呢。”")
	_elapsed = fmod(_elapsed + delta, 3600.0)
	_pose(delta, at)


func primary(at: Vector3) -> void:
	if primary_hint(at).is_empty():
		return
	match _phase:
		Phase.WAITING:
			_phase = Phase.GUIDING
			_hold_flag(at)
			feedback.emit("大爷指指嫩苗：“头能过去，犁可宽得很。你举着红布找个能拐弯的地儿。”")
		Phase.GUIDING:
			if _distance(at, _wide.global_position) <= plant_radius:
				if _blade_guide < 0.67:
					feedback.emit("红布到平石了，犁尖还在苗边。等它跟过来再踩桩。")
					return
				_flag.position = _wide.position
				_turn_time = 0.0
				_phase = Phase.TURNING
				feedback.emit("桩脚踩实。看犁尖沿着苗外掉头。")
			else:
				_leaf_brush = 1.0
				feedback.emit("犁影已经盖住苗尖。桩还在手里，可以把弯往外兜大。")
		Phase.FULL, Phase.HALF:
			feedback.emit(result_text())


func secondary(at: Vector3) -> void:
	if secondary_hint(at).is_empty():
		return
	_called_stop = true
	_finish(false)
	feedback.emit("你举手，大爷敲梁叫停。他把锄头插在生土边，三棵嫩苗都在。")


func primary_hint(at: Vector3) -> String:
	match _phase:
		Phase.WAITING:
			if _distance(at, _flag_start.global_position) <= reach:
				return "举起红布"
		Phase.GUIDING:
			if _distance(at, _wide.global_position) <= plant_radius:
				return "踩实红桩"
			if _distance(at, _narrow.global_position) <= plant_radius:
				return "在窄埂试桩"
		Phase.FULL, Phase.HALF:
			if _distance(at, _flag_start.global_position) <= reach or _distance(at, _wide.global_position) <= reach:
				return "查看犁沟"
	return ""


func secondary_hint(at: Vector3) -> String:
	if _phase == Phase.GUIDING or (_phase == Phase.WAITING and _distance(at, _flag_start.global_position) <= reach):
		return "举手喊停"
	return ""


func objective() -> String:
	match _phase:
		Phase.WAITING: return "去西田找红布桩，帮吴大爷护苗"
		Phase.GUIDING: return "举旗走到宽田头的平石，等犁尖绕过嫩苗"
		Phase.TURNING: return "桩已踩实，看翻山拖犁掉头"
	return result_text()


func waypoint() -> Vector3:
	if _phase == Phase.GUIDING or _phase == Phase.TURNING:
		return _wide.global_position
	return _flag_start.global_position


func is_finished() -> bool:
	return _phase == Phase.FULL or _phase == Phase.HALF


func player_helped() -> bool:
	return _phase == Phase.FULL or (_phase == Phase.HALF and _called_stop)


func result_text() -> String:
	if _phase == Phase.FULL:
		return "齐垄 · 湿土绕过嫩苗，大爷在外垄种下了豆子。"
	if _phase == Phase.HALF:
		if _called_stop:
			return "半垄 · 你喊停护住了苗。锄头插在生土边。"
		return "半垄 · 大爷自己护住了苗，留下锄头，明早接着翻。"
	return ""


func _finish(full: bool) -> void:
	_phase = Phase.FULL if full else Phase.HALF
	_flag.hide()
	$Art/OuterFurrow.visible = full
	$Art/Seeds.visible = full
	$Art/Hoe.visible = not full


func _distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x, a.z-b.z).length()


func _pose(delta: float, at: Vector3) -> void:
	var desired := 0.0
	if _phase == Phase.GUIDING:
		var local := to_local(at)
		_hold_flag(at)
		desired = clampf(inverse_lerp(_narrow.position.z, _wide.position.z, local.z),0.0,1.0)
	elif _phase == Phase.TURNING or _phase == Phase.FULL:
		desired = 1.0
	_guide = move_toward(_guide, desired, 2.7*delta)
	_blade_guide = move_toward(_blade_guide, _guide, 0.85*delta)
	var turn := 0.0
	if _phase == Phase.TURNING or _phase == Phase.FULL:
		turn = smoothstep(0.0, turn_duration, _turn_time)
	var moving := 0.08 if is_finished() else 1.0
	var beat := _elapsed*2.1
	_animal.position = _animal_start + Vector3(-0.16*_guide, 0.06*sin(beat)*moving, 1.62*_guide + 1.64*turn)
	_animal.rotation.y = -3.06 + 0.24*_guide + turn*0.34
	_head.rotation.y = 0.26 + 0.35*_guide + 0.028*sin(beat*0.37)
	_head.rotation.x = 0.04 + 0.064*sin(beat)*moving + (0.17 if is_finished() else 0.0)
	_tail.rotation.y = 0.14*sin(beat*0.53) - _guide*0.13
	for i in _legs.size():
		var stride := sin(beat + (PI if i == 1 or i == 2 else 0.0))
		_legs[i].rotation.x = stride * 0.095 * moving
	var curve := _blade_guide * PI
	_share.position = Vector3(-1.54 - 2.48*_blade_guide - sin(curve)*0.88, 0.025 + sin(turn*PI)*0.52,
		-0.94 + 3.86*_blade_guide + 0.55*turn)
	_share.rotation.y = -0.56 + _blade_guide*1.20 + turn*0.49
	_leaf_brush = move_toward(_leaf_brush, 0, delta * 0.70)
	_share.rotation.x = -0.19 * _leaf_brush
	for i in _shoots.size():
		_shoots[i].rotation.z = sin(_leaf_brush * PI * 2.5 + i*.3) * _leaf_brush * 0.37
	var start := to_local(_hook.global_position)
	var end := to_local(_hitch.global_position)
	var sag := (start + end)*0.5 - Vector3.UP*(0.25 if is_finished() else 0.09)
	_set_rope(_traces[0], start, sag)
	_set_rope(_traces[1], sag, end)


func _set_rope(trace: MeshInstance3D, start: Vector3, end: Vector3) -> void:
	var axis := end-start
	trace.position = (start+end)*0.5
	trace.basis = Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(1,axis.length(),1))
