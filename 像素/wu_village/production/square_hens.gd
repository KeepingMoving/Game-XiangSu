extends Node3D

var _time := 0.0


func _ready() -> void:
	set_process(false)
	$VisibleArea.screen_entered.connect(set_process.bind(true))
	$VisibleArea.screen_exited.connect(set_process.bind(false))


func _process(delta: float) -> void:
	_time = fmod(_time + delta, 8.0)
	$BuffHen.rotation.x = _peck(_time)
	$Pullet.rotation.x = _peck(fmod(_time + 3.14, 8.0))


func _peck(phase: float) -> float:
	var nod := sin(phase * 7.5)
	return -0.54 * smoothstep(1.2, 1.7, phase) * (1.0 - smoothstep(3.0, 3.5, phase)) * nod * nod
