extends Node3D

const Run = preload("res://village/rules/morning_run.gd")
const Focus = preload("res://village/player/focus.gd")
const Patrol = preload("res://village/square/patrol.gd")
const Hold = preload("res://village/square/rummage.gd")

const Panels = preload("res://village/ui/panels.gd")
# A 200 ms guard at 60 Hz only between adjacent menus with irreversible choices.
const CHOICE_GUARD_TICKS := 12
@export var catalog: Resource
@onready var player: CharacterBody3D = $Player
@onready var errand: Node3D = $Errand
@onready var hud: Control = $Interface/HUD
var data: Dictionary
var state: Dictionary
var run: RefCounted
var patrol := Patrol.new()
var feedback := preload("res://village/morning/feedback.gd").new()
var hold: RefCounted
var selector: RefCounted
var panels: RefCounted
var focus := ""
var hit: Dictionary
var holding := false
var inactive := false
var restarting := false
var foot_time := 0.0
var pending: StringName
var busy := false
var choice_ready_tick: int = 0

func _ready() -> void:
	data = catalog.load_checked()
	if not data.ok:
		push_error(data.reason)
		var diagnostic := Label.new()
		diagnostic.text = data.reason
		$Interface.add_child(diagnostic)
		set_physics_process(false)
		set_process_input(false)
		return
	run = Run.new(data)
	state = run.snapshot()
	player.tuning = data.tuning
	selector = Focus.new(player, errand.targets)
	hold = Hold.new(data.tuning.hold_seconds)
	panels = Panels.new(hud, data)
	add_child(feedback)
	hud.present(state)
	hud.selected.connect(_choose)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _exit_tree() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
	if not is_node_ready() or hold == null:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		inactive = true
		_stop_input()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		inactive = false
		if hud.page.is_empty() and DisplayServer.get_name() != "headless":
			panels.pause()

func _stop_input() -> void:
	player.stop()
	pending = &""
	_cancel_hold()

func _cancel_hold() -> void:
	holding = false
	hold.reset()
	hud.progress = 0

func _input(event: InputEvent) -> void:
	if restarting or inactive or hold == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Prevent an early press from arming a new button even if released after the guard.
		if hud.page in ["offer", "summary"] and (event.double_click or Engine.get_physics_frames() < choice_ready_tick):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion and hud.page.is_empty():
		player.look(event.screen_relative)
		return
	if not event is InputEventKey or event.echo:
		return
	if not event.pressed:
		player.accept(event)
		if event.is_action_released(&"interact"):
			_cancel_hold()
		return
	if not hud.page.is_empty():
		var k: Key = event.keycode
		if k >= KEY_1 and k <= KEY_3:
			_choose(k - KEY_0)
		elif k == KEY_ESCAPE or (k == KEY_TAB and hud.page == "journal"):
			match hud.page:
				"offer": _choose(hud.buttons.size())
				"award": _choose(1)
				"summary": pass
				_: hud.close_page()
		elif k == KEY_SPACE or k == KEY_ENTER:
			if hud.page != "talk":
				_choose(1)
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE:
		_stop_input()
		panels.pause()
	elif event.is_action_pressed(&"journal"):
		_stop_input()
		panels.journal(state)
	elif event.is_action_pressed(&"interact"):
		pending = &"interact"
		holding = true
	elif event.is_action_pressed(&"carry"):
		pending = &"carry"
	elif event.is_action_pressed(&"consume"):
		pending = &"eat"
	else:
		player.accept(event)
		if not player.direction().is_zero_approx() or player.jump:
			_cancel_hold()

func _physics_process(delta: float) -> void:
	if inactive or restarting or not hud.page.is_empty():
		return
	player.advance(delta)
	patrol.advance(errand.elder, delta, data.tuning)
	var pace: float = Vector2(player.velocity.x,player.velocity.z).length()
	if player.is_on_floor() and pace > 0.5:
		foot_time -= delta
		if foot_time <= 0:
			feedback.step(pace > 6.0)
			foot_time = 0.24 if pace > 6.0 else 0.35
	hit = selector.sample_target(data.tuning.pack_range)
	focus = hit.target
	match pending:
		&"interact": _interact()
		&"eat": _submit(&"eat",{"item":"old_popsicle"})
		&"carry":
			if state.step == "pack":
				_submit(&"pack",hit)
			elif state.step == "place":
				_submit(&"place",{"on_mat":errand.on_mat(player,data.tuning.mat_radius)})
			else:
				hud.flash("先和吴大爷说说话，再去树下抽异能。" if state.ability == "" else "这卷钢卷已经送回去了。")
	pending = &""
	if holding:
		var allowed: bool = focus == "bin" and state.step == "complete" and state.bin == "untouched"
		var moving: bool = not player.direction().is_zero_approx() or not is_zero_approx(pace)
		if not allowed or moving or not player.is_on_floor():
			_cancel_hold()
		elif hold.advance_hold(delta,true):
			_cancel_hold()
			_submit(&"rummage",{"witnessed":errand.witness(player,data.tuning)})
	hud.progress = hold.progress()
	hud.stamina = player.stamina
	hud.focus_text = panels.hint(state,focus,errand.on_mat(player,data.tuning.mat_radius))
	var target: Vector3 = errand.MAT if state.step == "place" else errand.goal(state.step).global_position
	hud.track(player.camera, player.global_position, target)

func _interact() -> void:
	match focus:
		"elder":
			_stop_input()
			match state.step:
				"reply": panels.talk()
				"turn_in":
					if _submit(&"turn_in"):
						panels.award()
				"complete": panels.gifts(state, false)
				_: hud.flash("吴大爷  ·  " + str(hud.STEPS[state.step][1]))
		"machine":
			if state.step == "draw":
				_submit(&"draw")
			else:
				hud.flash("先去找吴大爷接活。" if state.step == "reply" else "新手异能已领取。")
		"bin":
			if state.step != "complete":
				hud.flash("先向吴大爷交差。")
			elif state.bin != "untouched":
				hud.flash("桶里只剩风了。")
		_: hud.flash("靠近目标，转动鼠标让准星对准它。",1.7)

func _submit(action: StringName, facts: Dictionary = {}) -> bool:
	var result: Dictionary = run.submit(action,facts)
	if not result.ok:
		hud.flash(result.reason)
		return false
	state = result.state
	hud.present(state)
	feedback.play_events(result.events)
	if action in [&"pack", &"place"]:
		errand.sync(state.step,player)
	if "stamina_refilled" in result.events:
		player.stamina = 1.0
	if action == &"rummage" and state.bin == "caught":
		_stop_input()
	panels.report(action,state,facts)
	return true

func _choose(index: int) -> void:
	if busy or inactive or restarting or index < 1 or index > hud.buttons.size():
		return
	if hud.page in ["offer", "summary"] and Engine.get_physics_frames() < choice_ready_tick:
		return
	busy = true
	var current: String = hud.page
	hud.close_page()
	match current:
		"talk":
			if _submit(&"reply",{"choice":index}):
				panels.response(index)
		"award":
			if index == 2:
				finish_run()
			elif state.items.has("old_popsicle"):
				panels.gifts(state,true)
			else:
				patrol.active = true
		"offer","gift":
			if index <= panels.offered.size():
				_submit(&"gift",{"item":panels.offered[index-1]})
			patrol.active = true
		"journal":
			if index == 2:
				finish_run()
		"summary":
			if index == 1:
				restart_run()
			else:
				get_tree().quit()
		"pause":
			if index == 2:
				restart_run()
			elif index == 3:
				get_tree().quit()
	if hud.page in ["offer", "summary"]:
		choice_ready_tick = Engine.get_physics_frames() + CHOICE_GUARD_TICKS
	busy = false

func finish_run() -> void:
	if state.step == "complete":
		_stop_input()
		hud.show_page("summary","晨练小结   /   本次试玩结束","",["再来一次","退出游戏"])

func restart_run() -> void:
	restarting = true
	_stop_input()
	get_tree().call_deferred("reload_current_scene")
