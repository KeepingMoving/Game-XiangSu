extends Control
## 首页不写存档。只有完整的村庄场景接手后才能开始新的游玩。
signal entered(world: Node)
const Paper := preload("../ui/paper.gd")
const WORLD := "res://wu_village/world/world_root.tscn"
const BANQUET := "res://wu_village/banquet/banquet.tscn"
const LIFE := "res://wu_village/life/life.tscn"
var destination := LIFE
var life_dir := "user://wu_village_v7"
const TICKET := Vector2(320, 68)
const FIRST := Vector2(6, 211)
const PITCH := 72
const TYPE_INSET := 54
@export var title_font: Font
@export_range(0.0, 3.0) var transition_seconds := 1.2
@onready var menu: Control = $Menu
@onready var curtain: ColorRect = $Curtain
var session = preload("../morning/session.gd").new()
var capture_mouse := true
var help: Panel
var loading := false
var _village_reader: Thread
var paper := Paper.new()
var buttons: Array[Button] = []
var selection := 0
var elapsed := 0.0
var status: Label
var runner: Control
var error: Label
var _slip: Panel
var _ink: Control
var _slide: Tween
var _rules: Array[Control] = []


func _ready() -> void:
	get_window().title = "欢迎来到吴家村 · 老槐庄的五天"
	add_child(paper)
	_build_title()
	_build_menu()
	_build_guide()
	_build_loading()
	menu.modulate.a = 0.0
	create_tween().tween_property(menu, "modulate:a", 1.0, 0.28)


func _tracked(spacing: int) -> FontVariation:
	var face := FontVariation.new()
	face.base_font = Paper.FONT
	face.spacing_glyph = spacing
	return face


func _build_title() -> void:
	var welcome := paper.words(menu, "欢迎来到", Vector2(9, 0), Vector2(172, 42), 22, Paper.LIGHT)
	welcome.add_theme_font_override("font", _tracked(10))
	paper.rule(menu, Vector2(154, 21), Vector2(136, 1), Color(Paper.PAPER, 0.82))
	paper.rule(menu, Vector2(286, 19), Vector2(5, 5), Paper.PAPER)
	var title := paper.words(menu, "吴家村", Vector2(0, 25), Vector2(350, 136), 96, Paper.LIGHT)
	title.name = "Village"
	if title_font:
		title.add_theme_font_override("font", title_font)
	else:
		title.add_theme_constant_override("outline_size", 3)
		title.add_theme_color_override("font_outline_color", Paper.LIGHT)
	title.add_theme_color_override("font_shadow_color", Paper.INK)
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 3)
	var stamp := paper.card(menu, Vector2(9, 166), Vector2(36, 36), Paper.RED, Paper.RED, 0)
	paper.card(stamp, Vector2(3, 3), Vector2(30, 30), Paper.RED, Paper.PAPER, 1)
	paper.words(stamp, "柒", Vector2.ZERO, stamp.size, 20, Paper.LIGHT, true)
	var chapter := paper.words(menu, "星际农家乐", Vector2(60, 160), Vector2(240, 48), 24, Paper.LIGHT)
	chapter.add_theme_font_override("font", _tracked(7))


func _build_menu() -> void:
	# Native buttons own all hit areas. A single moving paper clips the matching
	# ink text so even a half-covered letter stays legible during fast travel.
	_add_option("老槐庄", _begin.bind(LIFE))
	_add_option("操作指南", _guide)
	_add_option("第七只猫", _begin.bind(WORLD))
	_add_option("天上那桌", _begin.bind(BANQUET))
	_add_option("退出游戏", get_tree().quit)
	for i in buttons.size() - 1:
		var line := ColorRect.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.position = FIRST + Vector2(TYPE_INSET, PITCH * (i + 1) - 4)
		line.size = Vector2(132, 1)
		line.color = Color(Paper.PAPER, 0.38)
		menu.add_child(line)
		_rules.append(line)
	_slip = paper.ticket(menu, FIRST, TICKET, 217.0)
	_slip.name = "TravelTicket"
	paper.mark(_slip, "caret", Vector2(22, 24), Vector2(16, 20))
	paper.mark(_slip, "fields", Vector2(228, 12), Vector2(80, 44))
	_slip.clip_contents = true
	_ink = Control.new()
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip.add_child(_ink)
	for b: Button in buttons:
		var label := paper.words(_ink, b.text, b.position + Vector2(TYPE_INSET, 0), Vector2(156, TICKET.y), 25, Paper.INK)
		label.add_theme_font_override("font", b.get_theme_font("font"))
	_select(0)
	error = paper.words(menu, "", Vector2(0, 572), Vector2(500, 42), 17, Paper.LIGHT)


func _add_option(copy: String, action: Callable) -> void:
	var index := buttons.size()
	var b := Button.new()
	b.text = copy
	b.position = FIRST + Vector2(0, PITCH * index)
	b.size = TICKET
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", _tracked(4))
	b.add_theme_font_size_override("font_size", 25)
	var area := StyleBoxEmpty.new()
	area.content_margin_left = TYPE_INSET
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, area)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, Paper.LIGHT)
	menu.add_child(b)
	b.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseMotion and event.relative != Vector2.ZERO and index != selection:
			_select(index))
	b.button_down.connect(_select.bind(index))
	b.pressed.connect(action)
	buttons.append(b)


func _move_slip(y: float) -> void:
	_slip.position.y = roundf(y)
	_ink.position = -_slip.position


func _select(index: int) -> void:
	selection = wrapi(index, 0, buttons.size())
	for i in _rules.size():
		_rules[i].visible = selection != i and selection != i + 1
	var y := buttons[selection].position.y
	if _slide:
		_slide.kill()
	if y == _slip.position.y or not menu.visible:
		_move_slip(y)
	else:
		_slide = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_slide.tween_method(_move_slip, _slip.position.y, y, 0.12)


func _build_guide() -> void:
	help = paper.ticket(curtain, Vector2.ZERO, Vector2(626, 506))
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	paper.words(help, "操作指南", Vector2(40, 22), Vector2(360, 54), 30, Paper.INK)
	paper.mark(help, "fields", Vector2(485, 22), Vector2(96, 48))
	paper.rule(help, Vector2(40, 80), Vector2(546, 2), Paper.INK)
	var lines := [
		["WASD   /   右键拖动", "走动，转身看四周"],
		["V   /   C   /   Z", "看近处、看全院、换目标"],
		["E  短按   /   长按", "搭话、拿取   /   长按 1.2 秒拿大件"],
		["左键   /   空格", "轻放或蓄力抛出   /   跳跃或接力"],
		["F   /   X   /   R", "用签、换签、收回未交的东西"],
		["M   /   Tab   /   B", "找路、旅行本、翻晚报与工分"]
	]
	for i in lines.size():
		var y := 88 + i * 49
		paper.words(help, lines[i][0], Vector2(48, y), Vector2(192, 46), 17, Paper.RED)
		paper.words(help, lines[i][1], Vector2(243, y), Vector2(334, 46), 19, Paper.INK)
		if i < lines.size() - 1:
			paper.rule(help, Vector2(40, y + 47), Vector2(546, 1), Color(Paper.MUTED, 0.45))
	paper.rule(help, Vector2(40, 391), Vector2(546, 1), Paper.INK)
	paper.button(help, "返回首页", Vector2(211, 415), Vector2(204, 49), _back, true, 20).name = "Back"
	help.hide()


func _build_loading() -> void:
	var center := Control.new()
	curtain.add_child(center)
	center.size = Vector2(400, 168)
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	runner = preload("runner.gd").new()
	center.add_child(runner)
	status = paper.words(center, "正在前往老槐庄", Vector2(0, 112), Vector2(400, 45), 22, Paper.LIGHT, true)
	status.add_theme_font_override("font", _tracked(5))


func _guide() -> void:
	menu.hide()
	curtain.show()
	help.show()
	help.get_node("Back").grab_focus()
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

func _begin(scene_path := LIFE) -> void:
	if loading: return
	destination = scene_path
	loading = true
	elapsed = 0.0
	runner.elapsed = 0.0
	menu.hide()
	curtain.show()
	runner.show()
	status.show()
	if destination==LIFE:
		# 只在此线程读资源。程序集成、进度和节点都要留给主线程。
		_village_reader=Thread.new()
		if _village_reader.start(_read_village)!=OK: _fail()
	elif ResourceLoader.load_threaded_request(destination)!=OK:
		_fail()

static func _read_village()->Resource:
	return ResourceLoader.load(LIFE)

func preparing_village()->bool:
	return _village_reader!=null and _village_reader.is_alive()

func _finish_reader()->PackedScene:
	var packed:PackedScene
	if _village_reader and _village_reader.is_started():
		packed=_village_reader.wait_to_finish() as PackedScene
	_village_reader=null
	return packed

func _exit_tree()->void:
	# 加载时关窗也要收回工作线程；离场不实例化，不产生新存档。
	_finish_reader()

func _fail() -> void:
	loading = false
	_finish_reader()
	_back()
	error.text = "村庄加载失败，请重试或检查游戏文件。"

func _process(delta: float) -> void:
	if not loading: return
	elapsed += delta
	if elapsed<transition_seconds: return
	var packed:PackedScene
	if destination==LIFE:
		if preparing_village(): return
		packed=_finish_reader()
	else:
		var state:=ResourceLoader.load_threaded_get_status(destination)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		if state!=ResourceLoader.THREAD_LOAD_LOADED:
			_fail()
			return
		packed=ResourceLoader.load_threaded_get(destination) as PackedScene
	if not packed:
		_fail()
		return
	var world = packed.instantiate()
	if destination == LIFE: world.life_dir = life_dir
	if destination == WORLD:
		world.session = session
		world._mouse_grab = capture_mouse
	set_process(false)
	set_process_input(false)
	get_tree().root.add_child(world)
	if get_tree().current_scene == self: get_tree().current_scene = world
	entered.emit(world)
	queue_free()
