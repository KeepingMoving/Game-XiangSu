extends Node3D

const Activity = preload("res://wu_village/first_day/morning_activity.gd")
const Fishing = preload("res://wu_village/first_day/fishing/fishing.gd")
const Plow = preload("res://wu_village/first_day/plow/plow.gd")
const Services = preload("res://wu_village/first_day/street_services.gd")
const SKY: Sky = preload("res://wu_village/first_day/morning_sky.tres")

@onready var field: Plow = $Field
@onready var pond: Fishing = $Pond
@onready var districts = $Districts
@onready var visitors = $Visitors
var street: Services


func current() -> Activity:
	return pond if field.is_finished() else field


func nearby(at: Vector3) -> Activity:
	# A finished strip can still be inspected on the walk back from the pond.
	if field.is_finished() and not field.primary_hint(at).is_empty():
		return field
	return current()


func record() -> String:
	var field_note := field.result_text() if field.is_finished() else "西田最后一犁还没收。"
	var pond_note := pond.result_text() if pond.is_finished() else "建国上午的一竿还没收。"
	return "西田  ·  %s\n\n北河  ·  %s" % [field_note, pond_note]
