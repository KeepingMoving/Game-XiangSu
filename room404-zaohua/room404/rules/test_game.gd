extends SceneTree

const Game := preload("res://room404/rules/game.gd")
const Dialogue := preload("res://room404/rules/dialogue.gd")
var failures: int = 0


func _init() -> void:
	var game := Game.new()
	game.load_profile("")
	_check(game.rules.size() == 8 and game.calendar.size() == 6 and game.endings.size() == 17, "数据表")
	_test_sequences(game)
	_test_receipts(game)
	_test_notices(game)
	_test_discovery(game)
	_test_dialogue(game)
	_test_timers(game)
	_test_boss(game)
	_test_profile()
	if failures == 0:
		print("ROOM404 RULES PASS | 256 runs, 15 cases, 17 receipts, notices, timers, checkpoints, saves")
	quit(1 if failures else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		if failures < 16:
			push_error(message)


func _test_sequences(game: Game) -> void:
	var seen := {}
	var notices := {}
	for seed_value in 256:
		game.mobile = seed_value % 2 == 0
		game.set_seed(seed_value)
		game.start()
		for night in range(1, 7):
			_check(game.night == night and game.panel == "play", "连续通关 %s / %s" % [seed_value, night])
			_check(game.events.size() == (2 if night == 6 else 1), "异常数量")
			_check((night < 4) == game.notice.is_empty(), "公告时机")
			if night == 4:
				_check(game.notice.is_fake, "教学假章")
			if not game.notice.is_empty():
				notices[game.notice.id] = true
			if night == 1:
				_check(game.events == [1], "第一晚固定")
			if night == 2:
				_check(game.events[0] in range(3, 8), "第二晚室友池")
			if night == 3:
				_check(game.events[0] in range(8, 16), "第三晚清障或避险")
			for id: int in game.events:
				seen[id] = true
				_solve(game, id)
			var door := "green"
			for id: int in game.events:
				_check(id in game.resolved, "事件未解决 %d" % id)
				if id >= 8:
					door = "red"
			if not game.notice.is_empty() and not game.notice.is_fake:
				door = game.notice.override_door.to_lower()
			_check(door == game.expected_door(), "双门冲突")
			game.act(door)
		_check(game.night == 7 and game.friends.size() >= 3 and game.boss == 0, "七晚可达")
		_win(game)
	_check(seen.size() == 15 and notices.size() == 4, "事件与公告覆盖")


func _solve(game: Game, id: int) -> void:
	match id:
		2, 12:
			game.act("green")
			_check(game.panel == "peek", "进入猫眼")
			game.act("green")
			if id == 12:
				game.act("breaker")
				game.act("wardrobe")
				game.tick(5.0)
		4:
			for i in 3:
				game.act("altar")
		6:
			game.act("bed")
			_check(game.has_item, "老哥的礼物")
		7:
			game.act("ceiling")
			game.act("ceiling")
		8: game.shoot("bed")
		9: game.shoot("mirror")
		10: game.shoot("flyer")
		11: game.shoot("table")
		13: game.act("breaker")
		14:
			game.act("breaker")
			game.act("wardrobe")
			game.tick(5.0)
		15: game.jumped()


func _test_receipts(game: Game) -> void:
	game.start()
	game.shoot("stool")
	_check(game.failure == 0 and game.panel == "fail", "拆迁办")
	game.retry()
	_check(game.night == 1, "未完成教学不能跳过")
	game.act("green")
	for id in range(1, 16):
		game._enter(3, [id], {})
		match id:
			1: game.act("red")
			2: game.shoot("green")
			3: game.shoot("tv")
			4:
				game.act("altar")
				game.act("altar")
				game.act("green")
			5: game.shoot("mirror")
			6: game.shoot("bed")
			7:
				game.act("ceiling")
				game.act("green")
			12:
				game.act("green")
				game.tick(15.0)
			14: game.shoot("flyer")
			15: game.fell()
			_: game.act("green")
		_check(game.panel == "fail" and game.failure == maxi(1, id - 1), "收据编号 %s" % id)
		game.retry()
		_check(game.night == 2 and game.friends.is_empty() and not game.has_item, "清空旧租约")
	game._enter(5, [15], {})
	game.shoot("floor")
	_check(game.panel == "fail" and game.failure == 14, "304 地砖")
	game._enter(3, [10], {})
	game.shoot("flyer")
	game.shoot("flyer")
	_check(game.panel == "play", "连发不会重复处罚")
	game.shoot("stool2")
	_check(game.failure == 0, "解决异常后仍须保护公物")


func _test_notices(game: Game) -> void:
	var fake := {"text":"", "is_fake":true, "override_door":"GREEN"}
	var real := {"text":"", "is_fake":false, "override_door":"GREEN"}
	game._enter(4, [8], fake)
	game.act("green")
	_check(game.panel == "fail" and game.failure == 7, "未处理异常先判事件")
	game._enter(4, [8], fake)
	game.shoot("bed")
	_check(game.expected_door() == "red", "忽略假章")
	game.act("green")
	_check(game.panel == "fail" and game.failure == 15, "信了假章")
	game._enter(5, [8], real)
	game.shoot("bed")
	_check(game.expected_door() == "green", "蓝章覆盖")
	game.act("red")
	_check(game.panel == "fail" and game.failure == 15, "忽略真章")


func _test_discovery(game: Game) -> void:
	game.start()
	var labels := [game.prompt("green"), game.prompt("red")]
	game._enter(4, [6], {})
	_check(game.diary().note == game.calendar[3].low, "黄历低默契")
	game.friends = {"guanyu":true, "tv_ghost":true}
	_check(game.diary().note == game.calendar[3].high, "黄历高默契")
	game._enter(6, [7, 10], {})
	game.act("ceiling")
	game.act("ceiling")
	_check(labels == [game.prompt("green"), game.prompt("red")], "门把手提示不泄露答案")
	game.act("red")
	_check(game.panel == "fail" and game.failure == 9, "不能跳过第二个异常")
	_check(not game.friends.has("upstairs_grandpa"), "不能提前授予室友默契")
	game._enter(6, [4, 11], {"text":"", "is_fake":false, "override_door":"GREEN"})
	game.shoot("table")
	game.act("green")
	_check(game.panel == "fail" and game.failure == 3, "蓝章只改出口，不豁免上香")


func _test_dialogue(game: Game) -> void:
	var lines: Dictionary = Game._read("dialogue")
	for key: String in lines:
		_check(not Dialogue.actor(key).is_empty() and Dialogue.actor(key) == lines[key][0], "说话人 " + key)
		_check(not Dialogue.words(key).is_empty() and Dialogue.words(key) == lines[key][1], "对白原文 " + key)
	for row in [
		[3, "tv", 1, "shy", "卡顿姐"],
		[4, "altar", 3, "restored", "关二爷"],
		[5, "mirror", 1, "noodles", "镜中打工人"],
		[6, "bed", 1, "gift", "床底老哥"],
		[7, "ceiling", 2, "nuts", "核桃大爷"],
		[8, "bed", 1, "debt", "床底老哥"],
	]:
		game._enter(3, [row[0]], {})
		for i in row[2] - 1:
			game.act(row[1])
			_check(game.feedback.is_empty(), "提前回应 " + row[3])
		if row[0] == 8:
			game.shoot(row[1])
		else:
			game.act(row[1])
		_check(game.feedback == row[4] + "   " + lines[row[3]][1], "室友字幕 " + row[3])
		game.act(row[1])
		_check(game.feedback.is_empty(), "重复回应 " + row[3])


func _test_timers(game: Game) -> void:
	for touch: bool in [false, true]:
		game.mobile = touch
		var seconds := 12.5 if touch else 10.0
		game._enter(3, [12], {})
		game.tick(600.0)
		_check(game.panel == "play" and game.timer <= 0.0, "看猫眼前不限时")
		game.act("green")
		_check(game.timer == seconds, "危险访客")
		game.tick(1.0)
		game.act("green")
		_check(game.timer == seconds - 1.0, "退出猫眼不重置倒计时")
		game.act("wardrobe")
		_check(game.panel == "play", "开灯不能躲")
		game.act("breaker")
		game.tick(seconds - 1.1)
		game.act("wardrobe")
		game.tick(4.99)
		_check(game.panel == "hiding", "屏息 5 秒")
		game.tick(0.02)
		_check(game.panel == "play" and 12 in game.resolved and not game.power, "危机解除")
		game._enter(3, [13], {})
		_check(game.timer == seconds, "电价预警")
		game.tick(seconds)
		_check(game.panel == "fail" and game.failure == 12, "电价超时")
		game.friends = {"guanyu":true, "tv_ghost":true, "bed_bro":true}
		game._enter(6, [13, 2], {})
		game.act("breaker")
		game.act("green")
		game.act("green")
		game.act("red")
		_check(game.night == 7 and game.panel == "play", "停电与访客共存")


func _test_boss(game: Game) -> void:
	game.start()
	game._enter(7, [], {})
	_check(game.panel == "betrayal" and game.failure == 16 and game.retry_night() == 2, "人数不足")
	game.friends = {"guanyu":true, "tv_ghost":true, "bed_bro":true}
	game._enter(7, [], {})
	game.act("green")
	game.shoot("tv")
	_check(game.panel == "betrayal" and game.retry_night() == 7, "误伤")
	game.retry()
	game.act("green")
	game.tick(13.0)
	_check(game.failure == 16 and game.panel == "fail" and game.retry_night() == 7, "检查点")
	game.retry()
	_win(game)
	_check(game.unlocked.size() == 17, "图鉴去重")
	game.shoot("tv")
	_check(game.panel == "win", "终态不可被覆盖")


func _win(game: Game) -> void:
	var seconds := 12.5 if game.mobile else 10.0
	game.act("green")
	_check(game.timer == seconds and game.boss == 1, "查房第一回合")
	game.tick(seconds - 0.5)
	game.act("breaker")
	_check(game.timer == seconds and game.boss == 2 and game.has_item, "查房第二回合")
	for i in 3:
		game.act("altar")
	_check(game.timer == seconds and game.boss == 3 and not game.has_item, "查房第三回合")
	for i in 11:
		game.shoot("contract")
	_check(game.panel == "play" and game.hits == 11, "合同剩余一次")
	game.shoot("contract")
	_check(game.panel == "win" and game.timer <= 0.0, "永久荣誉楼长")


func _test_profile() -> void:
	var path := "user://room404_test_%s.json" % Time.get_ticks_usec()
	var game := Game.new()
	game.load_profile(path)
	game.start()
	game.act("red")
	game.retry()
	game.shoot("stool")
	game.retry()
	game.act("green")
	game.friends = {"guanyu":true, "tv_ghost":true, "bed_bro":true}
	game._enter(7, [], {})
	_win(game)
	var back := Game.new()
	back.load_profile(path)
	_check(back.unlocked.size() == 2 and back.tutorial_done and back.won, "多次存档和结局持久化")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	back.load_profile(path)
	_check(back.unlocked.size() == 2 and back.tutorial_done and not back.won, "损坏存档回退")
	back.start()
	back._enter(2, [3], {})
	back.shoot("tv")
	back.load_profile(path)
	_check(back.unlocked.size() == 3, "回退后可修复存档")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
