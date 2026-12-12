extends Control
## Shared paper, ink and cloth controls. Mouse hits stay on buttons.
const FONT = preload("village.ttf")
const Inks = preload("press_inks.gd")
const Stock = preload("ticket_stock.gd")
const INK := Inks.INK
const PAPER := Inks.PAPER
const LIGHT := Inks.LIGHT
const RED := Inks.RED
const DARK := Inks.DARK
const GOLD := Inks.GOLD
const BROWN := Inks.BROWN
const MUTED := Inks.MUTED
const Marks = preload("village_marks.gd")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func paint(fill: Color, edge: Color, border := 0, _radius := 0, _shadow := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(border)
	return box


func ticket(parent: Node, xy: Vector2, wh: Vector2, stub_x := 0.0, inset := true) -> Panel:
	var sheet := Stock.new()
	sheet.stub_x = stub_x
	sheet.inset = inset
	sheet.position = xy
	sheet.size = wh
	parent.add_child(sheet)
	return sheet


func card(parent: Node, xy: Vector2, wh: Vector2, fill := DARK, edge := INK, border := 1, radius := 6) -> Panel:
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


func rule(parent: Node, xy: Vector2, wh: Vector2, tint := MUTED) -> void:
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
	var idle := paint(Color(INK,0.07) if primary else Color.TRANSPARENT, Color(MUTED,0.6),1)
	var active := paint(GOLD,Color.TRANSPARENT)
	for state in ["normal","hover","disabled"]:
		b.add_theme_stylebox_override(state,idle)
	b.add_theme_stylebox_override("focus",active)
	b.add_theme_stylebox_override("pressed",paint(Color("f2c678"),RED,1))
	for state in ["font_color","font_hover_color"]:
		b.add_theme_color_override(state, INK)
	for state in ["font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state, RED)
	var pointer := mark(b,"caret",Vector2(6,roundf((wh.y-16)/2)),Vector2(10,16))
	pointer.hide()
	b.focus_entered.connect(pointer.show)
	b.focus_exited.connect(pointer.hide)
	# Stationary pointers must not steal focus on open, reflow or keyboard navigation.
	b.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseMotion and event.relative != Vector2.ZERO:
			if b.focus_mode == Control.FOCUS_ALL and not b.disabled and not b.has_focus():
				b.grab_focus())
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
