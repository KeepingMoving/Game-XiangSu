extends RefCounted

const FONT = preload("res://wu_village/ui/village_font.tres")
const INK := Color("#33251e")
const LIGHT := Color("#fff1d3")
const PAPER := Color("#ebd6ac")
const MUTED := Color("#d7bb94")
const GOLD := Color("#efc16c")
const RED := Color("#8e473a")
const DARK := Color("#392a22ed")


static func frame(base: Color, line: Color, highlight: Color, inset := 12) -> StyleBoxTexture:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	_fill_step(img, 0, line)
	_fill_step(img, 2, highlight)
	_fill_step(img, 3, base)
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(img)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 8)
		style.set_content_margin(side, inset)
	return style


static func _fill_step(img: Image, inset: int, color: Color) -> void:
	var edge := img.get_width() - inset
	for y in range(inset, edge):
		var step := maxi(0, 5 - mini(y - inset, edge - 1 - y))
		img.fill_rect(Rect2i(inset + step, y, edge - inset - step * 2, 1), color)


static func text(value: String, size: int, color := LIGHT) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func button(value: String, primary := false) -> Button:
	var control := Button.new()
	control.text = value
	control.custom_minimum_size.y = 46
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.add_theme_font_override("font", FONT)
	control.add_theme_font_size_override("font_size", 18)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		control.add_theme_color_override(state, LIGHT if primary else INK)
	var base := RED if primary else PAPER
	control.add_theme_stylebox_override("normal", frame(base, INK, base.lightened(0.19), 8))
	control.add_theme_stylebox_override("hover", frame(base.lightened(0.14), INK, GOLD, 8))
	control.add_theme_stylebox_override("pressed", frame(base.darkened(0.11), INK, GOLD, 8))
	control.add_theme_stylebox_override("focus", frame(Color.TRANSPARENT, Color.TRANSPARENT, GOLD, 3))
	return control
