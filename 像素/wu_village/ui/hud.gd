extends CanvasLayer
## HUD 只持有纸面与键鼠提示，物品和任务来自会话的当帧投影。
signal action(cmd: Dictionary)
const Paper = preload("paper.gd")
const Ledger = preload("ledger.gd")
const Icon = preload("item_icon.gd")
var cloth := Paper.new()
var ledger := Ledger.new()
@onready var dialogue = $Dialogue
@onready var menu = $Progress
@onready var dim: ColorRect = $Dim
var banner: Panel
var note: Label
var hand: Label
var target: Label
var hint: Label
var marker: Label
var toast: Label
var message: Label
var timer := 0.0
var toast_left := 0.0
var mode := "world"
var tip := Polygon2D.new()
var _inventory: Panel
var _prompt: Panel
var _key: Label
var _cue := ""
var _pips: Array[Panel] = []
var _icons: Array[Control] = []
var _displayed: Array[Dictionary] = []
var _tip_on_screen := false
var _action_pixel := Vector2.ZERO
const CELL := 54


func _ready() -> void:
	add_child(cloth)
	move_child(cloth,0)
	_day_and_note()
	_actions()
	toast = cloth.words(cloth,"",Vector2.ZERO,Vector2(271,40),18,Paper.LIGHT,true)
	toast.add_theme_stylebox_override("normal",cloth.paint(Paper.RED,Paper.INK,1))
	toast.hide()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.hide()
	dialogue.hide()
	dim.hide()
	dialogue.request.connect(action.emit)
	menu.request.connect(action.emit)
	add_child(ledger)
	ledger.closed.connect(func(): action.emit({"type":"resume"}))
	message = cloth.words(self,"",Vector2.ZERO,Vector2(555,42),18,Paper.LIGHT,true)
	message.add_theme_stylebox_override("normal",cloth.paint(Paper.DARK,Paper.INK,1))
	message.hide()
	get_viewport().size_changed.connect(_layout)
	_layout()


func _day_and_note() -> void:
	var day := cloth.ticket(cloth,Vector2(30,24),Vector2(216,56),80,false)
	cloth.mark(day,"fields",Vector2(9,10),Vector2(64,34))
	cloth.words(day,"老槐庄",Vector2(90,0),Vector2(66,56),20,Paper.INK)
	cloth.words(day,"清晨",Vector2(162,1),Vector2(44,56),17,Paper.RED)
	banner = cloth.ticket(cloth,Vector2.ZERO,Vector2(285,78),0,false)
	cloth.words(banner,"吴大爷的晨练",Vector2(16,4),Vector2(156,29),16,Paper.RED)
	for i in 3:
		_pips.append(cloth.card(banner,Vector2(199+i*24,16),Vector2(19,7),Paper.MUTED,Paper.MUTED,0))
	cloth.rule(banner,Vector2(16,34),Vector2(253,1))
	note = cloth.words(banner,"",Vector2(16,34),Vector2(255,38),18,Paper.INK)
	_inventory = cloth.ticket(cloth,Vector2.ZERO,Vector2(168,60),58,false)
	hand = cloth.words(_inventory,"Tab",Vector2(10,16),Vector2(39,28),16,Paper.LIGHT,true)
	hand.add_theme_stylebox_override("normal",cloth.paint(Paper.INK,Paper.INK,1))


func _belt(view: Dictionary) -> void:
	var items := Ledger.items(view)
	_inventory.visible = not items.is_empty()
	hand.visible = _inventory.visible
	if _displayed == items: return
	_displayed = items
	for icon in _icons: icon.queue_free()
	_icons.clear()
	_inventory.size.x = 62 + CELL * items.size()
	for i in items.size():
		var slot := Control.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.position = Vector2(61+i*CELL,4)
		_inventory.add_child(slot)
		_icons.append(slot)
		if i > 0: cloth.rule(slot,Vector2(-2,1),Vector2(1,50))
		var icon := Icon.new()
		icon.kind = items[i].kind
		icon.size = Vector2(51,51)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		var amount := cloth.words(slot,str(items[i].count),Vector2(36,30),Vector2(14,21),14,Paper.INK,true)
		amount.add_theme_color_override("font_outline_color",Paper.PAPER)
		amount.add_theme_constant_override("outline_size",3)


func _actions() -> void:
	_prompt = cloth.card(cloth,Vector2.ZERO,Vector2(160,42),Paper.DARK,Paper.INK,1)
	_key = cloth.words(_prompt,"",Vector2(7,7),Vector2(30,28),18,Paper.INK,true)
	_key.add_theme_stylebox_override("normal",cloth.paint(Paper.LIGHT,Paper.INK))
	target = cloth.words(_prompt,"",Vector2.ZERO,Vector2(124,42),18,Paper.LIGHT,true)
	hint = cloth.words(cloth,"",Vector2.ZERO,Vector2(450,32),16,Paper.LIGHT,true)
	hint.add_theme_stylebox_override("normal",cloth.paint(Paper.DARK,Paper.INK,1))
	hint.hide()
	_prompt.hide()
	marker = cloth.words(cloth,"",Vector2.ZERO,Vector2(146,32),16,Paper.LIGHT,true)
	marker.add_theme_stylebox_override("normal",cloth.paint(Paper.DARK,Paper.INK,1))
	marker.hide()
	var cursor := cloth.words(cloth,"·",Vector2.ZERO,Vector2(18,34),32,Color.WHITE,true)
	cursor.name = "Aim"
	cursor.add_theme_color_override("font_outline_color",Paper.INK)
	cursor.add_theme_constant_override("outline_size",3)
	tip.polygon = PackedVector2Array([Vector2(-11,-14),Vector2(11,-14),Vector2(0,1)])
	tip.color = Paper.LIGHT
	cloth.add_child(tip)
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-8,-13),Vector2(8,-13),Vector2(0,-2)])
	arrow.color = Paper.RED
	tip.add_child(arrow)
	tip.hide()


func _layout() -> void:
	var extent := get_viewport().get_visible_rect().size
	banner.position = Vector2(extent.x-315,24)
	_inventory.position = Vector2((extent.x-_inventory.size.x)/2,extent.y-82).round()
	hint.position = Vector2((extent.x-hint.size.x)/2,extent.y-(124 if _inventory.visible else 54)).round()
	message.position = Vector2((extent.x-message.size.x)/2,76 if toast.visible and cloth.visible else 24).round()
	toast.position = Vector2(roundf((extent.x-toast.size.x)/2),24)
	cloth.get_node("Aim").position = extent*0.5-Vector2(9,22)
	dialogue.position = Vector2(extent.x/2,extent.y)
	menu.position = extent*0.5
	ledger.position = menu.position


func present(view: Dictionary) -> void:
	menu.hide()
	mode = view.mode
	dialogue.present(view)
	dim.visible = mode != "world"
	dim.color = Color("14261f27")
	cloth.visible = mode == "world"
	note.text = view.get("note","")
	banner.visible = note.text != ""
	for i in _pips.size():
		_pips[i].visible = view.get("aligned",false) and not view.get("parked",false) and view.get("starter","") != ""
		if _pips[i].visible:
			var tint := Paper.RED if i < view.notch else Color(Paper.MUTED,0.4)
			_pips[i].add_theme_stylebox_override("panel",cloth.paint(tint,Paper.MUTED))
	_belt(view)
	_layout()


func _shade() -> void:
	cloth.hide()
	dialogue.hide()
	dim.show()
	dim.color = Color("0b211b99")
	_layout()


func show_ledger(view: Dictionary) -> void:
	_shade()
	message.hide()
	ledger.open(view)


func slots(rows: Array, index: int) -> void:
	_shade()
	menu.show_slots(rows,index)


func _text_width(text: String, pixels: int) -> float:
	return ceilf(Paper.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x)


func inform(text: String, duration := 2.8) -> void:
	message.text = text
	message.visible = text != ""
	timer = duration
	if message.visible:
		message.size.x = _text_width(text,18) + 36
		_layout()


func accepted() -> void:
	toast.text = "接 下 了     ·     吴大爷的晨练"
	toast.show()
	toast_left = 2.2
	_layout()


func point(camera: Camera3D, place: Vector3, title: String) -> void:
	marker.visible = title != ""
	if not marker.visible: return
	var extent := get_viewport().get_visible_rect().size
	var pt := camera.unproject_position(place)
	if camera.is_position_behind(place):
		pt.x = 0 if camera.to_local(place).x < 0 else extent.x
		pt.y = extent.y*0.48
	if pt.x < 119: title = "←  "+title
	elif pt.x > extent.x-119: title += "  →"
	else: title = "◇  "+title
	marker.text = title
	marker.position = (pt.clamp(Vector2(101,157),extent-Vector2(101,174))-marker.size/2).round()


func indicate(camera: Camera3D, place: Vector3, enabled: bool) -> void:
	_tip_on_screen = enabled and not camera.is_position_behind(place)
	if _tip_on_screen:
		_action_pixel = camera.unproject_position(place)
		_tip_on_screen = get_viewport().get_visible_rect().grow(-8).has_point(_action_pixel)


func _anchor(keyed: bool) -> void:
	var extent := get_viewport().get_visible_rect().size
	tip.visible = keyed and _tip_on_screen
	var xy := Vector2((extent.x-_prompt.size.x)/2,extent.y-182)
	if tip.visible:
		tip.position = _action_pixel.round()
		xy = tip.position - Vector2(_prompt.size.x/2,56)
		xy.x = clampf(xy.x,16,extent.x-_prompt.size.x-16)
		if xy.y < 18 or (xy.y < 118 and (message.visible or banner.visible or toast.visible)):
			# Keep the arrow on the object while moving its label clear of the top strip.
			xy.x = clampf(tip.position.x-_prompt.size.x-24,16,extent.x-_prompt.size.x-16)
			xy.y = maxf(124,tip.position.y)
		if xy.y > extent.y-180: xy.y = extent.y-180
	_prompt.position = xy.round()
	if marker.visible and marker.get_global_rect().intersects(_prompt.get_global_rect().grow(14)):
		marker.hide()


func prompt(text: String, helper: String) -> void:
	if _cue != text:
		_cue = text
		_prompt.visible = text != ""
		target.visible = _prompt.visible
		_key.visible = text.begins_with("E ") or text.begins_with("G ")
		_key.text = text.left(1) if _key.visible else ""
		target.text = text.substr(1).strip_edges() if _key.visible else text
		target.position.x = 42 if _key.visible else 0
		target.size.x = _text_width(target.text,18) + 24
		_prompt.size.x = target.size.x + target.position.x
	cloth.get_node("Aim").visible = not _prompt.visible
	if _prompt.visible: _anchor(_key.visible)
	else: tip.hide()
	if hint.text != helper:
		hint.text = helper
		hint.visible = helper != ""
		if hint.visible:
			hint.size.x = _text_width(helper,16) + 32
			_layout()


func key(code: int) -> void:
	if ledger.visible:
		ledger.key(code)
	elif menu.visible:
		menu.key(code)
	elif mode != "world":
		dialogue.key(code)


func _process(delta: float) -> void:
	if timer > 0:
		timer -= delta
		if timer <= 0: message.hide()
	if toast_left > 0 and cloth.visible:
		toast_left -= delta
		if toast_left <= 0:
			toast.hide()
			_layout()
