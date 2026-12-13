extends "res://room404/rules/anomaly_base.gd"


func setup() -> void:
	is_resolved = true


func prompt(tag: String, _power: bool) -> String:
	return "慰问加班室友" if tag == anchor and count == 0 else ""


func on_anchor_interacted(_tag: String) -> Effect:
	count = 1
	return Effect.COMFORT
