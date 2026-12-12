extends Control
## Shared paper, ink and cloth controls. Mouse hits stay on buttons.
const FONT = preload("village.ttf")
const INK := Color("263d36")
const PAPER := Color("fff2d1")
const DARK := Color("143933f5")
const RED := Color("ad3c28")
const GOLD := Color("ffcf73")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func paint(fill: Color, edge: Color, border := 0, radius := 6, shadow := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(radius)
	box.shadow_size = shadow
	box.shadow_color = Color("28171260")
	box.shadow_offset = Vector2(0,shadow*0.5)
	return box

func card(parent: Node, xy: Vector2, wh: Vector2, fill := DARK, edge := Color("f4ce896b"), border := 1, radius := 6) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",paint(fill,edge,border,radius,4))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = xy
	p.size = wh
	parent.add_child(p)
	return p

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
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size", pixels)
	b.add_theme_stylebox_override("normal",paint(RED if primary else Color("f6e7c4"),Color("af966a"),1,4))
	b.add_theme_stylebox_override("hover",paint(Color("ffe09b"),RED,2,4))
	b.add_theme_stylebox_override("pressed",paint(Color("1c5046"),GOLD,2,4))
	b.add_theme_color_override("font_color",PAPER if primary else INK)
	b.add_theme_color_override("font_hover_color",RED)
	b.add_theme_color_override("font_pressed_color",PAPER)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func wipe() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
