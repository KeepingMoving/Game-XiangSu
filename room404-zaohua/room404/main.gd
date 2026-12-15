extends Node3D

const Game := preload("res://room404/rules/game.gd")
const Dialogue := preload("res://room404/rules/dialogue.gd")
const Player := preload("res://room404/player.gd")
const HUD := preload("res://room404/ui/hud.gd")
const Lens := preload("res://room404/lens.gd")
const Finder := preload("res://room404/viewfinder.gd")
const Equipment := preload("res://room404/equipment.gd")
const Pad := preload("res://room404/touch_pad.gd")
const Debris := preload("res://room404/shards.gd")
const Sound := preload("res://room404/audio/soundscape.gd")
const Tour := preload("res://room404/intro/tour.gd")
const SceneCues := preload("res://room404/audio/scene_cues.gd")
const CROSSING_TIME := .40
const TERMINAL := ["win","fail","betrayal"]

@onready var room: Node3D = $Apartment
@onready var overview: Camera3D = $Overview
@onready var canvas: CanvasLayer = $Canvas
@export_range(9,20) var display_height := 12.45
@export var save_path := "user://room404.json"
@export var options_path := "user://room404_options.cfg"
var game := Game.new()
var player := Player.new()
var hud := HUD.new()
var lens := Lens.new()
var finder := Finder.new()
var hand := Equipment.new()
var pad := Pad.new()
var shards := Debris.new()
var sound := Sound.new()
var cues := SceneCues.new()
var tour: Tour
var _seen := false
var _exit_door := ""
var _exit_time := 0.
var _game_paused := false
var _sounded_boss := 0
var _closet_pending := false
var options := {"mobile":false,"low":false,"music":0.62,"sound":0.84,"voice":0.85,"sensitivity":0.50}
var focus := {"use":"","fire":"","point":Vector3.ZERO}
var _last := {}
var _pending := ""
var _attack := false
var _trigger := false
var _wait := 0.0
var _result_delay := 0.0
var _freeze := 0.0
var _caption := ""
var _span := 0.0
var _clock := 0.0
var _tick_at := 0
var _elapsed := 0.0
var _second := 0
var _locked := false
var _capture := false
var _settings := ConfigFile.new()

func _ready() -> void:
	get_window().content_scale_size = Vector2i(1920,1080)
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().title = ProjectSettings.get_setting("application/config/name")
	options.mobile = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	options.low = options.mobile
	if not save_path.is_empty() and _settings.load(options_path) == OK:
		for key in options:
			var value: Variant = _settings.get_value("options",key,options[key])
			if typeof(value)==typeof(options[key]):
				options[key] = clampf(value,0.0,1.0) if value is float else value
	game.load_profile(save_path)
	_seen = _settings.get_value("cinema","viewed",false) == true
	add_child(player)
	add_child(shards)
	add_child(sound)
	canvas.add_child(finder)
	canvas.add_child(hand)
	canvas.add_child(pad)
	canvas.add_child(lens)
	canvas.add_child(hud)
	hud.action.connect(_action)
	hud.setting.connect(_setting)
	cues.bind(sound,room)
	hud.cue.connect(cues.interface_cue)
	player.stepped.connect(_foot)
	player.reached_platform.connect(_landed)
	player.fell.connect(game.fell)
	get_window().focus_exited.connect(_focus_lost)
	_sync()
	_frame_camera()
	print("ROOM404 READY")
	if OS.has_feature("web"):
		# A constructed menu is playable after the first frame is on screen.
		await RenderingServer.frame_post_draw
		var platform := get_node("/root/Zaohua")
		platform.game_loaded()

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and is_node_ready():
		# The platform owns tree pause and master mute. Cancel any held input
		# that would otherwise resume after its release occurred outside the game.
		_release()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if tour:
			tour.set_paused(not tour.paused)
		else:
			hud.toggle_pause()

func _focus_lost() -> void:
	_release()
	if tour:
		tour.set_paused(true)
		return
	if game.panel in ["play","hiding","peek"] and not hud.paused():
		if hud.blocked() or hud.rules_open():
			hud.close_overlay()
		hud.toggle_pause()
		_mouse()

func _foot(kind: String) -> void:
	sound.cue(kind,-5.5)

func _landed() -> void:
	if 15 not in game.resolved:
		game.jumped()
		_say("脚下总算有个落点了。看看今晚走哪扇门。")
		_sync()

func _setting(key: String, value: float) -> void:
	options[key] = clampf(value,0,1)
	_save_options(key)
	sound.update_mix(game,options)

func _save_options(key: String) -> void:
	if save_path.is_empty():
		return
	_settings.set_value("options",key,options[key])
	if _settings.save(options_path) != OK:
		push_warning("404 室设置未保存")

func _begin_tour(review: bool) -> void:
	_release()
	cues.reset()
	hud.hide()
	tour = Tour.new()
	add_child(tour)
	tour.finished.connect(_finish_tour,CONNECT_ONE_SHOT)
	tour.begin(self,review)

func _finish_tour(review: bool) -> void:
	tour = null
	_release()
	if not review:
		_seen = true
		if not save_path.is_empty():
			_settings.set_value("cinema","viewed",true)
			if _settings.save(options_path)!=OK:
				push_warning("无法保存交房录像的观看记录")
		game.start()
	_sync()

func crossing() -> bool:
	return not _exit_door.is_empty()

func _action(id: String) -> void:
	if _result_delay > 0 or tour or (crossing() and id!="menu"):
		return
	match id:
		"replay":
			if game.panel=="menu":
				_begin_tour(true)
			return
		"interact": _pending = "act"
		"fire":
			_attack = true
			_trigger = true
		"fire_up": _attack = false
		"jump": player.jump()
		"quit": get_tree().quit()
		"start","menu","retry":
			if id=="start" and not _seen and game.panel=="menu":
				_begin_tour(false)
				return
			_exit_door = ""
			cues.reset()
			sound.cue("door")
			match id:
				"start": game.start()
				"menu": game.menu()
				"retry": game.retry()
			_sync()
		"toggle_mobile","toggle_low":
			var key := id.trim_prefix("toggle_")
			options[key] = not options[key]
			_save_options(key)
			sound.cue("click")
			_sync()
		"click":
			sound.cue("paper",-5)
	_mouse()

func _input(event: InputEvent) -> void:
	if not is_node_ready() or _result_delay > 0:
		return
	if tour:
		tour.handle(event)
		get_viewport().set_input_as_handled()
		return
	if crossing() and not hud.paused():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_attack = false
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if game.panel=="peek" and not hud.blocked():
					_pending = "act"
				else:
					hud.toggle_pause()
				_mouse()
				get_viewport().set_input_as_handled()
			KEY_TAB:
				if game.panel=="play" and (not hud.blocked() or hud.rules_open()):
					hud.toggle_rules()
					sound.cue("paper")
					get_viewport().set_input_as_handled()
			KEY_E:
				if game.panel=="play" and hud.blocked() and not hud.paused():
					hud.close_overlay()
				elif not hud.blocked():
					_pending = "act"
			KEY_SPACE:
				if game.panel=="play" and not hud.blocked():
					player.jump()
	if game.panel=="peek" and not hud.blocked():
		if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
			_pending = "act"
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if tour or crossing() or game.panel != "play" or hud.blocked() or _result_delay > 0:
		return
	if options.mobile:
		pad.accept(event,player)
	else:
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			player.look(event.screen_relative, 0.0021 * _sensitivity())
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				hud.toggle_rules()
				sound.cue("paper")
			elif event.button_index == MOUSE_BUTTON_LEFT:
				if OS.has_feature("web") and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
					return
				_action("fire")

func _sensitivity() -> float:
	return 0.32 + 1.48 * float(options.sensitivity)

func _release() -> void:
	_attack = false
	_trigger = false
	_pending = ""
	player.clear_input()
	pad.reset()

func _mouse() -> void:
	var locked := hud.blocked() or game.panel != "play"
	if locked and not _locked:
		_release()
	_locked = locked
	var capture: bool = not _locked and not options.mobile
	if _capture != capture:
		_capture = capture
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE

func _say(message: String, duration := 3.25) -> void:
	_caption = message
	_span = duration

func _sync() -> void:
	game.mobile = options.mobile
	var previous: String = _last.get("panel","")
	var new_night: bool = game.panel=="play" and (game.night!=_last.get("night",0) or previous in ["menu","win","fail","betrayal"])
	var show_box: bool = game.panel in ["menu","win"]
	if game.panel != previous or new_night:
		_release()
		_closet_pending = game.panel=="hiding"
		_elapsed = 0
		_span = 0
		if game.panel=="menu" or new_night:
			shards.reset()
		if new_night:
			player.spawn(15 in game.events)
			focus = {"use":"","fire":"","point":Vector3.ZERO}
			shards.reverse = player.inverted
			lens.fade = 1
			_entrance()
		if game.panel=="hiding":
			cues.quiet()
			sound.cue("cabinet")
		if previous=="hiding":
			sound.cue("cabinet")
			player.position = Vector3(-2.31,0.01,2.68)
		if game.panel in TERMINAL:
			cues.settle(game.panel=="win")
			_result_delay = 0.64 if game.panel=="fail" else 1.7
			if game.panel=="betrayal":
				_say("全体室友联名举报。王大妈说，你们还挺团结。")
			if game.panel=="win":
				sound.cue("sparkle")
				lens.flash = 1
	if game.boss!=_last.get("boss",0) and game.boss:
		match game.boss:
			1:
				if player.position.z>1.74:
					player.position.z = 1.74
				player.bump(.064)
				_say("王大妈   "+Dialogue.words("bill"),3.65)
			2: _say("床底老哥   "+Dialogue.words("hide_it"),3.65)
			3:
				_say("核桃大爷   "+Dialogue.words("now")+"   按住清障")
				lens.flash = 1.0
	_second = ceili(game.timer)
	if game.feedback:
		_say(game.feedback,4.1)
	_last = {"panel":game.panel, "night":game.night, "events":game.events.duplicate(),
		"resolved":game.resolved.duplicate(),"power":game.power,"incense":game.incense,"knocks":game.knocks,
		"boss":game.boss,"hits":game.hits,"mobile":game.mobile,"low":options.low}
	room.sync(_last)
	if new_night:
		cues.enter(game.events)
		if game.night==1:
			cues.line(.47,"welcome")
	if game.boss!=_sounded_boss:
		cues.boss_step(game.boss)
		_sounded_boss = game.boss
	room.set_diorama(show_box)
	if show_box:
		overview.make_current()
	else:
		player.camera.make_current()
	hand.visible = game.panel=="play"
	finder.visible = hand.visible
	hand.configure(options.mobile,game.power,game.boss==3)
	pad.visible = game.mobile and game.panel=="play"
	lens.panel = game.panel
	lens.touch = game.mobile
	lens.visitor = 12 in game.events
	sound.update_mix(game,options)
	hud.visible = _result_delay<=0.0
	if hud.visible:
		hud.sync(game,options)
	_mouse()

func _entrance() -> void:
	if game.night==1:
		_say("王大妈   "+Dialogue.words("welcome"),4.65)
	elif game.night==4:
		_say("门上多了一张物业声明。翻开守则，仔细看看印章。",4)
	elif game.night==6:
		_say("今夜有两处异样。别漏了第二处。")
	elif not game.notice.is_empty():
		_say("物业又贴了新通知，看看守则上的印章。")
	if 15 in game.events:
		_say("楼下把承重墙敲了！先跳上悬空的桌凳。",4)

func _interact() -> void:
	var tag: String = "green" if game.panel=="peek" else focus.use
	if tag.is_empty():
		return
	if tag=="table":
		if game.timer>0:
			_say("先处理警报，老黄历一会儿再看。")
			return
		sound.cue("paper")
		hud.open_calendar()
		_mouse()
		return
	if tag in ["green","red"] and 15 in game.events and 15 not in game.resolved:
		_say("还没踩上浮台，跳上倒悬的桌子或红凳。")
		return
	var prior_night := game.night
	var was_peeking := game.panel=="peek"
	game.act(tag)
	if game.night!=prior_night:
		_release()
		_exit_door = tag
		_exit_time = 0.
		cues.reset()
		sound.cue("door")
		return
	cues.use(tag,game,was_peeking)
	if tag in ["tv","mirror"] and game.feedback:
		room.acknowledge(tag)
	_sync()

func _fire() -> void:
	var tag: String = focus.fire
	hand.fire()
	sound.cue("pulse",-5)
	player.bump(0.025)
	_wait = 0.115 if game.boss==3 else 0.32
	if tag.is_empty() or tag in ["wall","roof"] or (tag=="floor" and 15 not in game.events):
		return
	var before := game.resolved.size()
	game.shoot(tag)
	var destroyed := game.resolved.size()>before or game.panel=="fail" and game.failure==0
	if tag=="bed" and game.resolved.size()>before and 8 in game.resolved:
		cues.line(.24,"debt")
	if destroyed or game.panel=="win" or tag=="contract":
		finder.hit()
		var count := 28 if options.low else 60
		if tag=="contract":
			count = (100 if options.low else 240) if game.panel=="win" else 7
		if destroyed or game.panel=="win":
			# The forged bill has its own model. Only the second hit breaks the bed.
			if tag!="bed" or game.panel=="fail":
				room.destroy(tag)
			_freeze = 0.03
			sound.cue("shatter" if tag=="mirror" else "fragments")
			if game.panel=="win":
				sound.cue("tear")
				# Stay with the flying paper for a beat before revealing the room.
				shards.burst(focus.point,count,Color("fac875"))
				_release()
				_freeze = 0.40
				return
		var color := Color("ce2c19") if tag.begins_with("stool") else Color("ffc962")
		shards.burst(focus.point,count,color)
	_sync()

func _physics_process(dt: float) -> void:
	if tour:
		return
	_mouse()
	if _game_paused!=hud.paused():
		_game_paused = hud.paused()
		sound.pause_effects(_game_paused)
		room.set_process(not _game_paused)
		lens.set_process(not _game_paused)
		shards.set_physics_process(not _game_paused)
	if _game_paused:
		return
	if _closet_pending and game.panel=="hiding" and game.timer<=Game.HOLD_BREATH-.27:
		_closet_pending = false
		player.position = Vector3(-2.79,.01,2.68)
		player.yaw = -1.3
		player.pitch = 0.0
		player.look(Vector2.ZERO,0)
		sound.cue("latch",-5)
	cues.advance(dt)
	if crossing():
		_exit_time += dt
		var portion := minf(_exit_time/CROSSING_TIME,1.)
		room.open_exit(_exit_door,portion)
		lens.fade = smoothstep(.39,.96,portion)
		if portion>=1.:
			_exit_door = ""
			_sync()
		return
	if game.panel=="win" and _last.panel!="win":
		_freeze -= dt
		if _freeze<=0:
			_sync()
		return
	if _result_delay>0 or hud.paused() or game.panel in TERMINAL or game.panel=="menu":
		return
	if _freeze>0:
		_freeze -= dt
		return
	_wait = maxf(0,_wait-dt)
	game.tick(dt)
	if game.panel!=_last.panel:
		_sync()
		return
	if _second != ceili(game.timer):
		_second = ceili(game.timer)
		if _second>0:
			sound.cue("breath" if game.panel=="hiding" else "alarm",-6)
	if hud.blocked():
		return
	if game.panel=="play":
		player.advance(dt,_sensitivity())
		if game.panel!=_last.panel:
			_sync()
			return
		focus = player.focus(room.targets,game)
	if _pending=="act":
		_pending = ""
		_interact()
	elif game.panel=="play" and _wait<=0 and (_trigger or (_attack and game.boss==3)):
		_trigger = false
		_fire()

func _frame_camera() -> void:
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var angle := 0.71 + 0.085*sin(_clock*.29)
	var side := Vector3(cos(angle),0,-sin(angle))
	var look_at_point := Vector3(0,1.12,0)
	var distance := display_height * maxf(1.0,1.76/aspect)
	if game.panel=="win":
		distance *= 1.0 - 0.30 * pow(maxf(0,1.0-_elapsed/1.7),3)
	look_at_point -= side * distance * aspect * (.151 if game.panel!="win" else .166)
	overview.size = distance
	overview.position = look_at_point + Vector3(sin(angle),0.79,cos(angle))*15
	overview.look_at(look_at_point)

func _process(dt: float) -> void:
	room.set_speech(sound.speech.actor,sound.speech.openness())
	if tour:
		return
	_clock += dt
	if not hud.paused():
		_elapsed += dt
		_span -= dt
	if _result_delay>0:
		_result_delay -= dt
		if _result_delay<=0:
			hud.visible = true
			hud.sync(game,options)
			if game.panel=="win":
				sound.cue("coin")
			_mouse()
	if overview.current:
		_frame_camera()
	if hand.visible:
		hand.animate(dt,player.moving,hud.rules_open())
		finder.guide(game,player.camera,room.targets,focus.use,dt)
		if not hud.paused() and game.timer<=0 and floori(_clock)!=_tick_at:
			_tick_at = floori(_clock)
			sound.cue("clock",-14,room.CLOCK_POSITION)
			if _tick_at%7==0 and ((12 in game.events and 12 not in game.resolved) or (2 in game.events and 2 not in game.resolved)):
				sound.cue("knock",-1,Vector3(0,1.55,3.81))
	lens.timer = game.timer
	if hud.visible and not crossing():
		hud.update_frame(game.timer,game.prompt(focus.use),_caption if _span>0 else "")
