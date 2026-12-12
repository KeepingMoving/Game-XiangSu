extends RefCounted
## A single continuous press can produce only one completion edge.

var _duration: float
var _elapsed: float = 0.0


func _init(hold_seconds: float = -1.0) -> void:
	_duration = hold_seconds
	if _duration <= 0.0:
		_duration = preload("res://village/rules/morning_data.tres").load_checked().tuning.hold_seconds


func reset() -> void:
	_elapsed = 0.0


func progress() -> float:
	return _elapsed / _duration


func advance_hold(delta: float, eligible: bool) -> bool:
	if not eligible or not is_finite(delta) or delta < 0.0:
		reset()
		return false
	if _elapsed >= _duration:
		return false
	_elapsed += delta
	# Absorb floating point accumulation when a fixed tick lands on the threshold.
	if _elapsed >= _duration - 1e-9:
		_elapsed = _duration
		return true
	return false
