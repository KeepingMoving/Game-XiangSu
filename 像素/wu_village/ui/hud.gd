extends CanvasLayer

signal action(cmd: Dictionary)
const Paper = preload("paper.gd")
var cloth := Paper.new()
var dialogue = preload("dialogue_panel.tscn").instantiate()
var menu = preload("progress_menu.tscn").instantiate()
var dim := ColorRect.new()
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
var focus := ""
var mode := "world"
var tip := Polygon2D.new()

func _ready() -> void:
	add_child(cloth)
	var day := cloth.card(cloth,Vector2(27,23),Vector2(193,54))
	for i in 7:
		var width := [12,20,26,28,26,20,12][i] as int
		var piece := ColorRect.new()
		piece.color = Color("ffbe57")
		piece.position = Vector2(29-width/2.0,13+i*4)
		piece.size = Vector2(width,4)
		day.add_child(piece)
	cloth.words(day,"老槐庄",Vector2(55,0),Vector2(78,54),22)
	cloth.words(day,"清晨",Vector2(137,2),Vector2(50,51),17,Paper.GOLD)
	banner = cloth.card(cloth,Vector2.ZERO,Vector2(323,88),Color("fff0cffa"),Color("674b2b"),1,3)
	var tab := cloth.card(banner,Vector2(16,-4),Vector2(37,43),Paper.RED,Paper.PAPER,1,2)
	cloth.words(tab,"吴",Vector2.ZERO,tab.size,22,Paper.PAPER,true)
	cloth.words(banner,"吴大爷的晨练",Vector2(66,5),Vector2(250,36),18,Paper.RED)
	note = cloth.words(banner,"",Vector2(16,36),Vector2(300,44),20,Paper.INK)
	hand = cloth.words(cloth,"",Vector2.ZERO,Vector2(334,42),17,Paper.PAPER,true)
	hand.add_theme_stylebox_override("normal",cloth.paint(Paper.DARK,Color("e0bb7766"),1))
	target = cloth.words(cloth,"",Vector2.ZERO,Vector2(306,51),21,Paper.PAPER,true)
	target.add_theme_stylebox_override("normal",cloth.paint(Color("19312df7"),Paper.GOLD,2,6,6))
	hint = cloth.words(cloth,"",Vector2.ZERO,Vector2(794,36),17,Color.WHITE,true)
	marker = cloth.words(cloth,"",Vector2.ZERO,Vector2(270,35),17,Paper.GOLD,true)
	for text in [marker,hint]:
		text.add_theme_color_override("font_outline_color",Color("20221a"))
		text.add_theme_constant_override("outline_size",6)
	var cursor := cloth.words(cloth,"·",Vector2.ZERO,Vector2(18,34),36,Color.WHITE,true)
	cursor.name = "Aim"
	tip.polygon = PackedVector2Array([Vector2(-11,-14),Vector2(11,-14),Vector2(0,2)])
	tip.color = Paper.INK
	cloth.add_child(tip)
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-7,-12),Vector2(7,-12),Vector2(0,-2)])
	arrow.color = Paper.GOLD
	tip.add_child(arrow)
	tip.hide()
	cursor.add_theme_color_override("font_outline_color",Paper.INK)
	cursor.add_theme_constant_override("outline_size",3)
	toast = cloth.words(cloth,"",Vector2.ZERO,Vector2(376,54),21,Paper.PAPER,true)
	toast.add_theme_stylebox_override("normal",cloth.paint(Paper.RED,Paper.GOLD,2,4,6))
	toast.hide()
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dialogue)
	add_child(menu)
	menu.hide()
	dialogue.hide()
	dim.hide()
	dialogue.request.connect(action.emit)
	menu.request.connect(action.emit)
	message = cloth.words(self,"",Vector2.ZERO,Vector2(740,51),19,Paper.PAPER,true)
	message.add_theme_stylebox_override("normal",cloth.paint(Paper.DARK,Paper.GOLD,1))
	message.hide()
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	var extent := get_viewport().get_visible_rect().size
	banner.position = Vector2(extent.x-350,23)
	hand.position = Vector2(27,extent.y-66)
	target.position = Vector2(extent.x/2-153,extent.y-116)
	hint.position = Vector2(extent.x/2-397,extent.y-61)
	message.position = Vector2(extent.x/2-370,107)
	toast.position = Vector2(extent.x/2-188,39)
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
	hand.visible = view.get("starter","") != ""
	if hand.visible:
		hand.text = "已领  "+view.starter+"    /    破铁锹    ·    仅手摇"

func slots(rows: Array, index: int) -> void:
	cloth.hide()
	dialogue.hide()
	dim.show()
	dim.color = Color("12241fb0")
	menu.show_slots(rows,index)

func inform(text: String, duration := 2.8) -> void:
	message.text = text
	message.visible = text != ""
	timer = duration

func accepted() -> void:
	toast.text = "接 下 了     ·     吴大爷的晨练"
	toast.show()
	toast_left = 2.2

func point(camera: Camera3D, place: Vector3, title: String) -> void:
	marker.visible = title != ""
	if not marker.visible: return
	var extent := get_viewport().get_visible_rect().size
	var pt := camera.unproject_position(place)
	if camera.is_position_behind(place):
		pt.x = 0 if camera.to_local(place).x < 0 else extent.x
		pt.y = extent.y*0.48
	if pt.x < 136: title = "←  "+title
	elif pt.x > extent.x-136: title += "  →"
	else: title = "◇  "+title
	marker.text = title
	marker.position = pt.clamp(Vector2(138,142),extent-Vector2(138,163))-marker.size/2

func indicate(camera: Camera3D, place: Vector3, enabled: bool) -> void:
	tip.visible = enabled and not camera.is_position_behind(place)
	if tip.visible:
		tip.position = camera.unproject_position(place)

func prompt(text: String, helper: String) -> void:
	target.visible = text != ""
	target.text = text
	hint.text = helper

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
		if toast_left <= 0: toast.hide()
