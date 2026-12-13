extends "res://room404/rules/anomaly_base.gd"


func setup() -> void:
	# 让广告播完即可，打坏电视仍会违约。
	is_resolved = true


func prompt(tag: String, _power: bool) -> String:
	return "陪她等广告" if tag == anchor and count == 0 else ""


func on_anchor_interacted(_tag: String) -> Effect:
	count = 1
	return Effect.COMFORT
