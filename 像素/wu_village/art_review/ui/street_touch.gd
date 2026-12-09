extends RefCounted

const Icons = preload("res://wu_village/art_review/ui/street_icons.gd")
const CONTROLS = preload("res://wu_village/art_review/ui/touch_controls.png")
const FONT = preload("res://wu_village/ui/village_font.tres")
const CAPTIONS := {&"interact": "互动", &"jump": "跳跃", &"sprint": "冲刺"}
var pressed: Dictionary[int, StringName] = {}


func draw(hud: Control) -> void:
	var base: Vector2 = hud.center()
	_stamp(hud, base, 138.0, 0, Color.WHITE if not hud.move.is_zero_approx() else Color("#ffffffcf"))
	_stamp(hud, base + hud.move * 44, 52.0, 1, Color.WHITE)
	for action: StringName in hud.action_circles():
		if not hud.action_visible(action):
			continue
		var at: Vector2 = hud._center(action)
		var radius: float = hud._radius(action)
		var held := pressed.values().has(action)
		var available: bool = (action == &"interact" and hud.has_target) or action == &"secondary" or (action == &"sprint" and hud.sprinting)
		var color := Color("#ffffffcf") if action == &"interact" and not hud.has_target else Color.WHITE
		_stamp(hud, at, 2 * radius, 3 if available or held else 2, color)
		if hud.draw_job_caption(action, at, radius):
			continue
		var icon_size := Vector2.ONE * roundf(radius * 0.92)
		var offset := Vector2(0, 2) if held else Vector2.ZERO
		if CAPTIONS.has(action):
			offset.y -= 7
			var caption_position := at + Vector2(-radius, radius * 0.53)
			hud.draw_string(FONT, caption_position, CAPTIONS[action], HORIZONTAL_ALIGNMENT_CENTER,
				radius * 2, 14, Color("#fff6db"))
		hud.draw_texture_rect(Icons.icon(action), Rect2(at - icon_size / 2 + offset, icon_size), false, color)


func _stamp(hud: Control, at: Vector2, diameter: float, index: int, tint: Color) -> void:
	var extent := Vector2.ONE * diameter
	hud.draw_texture_rect_region(CONTROLS, Rect2(at - extent / 2, extent), Rect2(index * 80, 0, 80, 80), tint)
