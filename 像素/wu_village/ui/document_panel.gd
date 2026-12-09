extends Control
## The menu reads action IDs and their current captions. Only the session resolves an intent.

signal selected(action: StringName)

const Style = preload("res://wu_village/ui/village_style.gd")
const GRAIN = preload("res://wu_village/ui/field_guide/paper.webp")
const MOTIFS := {
	"ticket": preload("res://wu_village/ui/field_guide/ticket.webp"),
	"bottles": preload("res://wu_village/ui/field_guide/bottles.webp"),
	"book": preload("res://wu_village/ui/field_guide/book.webp"),
	"basket": preload("res://wu_village/ui/field_guide/basket.webp"),
	"bell": preload("res://wu_village/ui/field_guide/bell.webp"),
	"tree": preload("res://wu_village/ui/field_guide/tree.webp"),
}
const PAPER := Color("#f4efe2")
const INK := Color("#263c31")
const GREEN := Color("#284c3d")
const SECONDARY := Color("#566052")
const LINE := Color("#bcb8a6")
const BRICK := Color("#924638")
const AMBER := Color("#b27829")
const CAUTIOUS := [&"take_cane", &"take_water", &"cancel_work", &"quit_confirm", &"chicken", &"ancestor_scroll", &"ancestor_refuse"]

var buttons: Array[Button] = []
var _center := CenterContainer.new()
var _card := PanelContainer.new()
var _content := VBoxContainer.new()
var _actions := GridContainer.new()
var _scroll: ScrollContainer
var _figure: Control
var _wide := false
var _side := false
var _inline := false
var _safe_padding := Vector4.ZERO


func build(kicker: String, heading: String, body: String, options: Array, wide: bool,
		danger: bool, side: bool, seal: String, ink: Color) -> void:
	_wide = wide
	_side = side
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dimmer := ColorRect.new()
	dimmer.color = Color("#16221d52") if side else Color("#15211bb5")
	add_child(dimmer)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.add_child(_card)
	_card.name = "DocumentCard"
	var sheet := _surface(PAPER, LINE)
	sheet.shadow_color = Color("#141c174a")
	sheet.shadow_size = 7
	sheet.shadow_offset = Vector2(0, 5)
	_card.add_theme_stylebox_override("panel", sheet)
	_paper_grain()
	var inset := MarginContainer.new()
	for edge: String in ["left", "right"]:
		inset.add_theme_constant_override("margin_" + edge, 28)
	for edge: String in ["top", "bottom"]:
		inset.add_theme_constant_override("margin_" + edge, 22)
	_card.add_child(inset)
	inset.add_child(_content)
	_content.add_theme_constant_override("separation", 13)
	var ids: Array = options.map(func(row: Array) -> StringName: return row[1])
	_header(kicker, heading, _illustration(ids, danger), seal, ink)
	_content.add_child(_hairline())
	if ids.size() == 1 and ids[0] == &"title_back":
		_archive_body(body)
	elif not body.is_empty():
		_body(body)
	_action_list(options, ids, danger)
	resized.connect(_fit)
	_fit()


func _paper_grain() -> void:
	var grain := TextureRect.new()
	grain.texture = GRAIN
	grain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grain.stretch_mode = TextureRect.STRETCH_TILE
	grain.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	grain.modulate.a = 0.63
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(grain)


func _header(kicker: String, heading: String, motif: String, seal: String, ink: Color) -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	_content.add_child(header)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stack.add_theme_constant_override("separation", 4)
	header.add_child(stack)
	stack.add_child(Style.text(kicker.replace("  /  ", "  ·  "), 16, SECONDARY))
	var title := Style.text(heading, 33, INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(title)
	if not seal.is_empty():
		var stamp := PanelContainer.new()
		stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var outline := _surface(Color.TRANSPARENT, ink, 2)
		outline.set_content_margin(SIDE_LEFT, 10)
		outline.set_content_margin(SIDE_RIGHT, 10)
		outline.set_content_margin(SIDE_TOP, 6)
		outline.set_content_margin(SIDE_BOTTOM, 6)
		stamp.add_theme_stylebox_override("panel", outline)
		header.add_child(stamp)
		var mark := Style.text(seal, 19, ink)
		mark.name = "OutcomeSeal"
		stamp.add_child(mark)
	elif not motif.is_empty():
		var illustration := TextureRect.new()
		illustration.name = "DocumentIllustration"
		illustration.texture = MOTIFS[motif]
		illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		illustration.custom_minimum_size = Vector2(104, 76)
		illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(illustration)


func _body(copy: String) -> void:
	var label := Style.text(copy, 19, INK)
	label.name = "PanelDescription"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 5)
	if copy.count("\n") < 6:
		_content.add_child(label)
		return
	_scrolling_body().add_child(label)


func _scrolling_body() -> MarginContainer:
	_scroll = ScrollContainer.new()
	_scroll.name = "PanelScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 12)
	_scroll.add_child(margin)
	return margin


func _archive_body(copy: String) -> void:
	var sections := VBoxContainer.new()
	sections.add_theme_constant_override("separation", 10)
	_scrolling_body().add_child(sections)
	for part: String in copy.split("\n\n", false):
		var lines := part.split("\n", false, 1)
		var fields := lines[0].split("  ", false, 1)
		var row := HBoxContainer.new()
		sections.add_child(row)
		var heading := Style.text(fields[0], 20, INK)
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(heading)
		if fields.size() > 1:
			row.add_child(Style.text(fields[1], 21, GREEN))
		if lines.size() > 1:
			var entries := Style.text(lines[1], 17, SECONDARY)
			entries.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sections.add_child(entries)
		sections.add_child(_hairline())


func _action_list(options: Array, ids: Array, safe_default: bool) -> void:
	var confirmation := options.size() == 2 and safe_default
	var hazardous: bool = confirmation and (CAUTIOUS.has(ids[0]) or ids[0] in [&"retry", &"menu"])
	_inline = confirmation or ids.has(&"ending_records") or ids.has(&"ending_summary") or ids.has(&"guide_tasks") or ids.has(&"guide_rules")
	var compact := ids.has(&"mute")
	_actions.add_theme_constant_override("h_separation", 9)
	_actions.add_theme_constant_override("v_separation", 5)
	_content.add_child(_actions)
	_actions.visible = options.size() > 1
	for index: int in options.size():
		var row: Array = options[index]
		var id: StringName = row[1]
		var caution: bool = CAUTIOUS.has(id) or (hazardous and index == 0)
		var primary: bool = (hazardous and index == 1) or (not caution and row.size() > 2 and row[2])
		var control := _action_button(row[0], id, primary, caution, compact)
		var separate_back: bool = options.size() >= 3 and not _inline and index == options.size() - 1 and id in [&"back", &"pause_menu", &"submenu_back"]
		if separate_back or options.size() == 1:
			control.size_flags_horizontal = Control.SIZE_SHRINK_END
			control.custom_minimum_size.x = 144
			control.alignment = HORIZONTAL_ALIGNMENT_CENTER
			_content.add_child(control)
		else:
			_actions.add_child(control)
		buttons.append(control)
	for index: int in buttons.size():
		var current := buttons[index]
		current.focus_next = current.get_path_to(buttons[(index + 1) % buttons.size()])
		current.focus_previous = current.get_path_to(buttons[posmod(index - 1, buttons.size())])


func _action_button(caption: String, id: StringName, primary: bool, caution: bool, compact: bool) -> Button:
	var button := Button.new()
	button.set_meta(&"action_id", id)
	button.accessibility_name = caption
	button.custom_minimum_size.y = 44 if compact else 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", Style.FONT)
	button.add_theme_font_size_override("font_size", 18)
	var color := BRICK if caution else INK
	if primary:
		color = PAPER
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, color)
	var surface := Color("#fcfaf375")
	var edge := LINE
	if primary:
		surface = GREEN
		edge = GREEN
	elif caution:
		edge = BRICK
	button.add_theme_stylebox_override("normal", _button_surface(surface, edge))
	button.add_theme_stylebox_override("hover", _button_surface(Color("#365f4d") if primary else Color("#e0e7d9"), GREEN))
	button.add_theme_stylebox_override("pressed", _button_surface(Color("#1b372d") if primary else Color("#cfdac9"), GREEN))
	var ring := _surface(Color.TRANSPARENT, AMBER, 2)
	ring.draw_center = false
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		ring.set_expand_margin(side, 2)
	button.add_theme_stylebox_override("focus", ring)
	var split := caption.find("  ")
	if split > 0 and not _inline:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = caption.left(split)
		var value := Style.text(caption.substr(split).strip_edges().trim_prefix("·").strip_edges(), 17, color if primary else SECONDARY)
		value.name = "ActionValue"
		button.add_child(value)
		value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		value.offset_right = -16
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		button.text = caption
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER if _inline or primary else HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(func() -> void: selected.emit(id))
	return button


func set_safe_padding(padding: Vector4) -> void:
	_safe_padding = padding
	if _center.is_inside_tree():
		_fit()


func set_figure(figure: Control) -> void:
	if is_instance_valid(_figure):
		_content.remove_child(_figure)
		_figure.queue_free()
	_figure = figure
	_figure.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(_figure)
	_content.move_child(_figure, _actions.get_index())
	_fit()


func _fit() -> void:
	var safe_width := size.x - _safe_padding.x - _safe_padding.z
	var safe_height := size.y - _safe_padding.y - _safe_padding.w
	var aside := _side and safe_width >= 1100
	_center.offset_left = _safe_padding.x + (safe_width * 0.57 if aside else 0.0)
	_center.offset_right = -_safe_padding.z - (18.0 if aside else 0.0)
	_center.offset_top = _safe_padding.y
	_center.offset_bottom = -_safe_padding.w
	var available := safe_width * (0.43 if aside else 1.0) - 36.0
	var width := minf(700.0 if _wide else 544.0, maxf(1.0, available))
	if _figure:
		width = minf(990.0, maxf(1.0, available))
		_figure.custom_minimum_size.y = clampf(safe_height - 205.0,170.0,475.0)
		_inline = true
	_card.custom_minimum_size.x = width
	_actions.columns = buttons.size() if _inline and width >= (560 if buttons.size() > 2 else 430) else 1
	if _scroll:
		_scroll.custom_minimum_size.y = clampf(safe_height * 0.32, 116, 224)


func _illustration(ids: Array, danger: bool) -> String:
	if ids.has(&"mute"):
		return ""
	if ids.has(&"board") or ids.has(&"buy_ticket"):
		return "ticket"
	if ids.has(&"menu_shop") or ids.has(&"view_water") or ids.has(&"ask_unpaid"):
		return "bottles"
	if ids.has(&"guide_rules") or ids.has(&"guide_tasks") or (ids.size() == 1 and ids[0] == &"title_back"):
		return "book"
	if ids.has(&"menu_work") or ids.has(&"accept_work") or ids.has(&"accept_cargo"):
		return "basket"
	if ids.has(&"settings"):
		return "tree"
	if danger or ids.has(&"ancestor_refuse"):
		return "bell"
	return ""


func _button_surface(fill: Color, edge: Color) -> StyleBoxFlat:
	var panel := _surface(fill, edge)
	panel.set_content_margin(SIDE_LEFT, 15)
	panel.set_content_margin(SIDE_RIGHT, 15)
	return panel


func _surface(fill: Color, edge: Color, weight := 1) -> StyleBoxFlat:
	var panel := StyleBoxFlat.new()
	panel.bg_color = fill
	panel.border_color = edge
	panel.set_border_width_all(weight)
	panel.set_corner_radius_all(3)
	return panel


func _hairline() -> ColorRect:
	var line := ColorRect.new()
	line.color = LINE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
