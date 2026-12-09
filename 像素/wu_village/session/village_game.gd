extends Node3D

const Map = preload("res://wu_village/world/village_map.gd")
const Tourist = preload("res://wu_village/player/tourist.gd")
const Farmer = preload("res://wu_village/incident/cane_farmer.gd")
const Chase = preload("res://wu_village/incident/chase_rules.gd")
const Tuning = preload("res://wu_village/session/village_tuning.gd")
const Rules = preload("res://wu_village/session/village_run.gd")
const InputIntent = preload("res://wu_village/player/input_intent.gd")
const Finder = preload("res://wu_village/player/target_finder.gd")
const HUD = preload("res://wu_village/ui/village_hud.gd")
const Sound = preload("res://wu_village/world/village_sound.gd")
const LifePanels = preload("res://wu_village/ui/local_life_panels.gd")
const Errands = preload("res://wu_village/errands/village_errands.gd")
const Events = preload("res://wu_village/incident/rule_events.gd")
const RulePanels = preload("res://wu_village/ui/rule_panels.gd")
const Ending = preload("res://wu_village/ui/ending_report.gd")
const Style = preload("res://wu_village/ui/village_style.gd")
const Guidance = preload("res://wu_village/session/village_guidance.gd")
const Profile = preload("res://wu_village/profile/village_profile.gd")
const EVENT_TARGETS: Array[StringName] = [&"red_rope", &"chicken", &"ancestor_scroll"]
const TARGET_RULES := {
	&"cane": &"r01", &"dog": &"r02", &"water_shelf": &"r03", &"shop": &"r03",
	&"ancestor_scroll": &"r04", &"red_rope": &"r05", &"chicken": &"r06", &"station": &"r07",
}
const INCIDENT_RULES := {
	&"e01": &"r01", &"e02": &"r03", &"e03": &"r02", &"e04": &"r05",
	&"e05": &"r04", &"e06": &"r06", &"e08": &"r02", &"e09": &"r07",
}
const MOVE_ACTIONS: Array[StringName] = [&"wu_left", &"wu_right", &"wu_forward", &"wu_back"]
const PLAY_KEYS := {
	&"wu_left": KEY_A, &"wu_right": KEY_D, &"wu_forward": KEY_W, &"wu_back": KEY_S,
	&"sprint": KEY_SHIFT, &"jump": KEY_SPACE, &"interact": KEY_E, &"guide": KEY_TAB, &"pause": KEY_ESCAPE,
}
const TARGET_LABELS := {
	&"director": "吴主任  ·  村务办理", &"station": "末班车  ·  乘车",
	&"shop": "吴家村小卖部  ·  吴姨", &"cane": "查看甘蔗（罚款风险）",
	&"water_shelf": "查看矿泉水货架", &"dog": "看看大黄", &"farmer": "吴大爷  ·  归还甘蔗",
	&"cargo_a": "登记甲号货箱", &"cargo_b": "登记乙号货箱",
	&"red_rope": "老槐树红绳", &"chicken": "村口鸡  ·  切磋申请", &"ancestor_scroll": "祠堂登记簿",
	&"work_a": "登记甘蔗地村务点", &"work_b": "登记小卖部村务点", &"work_c": "登记老槐树村务点",
}
const REPLIES := {
	&"accepted": ["送报委托", "把报纸交给蓝棚小卖部的吴姨。"],
	&"bought": ["已取票  −¥50", "去车站办理离村手续。"],
	&"has_ticket": ["已经有票", "每人一张。请去车站候车。"],
	&"no_ticket": ["暂不能上车", "请先去村委服务点找吴主任买票。"],
	&"station_closed": ["本日已经停办", "18:00 起停止上车。请留意村广播。"],
	&"has_heat": ["关注度尚未归零", "请先处理追捕或等村民散去。"],
	&"cane_taken": ["事故 01  ·  战略甘蔗", "未经批准采集战略物资。欠款 +¥200。"],
	&"searching": ["吴大爷在找你", "拐进别的路口，避免再次被发现。"],
	&"chasing": ["重新被发现", "吴大爷又追上来了。"],
	&"escaped": ["暂时脱离  ·  欠款仍在", "吴大爷：“老伴催吃饭，先记账上。”"],
	&"clear": ["关注解除", "请在离村前到村委服务点处理欠款。"],
	&"unavailable": ["暂无法办理", "请查看当前任务或返回村庄。"],
	&"busy": ["村民正在追捕", "普通委托暂缓。可去服务点主动投案处理。"],
}

enum Mode { TITLE, PLAYING, PANEL, PAUSE, GUIDE, CAPTURE, ENDING, ANCESTOR }

@export var tuning: Tuning
@export var village_navigation: NavigationMesh
@export var player_visual: Script
@export var farmer_visual: Script
@export var profile_path := "user://wu_village_profile.json"

var mode := Mode.TITLE
var state := Rules.new()
var world: Map
var player: Tourist
var farmer: Farmer
var hud: HUD
var intent := InputIntent.new()
var target: StringName = &""
var _mobile := false
var _held: Dictionary[StringName, bool] = {}
var _desktop_look := Vector2.ZERO
var _finder := Finder.new()
var _sound: Sound
var _pending: StringName = &""
var _actions: Array[StringName] = []
var _panel_target: StringName = &""
var _pursuit_panel := false
var _capture_left := 0.0
var _focused := true
var _mouse_sensitivity := 1.0
var _sound_enabled := true
var _safe_at := Vector3.ZERO
var _safe_heading := 0.0
var _screen_check := 0.0
var _last_safe_area := Rect2i()
var _last_orientation := -1
var _pause_page: StringName = &"root"
var _title_confirm := false
var _events: Events
var _profile: Profile
var _observed_records := 0
var _inline_rope := false
var _event_fade := 0.0
var _view_shake := 0.0
var _ancestor_origin := Vector3.ZERO
var _ancestor_heading := 0.0
var _ending_report: Ending
var _ending_details := false


func _ready() -> void:
	_mobile = OS.has_feature("android") or OS.has_feature("ios") or OS.get_cmdline_user_args().has("--touch-preview")
	if _mobile:
		Engine.max_fps = 30
	_events = Events.new(tuning)
	_profile = Profile.new(_resolved_profile_path())
	for action: StringName in PLAY_KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var key := InputEventKey.new()
			key.keycode = PLAY_KEYS[action]
			InputMap.action_add_event(action, key)
	world = _make_map()
	world.baked_navigation = village_navigation
	add_child(world)
	world.build(_mobile)
	hud = HUD.new()
	add_child(hud)
	_build_hud()
	hud.configure_navigation(Map.MAX_BOUNDS, world.overview_roads, world.overview_roofs, world.targets)
	hud.chosen.connect(_queue)
	hud.broadcast.aired.connect(func() -> void: _play_sound(&"broadcast"))
	_sound = Sound.new()
	add_child(_sound)
	_sound.build(tuning, world.targets[&"chicken"], world.targets[&"dog"])
	_apply_preferences()
	_spawn_people()
	_title()
	get_viewport().size_changed.connect(_reset_input)


func _make_map() -> Map:
	return Map.new()


func _build_hud() -> void:
	hud.build(_mobile)


func _spawn_people() -> void:
	for old: Node3D in [player, farmer]:
		if is_instance_valid(old):
			remove_child(old)
			old.queue_free()
	player = Tourist.new()
	player.name = "Tourist"
	add_child(player)
	player.build(tuning, player_visual)
	player.relocate(world.start, world.start_heading)
	_safe_at = world.start
	_safe_heading = world.start_heading
	farmer = Farmer.new()
	farmer.name = "Farmer"
	add_child(farmer)
	farmer.build(world.farmer_start, tuning, farmer_visual)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not _focused:
		return
	if _mobile:
		_poll_mobile_layout(delta)
	var advancing := mode == Mode.PLAYING or mode == Mode.CAPTURE or _pursuit_panel
	var clock_notice: StringName = &""
	if advancing:
		clock_notice = state.advance(delta, tuning.warning_seconds)
		if clock_notice == &"late":
			_finish()
			return
		if clock_notice == &"clear":
			_reply(clock_notice)
			clock_notice = &""
	if advancing and state.heat >= 4:
		_tick_world(delta, false, false)
		_announce_clock(clock_notice)
		hud.tick(delta)
		_refresh_hud()
		return
	if _pending != &"":
		var action := _pending
		_pending = &""
		_choose(action)
	if mode == Mode.CAPTURE:
		_events.tick(state, delta, false, player.global_position)
		_refresh_event_visuals(delta)
		_capture_left -= delta
		hud.capture_fade(smoothstep(1.03, 0.19, _capture_left))
		if _capture_left <= 0.0:
			player.relocate(world.start, -0.75)
			_safe_at = world.start
			_safe_heading = -0.75
			_set_mode(Mode.PLAYING)
		_announce_clock(clock_notice)
		_refresh_hud()
		return
	var rope_requested := false
	if mode == Mode.PLAYING:
		player.turn(_consume_look())
		player.tick(delta, _move(), intent.sprinting if _mobile else _held.has(&"sprint"),
			intent.consume(&"jump"), state.drink_seconds > 0.0)
		var actual := player.get_real_velocity()
		_sound.step(delta, Vector2(actual.x, actual.z).length(), player.is_on_floor())
		_recover_boundary()
		target = _active_interaction()
		rope_requested = _read_world_interaction()
	if mode == Mode.PLAYING or _pursuit_panel:
		_tick_world(delta, mode == Mode.PLAYING, rope_requested)
	_announce_clock(clock_notice)
	if advancing:
		hud.tick(delta)
	_refresh_hud()


func _announce_clock(notice: StringName) -> void:
	if notice != &"" and state.reason == &"":
		hud.broadcast.announce(notice)


func _read_world_interaction() -> bool:
	if _inline_rope and target != &"red_rope":
		_inline_rope = false
		intent.consume(&"interact")
		_reply(&"unavailable")
	if not intent.consume(&"interact") or target == &"":
		return false
	if _inline_rope:
		_inline_rope = false
		return true
	_open_target(target)
	return false


func _tick_world(delta: float, use_position: bool, rope_requested: bool) -> void:
	world.dog.tick(delta)
	var at := player.global_position
	var dog_at := world.dog.global_position
	# A rope confirmation at three stars can preempt a capture in this step.
	if rope_requested and state.heat == 3 and not state.records.has(&"e04"):
		_events.request(state, &"red_rope")
		rope_requested = false
	var outcome := _events.tick(state, delta, use_position and _sees_dog(), at, dog_at)
	if state.heat >= 4:
		if outcome not in [&"ancestor_pending", &"ancestor_meeting"]:
			outcome = _events.tick(state, 0.0, false, at, dog_at)
		_event_result(outcome)
	elif not _tick_chase(delta, at):
		_event_result(outcome)
		if rope_requested:
			_event_result(_events.request(state, &"red_rope"))
		if use_position and mode == Mode.PLAYING and not rope_requested:
			_event_result(_events.road_boundary(state, at.z >= 15.6 and absf(at.x) <= 2.7))
		_sync_chase(player.global_position)
	_refresh_event_visuals(delta)


func _refresh_event_visuals(delta: float) -> void:
	world.set_light_phase(Rules.START_MINUTE + state.elapsed / 6.0,
		minf(1.0, _events.anomaly_seconds * 2.0))
	if _event_fade > 0.0 and mode == Mode.PLAYING:
		_event_fade = maxf(0.0, _event_fade - delta)
		hud.capture_fade(_event_fade * 2.1)
	_view_shake = move_toward(_view_shake, 0.0, delta)
	player.camera.h_offset = _view_shake * sin(state.elapsed * 98.0) * 0.14
	_observe_records()


func _sync_chase(at: Vector3) -> void:
	if state.heat >= 2 and state.heat < 4 and farmer.rules.phase == Chase.Phase.IDLE:
		farmer.start_chase(at)
		if not _events.has_warning():
			_play_sound(&"alarm")


func _tick_chase(delta: float, at: Vector3) -> bool:
	_sync_chase(at)
	var result := farmer.tick(delta, at, state.heat)
	var velocity_now := farmer.get_real_velocity()
	_sound.farmer_step(delta, farmer.global_position, Vector2(velocity_now.x, velocity_now.z).length(),
		farmer.is_on_floor() and farmer.rules.phase == Chase.Phase.CHASE)
	match result:
		&"captured":
			if state.apply(&"captured") == &"captured":
				_events.cancel_warning(state, &"pulse_capture")
				_sound.cancel_incident_sounds()
				world.hide_warning()
				_capture_left = 1.25
				_set_mode(Mode.CAPTURE)
				_reply(&"captured")
				return true
		&"escaped":
			var outcome := state.apply(&"escaped")
			if outcome == &"search_again":
				farmer.continue_search()
			_reply(outcome)
		_:
			_reply(result)
	return false


func _sees_dog() -> bool:
	var eye := player.global_position + Vector3.UP * 1.18
	var dog_at := world.dog.global_position + Vector3.UP * 0.54
	var offset := dog_at - eye
	if offset.length_squared() > tuning.gaze_distance * tuning.gaze_distance:
		return false
	if player.facing().dot(Vector3(offset.x, 0.0, offset.z).normalized()) < 0.9:
		return false
	var camera := player.camera
	var forward := -camera.global_basis.z
	if forward.dot((dog_at - camera.global_position).normalized()) < 0.975:
		return false
	return Finder.clear_line(player.get_world_3d(), eye, dog_at) and Finder.clear_line(
		player.get_world_3d(), camera.global_position, dog_at)


func _event_result(result: StringName) -> void:
	match result:
		&"gaze_warning":
			world.dog.face_observer(player.global_position)
		&"chicken_warning", &"dog_warning", &"duty_warning":
			world.show_warning(_events.warning_center, _events.warning_radius)
		&"chicken_hit", &"dog_hit", &"duty_hit", &"chicken_dodged", &"dog_dodged", &"duty_dodged":
			world.pulse_warning(_events.warning_center, _events.warning_radius)
			if result.ends_with("_hit"):
				player.push_from(_events.warning_center)
				_view_shake = 0.0 if _profile.reduced_motion else 0.21
		&"rope_moved":
			_event_relocate(&"rope_arrival", player.yaw)
		&"road_folded":
			_event_relocate(&"night_reentry", 0.0)
		&"ancestor_pending":
			farmer.stop_chase()
			_sound.cancel_incident_sounds()
			world.hide_warning()
			if mode != Mode.PLAYING:
				_set_mode(Mode.PLAYING)
			_inline_rope = false
		&"ancestor_meeting":
			hud.broadcast.dismiss_current()
			_ancestor_origin = _safe_at
			_ancestor_heading = player.yaw
			_event_relocate(&"ancestor_arrival", 0.0)
			world.show_ancestor(true)
			_set_mode(Mode.ANCESTOR)
			_panel("村级事务已升级", "吴家老祖会面", "老祖：你的事，村里都知道了。认个错，欠账另算。",
				[["认错，继续留在村里", &"ancestor_apologize", true], ["我不服", &"ancestor_refuse"]], false, false, true)
	_reply(result)


func _event_relocate(id: StringName, heading: float) -> void:
	player.relocate(world.event_anchors[id], heading)
	target = &""
	_safe_at = player.global_position
	_safe_heading = heading
	_reset_input()
	_inline_rope = false
	_event_fade = 0.17 if _profile.reduced_motion else 0.28
	hud.capture_fade(_event_fade * 2.1)


func _observe_records() -> void:
	while _observed_records < state.records.size():
		var id := state.records[_observed_records]
		_profile.remember_incident(id)
		if INCIDENT_RULES.has(id):
			_profile.remember_rule(INCIDENT_RULES[id])
		_observed_records += 1


func _recover_boundary() -> void:
	var at := player.global_position
	var flat := Vector2(at.x, at.z)
	if at.y < -3.0 or not Map.MAX_BOUNDS.grow(0.25).has_point(flat):
		player.relocate(_safe_at, _safe_heading)
		_reset_input()
	elif player.is_on_floor() and absf(at.y) < 0.20 and Map.MAX_BOUNDS.grow(-0.7).has_point(flat):
		_safe_at = at
		_safe_heading = player.yaw


func _poll_mobile_layout(delta: float) -> void:
	_screen_check -= delta
	if _screen_check > 0.0:
		return
	_screen_check = 0.15
	var safe_area := DisplayServer.get_display_safe_area()
	var orientation := DisplayServer.screen_get_orientation()
	if safe_area != _last_safe_area or orientation != _last_orientation:
		_last_safe_area = safe_area
		_last_orientation = orientation
		_reset_input()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_focused = false
		if is_instance_valid(_sound):
			_sound.set_world_running(false)
			_sound.stop_ui()
		if is_instance_valid(hud):
			_reset_input()
			if mode == Mode.PLAYING:
				_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_focused = true
		if is_instance_valid(hud):
			_reset_input()
			_sync_sound_context()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(hud):
		_back()


func _input(event: InputEvent) -> void:
	if not is_instance_valid(hud) or not _focused:
		return
	if event is InputEventKey:
		_keyboard(event)
	elif mode == Mode.PLAYING and _mobile:
		if event is InputEventScreenTouch:
			_touch_pressed(event)
		elif event is InputEventScreenDrag:
			_touch_dragged(event)
	elif mode == Mode.PLAYING and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_desktop_look += event.screen_relative


func _keyboard(event: InputEventKey) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_back()
		return
	if mode == Mode.GUIDE and event.is_action_pressed(&"guide"):
		_set_mode(Mode.PLAYING)
		get_viewport().set_input_as_handled()
		return
	if mode != Mode.PLAYING and event.pressed:
		if event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
			if hud.scroll_panel_page(1 if event.keycode == KEY_PAGEDOWN else -1):
				get_viewport().set_input_as_handled()
				return
	if mode != Mode.PLAYING or _mobile:
		if not _mobile and event.is_action_pressed(&"interact"):
			hud.confirm_focused()
			get_viewport().set_input_as_handled()
		return
	for action: StringName in MOVE_ACTIONS:
		if event.is_action(action):
			if event.pressed:
				_held[action] = true
			else:
				_held.erase(action)
			get_viewport().set_input_as_handled()
			return
	if event.is_action(&"sprint"):
		if event.pressed:
			_held[&"sprint"] = true
		else:
			_held.erase(&"sprint")
	elif event.is_action_pressed(&"guide"):
		_guide()
	elif event.is_action_pressed(&"jump"):
		intent.press(&"jump")
	elif event.is_action_pressed(&"interact"):
		intent.press(&"interact")


func _touch_pressed(event: InputEventScreenTouch) -> void:
	get_viewport().set_input_as_handled()
	if not event.pressed or event.canceled:
		intent.release(event.index)
		return
	var action := hud.touches.action_at(event.position)
	match action:
		&"move":
			if intent.claim(event.index, action):
				intent.drag(event.index, event.position, hud.touches.center(), 50.0)
		&"look":
			intent.claim(event.index, action)
		&"pause":
			_pause()
		&"guide":
			if _inline_rope:
				_inline_rope = false
			else:
				_guide()
		&"sprint":
			if intent.claim(event.index, action):
				intent.toggle_sprint()
		&"jump", &"interact":
			if intent.claim(event.index, action):
				intent.press(action)


func _touch_dragged(event: InputEventScreenDrag) -> void:
	get_viewport().set_input_as_handled()
	intent.drag(event.index, event.position, hud.touches.center(), 50.0)
	intent.add_look(event.index, event.screen_relative)


func _consume_look() -> Vector2:
	var amount := _desktop_look * 0.0025
	_desktop_look = Vector2.ZERO
	if _mobile:
		var display_size := DisplayServer.window_get_size()
		if display_size.x < 2 or display_size.y < 2:
			display_size = Vector2i(get_viewport().get_visible_rect().size)
		amount = intent.consume_look() * (PI / (0.8 * maxf(1.0, minf(display_size.x, display_size.y))))
	return amount * _mouse_sensitivity


func _move() -> Vector2:
	if _mobile:
		return intent.move
	return Vector2(float(_held.has(&"wu_right")) - float(_held.has(&"wu_left")),
		float(_held.has(&"wu_back")) - float(_held.has(&"wu_forward"))).limit_length(1.0)


func _reset_input() -> void:
	intent.reset()
	_pending = &""
	_held.clear()
	_desktop_look = Vector2.ZERO
	if is_instance_valid(player):
		player.pause_motion()
	if is_instance_valid(hud) and hud.touches:
		hud.touches.update_safe_area()


func _set_mode(next: Mode) -> void:
	mode = next
	_inline_rope = false
	_actions.clear()
	_pending = &""
	if mode != Mode.PANEL:
		_panel_target = &""
		_pursuit_panel = false
	hud.dismiss()
	hud.capture_fade(0.0)
	hud.show_hud(mode not in [Mode.TITLE, Mode.ENDING])
	_sync_sound_context()
	hud.broadcast.set_world_visible(mode == Mode.PLAYING or _pursuit_panel)
	_reset_input()
	if DisplayServer.get_name() != "headless" and not _mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode == Mode.PLAYING else Input.MOUSE_MODE_VISIBLE


func _title() -> void:
	_ending_report = null
	_ending_details = false
	_set_mode(Mode.TITLE)
	_sound.reset_world()
	world.hide_warning()
	world.show_ancestor(false)
	world.set_light_phase(Rules.START_MINUTE, 0.0)
	_title_confirm = false
	_show_title_choices()


func _show_title_choices() -> void:
	_actions.assign([&"start", &"archive", &"quit"])
	hud.show_title()


func _start() -> void:
	_ending_report = null
	_ending_details = false
	_sound.reset_world()
	hud.broadcast.clear()
	state = Rules.new()
	_events = Events.new(tuning)
	_observed_records = 0
	_event_fade = 0.0
	_view_shake = 0.0
	world.hide_warning()
	world.show_ancestor(false)
	world.set_light_phase(Rules.START_MINUTE, 0.0)
	_spawn_people()
	world.dog.reset_pose(world.dog_heading)
	_sync_life_targets()
	_set_mode(Mode.PLAYING)
	if _mobile:
		hud.tell("外来人员临时须知", "左侧摇杆移动，右侧空白处滑动转镜。走到吴主任前点击互动。", 5.0)
	else:
		hud.tell("外来人员临时须知", "WASD 移动，鼠标转向，E 互动。车票 50 元，先找吴主任。", 5.0)


func _panel(kicker: String, title: String, body: String, options: Array,
		wide := false, danger := false, side := false, seal := "", ink := Style.RED) -> void:
	_actions.clear()
	for option: Array in options:
		_actions.append(option[1])
	hud.show_panel(kicker, title, body, options, wide, danger, side, seal, ink)
	_play_sound(&"tap")


func _open_target(id: StringName) -> void:
	if TARGET_RULES.has(id):
		_profile.remember_rule(TARGET_RULES[id])
	if id == &"red_rope":
		if state.records.has(&"e04"):
			_reply(&"event_done")
		else:
			_inline_rope = true
		return
	if state.heat >= 2 and id in [&"shop", &"cane", &"water_shelf", &"dog"]:
		_reply(&"busy")
		return
	if Errands.CARGO_POINTS.has(id) or Errands.WORK_POINTS.has(id):
		_commit_interaction(id)
		return
	_set_mode(Mode.PANEL)
	_panel_target = id
	_pursuit_panel = state.heat >= 2
	if LifePanels.provides_target(id):
		_show_life_panel(id)
		return
	match id:
		&"station":
			_panel("吴家村客车站", "离村手续", "末班车于 18:00 停办。请备好车票，办结欠款与村民关注。",
				[["出示车票并乘车", &"board", true], ["再等等", &"back"]])
		&"chicken":
			_panel("老槐树广场  /  村规第六条", "村口鸡切磋", "鸡有八成把握。申请生效后请留意地上的警示圈。",
				[["提交切磋申请", &"chicken", true], ["离开", &"back"]], false, true)
		&"ancestor_scroll":
			_panel("吴家祠堂  /  村规第四条", "访客登记簿", "页角标着：请勿询问老祖的出生年份。",
				[["他老人家多大了？", &"ancestor_scroll", true], ["离开", &"back"]], false, true)
		&"cane":
			_panel("集体生产物资  /  村规第一条", "偷甘蔗一根罚款 200 元",
				"田埂上的这一根伸手就能拿到。村委会以根计费。",
				[["我就拿一根", &"take_cane", true], ["算了，走吧", &"back"]], false, true)


func _show_life_panel(id: StringName) -> void:
	var page := LifePanels.describe(id, state)
	if not page.is_empty():
		_panel(page[0], page[1], page[2], page[3], page.size() > 4 and page[4], page.size() > 5 and page[5])


func _active_interaction() -> StringName:
	if state.carrying_cane and state.heat < 2:
		world.active_targets[&"farmer"] = farmer.global_position
	else:
		world.active_targets.erase(&"farmer")
	return _finder.select(player, player.facing(), world.active_targets, tuning.interaction_distance,
		world.cane_prop.visible)


func _sync_life_targets() -> void:
	var cargo: Array[StringName] = []
	var work: Array[StringName] = []
	for id: StringName in Errands.CARGO_POINTS:
		if state.errands.cargo_needed(id):
			cargo.append(id)
	for id: StringName in Errands.WORK_POINTS:
		if state.errands.work_needed(id):
			work.append(id)
	world.set_life_targets(not state.records.has(&"e01"), cargo, work)
	player.display_cane(state.carrying_cane)


func _back() -> void:
	match mode:
		Mode.PLAYING:
			if _inline_rope:
				_inline_rope = false
			else:
				_pause()
		Mode.PANEL, Mode.GUIDE: _set_mode(Mode.PLAYING)
		Mode.PAUSE:
			if _pause_page == &"root":
				_set_mode(Mode.PLAYING)
			else:
				_pause()
		Mode.ENDING:
			if _ending_details:
				_show_ending(false)
		Mode.TITLE:
			if _title_confirm:
				_title()
			else:
				_ask_quit()


func _pause() -> void:
	_set_mode(Mode.PAUSE)
	_pause_page = &"root"
	_panel("暂停", "村里稍等", "村里的时间已暂停。",
		[["继续", &"back", true], ["设置", &"settings"], ["重开本局", &"ask_retry"], ["回到标题", &"ask_title"]])


func _ask_quit() -> void:
	_title_confirm = true
	_panel("吴家村村委会", "退出游戏？", "下次进入时从村口重新开始。",
		[["退出", &"quit_confirm", true], ["返回", &"title_back"]], false, true)


func _guide() -> void:
	_set_mode(Mode.GUIDE)
	_show_guide(&"guide_rules")


func _show_guide(page: StringName) -> void:
	var title := "外来人员临时居住须知"
	var content := "\n".join(RulePanels.RULES)
	var tabs := [["返回村庄", &"back", true]]
	if page != &"guide_rules":
		tabs.append(["村规", &"guide_rules"])
	if page != &"guide_tasks":
		tabs.append(["委托", &"guide_tasks"])
	if page != &"guide_records":
		tabs.append(["事故记录", &"guide_records"])
	match page:
		&"guide_rules":
			for id: StringName in RulePanels.RULE_IDS:
				_profile.remember_rule(id)
		&"guide_tasks":
			title = "委托  ·  善举 %d / 3" % state.good_deeds.size()
			content = RulePanels.tasks(state)
		&"guide_records":
			title = "本局事故记录"
			content = LifePanels.record_text(state)
	_panel("吴家村村委会", title, content, tabs, true)


func _show_archive() -> void:
	_title_confirm = true
	_panel("吴家村村委会", "村民档案", "已阅村规  %d / 7\n\n%s" % [
		_profile.rules.size(), RulePanels.collection(_profile.incidents, _profile.endings)],
		[["返回", &"title_back", true]], true)


func _resolve_ancestor(action: StringName) -> void:
	if mode != Mode.ANCESTOR:
		return
	var result := state.apply(action)
	if result == &"ancestor_refused":
		_finish()
	elif result == &"ancestor_apologized":
		world.show_ancestor(false)
		player.relocate(_ancestor_origin, _ancestor_heading)
		_safe_at = _ancestor_origin
		_safe_heading = _ancestor_heading
		_set_mode(Mode.PLAYING)
		_reply(result)


func _queue(action: StringName) -> void:
	if _pending == &"" and _actions.has(action):
		_pending = action


func _choose(action: StringName) -> void:
	if not _actions.has(action):
		return
	match action:
		&"start", &"retry":
			_start()
		&"quit":
			_ask_quit()
		&"quit_confirm":
			get_tree().quit()
		&"title_back":
			_title()
		&"archive":
			_show_archive()
		&"ending_summary", &"ending_records":
			_show_ending(action == &"ending_records")
		&"guide_rules", &"guide_tasks", &"guide_records":
			_show_guide(action)
		&"ancestor_apologize", &"ancestor_refuse":
			_resolve_ancestor(action)
		&"back":
			_back()
		&"menu":
			player.relocate(world.start, world.start_heading)
			_title()
		&"settings", &"mute", &"sensitivity", &"volume", &"effect_volume", &"fullscreen", &"motion", &"quality":
			_settings(action)
		&"pause_menu":
			_pause()
		&"ask_retry", &"ask_title":
			_pause_page = &"confirm"
			_panel("暂停", "确定结束本局？", "本局现金和委托将重置。已发现的事故保存在村民档案。",
				[["确定", &"retry" if action == &"ask_retry" else &"menu", true],
				["取消", &"pause_menu"]], false, true)
		_:
			_world_choice(action)


func _resolved_profile_path() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--profile-path="):
			return arg.trim_prefix("--profile-path=")
	return profile_path


func _apply_preferences() -> void:
	_sound_enabled = not _profile.muted
	_mouse_sensitivity = _profile.sensitivity
	AudioServer.set_bus_mute(0, not _sound_enabled or is_zero_approx(_profile.volume))
	AudioServer.set_bus_volume_linear(0, maxf(_profile.volume, 0.001))
	_sound.set_effect_volume(_profile.effect_volume)
	if _mobile:
		get_viewport().scaling_3d_scale = 0.75 if _profile.low_quality else 1.0
	if not _mobile and DisplayServer.get_name() != "headless":
		var next := DisplayServer.WINDOW_MODE_FULLSCREEN if _profile.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != next:
			DisplayServer.window_set_mode(next)


func _settings(action: StringName) -> void:
	_pause_page = &"settings"
	match action:
		&"mute":
			_profile.set_preferences(_sound_enabled, _mouse_sensitivity)
		&"sensitivity":
			var next := _mouse_sensitivity + 0.5 if _mouse_sensitivity < 1.9 else 0.5
			_profile.set_preferences(_profile.muted, next)
		&"volume":
			var next := _profile.volume - 0.25 if _profile.volume >= 0.24 else 1.0
			_profile.set_preferences(_profile.muted, _mouse_sensitivity, next)
		&"effect_volume":
			var next := _profile.effect_volume - 0.25 if _profile.effect_volume >= 0.24 else 1.0
			_profile.set_preferences(_profile.muted, _mouse_sensitivity, null, null, null, next)
		&"quality":
			_profile.set_preferences(_profile.muted, _mouse_sensitivity, null, null, null, null, not _profile.low_quality)
		&"motion":
			_profile.set_preferences(_profile.muted, _mouse_sensitivity, null, null, not _profile.reduced_motion)
		&"fullscreen":
			_profile.set_preferences(_profile.muted, _mouse_sensitivity, null, not _profile.fullscreen)
	_apply_preferences()
	var options := [["声音  ·  " + ("开启" if _sound_enabled else "关闭"), &"mute"],
		["主音量  %d%%" % roundi(_profile.volume * 100.0), &"volume"],
		["音效与广播音量  %d%%" % roundi(_profile.effect_volume * 100.0), &"effect_volume"],
		["镜头灵敏度  ×%.2f" % _mouse_sensitivity, &"sensitivity"],
		["镜头震动  ·  " + ("关闭" if _profile.reduced_motion else "开启"), &"motion"]]
	if _mobile:
		options.append(["画质  ·  " + ("低" if _profile.low_quality else "标准"), &"quality"])
	else:
		options.append(["显示  ·  " + ("全屏" if _profile.fullscreen else "窗口"), &"fullscreen"])
	options.append(["返回", &"pause_menu"])
	_panel("暂停", "操作与声音", "每按一次切到下一档，设置会保存在本机。", options)


func _world_choice(action: StringName) -> void:
	if mode != Mode.PANEL or _panel_target == &"":
		return
	var id := _active_interaction()
	if id != _panel_target:
		_set_mode(Mode.PLAYING)
		_reply(&"unavailable")
		return
	if action == &"submenu_back":
		_show_life_panel(id)
		return
	if LifePanels.provides_page(action):
		_show_life_panel(action)
		return
	if action == &"resident_application":
		_panel("吴家村村委会", "申请成为新村民", "三件善举已记在村务册上。结清欠款并解除关注后，可领试用村民证。",
			[["提交申请", &"apply_resident", true], ["稍后再来", &"submenu_back"]])
		return
	if action in EVENT_TARGETS:
		var result := _events.request(state, action, world.targets[action])
		_set_mode(Mode.PLAYING)
		_event_result(result)
		return
	if action == &"cargo_status":
		_set_mode(Mode.PLAYING)
		_reply(&"cargo_incomplete")
		return
	_commit_interaction(action)


func _commit_interaction(action: StringName) -> void:
	var result := state.apply(action)
	match result:
		&"left", &"late", &"resident":
			_finish()
			return
		&"cane_returned", &"surrendered", &"duty_completed":
			farmer.stop_chase()
		&"dog_fed":
			world.dog.feed(player.global_position)
	_sync_life_targets()
	if mode != Mode.PLAYING:
		_set_mode(Mode.PLAYING)
	if result in [&"water_bought", &"water_taken", &"drink_bought"]:
		player.drink(result == &"drink_bought")
	_observe_records()
	_reply(result, action)


func _finish() -> void:
	if state.reason == &"late":
		_events.cancel_warning(state, &"pulse_deadline")
	_set_mode(Mode.ENDING)
	_sound.reset_world()
	world.hide_warning()
	world.show_ancestor(false)
	_observe_records()
	_ending_report = Ending.new(state)
	_profile.remember_ending(_ending_report.id)
	_show_ending(false)
	_play_sound(&"stamp")


func _show_ending(details: bool) -> void:
	if mode != Mode.ENDING or not _ending_report:
		return
	_ending_details = details
	var options := [["再试一次", &"retry", true], ["返回标题", &"menu"]]
	var title := _ending_report.title
	var body := _ending_report.summary
	if details:
		title = "本局事故记录"
		body = _ending_report.records
		options.append(["返回结算", &"ending_summary"])
	else:
		options.append(["查看本局事故", &"ending_records"])
	_panel("吴家村村委会  /  处理结果", title, body, options, true, false, false,
		_ending_report.seal, _ending_report.ink)


func _reply(result: StringName, action: StringName = &"") -> void:
	hud.broadcast.announce(result)
	var reply := LifePanels.feedback(result, state, action)
	if reply.is_empty():
		reply = RulePanels.FEEDBACK.get(result, REPLIES.get(result, []))
	if reply.is_empty():
		return
	hud.tell(reply[0], reply[1], 4.4)
	match result:
		&"cane_taken", &"chasing": _play_sound(&"alarm")
		&"water_taken", &"water_bought", &"water_paid": _play_sound(&"tally")
		&"chicken_warning": _sound.spatial_cue(&"hen_call", _events.warning_center)
		&"dog_warning", &"duty_warning": _sound.spatial_cue(&"dog_bark", _events.warning_center)
		&"chicken_hit", &"chicken_dodged":
			if result == &"chicken_hit":
				_sound.spatial_cue(&"impact", _events.warning_center)
			_sound.reply_hen(_events.warning_center)
		&"dog_hit", &"duty_hit": _sound.spatial_cue(&"impact", _events.warning_center)
		&"dog_dodged", &"duty_dodged": _play_sound(&"good")
		&"sky_changed": _play_sound(&"sky_waver")
		&"rope_moved", &"road_folded": _play_sound(&"rope_warp")
		&"ancestor_pending": pass
		&"delivered", &"bought", &"cane_returned", &"escaped", &"dog_fed": _play_sound(&"good")
		&"cargo_delivered", &"work_paid", &"duty_completed", &"sausage_bought", &"drink_bought": _play_sound(&"good")
		&"captured": _play_sound(&"stamp")
		_: _play_sound(&"tap")


func _play_sound(id: StringName) -> void:
	if _focused and _sound_enabled:
		_sound.cue(id)


func _sync_sound_context() -> void:
	_sound.set_world_running(_focused and (mode == Mode.PLAYING or _pursuit_panel))
	_sound.set_night(state.elapsed >= Rules.STATION_CLOSE)


func _refresh_hud() -> void:
	_sync_sound_context()
	hud.broadcast.set_world_visible(mode == Mode.PLAYING or _pursuit_panel)
	var attention := ""
	if farmer.rules.phase == Chase.Phase.CHASE:
		attention = "吴大爷正在追捕"
	elif farmer.rules.phase == Chase.Phase.SEARCH:
		attention = "吴大爷正在搜索"
	if state.heat >= 4:
		attention = "村级事务已升级"
	var prompt: String = TARGET_LABELS.get(target, "")
	if _inline_rope:
		prompt = "确定拉红绳？再按互动，指南取消" if _mobile else "确定拉红绳？E 确认  /  Esc 取消"
	var walking := mode == Mode.PLAYING
	var destination := Guidance.destination(state) if walking else &""
	hud.refresh(state, prompt, attention, walking, destination)
	hud.update_navigation(player.global_position, player.facing(), destination,
		world.targets.get(destination, Vector3.ZERO), target == destination, walking)
	if _mobile:
		hud.touches.move = intent.move
		hud.touches.sprinting = intent.sprinting
		hud.touches.queue_redraw()
