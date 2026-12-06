extends Node3D

const Island := preload("res://pawn/world/island.gd")
const Player := preload("res://pawn/actors/player.gd")
const Ram := preload("res://pawn/actors/ram.gd")
const Ledger := preload("res://pawn/rules/run_state.gd")
const Overlay := preload("res://pawn/ui/pawn_hud.gd")
const Landmarks := {
	"stamp": "铜印", "dock": "渡口印台", "bell": "封装银铃", "name": "牧人真名",
	"contract": "无名石契", "upgrade": "灯签匣", "exit": "归航渡船"
}

enum Mode { SHOP, FIELD, PAUSED, UPGRADE, RESULT }
var mode := Mode.SHOP
var run := Ledger.new()
var overlay := Overlay.new()
var chime := preload("res://pawn/ui/counter_chime.gd").new()
var island: Island
var player: Player
var ram: Ram
var overlook := Camera3D.new()
var ticket_seed := 137
var hp := 3
var blocks := 0
var lantern := false
var mod_id := ""
var grace := 0.0
var afterglow := 0.0
var gaze := 0.0
var bell_cooldown := 0.0
var waypoint := ""
var _ui_time := 0.0
var _ram_lure_time := 0.0
var _profile_ok := true
var _had_mouse_capture := false
@export_storage var profile_path := "user://pawn_profile.cfg"

func _ready() -> void:
	_profile_ok = run.load_profile(profile_path)
	get_window().focus_exited.connect(_on_focus_lost)
	add_child(overlook)
	add_child(chime)
	add_child(overlay)
	overlay.embark.connect(_embark)
	overlay.reroll.connect(_next_ticket)
	overlay.resume_run.connect(_resume)
	overlay.abandon_run.connect(func(): _finish(false))
	overlay.back_to_shop.connect(_return_to_counter)
	overlay.choose_upgrade.connect(_install_mod)
	_shop()
	var sdk := get_node_or_null("/root/Zaohua")
	if sdk != null:
		sdk.game_loaded.call_deferred()

func _free_actor(actor: Node) -> void:
	if is_instance_valid(actor):
		remove_child(actor)
		actor.queue_free()

func _setup_island() -> void:
	_free_actor(island)
	island = Island.new()
	island.world_seed = ticket_seed
	add_child(island)
	overlook.global_position = island.cover_camera_position()
	overlook.look_at(island.cover_camera_target())
	overlook.fov = 56
	overlook.current = true

func _shop() -> void:
	mode = Mode.SHOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_free_actor(player)
	_free_actor(ram)
	player = null
	ram = null
	_setup_island()
	var clause := "铃库南门封石 · 北门可通" if ticket_seed % 2 else "铃库北门封石 · 南门可通"
	overlay.shop("当票  %04d    /    %s" % [ticket_seed, clause], run.wallet, run.ever_cleared)
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		overlay.temporary_ledger()
	if not _profile_ok:
		overlay.result("账册暂时无法读取", run.last_error + "\n恢复账册或开启本地存储后，可翻回柜台重试。")

func _return_to_counter() -> void:
	if not _profile_ok:
		_profile_ok = run.load_profile(profile_path)
	_shop()

func _next_ticket() -> void:
	ticket_seed = (ticket_seed + 173) % 10000
	_shop()

func _embark() -> void:
	if mode != Mode.SHOP or not _profile_ok:
		return
	if not run.start_run(ticket_seed):
		overlay.result("当票暂无法签发", run.last_error)
		return
	hp = 3
	blocks = 0
	gaze = 0
	grace = 2
	bell_cooldown = 0
	afterglow = 0
	_ram_lure_time = 0
	lantern = false
	mod_id = ""
	waypoint = "stamp"
	player = Player.new()
	player.position = island.spawn_position()
	add_child(player)
	ram = Ram.new()
	ram.target = player
	ram.position = island.ram_spawn()
	add_child(ram)
	ram.player_hit.connect(_hurt)
	ram.wall_struck.connect(func(p: Vector3): island.break_at(p))
	_resume()
	overlay.note("先循引路标找铜印。按 F 举灯，可看清附近脆岩。")

func _set_motion(active: bool) -> void:
	_had_mouse_capture = false
	player.controls_enabled = active
	player.set_physics_process(active)
	ram.set_physics_process(active)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if active else Input.MOUSE_MODE_VISIBLE

func _resume() -> void:
	mode = Mode.FIELD
	overlay.field()
	_set_motion(true)
	_update_hud()

func _pause() -> void:
	mode = Mode.PAUSED
	_set_motion(false)
	overlay.pause_menu()

func _on_focus_lost() -> void:
	if mode == Mode.FIELD:
		_pause()

func _install_mod(id: String) -> void:
	if mode != Mode.UPGRADE:
		return
	mod_id = id
	island.set_collected("upgrade")
	_resume()
	overlay.note("余辉签已装好：熄灯后仍可显迹。" if id == "glow" else "引羊签已装好：点灯时，可以把羊引向准星落点。")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode
		if key == KEY_ESCAPE or key == KEY_P:
			if mode == Mode.FIELD:
				_pause()
			elif mode == Mode.PAUSED:
				_resume()
			return
		if mode != Mode.FIELD:
			return
		match key:
			KEY_E: _interact()
			KEY_F: _toggle_lamp()
			KEY_Q: _ring()
			KEY_TAB, KEY_G: _cycle_waypoint()
			KEY_J: _strike()
			KEY_K: _place()
	elif mode == Mode.FIELD and event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_strike()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_place()

func _toggle_lamp() -> void:
	lantern = not lantern
	chime.ring("lamp")
	player.set_lamp(lantern)
	afterglow = 3.5 if not lantern and mod_id == "glow" else 0.0
	island.lamp_changed(lantern or afterglow > 0)
	if lantern and mod_id == "lure":
		var hit := player.aim_hit(20)
		var point: Vector3 = hit.get("position", player.global_position - player.global_basis.z * 8.0)
		ram.distract(point)
		_ram_lure_time = 5.0
	_update_hud()

func _ring() -> void:
	if not run.has_bell:
		overlay.note("先找到封装银铃。")
		return
	if bell_cooldown > 0:
		overlay.note("余音未散，稍后可再引一次。")
		return
	if not run.bell_open:
		run.unseal_bell()
	chime.ring("bell")
	var hit := player.aim_hit(20)
	var spot: Vector3 = hit.get("position", player.global_position - player.global_basis.z * 8.0)
	ram.distract(spot)
	_ram_lure_time = 4.5
	bell_cooldown = 4.5
	overlay.note("铃声引向准星落点。开封银铃可交割 1 两。")
	_update_hud()

func _strike() -> void:
	var hit := player.aim_hit(4.0)
	if hit.is_empty():
		return
	if hit.collider == ram:
		ram.strike()
	elif island.break_at(hit.position - hit.normal * 0.12):
		blocks += 1
		chime.ring("rock")
		overlay.note("取下了一块岩石。朝空地按右键可放下。")
	_update_hud()

func _place() -> void:
	if blocks <= 0:
		overlay.note("先用左键从有裂纹的墙上取石。")
		return
	var hit := player.aim_hit(4.5)
	if hit.is_empty():
		return
	var point: Vector3 = hit.position + hit.normal * 0.47
	if Vector2(point.x - player.position.x, point.z - player.position.z).length() < 0.9 and absf(point.y-player.position.y) < 2.0:
		return
	if island.place_at(point):
		blocks -= 1
		overlay.note("石块已放稳，现在可以垫脚或遮挡视线。")
	_update_hud()

func _can_visit(id: String) -> bool:
	match id:
		"stamp": return not run.has_stamp and not run.dock_open
		"dock": return not run.dock_open
		"bell": return not run.has_bell
		"name": return not run.has_name and not run.contract_done
		"contract": return not run.contract_done
		"upgrade": return mod_id.is_empty()
	return true

func _nearby() -> String:
	var result := ""
	var best := 3.7
	var eye := player.global_position + Vector3.UP * 1.25
	for id: String in Landmarks:
		if not _can_visit(id):
			continue
		var point := island.ticket_position(id)
		var offset := point - eye
		var distance := offset.length()
		if distance >= best or (distance > 1.5 and -player.global_basis.z.dot(offset.normalized()) < 0.05):
			continue
		var query := PhysicsRayQueryParameters3D.create(eye, point, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and Vector3(hit.position).distance_to(point) > 1.1:
			continue
		best = distance
		result = id
	return result

func _interact() -> void:
	var id := _nearby()
	match id:
		"stamp":
			if run.take_stamp():
				chime.ring("take")
				island.set_collected(id)
				waypoint = "dock"
				overlay.note("拿到铜印。回渡口盖印，就能随时离开。")
		"dock":
			if run.open_dock():
				chime.ring("seal")
				island.set_dock_open()
				waypoint = "bell" if not run.has_bell else "name"
				overlay.note("回程戳已盖。登船可结算，也可以去找银铃和真名。")
			else: overlay.note("印台缺一枚铜印。按 Tab 切换引路目标。")
		"bell":
			if run.take_bell():
				chime.ring("take")
				island.set_collected(id)
				overlay.note("封装银铃值 3 两。按 Q 拆封引羊，价值降为 1 两。")
		"name":
			if run.find_name():
				chime.ring("take")
				island.set_collected(id)
				waypoint = "contract"
				overlay.note("你读到了被抹去的名字「阿楝」。把它刻回石契。")
		"contract":
			if run.fulfill_contract():
				chime.ring("seal")
				island.set_collected(id)
				waypoint = _return_waypoint()
				overlay.note("主契已还。牧人叫出了自己的名字，首通已写入总账。")
			else: overlay.note(run.last_error if not run.last_error.is_empty() else "石契缺少牧人的真名。")
		"exit":
			if run.dock_open: _finish(true)
			else: overlay.note("渡船尚未启航。找到铜印，在印台盖戳。")
		"upgrade":
			mode = Mode.UPGRADE
			_set_motion(false)
			overlay.upgrades()
	if mode == Mode.FIELD:
		_update_hud()

func _cycle_waypoint() -> void:
	var order := ["stamp","dock","bell","upgrade","name","contract","exit"]
	var start := order.find(waypoint)
	for step in range(1, order.size()+1):
		var id: String = order[(start + step) % order.size()]
		if _can_visit(id):
			waypoint = id
			break
	_update_hud()

func _return_waypoint() -> String:
	if run.dock_open: return "exit"
	return "dock" if run.has_stamp else "stamp"

func _guidance() -> String:
	if not _can_visit(waypoint):
		waypoint = _return_waypoint() if run.contract_done else ("contract" if run.has_name else "name")
	var offset := island.ticket_position(waypoint) - player.global_position
	var angle := rad_to_deg(atan2(offset.dot(player.global_basis.x), offset.dot(-player.global_basis.z)))
	var direction := "前方"
	if absf(angle) > 140: direction = "身后"
	elif angle > 24: direction = "右侧"
	elif angle < -24: direction = "左侧"
	return "引路   %s   /   %s  %d m" % [Landmarks[waypoint], direction, roundi(offset.length())]

func _update_hud() -> void:
	if mode != Mode.FIELD: return
	var dock_text := "可登船" if run.dock_open else ("持印待盖" if run.has_stamp else "寻找铜印")
	var goal_text := "已还契" if run.contract_done else ("真名待还" if run.has_name else "寻回真名")
	var health_text := "体力 %d/3    石块 %d    货值 %d 两" % [hp,blocks,run.bell_value()]
	var lamp_text := "  ·  注视 %d%%" % int(gaze * 100) if lantern else "  ·  灯灭"
	var id := _nearby()
	overlay.update_field("独目牧场    渡口 · %s    主契 · %s" % [dock_text,goal_text], _guidance(), health_text + lamp_text, "E   " + str(Landmarks.get(id, "")) if not id.is_empty() else "")

func _physics_process(delta: float) -> void:
	if mode != Mode.FIELD: return
	if OS.has_feature("web"):
		var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if _had_mouse_capture and not captured:
			_pause()
			return
		_had_mouse_capture = captured
	grace = maxf(0, grace - delta)
	bell_cooldown = maxf(0, bell_cooldown - delta)
	_ram_lure_time -= delta
	if afterglow > 0:
		afterglow -= delta
		if afterglow <= 0: island.lamp_changed(lantern)
	if player.global_position.y < -6:
		_finish(false)
		return
	if lantern and _ram_lure_time <= 0 and player.position.distance_to(ram.position) <= 14:
		ram.distract(player.position)
		_ram_lure_time = 3.2
	var exposed := false
	if lantern:
		var query := PhysicsRayQueryParameters3D.create(island.giant_eye_position(), player.position + Vector3.UP * 1.4, 1)
		exposed = get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	gaze = clampf(gaze + (0.12 if exposed else -0.35) * delta, 0.0, 1.0)
	if gaze >= 1.0:
		gaze = 0.0
		_hurt()
		if mode != Mode.FIELD: return
	_ui_time -= delta
	if _ui_time <= 0:
		_ui_time = 0.12
		_update_hud()

func _hurt() -> void:
	if mode != Mode.FIELD or grace > 0: return
	hp -= 1
	chime.ring("hurt")
	grace = 1.6
	if hp <= 0:
		_finish(false)
	else:
		overlay.note("受伤了！熄灯避开注视，也可利用石墙阻挡冲锋。")

func _finish(safe: bool) -> void:
	var cleared := run.contract_done
	var ok := run.extract() if safe else run.fall()
	if not ok:
		overlay.note(run.last_error)
		return
	mode = Mode.RESULT
	chime.ring("return" if safe else "hurt")
	_set_motion(false)
	var heading := "押品已交割" if safe else "空手回柜"
	var body := "本趟入库 %d 两，总库银 %d 两。" % [run.last_payout, run.wallet] if safe else "本趟未带回货物，基础行具由柜上补齐。"
	if cleared:
		body += "\n主契已入账。柜台上躺着牧人阿楝的第一封来信。"
	else:
		body += "\n无名石契仍在岛上，下次可以继续追查。"
	overlay.result(heading, body)
