extends Node3D

var _time := 0.0
var _charging := false
var _releasing := false


func _ready() -> void:
	set_process(false)
	$VisibleArea.screen_entered.connect(set_process.bind(true))
	$VisibleArea.screen_exited.connect(set_process.bind(false))


func _process(delta: float) -> void:
	_time = fmod(_time + delta, 8.0)
	if _charging:
		$BuffHen.rotation.x = 0.30
		$BuffHen.position.y = -0.043
	elif _releasing:
		$BuffHen.rotation.x = -0.32
		$BuffHen.position.y = 0.135
	else:
		$BuffHen.rotation.x = _peck(_time)
		$BuffHen.position.y = 0.0


func set_warning_pose(charging: bool, releasing: bool) -> void:
	_charging = charging
	_releasing = releasing


func _peck(phase: float) -> float:
	var nod := sin(phase * 7.5)
	return -0.54 * smoothstep(1.2, 1.7, phase) * (1.0 - smoothstep(3.0, 3.5, phase)) * nod * nod
