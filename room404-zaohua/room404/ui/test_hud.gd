extends SceneTree

## Device-independent input replay. The profile is intentionally memory-only.
const Game := preload("res://room404/rules/game.gd")
const Hud := preload("res://room404/ui/hud.gd")
var game := Game.new()
var hud := Hud.new()
var options := {"mobile":false,"low":false,"music":.72,"sound":.83,"voice":.85,"sensitivity":.50}
var actions: Array[String] = []
var cues: Array[String] = []
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.content_scale_size = Vector2i(1920,1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	game.load_profile("")
	root.add_child(hud)
	hud.action.connect(_choice)
	hud.cue.connect(func(id: String): cues.append(id))
	hud.setting.connect(func(id: String, v: float): options[id] = v)
	await process_frame
	hud.sync(game,options)
	await process_frame
	_expect(root.gui_get_focus_owner()==_control("start"),"入住按钮初始焦点")
	_click("replay")
	_expect(actions==["replay"],"重看交房入口独立于办理入住")
	_click("settings")
	await process_frame
	var knob := _control("music")
	if knob:
		var point := knob.get_global_transform_with_canvas()*(knob.size*Vector2(.22,.50))
		_mouse(point,true)
		_mouse(point,false)
		_expect(options.music<.4,"音乐滑杆更新")
	_check_voice_slider(false)
	_click("back")
	await process_frame
	_press_key(KEY_ENTER)
	await process_frame
	_expect(game.panel=="play" and not hud.blocked(),"回车办理入住")
	hud.toggle_rules()
	_expect(hud.rules_open() and not hud.blocked(),"桌面守则不暂停")
	hud.close_overlay()
	hud.open_calendar()
	_expect(hud.blocked() and not hud.paused(),"翻黄历冻结视角、保留局部计时")
	_click("flip")
	_expect(cues==["flip"],"翻页开始时只响一次纸声")
	_click("back")
	game.has_item = true
	hud.sync(game,options)
	hud.sync(game,options)
	_expect(cues==["flip","item"],"接烟动画和提示音不随同步重放")
	hud.toggle_pause()
	_expect(hud.paused(),"暂停")
	_click("settings")
	_click("toggle_mobile")
	_expect(options.mobile,"开启触控")
	await process_frame
	_check_voice_slider(true)
	_click("back")
	_click("back")
	await process_frame
	_expect(not hud.blocked(),"返回现场")
	_finger("fire",3,true)
	_finger("jump",5,true)
	_finger("jump",5,false)
	_finger("fire",3,false)
	_expect(actions.slice(-3)==["fire","jump","fire_up"],"多点开火、跳跃与释放")
	_finger("rules",2,true)
	_expect(hud.blocked() and not hud.paused(),"触控守则冻结视角、保留局部计时")
	await process_frame
	var paper: ScrollContainer = hud.find_children("*","ScrollContainer",true,false).back()
	var touch := InputEventScreenTouch.new()
	touch.index = 4
	touch.pressed = true
	touch.position = paper.get_global_transform_with_canvas()*(paper.size*.5)
	root.push_input(touch,true)
	var drag := InputEventScreenDrag.new()
	drag.index = touch.index
	drag.position = touch.position-Vector2(0,180)
	drag.relative = drag.position-touch.position
	root.push_input(drag,true)
	touch.position = drag.position
	touch.pressed = false
	root.push_input(touch,true)
	_expect(paper.scroll_vertical>0,"触屏原生滑动守则")
	hud.close_overlay()
	game.shoot("stool")
	hud.sync(game,options)
	await process_frame
	_expect(game.panel=="fail","违约收据")
	_click("photos")
	await process_frame
	_click("photo_0")
	_expect(hud.blocked(),"手机图鉴返回收据")
	_click("retry")
	_expect(not hud.blocked(),"快速续租")
	await create_timer(.41).timeout
	_expect(cues==["flip","item"],"跳过收据应取消尚未落下的章")
	game.shoot("stool")
	hud.sync(game,options)
	await create_timer(.45).timeout
	_expect(cues.slice(-2)==["paper","stamp"],"收据落桌后盖章")
	_click("retry")
	game.night = 7
	game.boss = 3
	hud.sync(game,options)
	hud.update_frame(9,"","")
	_finger("fire",9,true)
	game.hits = 9
	hud.sync(game,options)
	_finger("fire",9,false)
	_expect(actions.slice(-2)==["fire","fire_up"],"刷新命中数不丢触点")
	_finger("fire",8,true)
	root.focus_exited.emit()
	_expect(actions.back()=="fire_up","失焦释放开火键")
	hud.queue_free()
	await process_frame
	if not errors:
		print("ROOM404 HUD PASS | focus, sliders, voice, paper, pause, touch, receipts, held actions")
	quit(1 if errors else 0)


func _check_voice_slider(touch: bool) -> void:
	var voice := _control("voice") as HSlider
	if not voice:
		return
	_expect(voice.accessibility_name=="角色音量","角色音量滑杆名称")
	_expect(voice.size.y>=96 and voice.size.x>=96,"角色音量触控热区")
	_expect(is_equal_approx(voice.value,options.voice*100),"设置切换后保留角色音量")
	var hit := Rect2(voice.position,voice.size)
	for id in ["music","sound","sensitivity","back"]:
		var other := _control(id)
		if other:
			_expect(not hit.intersects(Rect2(other.position,other.size)),"角色音量不挡住 "+id)
	var previous := options.duplicate()
	var point := voice.get_global_transform_with_canvas()*(voice.size*Vector2(.96 if touch else .01,.5))
	_mouse(point,true)
	_mouse(point,false)
	_expect(options.voice>.95 if touch else is_zero_approx(options.voice),"独立调高或静音角色")
	for id in ["music","sound","sensitivity"]:
		_expect(options[id]==previous[id],"调角色音量不改变 "+id)


func _choice(id: String) -> void:
	actions.append(id)
	match id:
		"start": game.start()
		"retry": game.retry()
		"toggle_mobile": options.mobile = not options.mobile
		_: return
	hud.sync(game,options)


func _control(id: String) -> Control:
	for n in hud.find_children(id,"Control",true,false):
		if n.is_visible_in_tree():
			return n
	_expect(false,"缺少界面元素 "+id)
	return null


func _press_key(key: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.pressed = pressed
		e.keycode = key
		root.push_input(e,true)


func _click(id: String) -> void:
	var n := _control(id)
	if not n:
		return
	var point := n.get_global_transform_with_canvas()*(n.size*.5)
	_mouse(point,true)
	_mouse(point,false)


func _mouse(point: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = point
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	root.push_input(e,true)


func _finger(id: String, index: int, down: bool) -> void:
	var n := _control(id)
	if not n:
		return
	var e := InputEventScreenTouch.new()
	e.position = n.get_global_transform_with_canvas()*(n.size*.5)
	e.index = index
	e.pressed = down
	if down:
		_expect(hud.touch_hit(e.position) and n.size.x>=96 and n.size.y>=96,id+" 热区")
	root.push_input(e,true)


func _expect(valid: bool, message: String) -> void:
	if not valid:
		errors += 1
		push_error(message)
