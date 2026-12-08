extends RefCounted

const DEAD_ZONE := 0.15

var move := Vector2.ZERO
var sprinting := false
var _contacts: Dictionary[int, StringName] = {}
var _look := Vector2.ZERO
var _pressed: Dictionary[StringName, bool] = {}


func claim(index: int, region: StringName) -> bool:
	if _contacts.has(index) or _contacts.values().has(region):
		return false
	_contacts[index] = region
	return true


func owns(index: int, region: StringName) -> bool:
	return _contacts.get(index, &"") == region


func drag(index: int, position: Vector2, center: Vector2, radius: float) -> void:
	if not owns(index, &"move"):
		return
	var raw := (position - center) / radius
	var strength := raw.length()
	if strength <= DEAD_ZONE:
		move = Vector2.ZERO
		sprinting = false
	else:
		move = raw / strength * remap(minf(strength, 1.0), DEAD_ZONE, 1.0, 0.0, 1.0)


func release(index: int) -> void:
	if owns(index, &"move"):
		move = Vector2.ZERO
		sprinting = false
	_contacts.erase(index)


func add_look(index: int, motion: Vector2) -> void:
	if owns(index, &"look"):
		_look += motion


func consume_look() -> Vector2:
	var motion := _look
	_look = Vector2.ZERO
	return motion


func toggle_sprint() -> void:
	sprinting = not sprinting and not move.is_zero_approx()


func press(action: StringName) -> void:
	_pressed[action] = true


func consume(action: StringName) -> bool:
	return _pressed.erase(action)


func reset() -> void:
	move = Vector2.ZERO
	sprinting = false
	_contacts.clear()
	_pressed.clear()
	_look = Vector2.ZERO
