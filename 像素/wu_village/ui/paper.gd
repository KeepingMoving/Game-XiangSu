extends Control
## Shared paper, ink and cloth controls. Mouse hits stay on buttons.
const FONT = preload("village.ttf")
const INK := Color("203F38")
const PAPER := Color("FFF2D1")
const DARK := Color("173E38fa")
const RED := Color("AD3C28")
const GOLD := Color("FFCF73")
const BROWN := Color("805337")
const MUTED := Color("72583E")
const Marks = preload("village_marks.gd")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func paint(fill: Color, edge: Color, border := 0, radius := 6, shadow := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(radius)
	box.shadow_size = shadow
	box.shadow_color = Color("22181455")
	box.shadow_offset = Vector2(0,shadow*0.5)
	return box


func card(parent: Node, xy: Vector2, wh: Vector2, fill := DARK, edge := Color("f4ce896b"), border := 1, radius := 6) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",paint(fill,edge,border,radius,5))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = xy
	p.size = wh
	parent.add_child(p)
	return p


func mark(parent: Node, kind: String, xy: Vector2, wh: Vector2) -> Control:
	var art := Marks.new()
	art.kind = kind
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.size = wh
	art.position = xy
	parent.add_child(art)
	return art


func rule(parent: Node, xy: Vector2, wh: Vector2, tint := Color("cda76e")) -> void:
	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = tint
	line.position = xy
	line.size = wh
	parent.add_child(line)


func words(parent: Node, copy: String, xy: Vector2, wh: Vector2, pixels: int, ink := PAPER, centered := false) -> Label:
	var label := Label.new()
	label.position = xy
	label.size = wh
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",ink)
	label.text = copy
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func button(parent: Node, copy: String, xy: Vector2, wh: Vector2, callback: Callable, primary := false, pixels := 19) -> Button:
	var b := Button.new()
	b.position = xy
	b.size = wh
	b.text = copy
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size", pixels)
	b.add_theme_stylebox_override("normal",paint(RED if primary else Color("fff9e7"),Color("932e1b") if primary else Color("d1b584"),1,7,2))
	b.add_theme_stylebox_override("hover",paint(Color("ffe09b"),RED,2,7,3))
	b.add_theme_stylebox_override("pressed",paint(Color("1c5046"),GOLD,2,7))
	var focus_box := paint(Color.TRANSPARENT, Color("e78829"),3,10)
	focus_box.set_expand_margin_all(3)
	b.add_theme_stylebox_override("focus",focus_box)
	b.add_theme_color_override("font_color",PAPER if primary else INK)
	b.add_theme_color_override("font_hover_color",RED)
	b.add_theme_color_override("font_pressed_color",PAPER)
	b.add_theme_color_override("font_focus_color",PAPER if primary else INK)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


func navigate(code: int) -> void:
	var current := get_viewport().gui_get_focus_owner()
	if current == null or not is_ancestor_of(current):
		return
	var sides := {KEY_LEFT:SIDE_LEFT,KEY_UP:SIDE_TOP,KEY_RIGHT:SIDE_RIGHT,KEY_DOWN:SIDE_BOTTOM}
	if code in sides:
		var neighbor := current.find_valid_focus_neighbor(sides[code])
		if neighbor and is_ancestor_of(neighbor):
			neighbor.grab_focus()
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and current is Button:
		current.pressed.emit()


func wipe() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
