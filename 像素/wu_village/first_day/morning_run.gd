extends "res://wu_village/session/village_run.gd"

const OPENING := 8 * 60
const LUNCH := 12 * 60
const SECONDS_PER_MINUTE := 2.0


func minute() -> int:
	return OPENING + floori(elapsed / SECONDS_PER_MINUTE)


func advance(delta: float, _warning_seconds := 10.0) -> StringName:
	elapsed = minf(elapsed + delta, (LUNCH - OPENING) * SECONDS_PER_MINUTE)
	return &""
