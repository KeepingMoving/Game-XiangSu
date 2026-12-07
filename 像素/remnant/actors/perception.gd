extends RefCounted
## One enemy's memory of light, contact and sound. No shared player position.

const ALERTS := [25.0, 60.0, 85.0]
var value := 0.0
var stage := 0
var last_point := Vector3.ZERO
var search_left := 0.0

func observe(point: Vector3, rise: float) -> void:
	if rise <= 0: return
	last_point = point
	search_left = 8.0
	value = minf(100, value + rise)
	_update_stage()

func tick(dt: float, seeing: bool) -> void:
	if seeing: return
	search_left = maxf(0, search_left-dt)
	value = maxf(0,value - 5.0*dt)
	_update_stage()

func _update_stage() -> void:
	while stage < 3 and value >= ALERTS[stage]:
		stage += 1
	while stage > 0 and value < ALERTS[stage-1] - 5.0:
		stage -= 1
