extends RefCounted

const Icons = preload("res://wu_village/art_review/ui/street_icons.gd")
const CONTROLS = preload("res://wu_village/art_review/ui/touch_controls.png")
var pressed: Dictionary[int, StringName] = {}


func draw(hud: Control) -> void:
	var base: Vector2 = hud.center()
	_stamp(hud, base, 138.0, 0, Color.WHITE if not hud.move.is_zero_approx() else Color("#ffffffcf"))
	_stamp(hud, base + hud.move * 44, 52.0, 1, Color.WHITE)
	for action: StringName in hud.CIRCLES:
		var at: Vector2 = hud._center(action)
		var radius: float = hud._radius(action)
		var held := pressed.values().has(action)
		var available: bool = (action == &"interact" and hud.has_target) or (action == &"sprint" and hud.sprinting)
		var color := Color("#ffffffae") if action == &"interact" and not hud.has_target else Color.WHITE
		_stamp(hud, at, 2 * radius, 3 if available or held else 2, color)
		var icon_size := Vector2.ONE * roundf(radius * 1.01)
		var offset := Vector2(0, 2) if held else Vector2.ZERO
		hud.draw_texture_rect(Icons.icon(action), Rect2(at - icon_size / 2 + offset, icon_size), false, color)


func _stamp(hud: Control, at: Vector2, diameter: float, index: int, tint: Color) -> void:
	var extent := Vector2.ONE * diameter
	hud.draw_texture_rect_region(CONTROLS, Rect2(at - extent / 2, extent), Rect2(index * 80, 0, 80, 80), tint)
