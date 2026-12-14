extends "res://room404/rules/anomaly_base.gd"


func prompt(tag: String, _power: bool) -> String:
	return "接过华子" if tag == anchor and not is_resolved else ""


func on_anchor_interacted(_tag: String) -> Effect:
	is_resolved = true
	return Effect.RECEIVE
