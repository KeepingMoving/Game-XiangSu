extends "res://room404/rules/anomaly_base.gd"


func prompt(tag: String, power: bool) -> String:
	return "拉闸断电" if tag == anchor and power else ""


func on_anchor_interacted(_tag: String) -> Effect:
	is_resolved = true
	return Effect.CUT_POWER
