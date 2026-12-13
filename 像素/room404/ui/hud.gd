extends Control

signal action(id: String)
signal cue(id: String)
signal setting(id: String, value: float)

const Print := preload("res://room404/ui/print_shop.gd")
const Leasing := preload("res://room404/ui/leasing.gd")
const Field := preload("res://room404/ui/field.gd")
const Archive := preload("res://room404/ui/archive.gd")

var _p := Print.new(_choose)
var _leasing := Leasing.new(_p)
var _field: Field
var _archive: Archive
var _stage: Control
var _game: Variant
var _panel := ""
var _overlay := ""
var _night := 0
var _touch := false
var _options: Dictionary
var _portrait := false
var _contacts := {}
var _scroll: ScrollContainer
var _swipe := -1
var _start_point := Vector2.ZERO
var _scroll_origin := 0
var _dragging := false
var _selected := -1
var _grid := false
var _flip := false
var _last_chart: Array = []
var _carrying := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_render)
	get_window().focus_exited.connect(_release_contacts)


func sync(game: Variant, settings: Dictionary) -> void:
	_game = game
	_options = settings
	_touch = settings.mobile
	var changed: bool = _panel!=game.panel or _night!=game.night
	var acquired: bool = not _carrying and game.has_item and game.panel=="play"
	_carrying = game.has_item
	if changed:
		_release_contacts()
		_panel = game.panel
		_night = game.night
		_overlay = ""
		_grid = false
		_selected = game.failure if _panel in ["fail","betrayal"] else -1
		_flip = false
	var chart: Array = [_panel,_night,_touch,settings.low,game.friends.size(),game.unlocked.size(),
			game.boss,game.has_item,game.resolved.size(),game.power,game.notice.get("text","")]
	if chart!=_last_chart:
		_last_chart = chart
		_render(changed,acquired)
	elif _field:
		_field.update_progress(game)


func update_frame(timer: float, prompt: String, toast: String) -> void:
	if _field:
		_field.update(timer,prompt,toast)


func toggle_rules() -> void:
	if _panel!="play" or _overlay not in ["","rules"]:
		return
	_overlay = "" if _overlay=="rules" else "rules"
	_release_contacts()
	_render()


func toggle_pause() -> void:
	if _overlay!="":
		close_overlay()
	elif _panel in ["play","hiding","peek"]:
		_overlay = "pause"
		_release_contacts()
		_render()


func open_calendar() -> void:
	if _panel=="play" and _night<=6:
		_overlay = "calendar"
		_flip = false
		_release_contacts()
		_render()


func close_overlay() -> void:
	if _overlay=="album" and _compact() and not _grid:
		_grid = true
	else:
		_overlay = "pause" if _overlay=="settings" and _panel!="menu" else ""
	_render()


func paused() -> bool:
	return _portrait or _overlay in ["pause","settings"]


func blocked() -> bool:
	return _portrait or _panel not in ["play","hiding","peek"] or (_overlay!="" and (_overlay!="rules" or _touch))


func rules_open() -> bool:
	return _overlay=="rules"


func touch_hit(point: Vector2) -> bool:
	return _field!=null and not _field.hit_test(point).is_empty()


func _compact() -> bool:
	return _touch or size.x<1.45*size.y or get_window().size.x<1000


func _choose(id: String) -> void:
	match id:
		"rules":
			toggle_rules()
			action.emit("click")
			return
		"pause":
			toggle_pause()
			action.emit("click")
			return
		"back":
			close_overlay()
			action.emit("click")
			return
		"settings":
			_overlay = "settings"
		"album":
			_overlay = "album"
			_selected = _game.unlocked[0] if not _game.unlocked.is_empty() else -1
			_grid = true
		"flip":
			_flip = not _flip
			_leasing.turn(_flip)
			cue.emit("flip")
			return
		"bill":
			_grid = false
			_selected = _game.failure
		"photos":
			_grid = true
		_:
			if id.begins_with("photo_"):
				_selected = int(id.trim_prefix("photo_"))
				_grid = false
			else:
				action.emit(id)
				return
	_render()
	action.emit("click")


func _cue_if_visible(id: String, source: Control) -> void:
	if is_instance_valid(source) and source==_stage and source.is_visible_in_tree():
		cue.emit(id)


func _render(changed := false, acquired := false) -> void:
	if not is_node_ready() or _game==null or size.x<1 or size.y<1:
		return
	_field = null
	_archive = null
	_scroll = null
	_swipe = -1
	if _stage:
		_stage.hide()
		_stage.queue_free()
	var rect := _safe_rect()
	var k := minf(rect.size.x/1920.0,rect.size.y/1080.0)
	_stage = _p.layer(self,Rect2(rect.position,rect.size/k))
	_stage.name = "Page"
	_stage.pivot_offset = Vector2.ZERO
	_stage.scale = Vector2.ONE*k
	_portrait = size.x<size.y
	if _portrait:
		_release_contacts()
		_p.flat(_stage,Rect2(Vector2.ZERO,_stage.size),_p.DARK)
		_p.centered(_stage,Rect2(0,_stage.size.y*.5-125,1920,250),"请旋转手机至横屏入住 404 室",108,_p.MILK)
		return
	var view := _overlay if _overlay else _panel
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP if blocked() else Control.MOUSE_FILTER_IGNORE
	if view in ["pause","settings","calendar"]:
		_p.flat(_stage,Rect2(Vector2.ZERO,_stage.size),Color("100b06a6"))
	match view:
		"menu":
			_leasing.cover(_stage,_game.unlocked.size(),not OS.has_feature("web") and not _touch,changed)
		"play","hiding","rules":
			_field = Field.new(_p)
			_field.compose(_stage,_game,_touch,rules_open(),acquired)
			if acquired:
				_cue_if_visible("item",_stage)
			for key in _contacts.values():
				_field.highlight(key,true)
		"pause":
			_leasing.pause(_stage)
		"settings":
			_leasing.settings(_stage,_options,setting.emit)
		"calendar":
			_leasing.calendar(_stage,_night,_game.diary(),_flip)
		"fail","betrayal","album":
			_archive = Archive.new(_p)
			var impact := _cue_if_visible.bind(_stage) if changed else Callable()
			_archive.open(_stage,_game,_compact(),_grid,_selected,impact)
		"win":
			_win()
	if _touch and view in ["album","fail","betrayal","rules"]:
		var lists := _stage.find_children("*","ScrollContainer",true,false)
		if not lists.is_empty():
			_scroll = lists.front()


func _safe_rect() -> Rect2:
	var box := Rect2(Vector2.ZERO,size)
	if not _touch:
		return box
	var display := DisplayServer.get_display_safe_area()
	var win := get_window()
	if not display.has_area() or not win.size.x or not win.size.y:
		return box
	var fit := get_global_transform_with_canvas().affine_inverse()*get_viewport().get_stretch_transform().affine_inverse()
	var clipped := box.intersection(Rect2(fit*Vector2(display.position-win.position),fit.basis_xform(Vector2(display.size))))
	if clipped.size.x<box.size.x*.75 or clipped.size.y<box.size.y*.75:
		return box
	return clipped


func _win() -> void:
	var w := _stage.size.x
	var h := _stage.size.y
	_p.wash(_stage,Rect2(0,0,w,h),[Color("150e06f2"),Color("241209c3"),Color("10070200")],[0,.24,.5])
	var sheet := _p.clipboard(_stage,Rect2(w*.052,(h-674)*.5,593,672),-3)
	_p.centered(sheet,Rect2(0,48,593,66),"幸 福 小 区   /   试 睡 结 算",32,_p.GREEN,1)
	_p.centered(sheet,Rect2(0,111,593,103),"永久荣誉楼长",69,_p.OXIDE,2)
	_p.flat(sheet,Rect2(52,224,490,4),_p.OXIDE)
	_p.text(sheet,Rect2(59,241,498,69),"押金和奖金            + ¥1,300",33)
	_p.text(sheet,Rect2(59,318,498,65),"卡顿姐的月费              − ¥15",33)
	_p.flat(sheet,Rect2(52,397,490,3),_p.INK)
	_p.centered(sheet,Rect2(0,410,593,117),"净赚  ¥1,285",64,_p.GREEN,2)
	_p.button(sheet,Rect2(61,543,472,100),"menu","返回主菜单",_p.DARK,36,"",true).grab_focus()


func _release_contacts() -> void:
	_swipe = -1
	var held := _contacts.values()
	_contacts.clear()
	if _field:
		for id in held:
			_field.highlight(id,false)
	if "fire" in held:
		action.emit("fire_up")


# Some browser builds expose raw touches but no emulated scroll motion.
# Take ownership inside the list only, preserving action fingers and camera drags.
func _swipe_list(event: InputEvent) -> bool:
	if not _scroll:
		return false
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION and _swipe!=-1:
		return true
	if event is InputEventScreenTouch:
		var point: Vector2 = _scroll.get_global_transform_with_canvas().affine_inverse()*event.position
		if event.pressed and _swipe==-1 and Rect2(Vector2.ZERO,_scroll.size).has_point(point):
			_swipe = event.index
			_start_point = point
			_scroll_origin = _scroll.scroll_vertical
			_dragging = false
			return true
		if not event.pressed and event.index==_swipe:
			_swipe = -1
			if not event.canceled and not _dragging and point.distance_to(_start_point)<22:
				for button: Button in _scroll.find_children("photo_*","Button",true,false):
					var local: Vector2 = button.get_global_transform_with_canvas().affine_inverse()*event.position
					if Rect2(Vector2.ZERO,button.size).has_point(local):
						_choose(button.name)
						break
			return true
	if event is InputEventScreenDrag and event.index==_swipe:
		var point: Vector2 = _scroll.get_global_transform_with_canvas().affine_inverse()*event.position
		var delta := _start_point.y-point.y
		if absf(delta)>12 or _dragging:
			_dragging = true
			_scroll.scroll_vertical = _scroll_origin+roundi(delta)
		return true
	return false


func _input(event: InputEvent) -> void:
	if not _touch or not is_visible_in_tree():
		return
	if _swipe_list(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag and _contacts.has(event.index):
		get_viewport().set_input_as_handled()
		return
	var point: Vector2
	var pointer: int
	var down: bool
	if event is InputEventScreenTouch:
		point = event.position
		pointer = event.index
		down = event.pressed and not event.canceled
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:
		point = event.position
		pointer = -1
		down = event.pressed
	else:
		return
	if down and _field and not blocked():
		var id := _field.hit_test(point)
		if id:
			get_viewport().set_input_as_handled()
			_contacts[pointer] = id
			_field.highlight(id,true)
			_choose(id)
	elif not down and _contacts.has(pointer):
		var id: String = _contacts[pointer]
		_contacts.erase(pointer)
		get_viewport().set_input_as_handled()
		if id not in _contacts.values():
			if _field:
				_field.highlight(id,false)
			if id=="fire":
				action.emit("fire_up")
