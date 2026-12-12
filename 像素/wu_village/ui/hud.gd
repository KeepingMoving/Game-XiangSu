extends CanvasLayer

signal action(cmd: Dictionary)
const Paper = preload("paper.gd")
var cloth := Paper.new()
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


func _ready() -> void:
	add_child(cloth)
	move_child(cloth,0)
	_day_and_note()
	_actions()
	toast = cloth.words(cloth,"",Vector2.ZERO,Vector2(376,50),20,Paper.PAPER,true)
	toast.add_theme_stylebox_override("normal",cloth.paint(Paper.RED,Paper.GOLD,2,6,6))
	toast.hide()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.hide()
	dialogue.hide()
	dim.hide()
	dialogue.request.connect(action.emit)
	menu.request.connect(action.emit)
	message = cloth.words(self,"",Vector2.ZERO,Vector2(555,48),18,Paper.PAPER,true)
	message.add_theme_stylebox_override("normal",cloth.paint(Paper.DARK,Paper.GOLD,1,10,5))
	message.hide()
	get_viewport().size_changed.connect(_layout)
	_layout()


func _day_and_note() -> void:
	var day := cloth.card(cloth,Vector2(26,23),Vector2(219,61),Paper.DARK,Color("e9c986"),1,13)
	cloth.mark(day,"sun",Vector2(10,5),Vector2(54,50))
	cloth.words(day,"老槐庄",Vector2(72,0),Vector2(78,61),22)
	cloth.rule(day,Vector2(152,17),Vector2(1,28),Color("d1b78392"))
	cloth.words(day,"清晨",Vector2(166,0),Vector2(48,61),17,Paper.GOLD)
	banner = cloth.card(cloth,Vector2.ZERO,Vector2(308,96),Paper.PAPER,Paper.BROWN,2,10)
	var tab := cloth.card(banner,Vector2(16,-4),Vector2(39,47),Paper.RED,Paper.GOLD,1,3)
	cloth.words(tab,"吴",Vector2.ZERO,tab.size,22,Paper.PAPER,true)
	cloth.words(banner,"吴大爷的晨练",Vector2(68,4),Vector2(148,40),18,Paper.RED)
	for i: int in 3:
		_pips.append(cloth.card(banner,Vector2(222+i*23,20),Vector2(17,9),Paper.DARK,Paper.MUTED,0,2))
	cloth.rule(banner,Vector2(68,44),Vector2(219,1))
	note = cloth.words(banner,"",Vector2(18,45),Vector2(273,43),20,Paper.INK)
	_inventory = cloth.card(cloth,Vector2.ZERO,Vector2(243,74),Paper.DARK,Color("e9c986"),1,11)
	cloth.mark(_inventory,"pouch",Vector2(7,8),Vector2(56,57))
	hand = cloth.words(_inventory,"",Vector2(69,4),Vector2(147,36),20)
	cloth.words(_inventory,"破铁锹   ·   仅手摇",Vector2(69,36),Vector2(161,31),16,Paper.GOLD)


func _actions() -> void:
	_prompt = cloth.card(cloth,Vector2.ZERO,Vector2(253,58),Paper.DARK,Paper.GOLD,2,12)
	_key = cloth.words(_prompt,"",Vector2(12,9),Vector2(43,39),22,Paper.INK,true)
	_key.add_theme_stylebox_override("normal",cloth.paint(Paper.GOLD,Paper.BROWN,1,8,3))
	target = cloth.words(_prompt,"",Vector2.ZERO,Vector2(187,58),21,Paper.PAPER,true)
	hint = cloth.words(cloth,"",Vector2.ZERO,Vector2(450,39),17,Paper.PAPER,true)
	hint.add_theme_stylebox_override("normal",cloth.paint(Color("0b211ef0"),Color("efdaa365"),1,9,4))
	hint.hide()
	_prompt.hide()
	marker = cloth.words(cloth,"",Vector2.ZERO,Vector2(165,35),17,Paper.GOLD,true)
	marker.add_theme_stylebox_override("normal",cloth.paint(Color("122f2ce8"),Color("bb995a"),1,13,3))
	marker.hide()
	var cursor := cloth.words(cloth,"·",Vector2.ZERO,Vector2(18,34),34,Color.WHITE,true)
	cursor.name = "Aim"
	cursor.add_theme_color_override("font_outline_color",Paper.INK)
	cursor.add_theme_constant_override("outline_size",3)
	tip.polygon = PackedVector2Array([Vector2(-12,-17),Vector2(12,-17),Vector2(0,2)])
	tip.color = Paper.INK
	cloth.add_child(tip)
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-8,-15),Vector2(8,-15),Vector2(0,-2)])
	arrow.color = Paper.GOLD
	tip.add_child(arrow)
	tip.hide()


func _layout() -> void:
	var extent := get_viewport().get_visible_rect().size
	banner.position = Vector2(extent.x-334,23)
	_inventory.position = Vector2(26,extent.y-97)
	_prompt.position = Vector2((extent.x-_prompt.size.x)/2,extent.y-128)
	hint.position = Vector2((extent.x-hint.size.x)/2,extent.y-60)
	message.position = Vector2((extent.x-message.size.x)/2,82 if toast.visible and cloth.visible else 24)
	toast.position = Vector2(extent.x/2-188,29)
	cloth.get_node("Aim").position = extent*0.5-Vector2(9,22)
	dialogue.position = Vector2(extent.x/2,extent.y)
	menu.position = extent*0.5


func present(view: Dictionary) -> void:
	menu.hide()
	mode = view.mode
	dialogue.present(view)
	dim.visible = mode != "world"
	dim.color = Color("14261f35")
	cloth.visible = mode == "world"
	note.text = view.get("note","")
	banner.visible = note.text != ""
	for i: int in _pips.size():
		_pips[i].visible = view.get("aligned",false) and not view.get("parked",false) and view.get("starter","") != ""
		if _pips[i].visible:
			var tint := Paper.RED if i < view.notch else Color("dfcfac")
			_pips[i].add_theme_stylebox_override("panel",cloth.paint(tint,Paper.BROWN,1,3))
	_inventory.visible = view.get("starter","") != ""
	hand.visible = _inventory.visible
	if hand.visible:
		hand.text = view.starter
	_layout()


func slots(rows: Array, index: int) -> void:
	cloth.hide()
	dialogue.hide()
	dim.show()
	dim.color = Color("12241fc9")
	menu.show_slots(rows,index)
	_layout()


func _text_width(text: String, pixels: int) -> float:
	return ceilf(Paper.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x)


func inform(text: String, duration := 2.8) -> void:
	message.text = text
	message.visible = text != ""
	timer = duration
	if message.visible:
		message.size.x = _text_width(text,18) + 47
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
	marker.position = pt.clamp(Vector2(109,157),extent-Vector2(109,163))-marker.size/2


func indicate(camera: Camera3D, place: Vector3, enabled: bool) -> void:
	tip.visible = enabled and not camera.is_position_behind(place)
	if tip.visible:
		tip.position = camera.unproject_position(place)


func prompt(text: String, helper: String) -> void:
	if _cue != text:
		_cue = text
		_prompt.visible = text != ""
		target.visible = _prompt.visible
		var keyed := text.begins_with("E ") or text.begins_with("G ")
		_key.visible = keyed
		_key.text = text.left(1) if keyed else ""
		target.text = text.substr(1).strip_edges() if keyed else text
		target.position.x = 58 if keyed else 0
		target.size.x = _prompt.size.x - target.position.x
	if hint.text != helper:
		hint.text = helper
		hint.visible = helper != ""
		if hint.visible:
			hint.size.x = _text_width(helper,17) + 39
			hint.position.x = (get_viewport().get_visible_rect().size.x - hint.size.x)/2


func key(code: int) -> void:
	if menu.visible:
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
