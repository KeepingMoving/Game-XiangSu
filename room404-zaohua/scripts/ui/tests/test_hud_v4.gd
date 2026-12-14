extends SceneTree
## Standalone UI contract smoke test. Does not modify the player's profile.
const Hud := preload("res://scripts/ui/hud.gd")
var _hud := Hud.new()
var _actions: Array[String] = []
var _failures := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _data(name:String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+name+".json"))

func _check(ok:bool,detail:String) -> void:
	if not ok:
		push_error(detail)
		_failures+=1

func _exercise() -> void:
	root.content_scale_size=Vector2i(1920,1080)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	await process_frame
	root.add_child(_hud)
	_hud.action.connect(func(id:String) -> void: _actions.append(id))
	var book:Dictionary = _data("rules_system")
	var s:Dictionary={
		"cal_under":false,"corrupt_ids":[1,5],"neighbor_note":"","hide_time":0.,"ghosts":{},"ghost_time":{},
		"ringing":0.,"slots":["tool","dumpling","",""],"selected":0,"grid_limit":2,"end_no":1,
		"ach_ids":[],"final_ids":[],"achievements":_data("achievements"),"finales":_data("finales"),
		"notice_text":"","news":"","hiding":false,"hand":"tool","elapsed":0.,"boss":{},"stamp_text":"",
		"done":[],"jobs":[],"job_names":{},"visitor":{},"frost":0.0,
		"panel":"menu","overlay":"","mobile":false,"night":3,"clock":"02:15",
		"options":{"music":.4,"sound":.8,"voice":1.,"mobile":false,"low":false,"sensitivity":.6},
		"checkpoint":true,"unlocked":[0,6,17],"endings":_data("endings"),"receipt":6,
		"items":{"dumpling":1},"rules":book.rules,"truths":book.truths,"truth_ids":["T02"],
		"altar_level":2,"notice":"","meter":1589,"weather":"大风","repair":false,
		"power_rule":"仅香炉通电","overload":0.,"circuits":{"light":false,"tv":true,"altar":true},
		"calendar":_data("calendar")[2].high,"flipped":true,"visit_time":8.2,
		"monitor":false,"asked":false,"speaker":"","caption":"","hint":"","objective":""
	}
	_hud.present(s,.016)
	_check(_hud._stage.find_child("start",true,false).caption=="继续第七晚","Checkpoint label missing")
	_check(_hud._stage.find_child("album",true,false).accessibility_name.ends_with("3 / 18"),"Incorrect receipt count")
	for overlay:String in ["archive","settings","pause","book","calendar","power"]:
		s.overlay=overlay
		_hud.present(s,.016)
		await process_frame
		_check(_hud._stage.mouse_filter==Control.MOUSE_FILTER_STOP,"Modal input not blocked")
	s.mobile=true
	s.options.mobile=true
	s.overlay=""
	s.panel="play"
	_hud.present(s,.016)
	for id:String in ["fire_down","jump","use"]:
		var rect:Rect2=_hud._field.buttons[id].get_global_rect()
		_check(rect.size.x>=96 and rect.size.y>=96 and _hud.touch_hit(rect.get_center()),"Invalid touch target "+id)
	var touch:=InputEventScreenTouch.new()
	touch.position=_hud._field.buttons.fire_down.get_global_rect().get_center()
	touch.index=3
	touch.pressed=true
	_hud._input(touch)
	s.overlay="book"
	_hud.present(s,.016)
	_check(_actions==["fire_down","fire_up"],"Held fire not cancelled exactly once by modal")
	s.overlay=""
	s.panel="peek"
	for visitor:Dictionary in _data("visitors"):
		s.visitor=visitor
		for fake:bool in [false,true]:
			visitor.fake=fake
			visitor.answer=visitor.lies[0] if fake else visitor.answers[0]
			visitor.id=int(visitor.id)
			s.asked=fake
			s.monitor=true
			_hud.present(s,.016)
			await process_frame
			_check(_hud._eye._pic.visible,"Monitor not visible with power")
			_check(_hud._line.text.replace("\n","")==(visitor.answer if fake else visitor.opening),"Wrong visitor line")
			s.circuits.tv=false
			_hud.present(s,.016)
			_check(_hud._monitor.disabled and not _hud._eye._pic.visible,"Monitor works without power")
			s.circuits.tv=true
	for panel:String in ["intro","sleep","morning","death","win","fail","betrayal","boss"]:
		s.panel=panel
		_hud.present(s,.016)
		await process_frame
	_hud.queue_free()
	await process_frame
	print("HUD v5 checks / failures = ",_failures)
	quit(0 if _failures==0 else 1)
