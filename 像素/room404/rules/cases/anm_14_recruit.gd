extends "res://room404/rules/anomaly_base.gd"


func prompt(tag: String, power: bool) -> String:
	return "" if is_resolved else hiding_prompt(tag, power)


func on_anchor_interacted(tag: String) -> Effect:
	return Effect.CUT_POWER if tag == "breaker" else Effect.HIDE
