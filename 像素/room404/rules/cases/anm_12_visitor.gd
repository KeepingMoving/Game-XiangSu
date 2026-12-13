extends "res://room404/rules/anomaly_base.gd"


var seen := false


func prompt(tag: String, power: bool) -> String:
	if is_resolved:
		return ""
	if not seen:
		return "看猫眼" if tag == anchor else ""
	return hiding_prompt(tag, power)


func on_anchor_interacted(tag: String) -> Effect:
	if tag == anchor:
		seen = true
		return Effect.PEEK
	return Effect.CUT_POWER if tag == "breaker" else Effect.HIDE
