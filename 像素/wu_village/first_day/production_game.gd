extends "res://wu_village/art_review/street_game.gd"

const MorningRun = preload("res://wu_village/first_day/morning_run.gd")
const Morning = preload("res://wu_village/first_day/morning.gd")
const ProductionMap = preload("res://wu_village/production/production_map.gd")

@export_file("*.tscn") var morning_scene_path: String
var morning: Morning
var _hook_touch := -1
enum Route { AUTO, STREET, FARM }
var _route := Route.AUTO
var _large_map := false


func _show_title_choices() -> void:
	_actions.assign([&"morning", &"archive", &"quit", &"start"])
	hud.show_title(true)


func _title() -> void:
	_clear_morning()
	super._title()


func _clear_morning() -> void:
	if morning:
		_route = Route.AUTO
		_large_map = false
		hud.configure_navigation(Map.MAX_BOUNDS, world.overview_roads, world.overview_roofs, world.targets)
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
	morning.street = Morning.Services.new(_profile, morning.districts)
	morning.visitors.feedback.connect(_visitor_message)
	morning.visitors.job_completed.connect(_bean_job)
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
	hud.tell("吴主任朝西一指", "“西田的老吴正缺把手。想逛商店街？做件活挣村券，顺南路找票婶。”", 6.0)
	_refresh_hud()


func _field_message(message: String) -> void:
	if morning.field.player_helped() and _profile.reward_village_job(&"west_field"):
		message += " 大爷给了你一枚村券。"
	hud.tell("西田 · 吴大爷", message, 4.5)


func _pond_message(message: String) -> void:
	if morning.pond.player_finished and _profile.reward_village_job(&"first_catch"):
		message += " 建国给了你一枚村券。"
	hud.tell("北河 · 吴建国", message, 4.5)


func _visitor_message(speaker: String, message: String) -> void:
	hud.tell(speaker, message, 4.5)


func _bean_job() -> void:
	if _profile.reward_village_job(&"bean_sign"):
		hud.tell("豆角递来一枚村券", "“牌正了！拿这张去南边票柜，进街够用了。”", 5.0)


func _recover_boundary() -> void:
	if not morning:
		super._recover_boundary()
		return
	var district: StringName = morning.districts.gate_at(player.global_position)
	if player.global_position.y >= -3.0 and (district == &"" or (district == &"market" and _profile.market_pass)):
		return
	player.relocate(world.start, 0.83)
	_safe_at = world.start
	_safe_heading = player.yaw
	_reset_input()
	var reason := "前面没路了，村口那棵树又出现在你面前。"
	if district == &"market":
		reason = "脚刚迈过门楼，路就把你折回村口。先到南路票柜换一张通票。"
	elif district == &"works":
		reason = "封堤白牌翻了个面。即使有通票，工地也把你送回村口。"
	hud.tell("吴家村 · 回头路", reason, 5.5)


func _choose(action: StringName) -> void:
	if morning and _actions.has(action):
		if action == &"morning_notes":
			_guide()
			return
		if action in [&"district_atlas", &"north_detail"]:
			var detail := action == &"north_detail"
			var zoom_option := ["查看全村", &"district_atlas"] if detail else ["放大村口和商街", &"north_detail"]
			_panel("吴家村 · 路线", "村口与商街" if detail else "全村地图", "",
					[["返回手记", &"morning_notes", true], zoom_option], true)
			var atlas := preload("res://wu_village/first_day/districts/district_atlas.gd").new()
			atlas.configure(world, morning, player.global_position, _profile.market_pass, detail, _mobile)
			hud.set_panel_figure(atlas)
			return
	if morning and _actions.has(action) and action in [&"track_street", &"track_farm"]:
		_route = Route.STREET if action == &"track_street" else Route.FARM
		_back()
		return
	if _actions.has(action) and (action == &"morning" or (morning and action == &"retry")):
		_start_morning()
		return
	if morning and _actions.has(action) and action in [&"ask_retry", &"ask_title"]:
		_pause_page = &"confirm"
		_panel("首日上午", "结束这趟农活？", "本次田痕和北河记录会清空。村券和已购商街通票保存在村民档案。",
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
	morning.visitors.tick(delta, minute, at)
	var activity := morning.nearby(at)
	var use_primary := intent.consume(&"interact")
	var use_secondary := intent.consume(&"secondary")
	if use_primary and not was_reeling:
		if not activity.primary_hint(at).is_empty():
			activity.primary(at)
		elif not morning.street.hint(at).is_empty():
			hud.tell("南圩商店街", morning.street.visit(at), 5.5)
		else:
			morning.visitors.interact(at)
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
	var notes := morning.record() + "\n\n" + morning.street.notes()
	notes += "\n\n村口往北：北河。往西：西田。往南过路牌：票柜、染坊、茶楼。东南堤施工封闭。"
	_panel("吴家村 · 首日上午", "村图与手记", notes,
			[["全村地图", &"district_atlas"], ["带我去商店街", &"track_street"],
			["看农活路线", &"track_farm"], ["回去看看", &"back", true]], true)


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
	var primary := activity.primary_hint(at)
	if primary.is_empty():
		primary = morning.street.hint(at)
	if primary.is_empty():
		primary = morning.visitors.nearby_hint(at)
	var reel := morning.pond.reel_state() if walking and morning.pond.is_reeling() else {}
	var street_route := (_route == Route.STREET or (_route == Route.AUTO and at.z > 19.0)) and not morning.pond.is_angling()
	if street_route:
		objective = "逛商店街 · 沿街找染坊和茶楼" if _profile.market_pass else "南路票柜 · 帮豆角正路牌或做农活挣一枚村券"
	hud.refresh_morning(state.minute(), objective, primary, activity.secondary_hint(at), walking, finished and not street_route, reel, _profile.vouchers)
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
	if _route == Route.FARM and at.z > 18.0 and not finished:
		anchor = Vector3(0, 0, 17.5)
		landmark = "农活 · 由北边门楼回老村"
	if street_route:
		marker = &"tea" if _profile.market_pass else &"pass_counter"
		anchor = morning.districts.get_node("TeaCounter" if _profile.market_pass else "TicketCounter").global_position
		landmark = "南圩茶楼" if _profile.market_pass else "南路票柜"
		if at.z < 17.8:
			anchor = Vector3(0, 0, 18)
			landmark = "商店街 · 先过村口南路"
	var wide := at.z > 18.0
	if _large_map != wide:
		_large_map = wide
		if wide:
			var roads: Array[Rect2] = world.overview_roads.duplicate()
			var roofs: Array[Rect2] = world.overview_roofs.duplicate()
			roads.append_array(morning.districts.roads)
			roofs.append_array(morning.districts.roofs)
			var targets := world.targets.duplicate()
			targets[&"pass_counter"] = morning.districts.get_node("TicketCounter").global_position
			targets[&"tea"] = morning.districts.get_node("TeaCounter").global_position
			targets[&"dye"] = morning.districts.get_node("DyeCounter").global_position
			hud.configure_navigation(morning.districts.minimap_bounds(), roads, roofs, targets)
		else:
			hud.configure_navigation(Map.MAX_BOUNDS, world.overview_roads, world.overview_roofs, world.targets)
	hud.update_navigation(at, player.facing(), marker, anchor,
			activity == guide and not guide.primary_hint(at).is_empty(), walking, landmark)
	if _mobile:
		hud.touches.move = intent.move
		hud.touches.sprinting = intent.sprinting
		hud.touches.queue_redraw()
