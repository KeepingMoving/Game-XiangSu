extends Node3D
## Single scene owner. Keyboard, touch and the cinematic all submit the same intents.
const Room := preload("res://scripts/apartment/room_builder.gd")
const Player := preload("res://scripts/player_controller.gd")
const Camera := preload("res://scripts/camera_director.gd")
const HUD := preload("res://scripts/ui/hud.gd")
const Pad := preload("res://room404/touch_pad.gd")
const Hand := preload("res://room404/equipment.gd")
const Debris := preload("res://scripts/voxel_shatter.gd")
const Film:=preload("res://scripts/finals/ending_stage.gd")
var film:=Film.new()
const Arena := preload("res://scenes/Corridor_BossArena.tscn")
@onready var room: Room = $Apartment
@onready var player: Player = $PlayerController
@onready var lens: Camera = $Director
@onready var hud: HUD = $Canvas/HUD
@onready var hand: Hand = $Canvas/Equipment
@onready var pad: Pad = $Canvas/Touch
@onready var fragments: Debris = $Fragments
var arena: Node3D
var aim: Dictionary = {"use":"","fire":"","mark":"","point":Vector3.ZERO}
var _holding: bool = false
var _tap: bool = false
var _wait: float = 0.0
var _is_portrait: bool = false
var _captured: bool = false
var _recover_at: int = 0
var _was_input: bool = false
var _last_loadout: Array = []
var _adjusting: float = 0.
var _old_shot: float = 0.
var _configured: bool = false
var _alarm_delay:float=-1.

func _ready() -> void:
	GlobalState.initialize()
	GlobalState.effect.connect(_effect)
	GlobalState.panel_changed.connect(_panel)
	hud.action.connect(command)
	hud.setting.connect(_settings)
	hud.feedback.connect(func(key:String)->void:AudioManager.play_fx(key))
	player.stepped.connect(_footfall)
	player.fell.connect(_recover)
	get_window().focus_exited.connect(_lost_focus)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_quality()
	player.spawn(false)
	# Godot's non-threaded Web build shares the shader compiler and mixer.
	# Pay for the first tape material and room lighting before starting audio.
	if OS.has_feature("web"):
		set_physics_process(false)
		set_process(false)
		await _prepare_first_frame()
		if not is_inside_tree():return
		set_physics_process(true)
		set_process(true)
	_configured = true
	_draw_frame(0.)
	print("404 WATCH READY 0.5.0")
	if OS.has_feature("web"):
		await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("window.dispatchEvent(new Event('room404-ready'))",true)
		Zaohua.game_loaded()

func _prepare_first_frame()->void:
	# Draw both camera paths under the loading page with an isolated copy.
	# No contract, random roll, sound, save, pointer lock or clock is started.
	var preview:=GlobalState.s.duplicate(true)
	preview.intro_shot="room"
	preview.audible=""
	preview.lips=0.
	preview.corridor_line=""
	# WebGL creates new programs when these subviewports first become
	# visible. Compile them before any timed dialogue starts. The hallway
	# preview is visual only. It never enters the real visitor state.
	var portrait:=Control.new()
	$Canvas.add_child(portrait)
	portrait.size=Vector2(1920,1080)
	# Generate the atlas in the actual door font sizes before the menu
	# unlocks audio. This isolated interview cannot send player actions.
	var still:Dictionary=preview.duplicate(true)
	still.weather="无风无雨"
	still.visit_time=DeviceAdapter.deadline()
	still.visitor=GlobalState.Door.make(still,{"id":1,"fake":false},RuleNotebook.visitors)
	var printer:=preload("res://room404/ui/print_shop.gd").new(func(_command:String)->void:pass)
	var interview:=preload("res://scripts/ui/interview.gd").new(printer)
	interview.build(portrait,still)
	_warm_camera_materials(portrait)
	preview.panel="play"
	room.present(preview,0.)
	lens.frame(preview,player.camera,room.targets,0.)
	hud.present(preview,0.)
	hand.visible=true
	hand.configure(preview.mobile,preview.circuits.light,false)
	for item:String in ["tool","thermos"]:
		hand.equip(item,1,preview.circuits.light,0.)
		hand.animate(0.,false,false)
		# UPDATE_WHEN_VISIBLE needs a drawn parent before its own first pass.
		for frame:int in 2:
			await RenderingServer.frame_post_draw
			if not is_inside_tree():return
	portrait.queue_free()
	hand.visible=false
	preview.panel="intro"
	room.present(preview,0.)
	lens.frame(preview,player.camera,room.targets,0.)
	hud.present(preview,0.)
	await RenderingServer.frame_post_draw

# Compile the remaining passes under the loader. No scene capture,
# achievement, click or sound is requested. The portrait frees them.
func _warm_camera_materials(parent:Control)->void:
	const PASSES:=[
		preload("res://scripts/ui/verdict_ink.gdshader"),
		preload("res://scripts/ui/archive_grain.gdshader"),
		preload("res://scripts/ui/cctv.gdshader")]
	for i:int in PASSES.size():
		var patch:=ColorRect.new()
		var material:=ShaderMaterial.new()
		material.shader=PASSES[i]
		patch.material=material
		patch.position=Vector2(12.+18.*i,12.)
		patch.size=Vector2(16.,16.)
		patch.mouse_filter=Control.MOUSE_FILTER_IGNORE
		parent.add_child(patch)

func _footfall(key:String)->void:
	var state:=GlobalState.s
	if key.begins_with("step") and state.panel=="play" and state.wet and state.stain and room.targets.has("stain"):
		var mark:Vector3=room.targets.stain
		if player.position.distance_squared_to(mark)<.94*.94:key="wet_step"
	AudioManager.play_fx(key,Vector3.INF,-6.)

func _layout() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	_is_portrait = size.y>size.x
	if _is_portrait and _configured: _release()

func _notification(what: int) -> void:
	if not _configured: return
	if what==NOTIFICATION_PAUSED: _release()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST: command("back")

func _exit_tree() -> void:
	_configured = false
	AudioManager.leave_game()
	get_viewport().disable_3d = false
	Engine.time_scale = 1.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _adjusting>0.: RuleNotebook.save()

func _quality() -> void:
	var low: bool = RuleNotebook.options.low
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	get_viewport().scaling_3d_scale = .73 if low else 1.
	get_viewport().positional_shadow_atlas_size = 1024 if low else 2048

func _settings(key: String, value: Variant) -> void:
	if key not in RuleNotebook.options: return
	if key in ["mobile","low","quick"]:
		if not value is bool: return
		RuleNotebook.options[key] = value
		if key!="quick":
			DeviceAdapter.select(RuleNotebook.options.mobile)
			_release()
			_quality()
	else:
		RuleNotebook.options[key] = clampf(float(value),0.,1.)
	GlobalState.sync()
	_adjusting = .35

func _recover() -> void:
	player.spawn(false)
	GlobalState.hint("脚下不稳，已回到 404 室。")

func _lost_focus() -> void:
	_release()
	var state: Dictionary = GlobalState.s
	if state.panel in ["play","boss","peek","intro","finale"] and not GlobalState.frozen():
		command("pause")

func _release() -> void:
	if GlobalState.s.has("hold"): GlobalState.labor.cancel()
	_holding = false
	_tap = false
	pad.reset()
	hud.release_contacts()
	player.clear_input()
	Engine.time_scale = 1.
	_recover_at = 0

func _control() -> bool:
	var state: Dictionary = GlobalState.s
	return not _is_portrait and state.panel in ["play","boss"] and not state.overlay

func _mouse() -> void:
	var wanted: bool = _control() and not DeviceAdapter.is_mobile
	if wanted==_captured: return
	_captured = wanted
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if wanted else Input.MOUSE_MODE_VISIBLE

func _panel(id: String) -> void:
	_release()
	# The brass lens and CCTV share their own world. The opaque door blocks
	# the entire apartment. Physics, timers and spatial sounds still run.
	get_viewport().disable_3d = id in ["peek","ending","fail","win"]
	AudioManager.scene_enter(id)
	if id in ["win","menu","fail","betrayal","finale","ending"] and is_instance_valid(arena):
		arena.queue_free()
		arena = null
	if id=="checkout":
		film.start(self,room,Film.CHECKOUT)
	elif id in ["finale","betrayal"]:
		film.start(self,room,GlobalState.s.end_no)
	elif id!="win" or GlobalState.s.end_no==5: film.stop()
	if id=="menu":
		fragments.reset()
		player.spawn(false)
	if id=="play" and GlobalState.s.night==7:
		player.yaw = PI
		player.look(Vector2.ZERO,1.)
	_mouse()

func command(id: String) -> void:
	if not _configured or _is_portrait and id!="fire_up": return
	if GlobalState.s.panel=="checkout":return
	if GlobalState.s.ending_id and id not in ["home","retry"]:return
	var state: Dictionary = GlobalState.s
	if id=="fire_up":
		_holding = false
		if not _tap: GlobalState.labor.cancel()
		return
	if id.begins_with("slot_"):
		_holding=false
		_tap=false
	if id in ["use","jump","fire_down"]:
		if not _control(): return
		if id=="use":
			GlobalState.interact(aim.use)
			GlobalState.sync()
		elif not state.hiding:
			if id=="jump": player.jump()
			else:
				_holding = true
				_tap = true
	else:
		if id=="story_menu" and state.panel=="menu":
			get_tree().change_scene_to_file("res://scenes/Story.tscn")
			return
		if id=="quit" and not OS.has_feature("web"):
			get_tree().quit()
			return
		if not state.ending_id and id in ["start","settings","archive","home","retry","resume","pause","back"]: AudioManager.play_fx("click")
		GlobalState.action(id)
		if id in ["start","restart"] and GlobalState.s.night==1:AudioManager.play_fx("rental_keys",Vector3.INF,-7.)
	if not _control() or GlobalState.s.hiding:
		_release()
	_mouse()

func _input(event: InputEvent) -> void:
	if not _configured or _is_portrait: return
	if event is InputEventKey and event.pressed and not event.echo:
		var s: Dictionary = GlobalState.s
		if s.ending_id and (s.panel!="ending" or s.elapsed<GlobalState.ACTIONS_AT):
			get_viewport().set_input_as_handled()
			return
		var id: String = ""
		match event.keycode:
			KEY_ESCAPE:
				if s.panel in ["play","boss","peek","intro","finale"] or s.overlay: id="back"
			KEY_1,KEY_2,KEY_3,KEY_4:
				if _control(): id="slot_"+str(event.keycode-KEY_1)
				elif s.panel=="peek" and not s.overlay and event.keycode!=KEY_4 and not (s.giving or s.reading_meter):
					id=("response_" if s.responding else "ask_")+str(event.keycode-KEY_1)
			KEY_Q:
				if s.panel=="peek" and not s.overlay:id="questioning" if s.responding else "respond"
			KEY_V:
				if s.panel=="peek" and not s.overlay:id="listen"
			KEY_R:
				if _control() and s.panel=="play": id="jobs"
			KEY_F:
				if s.panel=="peek" and not s.overlay: id="monitor"
			KEY_TAB:
				if s.panel in ["play","boss"] and (s.overlay in ["","book"] or s.overlay=="jobs" and not s.bedside_list):id="book"
			KEY_SPACE:
				if s.panel=="intro": id = "resume" if s.overlay=="pause" else "pause"
				elif _control(): id="jump"
			KEY_E:
				if s.overlay in ["book","calendar","power","notice","jobs","drawer","supplement","tv","radio","phone"] or s.panel=="peek" and s.overlay=="": id="back"
				elif _control(): id="use"
		if id!="":
			get_viewport().set_input_as_handled()
			command(id)

func _unhandled_input(event: InputEvent) -> void:
	if _is_portrait: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		command("book")
		return
	if not _control() or GlobalState.s.hiding: return
	if DeviceAdapter.is_mobile:
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			pad.accept(event,player)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		command("slot_next" if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else "slot_prev")
	elif event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		player.look(event.screen_relative,.00245*_sensitivity())
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		command("fire_down" if event.pressed else "fire_up")

func _sensitivity() -> float:
	return .36 + 1.34*float(RuleNotebook.options.sensitivity)

func _effect(kind: String, value: Variant) -> void:
	match kind:
		"spawn":
			player.spawn(false)
			if value==7:
				player.yaw=PI
			else:
				player.position=Vector3(1.48,.015,2.24)
				player.yaw=.426
				player.pitch=-.107
			player.look(Vector2.ZERO,1.)
			fragments.reset()
			_wait = 0.
			_alarm_delay=-1.
			aim = {"use":"","fire":"","mark":"","point":Vector3.ZERO}
		"smash":
			# Never let a held touch carry through a cleared object onto the wall.
			_holding = false
			var point: Vector3 = room.targets.get(value,aim.point)
			fragments.burst(point,DeviceAdapter.fragments(false),"brick" if str(value).begins_with("brick") else str(value))
			AudioManager.play_fx("voxel_shatter",point)
		"beat": AudioManager.play_fx("sleep_pulse",Vector3.INF,-9.+float(value)*2.4)
		"arena":
			arena = Arena.instantiate()
			arena.event.connect(_boss_event)
			add_child(arena)
			arena.begin(DeviceAdapter.is_mobile,GlobalState.s.items,GlobalState.s.friends,GlobalState.s.solo)
			GlobalState.s.boss = arena.snapshot()
			player.position = Vector3(0,.03,3.16)
			player.yaw = PI
			player.pitch = .086
			player.look(Vector2.ZERO,1.)
		"boss_use":
			if arena: arena.interact(value,GlobalState.s.hand)
		"boss_heal":
			if arena and arena.eat():
				GlobalState.s.boss=arena.snapshot()
				GlobalState.Belt.spend(GlobalState.s,"dumpling")
				AudioManager.play_fx("eat_dumpling")
		"boss_offer":
			if arena: arena.tender(value)
		"boss_fire":
			if arena: arena.fire(value)
		"surcharge":
			if arena and absf(player.position.x)<4 and absf(player.position.z)<4: arena.damage()
		"shake": player.bump(float(value)*.105)
		"freeze_frame":
			_alarm_delay=-1.
			hud.capture_frame(value)
		"interrupt":
			_release()
			AudioManager.scene_enter("interrupt")
		"hush": AudioManager.end_interview()
		"interview": AudioManager.interview(value)
		"program": AudioManager.program(value)
		"cancel_audio": AudioManager.cancel_cues(value)
		"at": AudioManager.play_fx(value[0],room.targets.get(value[1],Vector3.INF))
		"hold_audio": AudioManager.hold(value,room.targets.get(value[3],Vector3.INF))
		"shot": AudioManager.next_shot(value)
		"depart": AudioManager.depart(value)
		"alarm": _alarm_delay=.81
		"breach": AudioManager.breach(value[0],value[1])
		"voice": AudioManager.say(value)
		"sfx": AudioManager.play_fx(value)

func _boss_event(kind: String, value: Variant) -> void:
	match kind:
		"sound_at": AudioManager.play_fx(value[0],value[1],-3.5,"corridor")
		"win":
			GlobalState.shatter_contract()
			AudioManager.play_fx("lease_tear",Vector3.INF,-6.)
		"lose":
			if value=="timeout" and GlobalState.s.run_truths.size()>=5: GlobalState.finale(6)
			else: GlobalState.lose("16","boss")
		"debit":
			AudioManager.play_fx("abacus",GlobalState.s.boss.get("pos",Vector3.INF))
			GlobalState.s.damage_taken=true
			if arena:GlobalState.s.boss=arena.snapshot()
		"transfer":
			GlobalState.Belt.spend(GlobalState.s,"money")
			GlobalState.finale(4)
		"betray": GlobalState.betray()
		"say": GlobalState.say(value)
		"overload":
			for key: String in ["light","altar","tv"]:
				if not PowerGridManager.circuits[key]: PowerGridManager.toggle(key)
		"smoke","incense":
			if kind=="smoke" and GlobalState.s.bed_gift:
				RuleNotebook.award(13)
				GlobalState.s.bed_gift=false
			GlobalState.Belt.spend(GlobalState.s,kind)
		"gold": GlobalState.gold_flash()
		"burst":
			var point: Vector3 = value
			var wall: bool = point.distance_to(Vector3(-4,1.4,.8))<.1
			var lease: bool = point.distance_to(Vector3(7.8,1.5,-3.5))<.25
			fragments.burst(point,80 if wall else DeviceAdapter.fragments(lease),"wall" if wall else ("contract" if lease else "boss"))
			if not lease and not wall:AudioManager.play_fx("voxel_shatter",point)
		_: _effect(kind,value)

func _shoot() -> void:
	var state: Dictionary = GlobalState.s
	var gold: bool = state.boss.get("gold",false)
	_wait = .085 if gold else .21
	_tap = false
	hand.fire()
	var camera: Camera3D = player.camera
	var origin: Vector3 = camera.global_transform*Vector3(.27,-.18,-.63)
	fragments.beam(origin,aim.point,gold)
	AudioManager.play_fx("voxel_shoot",Vector3.INF,-8. if gold else -3.)
	player.bump(.0294)
	GlobalState.fire(aim.fire)
	if not gold and _control():
		Engine.time_scale = .05
		_recover_at = Time.get_ticks_usec()+30000

func _physics_process(dt: float) -> void:
	if not _configured or _is_portrait: return
	var state: Dictionary = GlobalState.s
	if GlobalState.frozen():
		if state.panel in ["win","fail"] and not state.overlay:GlobalState.tick_stamps(dt)
		return
	if _alarm_delay>0:
		_alarm_delay-=dt
		if _alarm_delay<=0 and state.panel in ["play","peek"]: AudioManager.play_fx("sleep_ready")
	_wait = maxf(0,_wait-dt)
	fragments.advance(dt)
	var moving: bool = _control() and not state.hiding
	if moving:
		player.jump_multiplier = 1.6 if state.phase==3 else 1.
		player.advance(dt,_sensitivity())
		var points: Dictionary = room.targets
		if arena and state.panel=="boss":
			points = points.duplicate()
			points.merge(arena.targets,true)
		aim = player.scan(points,DeviceAdapter.is_mobile)
		if GlobalState.s.night==7 and state.panel=="play" and player.position.z>2.98 and absf(player.position.x)<1.3:
			GlobalState.open_door()
		elif (_holding or _tap) and _wait<=0:
			if state.hand=="tool":
				_shoot()
			else:
				_tap=false
				if GlobalState.labor.charge(aim.get("item",""),dt):
					_holding=false
					_wait=.18
					hand.held.act()
		elif not _holding: GlobalState.labor.cancel()
	elif _was_input: player.clear_input()
	_was_input = moving
	if arena and state.panel=="boss":
		arena.advance(dt,{"pos":player.global_position,"forward":-player.camera.global_basis.z,
			"speed":Vector2(player.velocity.x,player.velocity.z).length(),"grounded":player.is_on_floor(),
			"firing":_holding and state.hand=="tool","circuits":PowerGridManager.circuits,"focus":aim.fire,"mobile":DeviceAdapter.is_mobile})
		if arena and state.panel=="boss":
			state.boss = arena.snapshot()
			state.phase = state.boss.phase
	elif arena and state.panel=="escape":
		arena.retreat(dt,state.elapsed)
	GlobalState.advance(dt,aim.mark if moving or state.overlay=="book" else "",player.moving)
	if state.panel=="intro":
		if state.intro_shot=="ads" and _old_shot<.78 and state.intro_t>=.78:
			AudioManager.play_fx("voxel_shoot")
			AudioManager.play_fx("voxel_shatter",Vector3(0,.25,3.18))
		if state.intro_shot=="breaker" and _old_shot<.47 and state.intro_t>=.47:
			AudioManager.play_fx("breaker_clank")
		_old_shot = state.intro_t

func _process(dt: float) -> void:
	if _recover_at>0 and Time.get_ticks_usec()>=_recover_at:
		Engine.time_scale = 1.
		_recover_at = 0
	if _adjusting>0:
		_adjusting-=dt
		if _adjusting<=0: RuleNotebook.save()
	_draw_frame(dt)

func _draw_frame(dt: float) -> void:
	var state: Dictionary = GlobalState.s
	var halt: bool = _is_portrait or state.overlay in ["settings","pause","archive"]
	var visual: float = 0. if halt else dt
	state.prompt = GlobalState.prompt(aim.use)
	state.aim_item=aim.get("item","")
	state.verb = GlobalState.labor.verb(state.aim_item)
	state.hold_seconds=GlobalState.labor.hold_seconds(state.aim_item)
	if state.panel=="boss" and arena:
		state.bearing = player.bearing(state.boss.pos)
		var guide: Vector3 = Vector3(-6.2,0,6.8)
		state.ally_label = "403" if not state.solo and "liu" in state.friends else ""
		if state.phase==2:
			state.ally_label = "供桌" if not state.solo else ""
			guide = Vector3(3.3,0,-3.4)
			if aim.use=="altar": state.prompt = "查看香炉" if not state.solo else ""
		if state.phase==3:
			state.ally_label = "楼梯"
			guide = Vector3(7.8,0,1.2)
		state.ally_bearing = player.bearing(guide)
	elif state.danger_tag in room.targets:
		state.bearing = player.bearing(room.targets[state.danger_tag])
	room.present(state,visual)
	state.audible=AudioManager.speech.actor
	state.dialogue_busy=state.panel=="peek" and AudioManager.speech.busy()
	state.corridor_line=""
	if state.panel=="boss" and state.audible and AudioManager.speech.scope=="corridor":
		state.corridor_line=GlobalState.lines[AudioManager.speech.key_id][1]
	state.door_actor=""
	if state.panel=="peek" and AudioManager.speech.scope=="door" and state.visitor:
		var guest:String=GlobalState.script_book.GUESTS[state.visitor.id]
		if state.audible==guest:state.door_actor=guest
	state.lips=AudioManager.speech.openness()
	room.set_speech(state.audible if AudioManager.speech.scope not in ["phone","door","goodbye"] else "",state.lips)
	player.camera.fov = lerpf(player.camera.fov,76. if state.panel=="boss" else (68. if state.mood=="eerie" else 70.),minf(1.,visual*8.))
	lens.frame(state,player.camera,room.targets,visual)
	if state.panel in ["win","finale","betrayal","checkout"]:film.frame(lens,state)
	room.looking_glass.frame(player.camera,state,visual)
	AudioManager.mix(state,dt,halt)
	hand.visible = state.panel in ["play","boss"] and not state.hiding and not state.overlay and not _is_portrait
	pad.visible = hand.visible and state.mobile
	if hand.visible:
		var loadout: Array = [state.mobile,state.circuits.light,state.boss.get("gold",false)]
		if _last_loadout!=loadout:
			hand.configure(loadout[0],loadout[1],loadout[2])
			_last_loadout = loadout
		hand.equip(state.hand,state.items.get(state.hand,1),state.circuits.light,state.hold)
		hand.animate(visual,player.moving,false)
	hud.present(state,visual)
	_mouse()
