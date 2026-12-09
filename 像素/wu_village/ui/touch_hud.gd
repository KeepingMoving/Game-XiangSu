extends Control

signal safe_area_changed(padding: Vector4)

const Style = preload("res://wu_village/ui/village_style.gd")
const CIRCLES: Array[StringName] = [&"interact", &"jump", &"sprint", &"guide", &"pause"]
const MORNING_CIRCLES: Array[StringName] = [&"interact", &"secondary", &"jump", &"sprint", &"guide", &"pause"]
const UTILITY_CENTER_Y := 144.0
const STREET_UTILITY_CENTER_Y := 96.0
const UTILITY_RADIUS := 24.0

var move := Vector2.ZERO
var sprinting := false
var has_target := false
var _padding := Vector4.ZERO
var _street_skin: RefCounted
var _morning := false
var _reeling := false
var _primary_text := ""
var _secondary_text := ""


func _ready() -> void:
	set_process_input(_street_skin != null)


func use_street_skin() -> void:
	_street_skin = load("res://wu_village/art_review/ui/street_touch.gd").new()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process_input(true)
	visibility_changed.connect(_clear_visual_contacts)


func _clear_visual_contacts() -> void:
	if _street_skin and not is_visible_in_tree():
		_street_skin.pressed.clear()


func _input(event: InputEvent) -> void:
	if not _street_skin or not is_visible_in_tree() or not event is InputEventScreenTouch:
		return
	var touch := event as InputEventScreenTouch
	if touch.pressed and not touch.canceled:
		_street_skin.pressed[touch.index] = action_at(get_global_transform_with_canvas().affine_inverse() * touch.position)
	else:
		_street_skin.pressed.erase(touch.index)
	queue_redraw()


func update_safe_area() -> void:
	_padding = Vector4.ZERO
	if not OS.has_feature("android") and not OS.has_feature("ios"):
		safe_area_changed.emit(_padding)
		return
	var display := DisplayServer.get_display_safe_area()
	var window := get_window()
	if not display.has_area() or window.size.x <= 0 or window.size.y <= 0:
		safe_area_changed.emit(_padding)
		return
	var fit := get_global_transform_with_canvas().affine_inverse() * get_viewport().get_stretch_transform().affine_inverse()
	var start := fit * Vector2(display.position - window.position)
	var end := fit * Vector2(display.end - window.position)
	_padding = Vector4(maxf(start.x, 0), maxf(start.y, 0), maxf(size.x - end.x, 0), maxf(size.y - end.y, 0))
	safe_area_changed.emit(_padding)


func center() -> Vector2:
	return Vector2(111 + _padding.x, size.y - 108 - _padding.w)


func set_morning_actions(enabled: bool, primary := "", secondary := "", reeling := false) -> void:
	if _morning == enabled and _primary_text == primary and _secondary_text == secondary and _reeling == reeling:
		return
	_morning = enabled
	_reeling = reeling
	_primary_text = primary
	_secondary_text = secondary
	queue_redraw()


func action_circles() -> Array[StringName]:
	return MORNING_CIRCLES if _morning else CIRCLES


func action_visible(action: StringName) -> bool:
	if _reeling and action in [&"jump", &"sprint"]:
		return false
	if _morning and action == &"interact":
		return not _primary_text.is_empty()
	if action == &"secondary":
		return not _secondary_text.is_empty()
	return true


func draw_job_caption(action: StringName, at: Vector2, radius: float) -> bool:
	if not _morning or action not in [&"interact", &"secondary"]:
		return false
	var caption := _primary_text if action == &"interact" else _secondary_text
	var width := radius * 1.58
	var font_size := 23
	if caption.length() >= 4 and caption.length() <= 6:
		var middle := ceili(caption.length() * 0.5)
		caption = caption.left(middle) + "\n" + caption.substr(middle)
	elif caption.length() > 6:
		font_size = 17
	var height := Style.FONT.get_multiline_string_size(caption, HORIZONTAL_ALIGNMENT_CENTER, width, font_size).y
	var baseline := at + Vector2(-width / 2.0, -height / 2.0 + Style.FONT.get_ascent(font_size))
	draw_multiline_string(Style.FONT, baseline, caption, HORIZONTAL_ALIGNMENT_CENTER, width, font_size,
			-1, Color("#fff6db"))
	return true


func action_at(point: Vector2) -> StringName:
	for action: StringName in action_circles():
		if action_visible(action) and point.distance_to(_center(action)) <= _radius(action) + 4:
			return action
	if point.distance_to(center()) <= 74:
		return &"move"
	if point.x > size.x * 0.44 and point.y > 89 + _padding.y:
		return &"look"
	return &""


func _center(action: StringName) -> Vector2:
	var right := size.x - _padding.z
	var bottom := size.y - _padding.w
	var utility_y := (STREET_UTILITY_CENTER_Y if _street_skin else UTILITY_CENTER_Y) + _padding.y
	match action:
		&"interact": return Vector2(right - 91, bottom - 112)
		&"secondary": return Vector2(right - 204, bottom - 143)
		&"jump": return Vector2(right - 70, bottom - 207)
		&"sprint": return Vector2(right - 175, bottom - 57)
		&"guide": return Vector2(right - 104, utility_y)
		&"pause": return Vector2(right - 44, utility_y)
	return Vector2.ZERO


func _radius(action: StringName) -> float:
	match action:
		&"interact", &"secondary": return 44.0
		&"guide", &"pause": return UTILITY_RADIUS
	return 32.0


func _draw() -> void:
	if _street_skin:
		_street_skin.draw(self)
		return
	var base := center()
	draw_circle(base, 69, Color("#382b23a7"), true, -1, true)
	draw_arc(base, 68, 0, TAU, 40, Color("#d2ae788f"), 2.0, true)
	draw_arc(base, 49, 0, TAU, 40, Color("#e8c98c53"), 1.0, true)
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(base + direction * 56, base + direction * 63, Style.MUTED, 2.0)
	var knob := base + move * 44
	draw_circle(knob, 25, Color("#c0a175c7"), true, -1, true)
	draw_arc(knob, 24, 0, TAU, 36, Style.PAPER, 2.0, true)
	for action: StringName in action_circles():
		if action_visible(action):
			_draw_action(action)


func _draw_action(action: StringName) -> void:
	var at := _center(action)
	var radius := _radius(action)
	var lit := (action == &"interact" and has_target) or action == &"secondary" or (action == &"sprint" and sprinting)
	var tint := Style.GOLD if lit else Style.MUTED
	var polygon := PackedVector2Array()
	for piece in 8:
		polygon.append(at + Vector2.from_angle(TAU * piece / 8.0 + PI / 8.0) * radius)
	draw_colored_polygon(polygon, Color("#553e2beb") if lit else Color("#392b23cb"))
	polygon.append(polygon[0])
	draw_polyline(polygon, tint, 2, true)
	if draw_job_caption(action, at, radius):
		return
	var label := ""
	match action:
		&"interact": label = "互动"
		&"jump": label = "跳跃"
		&"sprint": label = "冲刺"
		&"guide": label = "记录" if _morning else "村规"
		&"pause": label = "暂停"
	var font_size := 19 if radius >= 32 else 15
	var width := float(Style.FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	draw_string(Style.FONT, at + Vector2(-width * 0.5, font_size * 0.35),
		label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Style.LIGHT)
