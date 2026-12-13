extends SceneTree
## 走主场景、真实输入和物理步。只跳过长距离赶路，保存到独立测试目录。
const Session := preload("../../morning/session.gd")
const GRANDPA := Vector3(4.65, 0, 3.35)
const TREE := Vector3(0, 0, -2.3)
const DITCH := Vector3(15.5, 0, 10)
const WHEEL := Vector3(10.75, 0, 7.13)
const CIRCLE := Vector3(7.2, 0, 1.4)

var world
var failures := 0
var path := ""


func _initialize() -> void:
	run.call_deferred()


func _timeout() -> void:
	push_error("Morning loop timed out")
	quit(1)


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	root.push_input(event, true)


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _answer(code: Key) -> void:
	await _ticks(10)
	_tap(code)


func _button(copy: String, index := 0) -> void:
	for node in world.hud.menu.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and node.text == copy:
			if index > 0:
				index -= 1
				continue
			node.pressed.emit()
			return
	_check(false, "A15 missing menu button " + copy)


func _launch() -> void:
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var arrival = scene.instantiate()
	arrival.session = Session.new(path)
	arrival.capture_mouse = false
	root.add_child(arrival)
	await _ticks(2)
	_tap(KEY_DOWN)
	_tap(KEY_ENTER)
	_check(arrival.help.visible, "Controls unavailable")
	_tap(KEY_ESCAPE)
	_check(not arrival.help.visible, "Cannot close controls")
	_tap(KEY_DOWN)
	_check(arrival.buttons[arrival.selection].text == "第七只猫", "Morning ticket missing")
	_tap(KEY_ENTER)
	_tap(KEY_ENTER)
	_check(arrival.curtain.get_global_rect().encloses(arrival.status.get_global_rect()), "Animation outside viewport")
	_check(arrival.loading, "Missing arrival animation")
	# Fixed FPS advances simulated time faster than background disk IO.
	while is_instance_valid(arrival) and arrival.loading and not root.has_node("WorldRoot"):
		OS.delay_msec(2)
		await process_frame
	world = root.get_node("WorldRoot")
	_check(root.get_children().filter(func(child): return child.scene_file_path == world.scene_file_path).size() == 1, "Duplicate arrival")
	await _ticks(3)


func _reload() -> void:
	var prior: Dictionary = world.session.state.duplicate(true)
	var index: int = world.session.slot
	world.free()
	await process_frame
	await _launch()
	_check(world.hud.menu.visible, "A13 restart omitted slot menu")
	if index == 0:
		_tap(KEY_ENTER)
	else:
		_button("继续", index)
	await _ticks(3)
	_check(world.session.state == prior, "A13 reloading changed progress")
	_check(not world.get_node("Street/Coach").visible, "A13 resuming reopened the road")


func _aim(id: String, stand: Vector3) -> void:
	var points: Dictionary = world._targets()
	if not points.has(id):
		_check(false, "missing target %s, available %s" % [id, points.keys()])
		return
	world.player.reset_at(stand)
	var d: Vector3 = points[id] - stand
	world.player.yaw = atan2(-d.x, -d.z)
	world.player.look(Vector2.ZERO)
	await _ticks(3)
	for i in world.focus.nearby.size():
		if world.focus.chosen == id:
			return
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		root.push_input(wheel, true)
		await _ticks(1)
	_check(false, "A02 cannot target %s at %s, nearby %s" % [id, stand, world.focus.nearby])


func _opening() -> void:
	var player = world.player
	_check(world.session.slot == 0 and world.get_node("Street/Coach").visible, "A01 first ride")
	var coach: Node3D = world.get_node("Street/Coach")
	var leaving: Vector3 = coach.position
	if not world.hud.has_method("show_ledger"):
		_check(false, "Missing Tab ledger")
	else:
		_key(KEY_W,true)
		_tap(KEY_TAB)
		_tap(KEY_E)
		_tap(KEY_DOWN)
		await _ticks(6)
		_check(world.hud.ledger.visible and not world.hud.cloth.visible, "Street UI leaks through ledger")
		_check(not world._world_mode() and player.position.length() < 0.05, "Moved during ledger")
		_check(world.session.state.serial == 0 and coach.position == leaving, "Ledger changed session")
		_tap(KEY_ESCAPE)
		await _ticks(3)
		_check(not world.hud.ledger.visible and world._world_mode(), "Close ledger did not return to world")
		_check(player.position.length() < 0.05, "Stale movement after closing ledger")
		_key(KEY_W,false)
		leaving = coach.position
	_tap(KEY_ESCAPE)
	await _ticks(32)
	_check(coach.position == leaving, "A05 opening moved behind menu")
	_tap(KEY_ESCAPE)
	await _ticks(3)
	_check(coach.position.z < leaving.z, "A05 coach never resumed")
	_check(player.position.length() < 0.1 and player.camera.current, "A01 camera and origin")
	_key(KEY_W, true)
	await _ticks(5)
	_check(player.position.length() > 0.2, "A01 initial W did not move")
	world.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	world.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	var stop: Vector3 = player.position
	await _ticks(5)
	_key(KEY_W, false)
	_check(stop.distance_to(player.position) < 0.05, "A02 lost focus retained movement")
	_tap(KEY_E)
	_tap(KEY_G)
	_check(world.session.state.serial == 1, "A02 distant interaction succeeded after menu checkpoint")
	_tap(KEY_V)
	var look: Vector3 = -player.camera.global_basis.z
	var toward: Vector3 = (world.guard.position - player.position).normalized()
	_check(look.dot(toward) > 0.9, "A02 V did not face the objective")
	await _aim("talk", GRANDPA)
	await _ticks(2)
	var prompt_rect: Rect2 = world.hud._prompt.get_global_rect()
	var face: Vector2 = player.camera.unproject_position(world.guard.global_position + Vector3.UP * 1.55)
	_check(prompt_rect.get_center().distance_to(face) < 224 and not prompt_rect.has_point(face), "Talk prompt misplaced")
	_tap(KEY_E)
	_check(not world.hud._prompt.is_visible_in_tree(), "Talk overlay stale during dialogue")
	var before: Dictionary = world.session.state
	for i in 3:
		_tap(KEY_TAB)
	_check(world.session.state.serial == before.serial and world.session.state.alt, "A05 alternate copy")
	await _answer(KEY_2)
	_tap(KEY_3)
	_tap(KEY_SPACE)
	var reply: Dictionary = world.session.state
	_check(reply.mode == "reply" and reply.choice_id == "count_cats" and "七只" in reply.reply, "A03/A05 double choice")
	_check(not player.jump_pending and player.velocity.y < 1.0, "A05 jump leaked through reply")
	await _reload()
	_check(world.hud.dialogue.visible and world.session.state.reply == reply.reply, "A13 unread reply")
	await _answer(KEY_SPACE)
	await _answer(KEY_2)
	_check(world.session.state.flags.has("cat_called") and world.session.state.fallen, "A03 cat not called")
	await _ticks(38)
	_check(world.coil.fallen and world.coil.roller.collision_layer != 0, "A03 coil did not land")
	_tap(KEY_SPACE)
	await _answer(KEY_3)
	await _answer(KEY_SPACE)
	_check(world.session.state.phase == "available" and not world.hud.toast.visible, "A04 premature acceptance")
	await _aim("talk", GRANDPA)
	_tap(KEY_E)
	await _answer(KEY_2)
	await _answer(KEY_SPACE)
	_check(world.session.state.phase == "active" and world.hud.toast.visible, "A04 explicit acceptance")
	_check("槐树" in world.hud.note.text, "A04 missing starter objective")


func _failed_write(code: Key) -> void:
	var blocker := path.path_join("slot0.sav.pending")
	_check(DirAccess.make_dir_absolute(blocker) == OK, "A14 failure fixture")
	var prior: Dictionary = world.session.state.duplicate(true)
	_tap(code)
	_check(world.session.state == prior and "没有保存" in world.hud.message.text, "A14 published failed transaction")
	_check(DirAccess.remove_absolute(blocker) == OK, "A14 release fixture")


func _claim(first: bool) -> void:
	var parked: bool = world.session.state.parked
	await _aim("claim", TREE)
	if first:
		_failed_write(KEY_E)
		_check(world.get_node("Street/RedPouch").visible, "A14 pouch lost")
	_tap(KEY_E)
	_tap(KEY_E)
	var starter: String = world.session.state.starter
	_check(starter != "" and world.session.state.shovel == 1, "A06 draw")
	if first:
		await _reload()
		_tap(KEY_TAB)
		var held := {}
		for item in world.hud.ledger.items(world.session.view()):
			held[item.name] = item.count
		_check(world.hud.ledger.visible and held == {starter:1,"破铁锹":1,"冰棍":1}, "Ledger lost rewards on reload")
		_tap(KEY_TAB)
		_check(world._world_mode(), "Tab did not close ledger")
	_tap(KEY_E)
	_tap(KEY_Q)
	var s: Dictionary = world.session.state
	_check(s.starter == starter and s.shovel == 1 and s.parked == parked, "A06 lost or duplicate starter")
	_check(not world.get_node("Street/RedPouch").visible and world.hud.hand.visible, "A06 bag display")


func _roll(notch: int, first: bool) -> void:
	await _aim("left", WHEEL)
	_tap(KEY_E)
	_tap(KEY_E)
	await _ticks(55)
	_check(world.session.state.notch == notch and world.coil.stage == notch, "A08 left %d" % notch)
	if first:
		var expect := "%d / 3" % notch if notch < 3 else "插楔"
		_check(expect in world.hud.note.text, "A08 stale counter " + world.hud.note.text)


func _labor(first: bool) -> void:
	if first:
		await _aim("freight", Vector3(17.8, 0, 16.1))
		_tap(KEY_E)
		_check("32" in world.hud.message.text and not world.session.state.aligned, "A08 freight")
		await _ticks(888)
		var gap: float = world.cat.position.distance_to(world.coil.weight.position)
		await _ticks(52)
		_check(world.cat.position.distance_to(world.coil.weight.position) < gap - 1.0, "A10 cat hint")
		_check(not "扶正" in world.hud.hint.text, "A10 text appeared before the cat")
		await _ticks(268)
		_check(world.cat.position.distance_to(world.coil.weight.position) < 2, "A10 cat never arrived")
		_check("扶正" in world.hud.hint.text, "A10 delayed hint")
	else:
		# 绕开门口，靠近沟边也应遇见钢卷。
		world.player.reset_at(DITCH)
		await _ticks(38)
		_check(world.session.state.fallen, "A04 bypass")
	await _aim("align", DITCH)
	_tap(KEY_G)
	_check(world.session.state.aligned, "A08 alignment")
	if first:
		# 右门柱在相机中心射线旁，也不能占满摇轮所在的半幅画面。
		world.player.reset_at(Vector3(11.05, 0, 6.6))
		_tap(KEY_V)
		await _ticks(6)
		var cam: Vector3 = world.player.camera.global_position
		var post: Vector3 = world.door.to_global(Vector3(1.09, 0, 0))
		var clearance := Vector2(cam.x-post.x,cam.z-post.z).length()
		_check(clearance > 0.67, "A02 winch camera behind post %s, clearance %f" % [cam,clearance])
		# 从沟侧伸手时自己站在轨道上，防夹提示必须一直留到玩家让开。
		await _aim("left", Vector3(14.06,0,6.91))
		_tap(KEY_E)
		await _ticks(218)
		_check(world.coil.moving and world.coil.stage == 0, "A10 stepped through player")
		_check("让" in world.hud.target.text, "A10 missing persistent obstruction prompt")
		_tap(KEY_E)
		await _ticks(16)
		_check(world.coil.stage == 0, "A10 repeat bypassed the stop")
		await _aim("left", WHEEL)
		await _ticks(90)
		_check(world.coil.stage == 1 and not world.coil.moving, "A10 clearing the track should resume exactly once")
		await _aim("left", WHEEL)
		_tap(KEY_E)
		await _ticks(8)
		await _aim("reset", WHEEL)
		_tap(KEY_E)
		_check(not world.coil.moving and world.session.state.notch == 1, "A10 rope skipped a notch")
	else:
		await _roll(1, first)
	if first:
		await _aim("right", WHEEL)
		_tap(KEY_E)
		await _ticks(5)
		_check(world.coil.wheel.get_node("Water").visible, "A08 right crank")
		await _ticks(63)
		_check(world.session.state.notch == 1, "A08 water shifted coil")
	await _roll(2, first)
	if first:
		await _reload()
		_check(world.coil.stage == 2 and not world.coil.moving, "A13 second notch")
	await _roll(3, first)
	await _aim("wedge", CIRCLE)
	_tap(KEY_E)
	_check(not world.session.state.parked, "A09 early wedge")
	if first:
		world.coil.weight.position.x += 0.8
		await _ticks(4)
		_check(not world.coil.gate.inside and not world.coil.gate.ready_to_wedge(), "A09 out of circle")
		world.coil.weight.position.x -= 0.8
		await _ticks(50)
		_tap(KEY_E)
		_check(not world.session.state.parked, "A09 motion did not restart wait")
	await _ticks(66)
	_check(not world.session.state.parked and world.coil.gate.ready_to_wedge(), "A09 manual wedge")
	_tap(KEY_E)
	_check(world.session.state.parked and world.coil.wedge.visible, "A09 wedge failed")
	if first:
		await _reload()
		_check(world.coil.parked and world.coil.wedge.visible, "A13 lost wedge")


func _settle() -> void:
	await _aim("talk", GRANDPA)
	_tap(KEY_E)
	_check("七只" in world.session.view().prompt, "A11 count forgotten")
	await _answer(KEY_3)
	_check(world.session.state.mode == "preview", "A12 missing preview")
	await _answer(KEY_ESCAPE)
	_check(world.session.state.phase == "ready" and world.session.state.reputation == 2, "A12 cancellation")
	await _answer(KEY_3)
	await _ticks(10)
	_failed_write(KEY_SPACE)
	_tap(KEY_SPACE)
	_tap(KEY_SPACE)
	var s: Dictionary = world.session.state
	_check(s.phase == "completed" and s.mode == "reply" and "豆腐脑" in s.reply, "A12 final reply")
	_check(s.reputation == 32 and s.affinity == 25 and s.ice_pop == 1, "A12 reward")
	await _answer(KEY_SPACE)
	_check(world.session.state.mode == "receipt" and "+30" in world.session.state.receipt, "A12 receipt")
	await _answer(KEY_SPACE)
	await _reload()
	await _aim("talk", GRANDPA)
	_tap(KEY_E)
	_check(world.session.state.mode == "receipt" and world.session.state.reputation == 32, "A12 repeated settlement")
	await _answer(KEY_ESCAPE)
	_check(world.hud.menu.visible, "A15 Esc from receipt should open replay menu")


func _replay() -> void:
	var old: String = world.session.state.run_id
	_button("新游戏")
	_check(world.session.slot == 1 and world.session.state.run_id != old, "A15 second progress")
	_check(world.get_node("Street/Coach").visible and world.player.position.length() < 0.1, "A15 fresh departure")
	_check(world.get_node("Street/RedPouch").visible and not world.coil.fallen, "A15 stale objects")
	await _claim(false)
	await _labor(false)
	_check(world.session.state.phase == "available", "A07 uninvited labor paid")
	await _aim("talk", GRANDPA)
	_tap(KEY_E)
	await _answer(KEY_1)
	await _answer(KEY_SPACE)
	_check(world.session.state.phase == "ready" and world.hud.toast.visible, "A04/A07 no slip directly ready")
	_check(world.coil.parked and "交差" in world.hud.note.text, "A07 progress reset")
	await _aim("talk", GRANDPA)
	_tap(KEY_E)
	_check("一只手" in world.session.view().prompt, "A11 special greeting without prior choice")
	await _answer(KEY_ESCAPE)
	_tap(KEY_ESCAPE)
	_button("继续")
	_check(world.session.state.run_id == old and world.session.state.phase == "completed", "A15 first progress lost")


func _restart_second() -> void:
	if world.session.state.mode == "reply":
		await _answer(KEY_SPACE)
	if world.session.state.mode == "choice":
		await _answer(KEY_ESCAPE)
	_tap(KEY_ESCAPE)
	var run_id: String = world.session.state.run_id
	_button("另开一局", 1)
	_check(world.session.state.run_id == run_id and world.hud.menu.visible, "A15 no overwrite confirmation")
	_button("确认重新开始")
	await _ticks(3)
	_check(world.session.slot == 1 and world.session.state.run_id != run_id, "A15 overwrite failed")


func _door_branches() -> void:
	await _restart_second()
	await _aim("reach", GRANDPA)
	_check("伸手接" in world.hud.target.text, "A02 wrong coil prompt")
	_tap(KEY_E)
	await _ticks(15)
	_tap(KEY_SPACE)
	_check(world.session.state.choice_id == "reach_coil" and world.session.state.mode == "reply", "A03 reach needs 0.4s")
	await _ticks(12)
	_tap(KEY_SPACE)
	await _answer(KEY_1)
	_check(world.door.open and world.door.suitcase.visible, "A03 missing door wedge")
	await _restart_second()
	await _aim("door", Vector3(7.6, 0, 3.3))
	_check("扶住" in world.hud.target.text, "A02 wrong door prompt")
	_tap(KEY_E)
	_check("七只" in world.session.state.reply, "A03 no count at door")
	await _answer(KEY_SPACE)
	await _answer(KEY_3)
	await _ticks(260)
	_check(world.cat.position.distance_to(world.tree.target()) < 2.0, "A03 waiting cat never reached tree")
	await _reload()
	_check(world.cat.position.distance_to(world.tree.target()) < 2.0, "A13 waiting cat reset")


func _remember_weight(count_first: bool) -> void:
	await _restart_second()
	await _aim("talk", GRANDPA)
	_tap(KEY_E)
	if count_first:
		await _answer(KEY_2)
		await _answer(KEY_SPACE)
		await _answer(KEY_ESCAPE)
		await _aim("talk", GRANDPA)
		_tap(KEY_E)
	await _answer(KEY_3)
	await _answer(KEY_SPACE)
	await _answer(KEY_1)
	await _answer(KEY_SPACE)
	await _answer(KEY_ESCAPE)
	# 先搬卷，再接活，最后领签。两次谈话分别测试问重与先数猫再问重。
	await _labor(false)
	await _aim("talk", GRANDPA)
	_tap(KEY_E)
	await _answer(KEY_2)
	await _answer(KEY_SPACE)
	_check(world.session.state.phase == "active" and "槐树" in world.hud.note.text, "A07 missing only starter")
	await _claim(false)
	await _aim("talk", GRANDPA)
	_tap(KEY_E)
	_check("画还没干" in world.session.view().prompt, "A11 weight recall, count_first=" + str(count_first))
	_check(world.session.state.flags.has("count_cats") == count_first, "A11 incorrect count history")


func _damaged_slot() -> void:
	for name in ["slot0.sav", "slot0.sav.bak"]:
		world.free()
		var file := FileAccess.open(path.path_join(name), FileAccess.WRITE)
		file.store_string("damaged")
		file.close()
		await process_frame
		await _launch()
		var row: Dictionary = world.session.list_slots()[0]
		_button("继续")
		if name == "slot0.sav":
			_check(row.backup and world.session.slot == 0 and "备份" in world.hud.message.text, "A14 silent recovery")
		else:
			_check(row.exists and not row.valid and world.session.slot == 1, "A14 both copies damaged")
		_check(FileAccess.get_file_as_string(path.path_join(name)) == "damaged", "A14 corrupt slot overwritten")


func run() -> void:
	create_timer(150).timeout.connect(_timeout)
	var temp := OS.get_environment("TEMP")
	if temp.is_empty():
		temp = OS.get_environment("TMPDIR")
	if temp.is_empty():
		temp = "/tmp"
	path = temp.path_join("wu_loop_" + Crypto.new().generate_random_bytes(8).hex_encode())
	await _launch()
	await _opening()
	if not failures:
		await _claim(true)
	if not failures:
		await _labor(true)
	if not failures:
		await _settle()
	if not failures:
		await _replay()
	if not failures:
		await _door_branches()
	if not failures:
		await _remember_weight(false)
	if not failures:
		await _remember_weight(true)
	if not failures:
		await _damaged_slot()
	world.free()
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	_check(DirAccess.remove_absolute(path) == OK, "test cleanup")
	print("PASS morning loop A01–A15" if failures == 0 else "Morning failures %d" % failures)
	quit(int(failures > 0))
