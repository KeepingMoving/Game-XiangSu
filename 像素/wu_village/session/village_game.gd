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
	&"last_call": ["村广播  ·  末班车", "请还未上车的游客尽快办理手续。"],
	&"unavailable": ["暂无法办理", "请查看当前任务或返回村庄。"],
	&"busy": ["村民正在追捕", "普通委托暂缓。可去服务点主动投案处理。"],
}

enum Mode { TITLE, PLAYING, PANEL, PAUSE, GUIDE, CAPTURE, ENDING }

@export var tuning: Tuning
@export var village_navigation: NavigationMesh
@export var player_visual: Script
@export var farmer_visual: Script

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


func _ready() -> void:
	_mobile = OS.has_feature("android") or OS.has_feature("ios") or OS.get_cmdline_user_args().has("--touch-preview")
	if _mobile:
		Engine.max_fps = 30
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
	hud.chosen.connect(_queue)
	_sound = Sound.new()
	add_child(_sound)
	_sound.build()
	_spawn_people()
	player.relocate(world.start, -0.16)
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
	if advancing:
		var tick := state.advance(delta, tuning.warning_seconds)
		if tick == &"late":
			_finish()
			return
		_reply(tick)
	if _pending != &"":
		var action := _pending
		_pending = &""
		_choose(action)
	if mode == Mode.CAPTURE:
		_capture_left -= delta
		hud.capture_fade(smoothstep(1.03, 0.19, _capture_left))
		if _capture_left <= 0.0:
			player.relocate(world.start, -0.75)
			_safe_at = world.start
			_safe_heading = -0.75
			_set_mode(Mode.PLAYING)
			_reply(&"captured")
		_refresh_hud()
		return
	if mode == Mode.PLAYING:
		player.turn(_consume_look())
		player.tick(delta, _move(), intent.sprinting if _mobile else _held.has(&"sprint"),
			intent.consume(&"jump"), state.drink_seconds > 0.0)
		var actual := player.get_real_velocity()
		_sound.step(delta, Vector2(actual.x, actual.z).length(), player.is_on_floor())
		_recover_boundary()
		target = _active_interaction()
		if intent.consume(&"interact") and target != &"":
			_open_target(target)
	if mode == Mode.PLAYING or _pursuit_panel:
		world.dog.tick(delta)
		var chase := farmer.tick(delta, player.global_position, state.heat)
		match chase:
			&"captured":
				if state.apply(&"captured") == &"captured":
					_capture_left = 1.25
					_set_mode(Mode.CAPTURE)
					_reply(&"captured")
			&"escaped":
				var outcome := state.apply(&"escaped")
				if outcome == &"search_again":
					farmer.continue_search()
				_reply(outcome)
			_:
				_reply(chase)
	if advancing:
		hud.tick(delta)
	_refresh_hud()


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
		if is_instance_valid(hud):
			_reset_input()
			if mode == Mode.PLAYING:
				_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_focused = true
		if is_instance_valid(hud):
			_reset_input()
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
	_actions.clear()
	_pending = &""
	if mode != Mode.PANEL:
		_panel_target = &""
		_pursuit_panel = false
	hud.dismiss()
	hud.capture_fade(0.0)
	hud.show_hud(mode not in [Mode.TITLE, Mode.ENDING])
	_reset_input()
	if DisplayServer.get_name() != "headless" and not _mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode == Mode.PLAYING else Input.MOUSE_MODE_VISIBLE


func _title() -> void:
	_set_mode(Mode.TITLE)
	_title_confirm = false
	_actions.assign([&"start", &"quit"])
	hud.show_title()


func _start() -> void:
	state = Rules.new()
	_spawn_people()
	world.dog.reset_pose(world.dog_heading)
	_sync_life_targets()
	_set_mode(Mode.PLAYING)
	if _mobile:
		hud.tell("外来人员临时须知", "左侧摇杆移动，右侧空白处滑动转镜。走到吴主任前点击互动。", 5.0)
	else:
		hud.tell("外来人员临时须知", "WASD 移动，鼠标转向，E 互动。车票 50 元，先找吴主任。", 5.0)


func _panel(kicker: String, title: String, body: String, options: Array,
		wide := false, danger := false) -> void:
	_actions.clear()
	for option: Array in options:
		_actions.append(option[1])
	hud.show_panel(kicker, title, body, options, wide, danger)
	_play_sound(&"tap")


func _open_target(id: StringName) -> void:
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
		Mode.PLAYING: _pause()
		Mode.PANEL, Mode.GUIDE: _set_mode(Mode.PLAYING)
		Mode.PAUSE:
			if _pause_page == &"root":
				_set_mode(Mode.PLAYING)
			else:
				_pause()
		Mode.TITLE:
			if _title_confirm:
				_title()
			else:
				_ask_quit()


func _pause() -> void:
	_set_mode(Mode.PAUSE)
	_pause_page = &"root"
	_panel("暂停", "村里稍等", "松开旧按键或触点，继续后重新操作。",
		[["继续", &"back", true], ["设置", &"settings"], ["重开本局", &"ask_retry"], ["回到标题", &"ask_title"]])


func _ask_quit() -> void:
	_title_confirm = true
	_panel("吴家村村委会", "退出游戏？", "下次进入时从村口重新开始。",
		[["退出", &"quit_confirm", true], ["返回", &"title_back"]], false, true)


func _guide() -> void:
	_set_mode(Mode.GUIDE)
	_panel("吴家村村委会", "外来人员临时居住须知",
		"一、甘蔗属于集体生产物资。偷一根罚款二百元。\n二、大黄不喜欢眼神交流，喂食不在此限。\n三、拿货先付钱。\n七、十八点停止办理上车。\n\n善举 %d / 3\n%s" % [
			state.good_deeds.size(), LifePanels.record_text(state)],
		[["返回村庄", &"back", true]], true)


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
		&"back":
			_back()
		&"menu":
			player.relocate(world.start, -0.16)
			_title()
		&"settings", &"mute", &"sensitivity":
			_settings(action)
		&"pause_menu":
			_pause()
		&"ask_retry", &"ask_title":
			_pause_page = &"confirm"
			_panel("暂停", "确定结束本局？", "本局现金、委托和事故记录将随本局结束。",
				[["确定", &"retry" if action == &"ask_retry" else &"menu", true],
				["取消", &"pause_menu"]], false, true)
		_:
			_world_choice(action)


func _settings(action: StringName) -> void:
	_pause_page = &"settings"
	if action == &"mute":
		_sound_enabled = not _sound_enabled
		AudioServer.set_bus_mute(0, not _sound_enabled)
	elif action == &"sensitivity":
		_mouse_sensitivity = 1.5 if _mouse_sensitivity < 1.1 else (0.65 if _mouse_sensitivity > 1.2 else 1.0)
	_panel("暂停", "操作与声音", "设置在当前游戏进程内生效。",
		[["声音  ·  " + ("开启" if _sound_enabled else "关闭"), &"mute"],
		["镜头灵敏度  ×%.2f" % _mouse_sensitivity, &"sensitivity"], ["返回", &"pause_menu"]])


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
	if action == &"cargo_status":
		_set_mode(Mode.PLAYING)
		_reply(&"cargo_incomplete")
		return
	_commit_interaction(action)


func _commit_interaction(action: StringName) -> void:
	var result := state.apply(action)
	match result:
		&"left", &"late":
			_finish()
			return
		&"cane_taken", &"water_taken":
			farmer.start_chase(player.global_position)
		&"cane_returned", &"surrendered", &"duty_completed":
			farmer.stop_chase()
		&"dog_fed":
			world.dog.feed(player.global_position)
	_sync_life_targets()
	if mode != Mode.PLAYING:
		_set_mode(Mode.PLAYING)
	if result in [&"water_bought", &"water_taken", &"drink_bought"]:
		player.drink(result == &"drink_bought")
	_reply(result, action)


func _finish() -> void:
	_set_mode(Mode.ENDING)
	var left := state.reason == &"left"
	var title := "活着离开吴家村" if left else "吴家村不养闲人"
	var verdict := "经核验，您仍为普通人。" if left else "末班车已收工。请明日再来。"
	var elapsed := floori(state.elapsed)
	var body := "%s\n\n剩余现金  ¥%d       欠款  ¥%d\n游玩时间  %d 分 %02d 秒      善举  %d / 3\n%s" % [
		verdict, state.cash, state.debt, floori(elapsed / 60.0), elapsed % 60,
		state.good_deeds.size(), LifePanels.record_text(state)]
	_panel("吴家村村委会  /  处理结果", title, body,
		[["再试一次", &"retry", true], ["返回标题", &"menu"]], true)
	_play_sound(&"stamp")


func _reply(result: StringName, action: StringName = &"") -> void:
	var reply := LifePanels.feedback(result, state, action)
	if reply.is_empty():
		reply = REPLIES.get(result, [])
	if reply.is_empty():
		return
	hud.tell(reply[0], reply[1], 4.4)
	match result:
		&"cane_taken", &"water_taken", &"chasing", &"last_call": _play_sound(&"alarm")
		&"delivered", &"bought", &"cane_returned", &"escaped", &"dog_fed": _play_sound(&"good")
		&"cargo_delivered", &"work_paid", &"duty_completed", &"sausage_bought", &"drink_bought": _play_sound(&"good")
		&"captured": _play_sound(&"stamp")
		_: _play_sound(&"tap")


func _play_sound(id: StringName) -> void:
	if _sound_enabled:
		_sound.cue(id)


func _refresh_hud() -> void:
	var attention := ""
	if farmer.rules.phase == Chase.Phase.CHASE:
		attention = "吴大爷正在追捕"
	elif farmer.rules.phase == Chase.Phase.SEARCH:
		attention = "吴大爷正在搜索"
	hud.refresh(state, TARGET_LABELS.get(target, ""), attention, mode == Mode.PLAYING)
	if _mobile:
		hud.touches.move = intent.move
		hud.touches.sprinting = intent.sprinting
		hud.touches.queue_redraw()
