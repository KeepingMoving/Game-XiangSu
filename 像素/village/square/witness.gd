extends RefCounted
## Evaluate the sight line only after the uninterrupted hold finishes.


static func sees(distance_m: float, facing_dot: float, clear: bool, tuning: Dictionary = {}) -> bool:
	if not clear or distance_m < 0.0 or not is_finite(distance_m):
		return false
	if tuning.is_empty():
		tuning = preload("res://village/rules/morning_data.tres").load_checked().tuning
	return (
		distance_m <= tuning.witness_range
		and (distance_m <= tuning.witness_near or facing_dot >= tuning.witness_dot)
	)
