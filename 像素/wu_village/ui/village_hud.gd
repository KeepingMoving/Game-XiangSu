extends CanvasLayer

signal chosen(action: StringName)

const Style = preload("res://wu_village/ui/village_style.gd")
const Touch = preload("res://wu_village/ui/touch_hud.gd")
const RULES = preload("res://wu_village/session/village_run.gd")
const Errands = preload("res://wu_village/errands/village_errands.gd")

const Minimap = preload("res://wu_village/ui/village_minimap.gd")
const Caption = preload("res://wu_village/ui/broadcast_caption.gd")
const Guidance = preload("res://wu_village/session/village_guidance.gd")

var overlay: Control
var touches: Touch
var _hud: Control
var _objective: Label
var _help: Label
var _stars: Label
var _attention: Label
var _clock: Label
var _money: Label
var _debt: Label
var _item: Label
var _minimap: Minimap
var broadcast: Caption
var _destination: Label
var _prompt: Label
var _prompt_frame: PanelContainer
var _toast: PanelContainer
var _toast_title: Label
var _toast_message: Label
var _toast_time := 0.0
var _reticle: ColorRect
var _screen: Control
var _active_buttons: Array[Button] = []
var _mobile := false
var _task_card: PanelContainer
var _attention_card: PanelContainer
var _money_card: Control
var _fade: ColorRect
var _street: Control
var _attention_color := Color.TRANSPARENT


func build(mobile: bool, street_skin := false) -> void:
	_mobile = mobile
	overlay = Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud = _full_control(overlay)
	if street_skin:
		_build_street_hud()
	else:
		_build_hud()
	broadcast = Caption.new()
	broadcast.name = "BroadcastCaption"
	_hud.add_child(broadcast)
	_place(broadcast, Vector2(0.5, 0), Rect2(-248, 102, 496, 0))
	if street_skin:
		broadcast.theme = _street.theme
		broadcast.theme_type_variation = &"Dark"
		broadcast.remove_theme_stylebox_override("panel")
	if mobile:
		touches = Touch.new()
		touches.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud.add_child(touches)
		if street_skin:
			touches.use_street_skin()
		touches.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		touches.resized.connect(touches.update_safe_area)
		touches.safe_area_changed.connect(_layout_mobile_hud)
		touches.update_safe_area.call_deferred()
	_fade = ColorRect.new()
	_fade.color = Color.TRANSPARENT
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_street_hud() -> void:
	var scene := load("res://wu_village/art_review/ui/street_hud.tscn") as PackedScene
	_street = scene.instantiate()
	_hud.add_child(_street)
	_street.setup(_mobile)
	_objective = _street.get_node("%Objective")
	_help = _street.get_node("%Help")
	_destination = _street.get_node("%Destination")
	_minimap = _street.get_node("%VillageMinimap")
	_money_card = _street.get_node("%Ledger")
	_money = _street.get_node("%Money")
	_debt = _street.get_node("%Debt")
	_clock = _street.get_node("%Clock")
	_attention = _street.get_node("%Attention")
	_prompt = _street.get_node("%Prompt")
	_prompt_frame = _street.get_node("%PromptFrame")
	_toast = _street.get_node("%Toast")
	_toast_title = _street.get_node("%ToastTitle")
	_toast_message = _street.get_node("%ToastMessage")
	_reticle = _street.get_node("%Reticle")


func _build_hud() -> void:
	var task := _card(_hud, false)
	_task_card = task
	_place(task, Vector2.ZERO, Rect2(22, 22, 259 if _mobile else 285, 0))
	var task_layout := _column(task, 4)
	task_layout.add_child(Style.text("吴家村  /  外来人员", 16, Style.GOLD))
	_objective = Style.text("攒够 50 元车费", 24)
	task_layout.add_child(_objective)
	_help = Style.text("找吴主任接送报委托", 15, Style.MUTED)
	task_layout.add_child(_help)
	_destination = Style.text("", 15, Style.GOLD)
	task_layout.add_child(_destination)
	_destination.hide()

	var wanted := _card(_hud, false)
	_attention_card = wanted
	wanted.add_theme_stylebox_override("panel", Style.frame(Color("#51342bf5"), Style.INK, Color("#a17148"), 8))
	_place(wanted, Vector2(0.5, 0), Rect2(-132, 22, 264, 0))
	var wanted_layout := _column(wanted, 1)
	var strip := HBoxContainer.new()
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 10)
	wanted_layout.add_child(strip)
	strip.add_child(Style.text("村民关注度", 15, Style.LIGHT))
	_stars = Style.text("☆☆☆☆", 24, Style.GOLD)
	strip.add_child(_stars)
	_attention = Style.text("普通游客", 13, Style.MUTED)
	_attention.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wanted_layout.add_child(_attention)

	var money_box := _card(_hud, true)
	_money_card = money_box
	_place(money_box, Vector2(1, 0), Rect2(-245, 22, 223, 0))
	var money_column := _column(money_box, 6)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)
	money_column.add_child(row)
	_money = Style.text("¥30", 27, Style.INK)
	_money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_money)
	_clock = Style.text("16:00", 23, Style.INK)
	row.add_child(_clock)
	_debt = Style.text("欠款  ¥0", 16, Style.RED)
	money_column.add_child(_debt)

	_minimap = Minimap.new()
	_minimap.name = "VillageMinimap"
	_hud.add_child(_minimap)
	_place_minimap(0.0, 0.0)
	_minimap.hide()

	var hints := _card(_hud, false)
	_place(hints, Vector2(0, 1), Rect2(22, -73, 0, 0))
	var hint_col := _column(hints, 3)
	hint_col.add_child(Style.text("WASD 移动   Shift 冲刺   空格 跳跃", 14, Style.MUTED))
	hint_col.add_child(Style.text("Tab 村规与记录   Esc 暂停", 14, Style.LIGHT))
	hints.visible = not _mobile

	_item = Style.text("", 15, Style.LIGHT)
	_place(_item, Vector2(1, 1), Rect2(-280, -62 if not _mobile else -255, 255, 0))
	_item.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_item.add_theme_constant_override("outline_size", 6)
	_item.add_theme_color_override("font_outline_color", Style.INK)
	_hud.add_child(_item)

	_prompt_frame = _card(_hud, false)
	_place(_prompt_frame, Vector2(0.5, 1), Rect2(-216, -81 if not _mobile else -100, 432, 0))
	_prompt = Style.text("", 19)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_frame.add_child(_prompt)
	_prompt_frame.hide()

	_toast = _card(_hud, true)
	_place(_toast, Vector2(0, 1) if not _mobile else Vector2(0.5, 1),
		Rect2(22 if not _mobile else -177, -204 if not _mobile else -208, 354, 0))
	var toast_layout := _column(_toast, 2)
	_toast_title = Style.text("", 19, Style.RED)
	_toast_message = Style.text("", 15, Style.INK)
	_toast_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_layout.add_child(_toast_title)
	toast_layout.add_child(_toast_message)
	_toast.hide()

	_reticle = ColorRect.new()
	_reticle.color = Color("#ffedc5c0")
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_reticle)
	_place(_reticle, Vector2(0.5, 0.5), Rect2(-2, -2, 4, 4))


func _layout_mobile_hud(padding: Vector4) -> void:
	_place(broadcast, Vector2(0.5, 0), Rect2(-228, 102 + padding.y, 456, 0))
	if _street:
		_street.layout_mobile(padding)
		return
	_place(_task_card, Vector2.ZERO, Rect2(22 + padding.x, 18 + padding.y, 259, 0))
	_place(_attention_card, Vector2(0.5, 0), Rect2(-132, 18 + padding.y, 264, 0))
	_place(_money_card, Vector2(1, 0), Rect2(-245 - padding.z, 18 + padding.y, 223, 0))
	_place_minimap(padding.z, padding.y)


func _place_minimap(right_inset: float, top_inset: float) -> void:
	var diameter := 134.0 if _mobile else 192.0
	var top := Touch.UTILITY_CENTER_Y + Touch.UTILITY_RADIUS + 12.0 if _mobile else 122.0
	_place(_minimap, Vector2(1, 0), Rect2(-22.0 - diameter - right_inset,
		top + top_inset, diameter, diameter))


func configure_navigation(bounds: Rect2, roads: Array[Rect2], roofs: Array[Rect2],
		targets: Dictionary[StringName, Vector3]) -> void:
	_minimap.configure(bounds, roads, roofs, targets)


func update_navigation(position: Vector3, facing: Vector3, destination: StringName,
		anchor: Vector3, can_interact: bool, show_world: bool) -> void:
	_minimap.visible = show_world
	_destination.visible = show_world and Guidance.NAMES.has(destination)
	if not show_world:
		return
	_minimap.update_markers(position, facing, destination)
	if _destination.visible:
		var caption := "%s  %s" % [Guidance.bearing(position, facing, anchor, can_interact), Guidance.NAMES[destination]]
		if _destination.text != caption:
			_destination.text = caption


func capture_fade(strength: float) -> void:
	_fade.color = Color(0.09, 0.061, 0.043, clampf(strength, 0.0, 0.84))


func confirm_focused() -> void:
	var control := get_viewport().gui_get_focus_owner()
	if control is Button and _active_buttons.has(control):
		control.pressed.emit()


func refresh(state: RULES, aim: String, chasing: String, show_world: bool, destination: StringName = &"") -> void:
	_money.text = "¥%d" % state.cash
	_debt.text = "欠款  ¥%d" % state.debt
	var time := state.minute()
	_clock.text = "%02d:%02d" % [floori(time / 60.0), time % 60]
	if _street:
		_street.render_state(state)
	else:
		_stars.text = "★".repeat(state.heat) + "☆".repeat(4 - state.heat)
	_attention.text = chasing if not chasing.is_empty() else ["普通游客", "不太懂规矩", "重点关注", "惊动全村", "惊动老祖"][state.heat]
	var color := Color("#ffb08b") if state.heat > 0 else Style.MUTED
	if color != _attention_color:
		_attention_color = color
		_attention.add_theme_color_override("font_color", color)
	_objective.text = "攒够 50 元车费"
	match state.paper:
		RULES.Paper.AVAILABLE: _help.text = "找吴主任接送报委托"
		RULES.Paper.IN_HAND:
			_objective.text = "送报委托"
			_help.text = "把报纸交给蓝棚下的吴姨"
		RULES.Paper.DELIVERED:
			if state.cash >= RULES.TICKET_PRICE:
				_objective.text = "办理离村车票"
			_help.text = "回服务点买票，再去车站"
	if state.ticket:
		_objective.text = "去车站办理离村"
		_help.text = "18:00 前持票上车"
	if state.debt > 0:
		_objective.text = "处理欠款"
		_help.text = "回服务点还蔗或办理补救" if state.carrying_cane else "结清水账或接义务劳动"
	elif state.cash < 50 and not state.ticket and state.paper == RULES.Paper.DELIVERED:
		_help.text = "去村委接零工再攒些车费"
	if state.errands.cycle != Errands.Cycle.NONE:
		_objective.text = "义务劳动" if state.errands.cycle == Errands.Cycle.DUTY else "村务零工"
		_help.text = "三处村务已登记，回村委交单" if state.errands.work_ready() else (
			"登记甘蔗地、小卖部旁和老槐树  %d/3" % state.errands.work_count())
	elif state.errands.cargo == Errands.Cargo.ACTIVE and state.debt == 0:
		_objective.text = "帮小卖部搬货"
		_help.text = "回柜台找吴姨交货" if state.errands.cargo_ready() else "登记小卖部旁货箱  %d/2" % state.errands.cargo_count()
	elif state.has_sausage and state.debt == 0 and state.paper != RULES.Paper.IN_HAND:
		_objective.text = "给大黄加餐"
		_help.text = "把火腿肠送到狗窝"
	if state.elapsed >= RULES.STATION_CLOSE:
		if state.resident_status() == &"resident_eligible":
			_objective.text = "可以申请入村"
			_help.text = "去服务点找吴主任"
		elif state.debt == 0 and state.errands.cycle == Errands.Cycle.NONE \
				and state.errands.cargo != Errands.Cargo.ACTIVE and not state.has_sausage:
			_objective.text = "末班车已停办"
			_help.text = "解除关注后可申请入村" if state.good_deeds.size() == 3 else (
				"完成善举，18:30 前申请入村")
	elif state.resident_status() == &"resident_eligible" and not state.ticket \
			and state.errands.cycle == Errands.Cycle.NONE:
		_objective.text = "可以申请入村"
		_help.text = "三件善举已登记"
	if state.heat >= 4:
		_objective.text = "等待老祖会面"
		_help.text = "普通追捕已暂停"
	elif state.heat >= 2:
		_objective.text = "处理村民关注"
		_help.text = "跑开躲避，或去服务点投案"
	elif destination == &"station":
		_objective.text = "去车站办理离村"
		_help.text = "18:00 前持票上车"
	elif state.ticket and destination.is_empty() and state.heat == 1 and state.elapsed < RULES.STATION_CLOSE:
		_objective.text = "等待关注解除"
		_help.text = "解除关注后可持票上车"
	if _street:
		_street.set_action_key_visible(not _mobile and not aim.begins_with("确定"))
	else:
		_refresh_item_text(state)
	_prompt.text = ("" if _mobile or _street or aim.begins_with("确定") else "E   ·   ") + aim
	_prompt_frame.visible = show_world and not aim.is_empty()
	_reticle.visible = show_world
	_reticle.color = Style.GOLD if not aim.is_empty() else Color("#ffedc5b5")
	if touches:
		touches.visible = show_world
		touches.has_target = not aim.is_empty()


func _refresh_item_text(state: RULES) -> void:
	var items := PackedStringArray()
	if state.ticket:
		items.append("离村车票")
	if state.carrying_cane:
		items.append("甘蔗 × 1")
	if state.has_sausage:
		items.append("火腿肠 × 1")
	_item.text = "   ·   ".join(items)
	if state.drink_seconds > 0.0:
		_item.text += ("\n" if not _item.text.is_empty() else "") + "饮料加速  %d 秒" % ceili(state.drink_seconds)


func tell(title: String, message: String, duration := 3.7) -> void:
	_toast_title.text = title
	_toast_message.text = message
	_toast_time = duration
	_toast.show()


func tick(delta: float) -> void:
	broadcast.tick(delta)
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.visible = _toast_time > 0.0


func show_hud(value: bool) -> void:
	_hud.visible = value
	if not value:
		broadcast.clear()
		_toast.hide()
		_toast_time = 0.0


func dismiss() -> void:
	if is_instance_valid(_screen):
		_screen.hide()
		_screen.queue_free()
	_screen = null
	_active_buttons.clear()


func show_title() -> void:
	dismiss()
	_screen = _full_control(overlay)
	_scrim(_screen, Color("#241e2416") if _street else Color("#271f1c43"))
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0, 0.47, 1])
	gradient.colors = PackedColorArray([Color("#211712f7"), Color("#2c1f16b0"), Color("#2c1f1600")])
	if _street:
		gradient.offsets = PackedFloat32Array([0, 0.37, 0.74])
		gradient.colors = PackedColorArray([Color("#261e25ee"), Color("#38282c99"), Color("#37292a00")])
	var shade_texture := GradientTexture2D.new()
	shade_texture.gradient = gradient
	shade_texture.width = 512
	shade_texture.height = 16
	var shade := TextureRect.new()
	shade.texture = shade_texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", 10)
	_screen.add_child(title)
	_place(title, Vector2(0, 0.5), Rect2(66, -186, 415, 0))
	title.add_child(Style.text("吴 家 村   /   村 务 服 务 点", 17, Style.GOLD))
	var name := Style.text("吴家村\n生存指南", 66)
	name.add_theme_constant_override("line_spacing", -9)
	name.add_theme_constant_override("outline_size", 11)
	name.add_theme_color_override("font_outline_color", Color("#271913"))
	title.add_child(name)
	title.add_child(Style.text("末班车 18:00  ·  车票 ¥50", 19, Style.MUTED))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 7
	title.add_child(spacer)
	_action(title, "进入吴家村", &"start", true)
	_action(title, "村民档案", &"archive")
	_action(title, "退出游戏", &"quit")
	if not _mobile:
		_active_buttons[0].grab_focus.call_deferred()


func show_panel(kicker: String, title: String, body: String, options: Array,
		wide := false, danger := false, side := false, seal := "", ink := Style.RED) -> void:
	dismiss()
	_screen = _full_control(overlay)
	_scrim(_screen, Color("#281c175c") if side else Color("#281c17aa"))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if side and overlay.size.x >= 1100:
		center.anchor_left = 0.59
		center.offset_right = -22
	var card := _card(center, true)
	card.custom_minimum_size.x = minf(570 if wide else 478, overlay.size.x - 54)
	if _street:
		card.theme = _street.theme
		card.theme_type_variation = &"Paper"
		card.remove_theme_stylebox_override("panel")
		var padded := card.get_theme_stylebox("panel").duplicate() as StyleBox
		for edge: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			padded.set_content_margin(edge, 22.0)
		card.add_theme_stylebox_override("panel", padded)
		card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		card.add_theme_stylebox_override("panel", Style.frame(Style.PAPER, Style.INK, Color("#b0885c"), 22))
	var column := _column(card, 10)
	_add_panel_header(column, kicker, seal, ink)
	column.add_child(Style.text(title, 31, Style.INK))
	var rule := ColorRect.new()
	rule.color = Color("#a9845d")
	rule.custom_minimum_size.y = 2
	column.add_child(rule)
	var description := Style.text(body, 18, Style.INK)
	description.name = "PanelDescription"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_constant_override("line_spacing", 5)
	if body.count("\n") >= 6:
		var scroll := ScrollContainer.new()
		scroll.name = "PanelScroll"
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size.y = minf(225.0, overlay.size.y * 0.37)
		column.add_child(scroll)
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(description)
	else:
		column.add_child(description)
	for row: Array in options:
		_action(column, row[0], row[1], row[2] if row.size() > 2 else false)
	if not _mobile and not _active_buttons.is_empty():
		var initial: Button = _active_buttons.back() if danger else _active_buttons[0]
		initial.grab_focus.call_deferred()


func scroll_panel_page(direction: int) -> void:
	if not is_instance_valid(_screen):
		return
	var scroll := _screen.find_child("PanelScroll", true, false) as ScrollContainer
	if scroll:
		scroll.scroll_vertical += direction * maxi(24, roundi(scroll.size.y) - 36)


func _add_panel_header(column: VBoxContainer, kicker: String, seal: String, ink: Color) -> void:
	var label := Style.text(kicker, 15, Style.RED)
	if seal.is_empty():
		column.add_child(label)
		return
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(label)
	var stamp := PanelContainer.new()
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.add_theme_stylebox_override("panel", Style.frame(Style.PAPER, ink, ink.lightened(0.35), 8))
	header.add_child(stamp)
	var mark := Style.text(seal, 17, ink)
	mark.name = "OutcomeSeal"
	stamp.add_child(mark)


func _action(parent: Control, value: String, action: StringName, primary := false) -> void:
	var control := Style.button(value, primary)
	if _street:
		control.theme = _street.theme
		control.theme_type_variation = &"PrimaryButton" if primary else &"Button"
		for state: String in ["normal", "hover", "pressed"]:
			control.remove_theme_stylebox_override(state)
		control.add_theme_color_override("font_hover_color", Style.INK)
		control.add_theme_color_override("font_pressed_color", Style.LIGHT)
		control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(control)
	control.pressed.connect(func() -> void: chosen.emit(action))
	_active_buttons.append(control)


func _full_control(parent: Node) -> Control:
	var view := Control.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return view


func _scrim(parent: Control, color: Color) -> void:
	var dimmer := ColorRect.new()
	dimmer.color = color
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(dimmer)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _place(control: Control, anchor: Vector2, rect: Rect2) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y


func _card(parent: Control, paper: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(card)
	var base := Style.PAPER if paper else Style.DARK
	card.add_theme_stylebox_override("panel", Style.frame(base, Style.INK, Color("#ae8659")))
	return card


func _column(parent: Control, gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(column)
	return column
