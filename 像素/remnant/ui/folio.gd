extends Control

signal action(id: String)

const INK := Color("#102323")
const PAPER := Color("#f2ebd6")
const MINT := Color("#8ce1c0")
const GOLD := Color("#dcb572")
const MUTED := Color("#aebfb6")
const VERMILION := Color("#eb825a")
const SANS := preload("res://remnant/ui/sans.ttf")
const SERIF := preload("res://remnant/ui/serif.ttf")

var rail: VBoxContainer
var toast: Label
var status_line: Label
var objective: Label
var interaction: Label
var ammo_label: Label
var vitality: Label
var compass: Label
var sight: Label
var active_page := ""
var map_view: Control
var mode_label: Label
var progress: ProgressBar
var action_text: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := Theme.new()
	skin.default_font = SANS
	skin.default_font_size = 15
	theme = skin

func _clear(page: String) -> void:
	active_page = page
	for child in get_children():
		remove_child(child)
		child.queue_free()
	toast = null
	mouse_filter = Control.MOUSE_FILTER_IGNORE if page == "field" else Control.MOUSE_FILTER_STOP

func _style(color: Color, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1)
	return box

func _panel(x: float,y: float,w: float,h: float,ax: float,ay: float, color: Color) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchor(SIDE_LEFT, ax)
	panel.set_anchor(SIDE_RIGHT, ax)
	panel.set_anchor(SIDE_TOP, ay)
	panel.set_anchor(SIDE_BOTTOM, ay)
	panel.offset_left=x
	panel.offset_top=y
	panel.offset_right=x+w
	panel.offset_bottom=y+h
	panel.add_theme_stylebox_override("panel",_style(color))
	return panel

func _stack(parent: Control, x: int, y: int, w: int, gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	parent.add_child(v)
	v.position=Vector2(x,y)
	v.custom_minimum_size.x=w
	v.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation",gap)
	return v

func _label(parent: Node, value: String, size_px: int, color := PAPER, serif := false) -> Label:
	var item := Label.new()
	parent.add_child(item)
	item.text=value
	item.add_theme_font_size_override("font_size",size_px)
	item.add_theme_color_override("font_color",color)
	if serif:
		var variation := FontVariation.new()
		variation.base_font=SERIF
		variation.fallbacks=[SANS]
		item.add_theme_font_override("font",variation)
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return item

func _copy(parent: Node, value: String, size_px := 15) -> Label:
	var para := _label(parent,value,size_px,MUTED)
	para.autowrap_mode=TextServer.AUTOWRAP_ARBITRARY
	return para

func _line(parent: Node) -> void:
	var line := ColorRect.new()
	line.color=Color("#64796d80")
	line.custom_minimum_size.y=1
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func _button(parent: Node, caption: String, id: String, strong := false) -> Button:
	var b := Button.new()
	parent.add_child(b)
	b.text=caption
	b.custom_minimum_size.y=36
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var normal := _style(GOLD if strong else Color("#203530"),Color("#526459"))
	normal.content_margin_left=14
	normal.content_margin_right=14
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",_style(Color("#f1cd88") if strong else Color("#39534a"),MINT))
	b.add_theme_stylebox_override("pressed",_style(MINT))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,INK if strong or state=="font_pressed_color" else PAPER)
	b.pressed.connect(func(): action.emit(id))
	return b

func _row(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	parent.add_child(h)
	h.add_theme_constant_override("separation",8)
	return h

func _menu_background(page: String, width := 425) -> void:
	_clear(page)
	var pane := _panel(0,0,width,1800,0,0,Color("#182322f4"))
	_panel(width-3,0,3,1200,0,0,Color("#ae965f"))
	rail=_stack(pane,34,25,width-68,8)


func _scroll(parent: Control, dimensions: Vector2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = dimensions
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 5)
	scroll.add_child(content)
	return content

func _overlay(title: String, sub: String) -> void:
	_clear("overlay")
	_panel(0,0,4096,2160,0,0,Color("#0715118a"))
	var pane := _panel(-324,-281,648,562,0.5,0.5,Color("#142825fa"))
	rail = _stack(pane,24,16,600,7)
	_label(rail,"程 氏 私 藏     /     岁 余 旧 物 铺",12,GOLD)
	_label(rail,title,32,PAPER,true)
	if sub: _copy(rail,sub)
	_line(rail)
