extends CanvasLayer

signal embark
signal reroll
signal resume_run
signal abandon_run
signal back_to_shop
signal choose_upgrade(id: String)

const PAPER := Color("#f6e6bd")
const GOLD := Color("#efbc69")
const DIM := Color("#c4c0ab")
const TEAL := Color("#83d9ca")
const INK := Color("#172b2c")
const SEAL := Color("#a54632")
const SERIF := preload("res://pawn/ui/type/title.ttf")
const SANS := preload("res://pawn/ui/type/interface.ttf")

var root := Control.new()
var cover := Control.new()
var hud := Control.new()
var modal := Control.new()
var _card: VBoxContainer
var _ticket: Label
var _balance: Label
var _aim: Label
var _quest: Label
var _status: Label
var _route: Label
var _note: Label
var _note_left := 0.0

func _ready() -> void:
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for screen in [cover, hud, modal]:
		root.add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_cover()
	_make_hud()
	hud.hide()
	modal.hide()

func _label(parent: Control, value: String, size: int, color: Color = PAPER, face: Font = SANS) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_override("font", face)
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func _style(fill: Color, border: Color, side: int = 16, vertical: int = 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.content_margin_left = side
	style.content_margin_right = side
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style

func _box(parent: Control, position_xy: Vector2, width: int, gap: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	parent.add_child(v)
	v.position = position_xy
	v.custom_minimum_size.x = width
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

func _line(parent: Control) -> void:
	var rule := ColorRect.new()
	rule.color = Color("#b79a644d")
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)

func _button(parent: Control, title: String, callback: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = title
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", SANS)
	b.add_theme_font_size_override("font_size", 19)
	var fill := GOLD if primary else Color("#1e3030")
	var fg := INK if primary else PAPER
	for state in ["normal", "hover", "pressed", "focus"]:
		var tint := fill if state == "normal" else fill.lightened(0.13)
		b.add_theme_stylebox_override(state, _style(tint, GOLD if state != "normal" else Color("#a48d5c")))
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, fg)
	parent.add_child(b)
	b.pressed.connect(callback)
	return b

func _backdrop(parent: Control, dark: Color, clear: Color, solid_fraction := 0.1) -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, solid_fraction, 1.0])
	grad.colors = PackedColorArray([dark, dark, clear])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2.ZERO
	tex.fill_to = Vector2.RIGHT
	var shade := TextureRect.new()
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _make_cover() -> void:
	_backdrop(cover, Color("#101e20f8"), Color("#16202200"), 0.27)
	_card = _box(cover, Vector2(56, 48), 388, 11)
	var seal_row := HBoxContainer.new()
	seal_row.add_theme_constant_override("separation", 12)
	_card.add_child(seal_row)
	var stamp := _label(seal_row, "當", 26, PAPER, SERIF)
	stamp.add_theme_stylebox_override("normal", _style(SEAL, GOLD, 7, 0))
	_label(seal_row, "异 界 典 物 簿", 17, GOLD)
	_label(_card, "诸神典当行", 61, PAPER, SERIF)
	_label(_card, "失踪的掌柜留下一张没有署名的当票。", 18)
	_line(_card)
	_label(_card, "第一境  ／  独目牧场", 30, PAPER, SERIF)
	_ticket = _label(_card, "", 16, TEAL)
	_label(_card, "借光灯照出脆岩。举灯太久，巨眼会盯上你。\n渡口盖印可撤离，寻回牧人真名可还契。", 18, DIM)
	_line(_card)
	_button(_card, "签下当票    ·    进入牧场", func(): embark.emit(), true)
	_button(_card, "换一张当票", func(): reroll.emit())
	_balance = _label(_card, "", 15, DIM)

func _tag(parent: Control, pos: Vector2, size: int, color := PAPER) -> Label:
	var label := _label(parent, "", size, color)
	label.position = pos
	label.add_theme_stylebox_override("normal", _style(Color("#112526df"), Color("#bfaa704c"), 12, 6))
	return label

func _make_hud() -> void:
	_quest = _tag(hud, Vector2(22, 18), 17)
	_route = _tag(hud, Vector2(22, 62), 15, TEAL)
	_status = _tag(hud, Vector2.ZERO, 16)
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_status.offset_right = -22
	_status.offset_top = 18
	var cross := _label(hud, "+", 19, PAPER)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.add_theme_constant_override("outline_size", 3)
	cross.add_theme_color_override("font_outline_color", INK)
	_aim = _tag(hud, Vector2.ZERO, 18, GOLD)
	_aim.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aim.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aim.offset_top = 33
	_note = _tag(hud, Vector2.ZERO, 17)
	_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note.offset_top = -94
	_note.offset_bottom = -53
	var keys := _tag(hud, Vector2.ZERO, 14, DIM)
	keys.text = "WASD 移动   Shift 跑   空格 跳   E 交互   F 灯   左键 敲击   右键 放块   Q 铃   V 视角   Tab 引路   Esc 菜单"
	keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	keys.offset_top = -42
	keys.offset_bottom = -12
	_note.hide()

func shop(ticket: String, wallet: int, cleared: bool) -> void:
	cover.show()
	hud.hide()
	modal.hide()
	_ticket.text = ticket
	_balance.text = "库银 %d 两     ·     %s" % [wallet, "牧人的来信已收录" if cleared else "无名当票尚待还契"]

func field() -> void:
	cover.hide()
	hud.show()
	modal.hide()
	_aim.hide()

func temporary_ledger() -> void:
	_balance.text += "\n临时账册 · 关闭页面后进度可能丢失"

func update_field(quest: String, route: String, status_text: String, hint: String) -> void:
	_quest.text = quest
	_route.text = route
	_status.text = status_text
	_aim.text = hint
	_aim.visible = not hint.is_empty()

func note(message: String) -> void:
	_note.text = message
	_note.show()
	_note_left = 3.8

func _process(delta: float) -> void:
	if _note_left > 0:
		_note_left -= delta
		if _note_left <= 0:
			_note.hide()

func _dialog(heading: String, body: String) -> VBoxContainer:
	for old in modal.get_children():
		modal.remove_child(old)
		old.queue_free()
	modal.show()
	hud.hide()
	cover.hide()
	var shade := ColorRect.new()
	modal.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("#0a1c20ca")
	var center := CenterContainer.new()
	modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", _style(Color("#172d2ef8"), GOLD, 34, 28))
	center.add_child(paper)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 465
	column.add_theme_constant_override("separation", 13)
	paper.add_child(column)
	_label(column, "诸 神 典 当 行   /   独 目 牧 场", 15, GOLD)
	_label(column, heading, 38, PAPER, SERIF)
	_line(column)
	_label(column, body, 18, DIM)
	return column

func pause_menu() -> void:
	var v := _dialog("暂歇片刻", "WASD 移动，鼠标或方向键观察，V 切换视角。\nF 举灯寻迹，E 办理当票，Tab 或 G 更换引路目标。\nJ 敲击，K 放块，P 暂停。")
	_button(v, "返回牧场", func(): resume_run.emit(), true)
	_button(v, "放弃货物，返回典当行", func(): abandon_run.emit())

func upgrades() -> void:
	var v := _dialog("挑一枚灯签", "每趟只能为借光灯添一件改造。")
	_button(v, "余辉签    熄灯后仍显迹数秒", func(): choose_upgrade.emit("glow"), true)
	_button(v, "引羊签    举灯时将石羊引向远处瞄点", func(): choose_upgrade.emit("lure"))

func result(heading: String, body: String) -> void:
	var v := _dialog(heading, body)
	_button(v, "翻回柜台    ·    再接当票", func(): back_to_shop.emit(), true)
