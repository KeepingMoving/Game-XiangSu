extends "res://wu_village/art_review/street_game.gd"

const MorningRun = preload("res://wu_village/first_day/morning_run.gd")
const Morning = preload("res://wu_village/first_day/morning.gd")
const ProductionMap = preload("res://wu_village/production/production_map.gd")

@export_file("*.tscn") var morning_scene_path: String
var morning: Morning
var _hook_touch := -1


func _show_title_choices() -> void:
	_actions.assign([&"start", &"archive", &"quit", &"morning"])
	hud.show_title(true)


func _title() -> void:
	_clear_morning()
	super._title()


func _clear_morning() -> void:
	if morning:
		(world as ProductionMap).set_morning_sky(null)
		world.remove_child(morning)
		morning.queue_free()
		morning = null


func _start_morning() -> void:
	_clear_morning()
	super._start()
	state = MorningRun.new()
	var scene := load(morning_scene_path) as PackedScene
	morning = scene.instantiate() as Morning
	world.add_child(morning)
	var socket := player.find_child("CaneSocket", true, false) as Node3D
	morning.field.hand_socket = socket
	morning.pond.hand_socket = socket
	farmer.global_position = morning.get_node("FarmerAt").global_position
	player.relocate(world.start, 0.83)
	_safe_heading = player.yaw
	(world as ProductionMap).set_morning_sky(Morning.SKY)
	world.set_light_phase(state.minute(), 0.0)
	morning.field.feedback.connect(_field_message)
	morning.pond.feedback.connect(_pond_message)
	hud.tell("吴主任朝西一指", "“那边山在动？老吴翻地呢。过西边田埂，找绑红布的桩。”", 6.0)
	_refresh_hud()


func _field_message(message: String) -> void:
	hud.tell("西田 · 吴大爷", message, 4.5)


func _pond_message(message: String) -> void:
	hud.tell("北河 · 吴建国", message, 4.5)


func _choose(action: StringName) -> void:
	if _actions.has(action) and (action == &"morning" or (morning and action == &"retry")):
		_start_morning()
		return
	if morning and _actions.has(action) and action in [&"ask_retry", &"ask_title"]:
		_pause_page = &"confirm"
		_panel("首日上午", "结束这趟农活？", "离开或重开后，本次的田痕和北河记录会清空。",
				[["确定", &"retry" if action == &"ask_retry" else &"menu", true], ["取消", &"pause_menu"]], false, true)
		return
	super._choose(action)


func _active_interaction() -> StringName:
	return &"" if morning else super._active_interaction()


func _read_world_interaction() -> bool:
	# The morning checks the clock and the actual position before accepting input.
	return false if morning else super._read_world_interaction()


func _tick_world(delta: float, use_position: bool, rope_requested: bool) -> void:
	if not morning:
		super._tick_world(delta, use_position, rope_requested)
		return
	var at := player.global_position
	var minute := state.minute()
	morning.field.tick_activity(delta, minute, at)
	var was_reeling := morning.pond.is_reeling()
	if was_reeling:
		morning.pond.set_hook_held(_hook_touch >= 0 or _held.has(&"hook_key") or _held.has(&"hook_mouse"))
	morning.pond.tick_activity(delta, minute, at)
	var activity := morning.nearby(at)
	var use_primary := intent.consume(&"interact")
	var use_secondary := intent.consume(&"secondary")
	if use_primary and not was_reeling and not activity.primary_hint(at).is_empty():
		activity.primary(at)
	elif use_secondary and not activity.secondary_hint(at).is_empty():
		activity.secondary(at)
	if was_reeling and not morning.pond.is_reeling():
		_clear_hook_hold()
	world.dog.tick(delta)
	world.set_light_phase(minute, 0.0)


func _controlling_hook() -> bool:
	return morning != null and mode == Mode.PLAYING and morning.pond.is_reeling()


func _clear_hook_hold() -> void:
	_held.erase(&"hook_key")
	_held.erase(&"hook_mouse")
	if _hook_touch >= 0:
		intent.release(_hook_touch)
		_hook_touch = -1
	if morning:
		morning.pond.set_hook_held(false)


func _reset_input() -> void:
	_clear_hook_hold()
	super._reset_input()


func _input(event: InputEvent) -> void:
	if _focused and not _mobile and _controlling_hook() and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and not event.canceled:
				_held[&"hook_mouse"] = true
			else:
				_held.erase(&"hook_mouse")
			get_viewport().set_input_as_handled()
			return
	super._input(event)


func _keyboard(event: InputEventKey) -> void:
	if not _mobile and _controlling_hook() and event.is_action(&"interact"):
		if event.pressed and not event.echo:
			_held[&"hook_key"] = true
		elif not event.pressed:
			_held.erase(&"hook_key")
		get_viewport().set_input_as_handled()
		return
	if morning and mode == Mode.PLAYING and not _mobile and event.physical_keycode == KEY_F:
		if event.pressed and not event.echo:
			intent.press(&"secondary")
		get_viewport().set_input_as_handled()
		return
	super._keyboard(event)


func _touch_pressed(event: InputEventScreenTouch) -> void:
	if not event.pressed or event.canceled:
		if event.index == _hook_touch:
			_hook_touch = -1
		super._touch_pressed(event)
		return
	if _controlling_hook() and hud.touches.action_at(event.position) == &"interact":
		if intent.claim(event.index, &"reel_hook"):
			_hook_touch = event.index
		get_viewport().set_input_as_handled()
		return
	if morning and event.pressed and not event.canceled and hud.touches.action_at(event.position) == &"secondary":
		if intent.claim(event.index, &"secondary"):
			intent.press(&"secondary")
		get_viewport().set_input_as_handled()
		return
	super._touch_pressed(event)


func _guide() -> void:
	if not morning:
		super._guide()
		return
	_set_mode(Mode.GUIDE)
	_panel("吴家村 · 首日上午", "西田和北河", morning.record(),
			[["回去看看", &"back", true]], true)


func _refresh_hud() -> void:
	if not morning:
		super._refresh_hud()
		return
	var at := player.global_position
	var activity := morning.nearby(at)
	var guide := morning.current()
	var walking := mode == Mode.PLAYING
	var finished := morning.pond.is_finished() and not morning.pond.is_angling() and morning.field.is_finished()
	var objective := "两件活都收了 · 可回田边看土、去河岸看竿" if finished else guide.objective()
	var reel := morning.pond.reel_state() if walking and morning.pond.is_reeling() else {}
	hud.refresh_morning(state.minute(), objective, activity.primary_hint(at), activity.secondary_hint(at), walking, finished, reel)
	var landmark := "西田" if guide == morning.field else "村北大河"
	var anchor := guide.waypoint()
	if guide == morning.field and at.x > -13.0 and at.z > -5.0:
		anchor = Vector3(-15.7, 0.0, 0.0)
		landmark = "西田 · 过西巷田口"
	if guide == morning.pond and not finished:
		# The kitchen-garden wall blocks a straight line from the plough to the water.
		if at.z > -21.7 and at.x < -7.0:
			anchor = Vector3(-14.95, 0, -22.05)
			landmark = "北河 · 绕过矮墙西头"
		elif at.z <= -21.7 and at.x < -13.45:
			anchor = Vector3(-12.7, 0, -22.02)
			landmark = "北河 · 沿墙背进北巷"
	if finished:
		landmark = ""
	var marker: StringName = &"" if finished else (&"west_plow" if guide == morning.field else &"north_river")
	hud.update_navigation(at, player.facing(), marker, anchor,
			activity == guide and not guide.primary_hint(at).is_empty(), walking, landmark)
	if _mobile:
		hud.touches.move = intent.move
		hud.touches.sprinting = intent.sprinting
		hud.touches.queue_redraw()
