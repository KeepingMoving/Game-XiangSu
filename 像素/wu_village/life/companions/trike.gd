extends Node3D
## The -Z front rolls by cumulative metres. The caller owns chassis motion.

const MODEL := preload("models/trike.glb")
const TYRE_RADIUS_M := 0.34
var wheels: Array[Node3D]
var _steering: Node3D
var _handlebars: Node3D
var _boost_lamp: Node3D


func _init() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	_steering = model.find_child("Steering", true, false)
	_handlebars = model.find_child("Handlebars", true, false)
	_boost_lamp = model.find_child("BoostLamp", true, false)
	_boost_lamp.hide()
	for label in ["FrontWheel", "RearWheelLeft", "RearWheelRight"]:
		wheels.append(model.find_child(label, true, false))


func move(travel_m: float, steer: float, boosted: bool) -> void:
	var spin := fposmod(-travel_m / TYRE_RADIUS_M, TAU)
	var steering_angle := clampf(steer, -1.0, 1.0)
	_steering.rotation.y = 0.53 * steering_angle
	_handlebars.rotation.y = 0.41 * steering_angle
	_boost_lamp.visible = boosted
	for wheel in wheels:
		wheel.rotation.x = spin
