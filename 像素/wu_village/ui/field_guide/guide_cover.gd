extends Control

signal selected(action: StringName)

const Rules = preload("res://wu_village/session/village_run.gd")
const INK := Color("#293f35")
const STOCK := Color("#f9efd6")
const LINE := Color("#a59d83")
const RUST := Color("#974c31")

@onready var content: VBoxContainer = $Content
@onready var buttons: Array[Button] = [$Content/Start, $Content/Utilities/Archive, $Content/Utilities/Quit]
var morning_available := false
var touch_layout := false
var _safe := Vector4.ZERO


func _ready() -> void:
	$Content/Timetable/Fare.text = "¥%d" % Rules.TICKET_PRICE
	var actions: Array[StringName] = [&"start", &"archive", &"quit"]
	var order := buttons.duplicate()
	if morning_available:
		var morning: Button = $Content/Morning
		$Content/Start.text = "进入新村 · 首日上午"
		morning.text = "经典下午 · 末班车"
		$Content/Timetable/LastBus.text = "版本"
		$Content/Timetable/Time.text = ProjectSettings.get_setting("application/config/version")
		$Content/Timetable/FareLabel.text = "开村"
		$Content/Timetable/Fare.text = "08:00"
		morning.show()
		$Content/GapAfterMorning.show()
		buttons.append(morning)
		actions[0] = &"morning"
		actions.append(&"start")
		order.insert(1, morning)
	for i in buttons.size():
		var button := buttons[i]
		_style_button(button, i == 0)
		if touch_layout and morning_available:
			button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 88.0)
			button.add_theme_font_size_override("font_size", 25 if i == 0 or actions[i] == &"morning" else 21)
		button.set_meta(&"action_id", actions[i])
		button.pressed.connect(selected.emit.bind(actions[i]))
	for i in order.size():
		var button: Button = order[i]
		button.focus_next = button.get_path_to(order[(i + 1) % order.size()])
		button.focus_previous = button.get_path_to(order[posmod(i - 1, order.size())])
	var above_utilities: Button = $Content/Morning if morning_available else $Content/Start
	if morning_available:
		buttons[0].focus_neighbor_bottom = buttons[0].get_path_to(above_utilities)
		above_utilities.focus_neighbor_top = above_utilities.get_path_to(buttons[0])
	above_utilities.focus_neighbor_bottom = above_utilities.get_path_to(buttons[1])
	for utility: Button in [$Content/Utilities/Archive, $Content/Utilities/Quit]:
		utility.focus_neighbor_top = utility.get_path_to(above_utilities)
	$Content/Start.resized.connect(_place_arrow)
	content.resized.connect(_center_content)
	resized.connect(_layout)
	_layout()


func set_safe_padding(padding: Vector4) -> void:
	_safe = padding
	if is_node_ready():
		_layout()


func _layout() -> void:
	var page_width := clampf(size.x * 0.373, 390.0, 515.0) + _safe.x
	page_width = minf(page_width, size.x)
	var margin := clampf((page_width - _safe.x) * 0.113, 32.0, 58.0)
	$Paper.offset_right = page_width
	$CoverArt.offset_left = page_width
	content.position.x = roundf(_safe.x + margin + 3.0)
	content.size = Vector2(maxf(240.0, page_width - _safe.x - 2.0 * margin - 3.0), 0)
	_center_content()
	_place_arrow()


func _center_content() -> void:
	content.position.y = roundf(_safe.y + (size.y - _safe.y - _safe.w - content.size.y) * 0.48)


func _place_arrow() -> void:
	$Content/Start/Arrow.position = Vector2(buttons[0].size.x - 24, buttons[0].size.y * 0.5)


func _style_button(button: Button, primary: bool) -> void:
	var normal := INK if primary else Color.TRANSPARENT
	var hover := Color("#385846") if primary else Color("#deceb0")
	var pressed := Color("#20372b") if primary else Color("#c9bc9e")
	var border := INK if primary else LINE
	for state: String in ["normal", "hover", "pressed"]:
		var background: Color = {"normal": normal, "hover": hover, "pressed": pressed}[state]
		button.add_theme_stylebox_override(state, _box(background, border, 1))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, STOCK if primary else INK)
	var focus := _box(Color.TRANSPARENT, Color("#c28b4e") if primary else RUST, 2)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		focus.set_expand_margin(side, 3)
	button.add_theme_stylebox_override("focus", focus)


func _box(fill: Color, line: Color, weight: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = line
	box.set_border_width_all(weight)
	box.set_corner_radius_all(2)
	box.content_margin_left = 19
	box.content_margin_right = 19
	return box
