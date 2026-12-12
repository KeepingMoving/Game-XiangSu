extends Node3D

const Session := preload("../morning/session.gd")
const Props := preload("../morning/props.gd")
const CAT_AT_DOOR := Vector3(7.28,0,3.83)
var session = Session.new()
var focus = preload("../player/interaction.gd").new()
var guidance = preload("street_cues.gd").new()
var grandpa = preload("../actors/grandpa.gd").new()
var cat = preload("../actors/cat.gd").new()
@onready var player = $Player
@onready var guard = $Guard
@onready var door = $Door
@onready var coil = $Coil
@onready var tree = $Tree
@onready var hud = $HUD
@onready var audio = $Soundscape
var _cat_goal := CAT_AT_DOOR
var _idle := 0.0
var _time := 0.0
var _step := 0.0
var _delay := 0.0
var _drop_sound := 0.0
var _last_hint := ""
var _points := {}
var _focused := true
var _mouse_grab := true

func _ready() -> void:
	_set_title()
	player.model = preload("../actors/traveler.gd").new()
	player.add_child(player.model)
	guard.add_child(grandpa)
	add_child(cat)
	Props.obstacle(guard,Vector3(0,0.86,0),Vector3(0.7,1.72,0.54),["talk","reach"],8)
	focus.reach = player.settings.reach
	hud.action.connect(command)
	coil.arrived.connect(_arrived)
	coil.obstructed.connect(func(): hud.inform("站到轨道旁边，让钢卷过去。"))
	var rows: Array = session.list_slots()
	if rows.size() == 2 and not rows[0].exists and not rows[1].exists:
		new_slot(0,true)
	else:
		_menu()
		if session.message != "": hud.inform(session.message,8)

func _set_title() -> void:
	get_window().title = "欢迎来到吴家村 · 第七只猫"

func _notification(what: int) -> void:
	if not is_node_ready(): return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		player.clear_input()
		_mouse(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true
		_mouse(_world_mode())
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_checkpoint()

func _mouse(capture: bool) -> void:
	# Dialogue keeps the selected door gesture, but pauses ambient traffic.
	$Street.departure_paused = not (_focused and _world_mode())
	door.set_physics_process(_focused and not hud.menu.visible and not hud.ledger.visible)
	if _mouse_grab and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture and _focused else Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	_mouse(false)

func new_slot(index: int, fresh: bool) -> void:
	if session.start(index,fresh) != OK:
		_menu()
		hud.inform(session.message,6)
		return
	var s: Dictionary = session.state
	var spot := Vector3(s.position[0],s.position[1],s.position[2])
	spot = $Street.safe_spawn(spot)
	player.reset_at(spot)
	$Street.restart_departure(fresh)
	_time = 0
	_idle = 0
	_delay = 0
	_drop_sound = 0
	_last_hint = ""
	focus.auto_aim()
	door.restore(s.flags,s.fallen,false)
	tree.restore(s.starter != "")
	grandpa.rotation.y = 0
	grandpa.set_carrying(not s.fallen)
	coil.restore(s)
	coil.carry(guard.to_global(grandpa.hand_position()),guard.rotation.y)
	_cat_goal = _cat_destination(s)
	cat.position = _cat_goal
	cat.rotation.y = 1.04
	hud.toast.hide()
	hud.toast_left = 0
	hud.inform(session.message)
	if fresh: audio.play_cue("spring")
	_present()
	_points = _targets()

func _cat_destination(s: Dictionary) -> Vector3:
	if not s.fallen: return CAT_AT_DOOR
	if s.flags.has("cat_waited"): return Vector3(0.95,0,-3.39)
	if s.flags.has("door_wedged"): return Vector3(7.98,0,4.9)
	return Vector3(5.16,0,3.85) if s.flags.has("cat_called") else Vector3(6.3,0,2.9)

func _world_mode() -> bool:
	return not hud.menu.visible and not hud.ledger.visible and not session.state.is_empty() and session.state.mode == "world"

func _present() -> void:
	hud.present(session.view())
	player.camera.rotation.x = 0.0 if _world_mode() else -0.247
	if not _world_mode():
		player.clear_input()
		var offset: Vector3 = player.position - guard.position
		player.model.rotation.y = atan2(offset.x,offset.z)
		if session.state.fallen:
			grandpa.rotation.y = atan2(-offset.x,-offset.z) - guard.rotation.y
	_mouse(_world_mode())

func _menu() -> void:
	player.clear_input()
	hud.slots(session.list_slots(),session.slot)
	_mouse(false)

func _checkpoint() -> void:
	if session.slot >= 0 and (_world_mode() or hud.ledger.visible):
		var p: Vector3 = player.last_safe
		if session.submit({"type":"checkpoint","position":[p.x,p.y,p.z]}) != OK:
			hud.inform(session.message,6)

func command(intent: Dictionary) -> void:
	match intent.type:
		"quit":
			get_tree().quit()
			return
		"open":
			new_slot(intent.slot,intent.fresh)
			return
		"resume":
			_present()
			return
	if _delay > 0 and intent.type in ["choose","confirm","next"]:
		hud.dialogue.held = false
		return
	var before: Dictionary = session.state
	var p: Vector3 = player.last_safe
	intent.position = [p.x,p.y,p.z]
	intent.game_tick = Engine.get_physics_frames()
	if session.submit(intent) != OK:
		hud.inform(session.message,4)
		hud.dialogue.held = false
		return
	var s: Dictionary = session.state
	_idle = 0
	_last_hint = ""
	_present()
	if intent.type == "back" and before.mode == "receipt":
		_menu()
	if intent.type in ["choose","next","confirm","back","reach","door","talk"]:
		_delay = 0.13
	if s.mode != "world":
		audio.play_cue("click")
		grandpa.gesture("speak")
	if s.mode == "receipt" and before.mode != "receipt":
		audio.play_cue("receipt")
	if before.phase == "available" and s.phase in ["active","ready"]:
		hud.accepted()
		audio.play_cue("accept")
	if s.flags != before.flags:
		door.restore(s.flags,s.fallen,true)
		match s.choice_id:
			"reach_coil":
				player.model.gesture("reach")
				_delay = 0.4
			"count_cats","door_wedged": player.model.gesture("reach")
			"cat_called":
				player.model.gesture("knock")
				grandpa.gesture("knock")
				audio.play_cue("knock")
			"cat_waited": player.model.gesture("crouch")
	if s.fallen and not before.fallen:
		door.restore(s.flags,true,true)
		grandpa.set_carrying(false)
		coil.drop()
		cat.gesture("meow")
		audio.play_cue("cat")
		_drop_sound = 0.5
		_cat_goal = _cat_destination(s)
	if intent.type == "claim":
		tree.restore(true)
		audio.play_cue("claim")
		hud.inform("摸到了「"+s.starter+"」和破铁锹。本次试玩用手摇轮搬卷。",4)
	if intent.type == "align":
		grandpa.gesture("point")
		hud.inform("吴大爷  “我给你扶着。来，试试摇轮。”")
	if intent.type == "wedge":
		coil.parked = true
		coil.wedge.show()
		player.model.gesture("wedge")
		audio.play_cue("wedge")
		hud.inform("木楔落稳了，三吨钢卷归位。")

func _arrived(notch: int) -> void:
	command({"type":"roll","notch":notch})
	if session.state.notch != notch:
		coil.restore(session.state)
	elif notch == 3:
		hud.inform("钢卷进圈了，等它停稳再插楔。")
	else:
		hud.inform("棘轮咔哒一响，钢卷前进了一段。   %d / 3" % notch,1.4)

func _targets() -> Dictionary:
	var s: Dictionary = session.state
	var points: Dictionary = coil.points(s.aligned)
	points.talk = guard.global_position+Vector3.UP*1.22
	if not s.fallen: points.door = door.to_global(Vector3(0.54,1.06,-0.1))
	if s.starter == "": points.claim = tree.target()
	return points

func _scan() -> void:
	_points = _targets()
	focus.select(get_world_3d().direct_space_state, player.position+Vector3.UP*1.04,
		-player.camera.global_basis.z, _points, player.camera)

func interact(id: String) -> void:
	if not _world_mode() or id == "" or id not in focus.nearby: return
	var s: Dictionary = session.state
	if _points.has(id):
		var delta: Vector3 = _points[id] - player.position
		player.model.rotation.y = atan2(-delta.x,-delta.z)
	if id in ["left","right"] and s.aligned:
		if coil.turn(id=="left"):
			_idle = 0
			player.model.gesture("turn")
			audio.play_cue("ratchet" if id=="left" else "water")
			if id=="right":
				grandpa.gesture("point")
				hud.inform("鸡舍的水满上了！　吴大爷朝左边指了指。")
	elif id=="reset":
		coil.reset_motion()
		hud.inform("绳已拉紧，回到上一处挡楔。")
	elif id=="freight":
		audio.play_cue("paper")
		hud.inform("送货卷　32 吨  ·  易碎　　　卷心里有纸张轻响。")
	elif id=="wedge":
		if coil.gate.ready_to_wedge():
			command({"type":"wedge","inside":coil.gate.inside,"still_seconds":coil.gate.steady})
		else:
			hud.inform("还在晃呢。等它稳住一秒。")
	elif not coil.moving:
		command({"type":id})

func _input(event: InputEvent) -> void:
	if not is_node_ready() or not _focused: return
	if event is InputEventKey and not event.echo:
		var code: int = event.keycode if event.keycode else event.physical_keycode
		if not event.pressed:
			player.press(code,false)
		elif not _world_mode():
			hud.key(code)
			get_viewport().set_input_as_handled()
		elif code == KEY_ESCAPE:
			_checkpoint()
			_menu()
		elif code in [KEY_E,KEY_G]:
			_scan()
			if code == KEY_G and "align" not in focus.nearby:
				hud.inform("靠近沟里的钢卷才能请大爷搭手。" if not session.state.aligned else "已经扶好了，试试手摇轮。",1.8)
			else:
				interact("align" if code == KEY_G else focus.chosen)
		elif code == KEY_V:
			_points = _targets()
			var goal: String = guidance.objective(session.state)
			if _points.has(goal):
				var d: Vector3 = _points[goal] - player.position
				player.yaw = atan2(-d.x, -d.z)
				player.pitch = -0.16
				player.look(Vector2.ZERO)
				focus.auto_aim()
				_scan()
				focus.prefer(goal)
		elif code in [KEY_Q,KEY_R,KEY_F,KEY_1,KEY_2,KEY_3]:
			hud.inform("这次先用手摇轮，签上的本事还没开放。")
		elif code == KEY_TAB:
			player.clear_input()
			hud.show_ledger(session.view())
			_mouse(false)
			get_viewport().set_input_as_handled()
		else:
			player.press(code,true)
	elif _world_mode() and event is InputEventMouseMotion:
		player.look(event.relative)
		if event.relative.length()>2: focus.auto_aim()
	elif _world_mode() and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: focus.scroll(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: focus.scroll(1)
		elif event.button_index == MOUSE_BUTTON_LEFT: _mouse(true)

func _physics_process(delta: float) -> void:
	_delay = maxf(0,_delay-delta)
	if session.state.is_empty() or hud.menu.visible or hud.ledger.visible or not _focused: return
	var s: Dictionary = session.state
	if _drop_sound > 0:
		_drop_sound = maxf(0,_drop_sound-delta)
		if _drop_sound == 0: audio.play_cue("drop")
	if s.mode == "world" or _drop_sound > 0 or coil._drop > 0:
		coil.update_motion(delta, player.position)
	_cat_step(delta)
	if not _world_mode(): return
	_time += delta
	_idle += delta
	player.step(delta)
	if not s.fallen:
		coil.carry(guard.to_global(grandpa.hand_position()),guard.rotation.y)
		if player.position.distance_to(coil.settings.start)<3.6 or player.position.distance_to(coil.settings.wheel)<2.45:
			command({"type":"fall"})
			return
	_step -= delta
	if player.is_on_floor() and player.velocity.length() > 1 and _step<=0:
		audio.play_cue("step")
		_step = 0.335 if player.velocity.length() < 6 else 0.235
	_scan()
	guidance.show(self,_points,session.state,_time,_idle)

func _cat_step(delta: float) -> void:
	if _idle >= 15 and _world_mode():
		var id: String = guidance.objective(session.state)
		if _points.has(id) and id != _last_hint:
			_last_hint = id
			_cat_goal = _points[id] + Vector3(-0.61,0,0.3)
			_cat_goal.y = 0
			cat.gesture("meow")
			audio.play_cue("cat")
	var d: Vector3 = _cat_goal - cat.position
	var walking := d.length()>0.05
	if walking:
		cat.rotation.y = atan2(-d.x,-d.z)
		cat.position = cat.position.move_toward(_cat_goal,delta*2.5)
		if cat.position.distance_to(_cat_goal)<0.05: cat.gesture("rub")
	cat.set_motion(2.5 if walking else 0.0)
