extends Control
## 首页不写存档。只有完整的村庄场景接手后才能开始新的游玩。
signal entered(world: Node)
const Paper := preload("../ui/paper.gd")
const WORLD := "res://wu_village/world/world_root.tscn"
@export_range(0.0, 3.0) var transition_seconds := 1.2
@onready var menu: Control = $Menu
@onready var curtain: ColorRect = $Curtain
var session = preload("../morning/session.gd").new()
var capture_mouse := true
var help: Panel
var loading := false
var paper := Paper.new()
var buttons: Array[Button] = []
var selection := 0
var elapsed := 0.0
var status: Label
var runner: Control
var error: Label

func _ready() -> void:
	get_window().title = "欢迎来到吴家村 · 第七只猫"
	add_child(paper)
	var rows: Array = session.list_slots()
	var saved: bool = rows.any(func(row): return row.exists)
	var welcome := paper.words(menu,"欢  迎  来  到",Vector2(7,0),Vector2(300,40),23,Paper.GOLD)
	welcome.add_theme_constant_override("outline_size",1)
	var title := paper.words(menu,"吴家村",Vector2(-4,22),Vector2(370,142),100)
	title.add_theme_constant_override("outline_size",5)
	title.add_theme_color_override("font_outline_color",Paper.PAPER)
	title.add_theme_color_override("font_shadow_color",Color("14251d"))
	title.add_theme_constant_override("shadow_offset_y",7)
	var stamp := paper.card(menu,Vector2(5,164),Vector2(62,32),Paper.RED,Paper.GOLD,1,3)
	paper.words(stamp,"壹",Vector2.ZERO,stamp.size,20,Paper.PAPER,true)
	paper.words(menu,"第 七 只 猫",Vector2(82,155),Vector2(240,48),26)
	_add_option("选择进度" if saved else "走进村子", _begin)
	_add_option("操作指南", _guide)
	_add_option("退出游戏", get_tree().quit)
	_select(0)
	error = paper.words(menu,"",Vector2(0,480),Vector2(500,42),17,Paper.GOLD)
	_build_guide()
	var center := Control.new()
	curtain.add_child(center)
	center.size = Vector2(400,168)
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	runner = preload("runner.gd").new()
	center.add_child(runner)
	status = paper.words(center,"正在前往老槐庄",Vector2(0,112),Vector2(400,45),25,Paper.PAPER,true)
	var intro := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	menu.modulate.a = 0.0
	intro.tween_property(menu,"modulate:a",1.0,0.44)
	intro.tween_property(menu,"position:x",menu.position.x,0.46).from(menu.position.x-20)

func _add_option(copy: String, action: Callable) -> void:
	var index := buttons.size()
	var button := paper.button(menu,copy,Vector2(4,246+index*74),Vector2(284,58),action,false,22)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_entered.connect(_select.bind(index))
	buttons.append(button)

func _select(index: int) -> void:
	selection = wrapi(index,0,buttons.size())
	for i in buttons.size():
		var active := selection == i
		var b := buttons[i]
		var box := paper.paint(Paper.GOLD if active else Color("10332ee8"),Color("ffecb6") if active else Color("f7e4b579"),2 if active else 1,9,4)
		for key in ["normal","hover"]:
			b.add_theme_stylebox_override(key,box)
			b.add_theme_color_override("font_" + ("" if key == "normal" else "hover_") + "color",Paper.INK if active else Paper.PAPER)

func _build_guide() -> void:
	help = paper.card(curtain,Vector2.ZERO,Vector2(590,496),Paper.PAPER,Paper.GOLD,2,14)
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	paper.words(help,"操作指南",Vector2(42,28),Vector2(470,50),32,Paper.INK)
	var lines := [["W A S D   /   鼠标","行走   /   转动视角"],["V   /   滚轮","看向目标   /   切换附近物件"],["E   /   G","交谈或动手   /   请大爷搭手"],["1 2 3 4   /   空格","选择回答   /   继续对白"],["Tab","查看挎包或换个说法"],["Esc","返回或管理进度"]]
	for i in lines.size():
		paper.words(help,lines[i][0],Vector2(44,94+i*49),Vector2(183,43),20,Paper.RED)
		paper.words(help,lines[i][1],Vector2(239,94+i*49),Vector2(334,43),20,Paper.INK)
	paper.button(help,"返回首页",Vector2(175,409),Vector2(240,54),_back,true,21)
	help.hide()

func _guide() -> void:
	menu.hide()
	curtain.show()
	help.show()
	runner.hide()
	status.hide()

func _back() -> void:
	help.hide()
	curtain.hide()
	menu.show()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo): return
	get_viewport().set_input_as_handled()
	if loading: return
	if help.visible:
		if event.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE]: _back()
		return
	match event.keycode:
		KEY_UP, KEY_W: _select(selection-1)
		KEY_DOWN, KEY_S, KEY_TAB: _select(selection+1)
		KEY_ENTER, KEY_SPACE: buttons[selection].pressed.emit()

func _begin() -> void:
	if loading: return
	loading = true
	elapsed = 0.0
	runner.elapsed = 0.0
	menu.hide()
	curtain.show()
	runner.show()
	status.show()
	if ResourceLoader.load_threaded_request(WORLD) != OK: _fail()

func _fail() -> void:
	loading = false
	_back()
	error.text = "村庄加载失败，请重试或检查游戏文件。"

func _process(delta: float) -> void:
	if not loading: return
	elapsed += delta
	var state := ResourceLoader.load_threaded_get_status(WORLD)
	if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS or elapsed < transition_seconds: return
	if state != ResourceLoader.THREAD_LOAD_LOADED:
		_fail()
		return
	var packed := ResourceLoader.load_threaded_get(WORLD) as PackedScene
	if not packed:
		_fail()
		return
	var world = packed.instantiate()
	world.session = session
	world._mouse_grab = capture_mouse
	set_process(false)
	set_process_input(false)
	get_tree().root.add_child(world)
	if get_tree().current_scene == self: get_tree().current_scene = world
	entered.emit(world)
	queue_free()
