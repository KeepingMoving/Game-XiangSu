extends RefCounted

var limits = load("res://wu_village/morning/coil_settings.tres")
var steady := 0.0
var inside := false

func reset() -> void:
	steady = 0.0
	inside = false

func sample(distance: float, linear: float, angular: float, delta: float) -> void:
	inside = distance <= limits.radius
	if inside and linear <= limits.linear_limit and angular <= limits.angular_limit:
		steady += delta
	else:
		steady = 0.0

func can_wedge(in_circle: bool, still_seconds: float) -> bool:
	return in_circle and still_seconds >= limits.wait_seconds

func ready_to_wedge() -> bool:
	return can_wedge(inside,steady)
