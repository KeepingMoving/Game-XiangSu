extends SceneTree
## 运行 --headless --fixed-fps 60 --path ./像素 --script res://room404/tests/test_route.gd
## 每条路线只设置抽签种子和玩家站位。真实物理步计算视线、跳跃、倒计时和交互。
const MAIN := preload("res://room404/main.tscn")
const SPOTS := {
	"green": Vector2(0, 2.04), "red": Vector2(-2.5, -2.41),
	"tv": Vector2(.23, -1.7), "altar": Vector2(2.05, -1.92),
	"bed": Vector2(-1.45, -1.82), "wardrobe": Vector2(-1.29, 2.65),
	"mirror": Vector2(2.1, -.45), "breaker": Vector2(2.17, 2.25),
	"table": Vector2(0, 1.58), "ceiling": Vector2(-1.32, -1.35),
	"flyer": Vector2(0, 1.78), "contract": Vector2(2.05, -1.92),
	"stool": Vector2(-.96, 1.58),
}

var stage: Variant
var game: Variant
var player: Variant
var seen := {}
var errors := 0
var jumps := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await _emergency_regression()
	# 确保四种清障目标、两种躲藏、访客和复合事件均由实际关卡派发。
	await _stay(12, false)
	await _stay(18, false)
	await _stay(15, true)
	await _stay(34, true)
	await _stay(12, true)
	# --fixed-fps accelerates physics, but the audio server drains in real time.
	# Let the final contract reaction release its playback before closing Godot.
	for i in 10:
		OS.delay_msec(10)
		await process_frame
	_check(seen.size() == 15 and jumps >= 2, "事件覆盖不足，实际 %s" % str(seen.keys()))
	if errors == 0:
		print("ROOM404 ROUTE PASS | desktop, touch, 15 events, blackout, platform, 5 complete runs")
	quit(1 if errors else 0)


func _emergency_regression() -> void:
	stage = MAIN.instantiate()
	stage.save_path = ""
	root.add_child(stage)
	game = stage.game
	game._enter(6, [13, 2], {})
	stage._sync()
	stage.hud.toggle_rules()
	stage._focus_lost()
	var at: float = game.timer
	await _frames(6)
	_check(stage.hud.paused() and is_equal_approx(at,game.timer), "失焦后守则仍在倒计时")
	stage.hud.close_overlay()
	stage.focus.use = "table"
	stage._interact()
	_check(not stage.hud.blocked(), "紧急事件不能被黄历遮住")
	stage.hud.close_overlay()
	game.act("green")
	stage._sync()
	await _frames(4)
	_check(stage.lens.timer>0 and not stage.lens.visitor, "夜巡时丢失电价倒计时")
	game._enter(3, [8], {})
	game.shoot("bed")
	game.shoot("bed")
	_check(game.panel=="fail" and game.failure==0, "收款码清掉后铁床仍应受到保护")
	game._enter(3,[14],{})
	stage._sync()
	game.act("breaker")
	stage._sync()
	stage.player.position = Vector3(-3.12,.01,1.5)
	game.act("wardrobe")
	stage._sync()
	await _frames(8)
	_check(game.panel=="hiding" and is_equal_approx(stage.player.position.z,1.5),"衣柜门尚未展开就切换视角")
	await _frames(16)
	_check(is_equal_approx(stage.player.position.z,2.68),"侧面进柜未进入百叶窗视角")
	stage.queue_free()
	await _frames(3)


func _check(condition: bool, what: String) -> void:
	if not condition:
		errors += 1
		if errors < 18:
			push_error("404: %s" % what)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _verify_audio() -> void:
	var effects: Dictionary = stage.sound._effects.duplicate()
	if DisplayServer.get_name() == "headless":
		for file: String in ResourceLoader.list_directory("res://room404/audio/fx"):
			if file.ends_with(".wav"):
				effects[file.get_basename()] = load("res://room404/audio/fx/" + file)
	_check(effects.size() == 42, "短音缺失，共 %s" % effects.size())
	for key in ["keys","unlock","sign","startup","zap","slurp","slide","tear","rumble","whisper","whoosh","latch","spark","shatter"]:
		_check(effects.has(key), "缺少场景声 " + key)
	for music: String in ["night","audit","dawn"]:
		var bed: AudioStream = load("res://room404/audio/" + music + ".ogg")
		_check(bed != null and bed.get_length() >= 16, "循环配乐缺失 %s" % music)
	for key: String in effects:
		var clip: AudioStreamWAV = effects[key]
		_check(not clip.stereo and clip.mix_rate == 32000 and clip.get_length() > .1, "音频格式 %s" % key)
		if key in ["hum", "crt"]:
			var seconds := 8.0 if key == "hum" else 3.0
			_check(clip.loop_mode == AudioStreamWAV.LOOP_FORWARD and clip.loop_begin == 0,
					"背景循环方式 %s" % key)
			_check(absi(clip.loop_end - roundi(seconds * clip.mix_rate)) <= 1,
					"背景循环截断 %s，实际结束帧 %d" % [key, clip.loop_end])
		else:
			_check(clip.loop_mode == AudioStreamWAV.LOOP_DISABLED, "短音不应循环 %s" % key)


func _stay(value: int, mobile: bool) -> void:
	stage = MAIN.instantiate()
	stage.save_path = ""
	root.add_child(stage)
	game = stage.game
	player = stage.player
	await _frames(3)
	_check(game.panel == "menu", "主菜单")
	_verify_audio()
	game.set_seed(value)
	if stage.options.mobile != mobile:
		stage._action("toggle_mobile")
	if stage.options.low != mobile:
		stage._action("toggle_low")
	stage._action("start")
	if stage.tour:
		_key(KEY_ESCAPE)
	await _frames(5)
	_check(game.mobile == mobile, "设备设置")
	if value == 12:
		await _fire("stool")
		await _frames(28)
		_check(game.panel == "fail" and game.failure == 0 and 0 in game.unlocked, "误拆红凳")
		stage._action("retry")
		await _frames(4)
	for night in range(1, 7):
		if game.panel != "play" or game.night != night:
			_check(false, "种子 %d 第 %d 晚中断，面板 %s 收据 %d" % [value, night, game.panel, game.failure])
			break
		for id: int in game.events:
			seen[id] = true
			await _resolve(id)
			_check(id in game.resolved, "第 %d 晚未完成事件 %d" % [night, id])
		await _use(game.expected_door())
		_check(stage.crossing(), "过门演出没有开始")
		if night==1 and value==12:
			stage._focus_lost()
			await _frames(3)
			_check(stage.hud.paused(), "过门失焦没有暂停")
			_key(KEY_ESCAPE)
			await _frames(1)
			_check(not stage.hud.paused(), "过门失焦后无法恢复")
		_key(KEY_E)
		await _frames(28)
		_check(not stage.crossing() and game.night==night+1, "重复推门或未交还控制")
	if game.night == 7 and game.panel == "play":
		await _use("green")
		_check(game.boss == 1, "查房启动")
		if value == 12:
			await _fire("tv")
			await _frames(115)
			_check(game.panel == "betrayal" and 16 in game.unlocked, "误伤室友未触发背刺")
			stage._action("retry")
			await _frames(4)
			_check(game.panel == "play" and game.night == 7 and game.boss == 0, "重试查房")
			await _use("green")
		await _use("breaker")
		_check(game.boss == 2 and not game.power, "查房断电")
		for i in 3:
			await _use("altar")
		_check(game.boss == 3, "查房供桌")
		await _fire("contract", true)
		_check(game.panel == "win" and game.hits == 12, "合同未碎，实际 %d/12" % game.hits)
		print("ROOM404 ROUTE seed=", value, " mobile=", mobile, " end=", game.panel)
	else:
		_check(false, "未到第七晚")
	stage.queue_free()
	await _frames(3)


func _resolve(id: int) -> void:
	match id:
		1:
			await _use("table")
			_check(stage.hud.blocked(), "老黄历未打开")
			stage.hud.close_overlay()
			await _frames(2)
		2, 12:
			await _use("green")
			_check(game.panel == "peek", "猫眼未打开")
			if id == 12:
				var expected := 12.5 if game.mobile else 10.0
				_check(absf(game.timer - expected) < .15, "猫眼倒计时")
			if game.mobile:
				_touch(Vector2(960, 540), true)
				_touch(Vector2(960, 540), false)
			else:
				_key(KEY_E)
			await _frames(3)
			_check(game.panel == "play", "未退出猫眼")
			if id == 12:
				await _hide()
		3: await _use("tv")
		4:
			for i in 3:
				await _use("altar")
		5: await _use("mirror")
		6: await _use("bed")
		7:
			await _use("ceiling")
			await _use("ceiling")
		8: await _fire("bed")
		9: await _fire("mirror")
		10: await _fire("flyer")
		11: await _fire("table")
		13: await _use("breaker")
		14: await _hide()
		15: await _leap()


func _hide() -> void:
	await _use("breaker")
	_check(not game.power, "避险关灯")
	# 从电闸沿南墙直走，黑暗中确认衣柜在原有可达距离内。
	player.yaw = PI * .5
	player.pitch = 0
	var target := Vector2(210, 760)
	if game.mobile:
		_touch(target, true, 1)
		_drag(target, Vector2(0, -115), 1)
	else:
		_walk(true)
	await _frames(48 if game.mobile else 54)
	if game.mobile:
		_touch(target, false, 1)
	else:
		_walk(false)
	await _frames(10)
	_check(player.position.x < -1.2 and game.timer > 6, "未能及时穿过房间 %s" % player.position)
	await _use("wardrobe", false)
	_check(game.panel == "hiding", "未进入衣柜")
	await _frames(286)
	_check(game.panel == "hiding", "不足五秒便已退出衣柜")
	await _frames(18)
	_check(game.panel == "play", "没有自动离柜")


func _leap() -> void:
	_check(player.inverted and player.is_on_floor(), "倒重力出生点")
	var origin := Vector2(204, 780)
	if game.mobile:
		_touch(origin, true, 1)
		_drag(origin, Vector2(0, -98), 1)
		await _button("jump")
	else:
		_walk(true)
		_key(KEY_SPACE)
	await _frames(36)
	if game.mobile:
		_touch(origin, false, 1)
	else:
		_walk(false)
	await _frames(12)
	_check(15 in game.resolved and player.position.y < 3.1,
			"倒重力跳跃未着陆 %s" % str(player.position))
	jumps += 1


func _aim(tag: String, action: String, reposition := true) -> bool:
	if not stage.room.targets.has(tag):
		_check(false, "目标丢失 %s" % tag)
		return false
	var base: Vector2 = SPOTS[tag]
	if reposition:
		player.position = Vector3(base.x, 3.59 if player.inverted else .01, base.y)
	player.clear_input()
	await _frames(3)
	var delta: Vector3 = stage.room.targets[tag] - player.camera.global_position
	player.yaw = atan2(-delta.x, -delta.z)
	player.pitch = asin(delta.normalized().y) * player.up_direction.y
	player.look(Vector2.ZERO, 0.0)
	await _frames(3)
	if stage.focus[action] != tag:
		_check(false, "%s/%s 未命中 %s，实际 %s，位置 %s" % [
			str(game.events), action, tag, str(stage.focus), str(player.position)])
		return false
	return true


func _use(tag: String, reposition := true) -> void:
	if not await _aim(tag, "use", reposition):
		return
	if game.mobile:
		await _button("interact")
	else:
		_key(KEY_E)
	await _frames(3)


func _fire(tag: String, hold := false) -> void:
	if not await _aim(tag, "fire"):
		return
	var duration := 108 if hold else 2
	if game.mobile:
		await _button("fire", duration)
	else:
		for down: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			root.push_input(event, true)
			if down:
				await _frames(duration)
	await _frames(24)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)


func _button(key: String, duration := 1) -> void:
	var field: Variant = stage.hud._field
	if not field or not field.targets.has(key):
		_check(false, "缺少触控按钮 %s" % key)
		return
	var button: Button = field.targets[key]
	var center := button.get_global_transform_with_canvas() * (.5 * button.size)
	_touch(center, true)
	await _frames(duration)
	_touch(center, false)


func _walk(down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_W
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _drag(origin: Vector2, movement: Vector2, index: int) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = origin + movement
	event.relative = movement
	root.push_input(event, true)


func _touch(point: Vector2, down: bool, index := 3) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.index = index
	event.pressed = down
	root.push_input(event, true)
