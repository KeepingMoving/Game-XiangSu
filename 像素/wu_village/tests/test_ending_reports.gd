extends "res://wu_village/tests/test_p0_events_route.gd"

const ReviewCard = preload("res://wu_village/ui/ending_report.gd")
const EventRules = preload("res://wu_village/incident/rule_events.gd")
const ReportTuning = preload("res://wu_village/session/village_tuning.gd")


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	_highlight_fixture()
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = scene.instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(20)
	await _pick(&"start")
	await _earn_ticket()
	await _board()
	await _report(&"end01", "核验离村", "经核验，您仍为普通人", "01-departure")
	if await _records("暂无事故", "01b-empty-records", true):
		var elapsed := game.state.elapsed
		await _frames(30)
		_check(game.state.elapsed == elapsed, "records preserve frozen ending time")
		_key(KEY_ESCAPE, true)
		_key(KEY_ESCAPE, false)
		await _frames(4)
		_check(game._actions.has(&"ending_records"), "Escape closes records without leaving the result")
		await _pick(&"ending_records")
	await _pick(&"retry")
	_check(game.mode == Game.Mode.PLAYING and game.state.records.is_empty(), "retry works directly from ending records")
	await _late_with_debt()
	await _compensated_departure()
	await _refused()
	await _resident()
	await _report(&"end03", "试用村民证", "明早六点浇地", "04-resident")
	_check(game._profile.endings.size() == 3, "three ended runs retained once in local collection")
	await _pick(&"retry")
	_check(game.state.good_deeds.is_empty() and game.state.cash == 30 and game.state.elapsed < 1.0,
		"new run clears all previous report statistics")
	await _long_record_fixture()
	await _archive_paging()
	game.queue_free()
	await _frames(12)
	if DisplayServer.get_name() != "headless":
		var deadline := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < deadline:
			await process_frame
	print("WU_VILLAGE ENDING REPORTS: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _late_with_debt() -> void:
	await _walk(Vector3(-1, 0, -9.6))
	await _walk(Vector3(-6.4, 0, -10.4))
	await _target(&"cane")
	await _pick(&"take_cane")
	_check(game.state.debt == 200, "real cane debt is in the report fixture")
	game.state.add_attention(1)
	await _frames(71)
	_check(game.state.records.has(&"e08") and game._events.has_warning(), "actual dog warning still running before deadline")
	game.state.elapsed = Rules.DEADLINE - 0.003
	await _frames(4)
	await _report(&"end02", "留村待办", "末班车已收工", "02-late")
	if await _records("战略甘蔗", "02b-cane-record"):
		var body := _body()
		_check(body.contains("待清偿") and not body.contains("拿水记账"), "details only show recorded unpaid accident")
		_check(body.contains("大黄出勤") and body.contains("时限结束，警示中止"),
			"ending notes the real warning interrupted before its hit result")
	await _pick(&"retry")


func _archive_paging() -> void:
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(4)
	await _pick(&"ask_title")
	await _pick(&"menu")
	await _pick(&"archive")
	var scroll := game.hud.overlay.find_child("PanelScroll", true, false) as ScrollContainer
	_key(KEY_PAGEDOWN, true)
	_key(KEY_PAGEDOWN, false)
	await _frames(4)
	_check(scroll != null and scroll.scroll_vertical > 0, "Page Down reaches the completed village archive")
	_key(KEY_PAGEUP, true)
	_key(KEY_PAGEUP, false)
	await _frames(4)
	_check(scroll != null and scroll.scroll_vertical == 0, "Page Up returns to the archive totals")


func _compensated_departure() -> void:
	await _walk(Vector3(-1, 0, -9.6))
	await _walk(Vector3(-6.4, 0, -10.4))
	await _target(&"cane")
	await _pick(&"take_cane")
	game.farmer.global_position = game.player.global_position + Vector3(0.4, 0.0, 0.0)
	game.farmer.rules._contact = game.tuning.catch_seconds - 0.005
	await _frames(90)
	_check(game.state.heat == 0 and game.state.debt == 200, "actual capture returned with cane debt")
	await _director()
	await _pick(&"return_cane")
	_check(game.state.debt == 0 and game.state.records.has(&"e01"), "returning cane clears only its debt")
	await _earn_ticket()
	await _board()
	await _report(&"end01", "核验离村", "经核验，您仍为普通人", "02c-compensated-departure")
	if await _records("战略甘蔗", ""):
		_check(_body().contains("已清偿") and not _body().contains("待清偿"), "ending records show paid cane as cleared")
	await _pick(&"retry")


func _highlight_fixture() -> void:
	var scenario := Rules.new()
	var events := EventRules.new(ReportTuning.new())
	events.request(scenario, &"red_rope")
	scenario.advance(11.0)
	scenario.apply(&"take_cane")
	scenario.apply(&"captured")
	scenario.apply(&"return_cane")
	scenario.advance(Rules.DEADLINE)
	var report := ReviewCard.new(scenario)
	_check(report.summary.contains("红绳传送") and not report.summary.contains("战略甘蔗"),
		"highlight uses a real unusual event even after a newer routine fine")
	_check(report.records.contains("战略甘蔗") and report.records.contains("已清偿"),
		"all recorded incidents remain available independently of highlight")


func _long_record_fixture() -> void:
	# A synthetic maximum-length snapshot only exercises the scrolling surface.
	game.state.records.assign([&"e01", &"e02", &"e03", &"e04", &"e05", &"e06", &"e08", &"e09", &"e10"])
	game.state.elapsed = Rules.DEADLINE - 0.003
	await _frames(4)
	if await _records("老祖会面", ""):
		var scroll := game.hud.overlay.find_child("PanelScroll", true, false) as ScrollContainer
		_key(KEY_PAGEDOWN, true)
		_key(KEY_PAGEDOWN, false)
		await _frames(5)
		_check(scroll != null and scroll.scroll_vertical > 0, "Page Down reaches hidden incident rows")
		_key(KEY_PAGEUP, true)
		_key(KEY_PAGEUP, false)
		await _frames(5)
		_check(scroll != null and scroll.scroll_vertical == 0, "Page Up returns to the beginning")
	await _pick(&"retry")


func _refused() -> void:
	game.state.add_attention(4)
	await _frames(195)
	await _pick(&"ancestor_refuse")
	await _report(&"end02", "留村待办", "切磋申请未通过", "03-refused")
	if await _records("老祖会面", ""):
		_check(_body().contains("不服"), "records identify the real result of the meeting")
	await _pick(&"retry")


func _report(id: StringName, mark: String, verdict: String, screenshot: String) -> void:
	_check(game.mode == Game.Mode.ENDING and game._profile.endings.has(id), "ending collected " + str(id))
	var seal := game.hud.overlay.find_child("OutcomeSeal", true, false) as Label
	_check(seal != null and seal.text == mark, "correct visible seal " + mark)
	var body := _body()
	_check(body.contains(verdict), "visible true reason " + verdict)
	var elapsed := floori(game.state.elapsed)
	var timed_stats := "游玩时间  %d 分 %02d 秒      善举 %d / 3      事故 %d 件" % [
		floori(elapsed / 60.0), elapsed % 60, game.state.good_deeds.size(), game.state.records.size(),
	]
	_check(body.contains(timed_stats), "summary reflects exact time, deeds and incident count")
	_check(body.contains("剩余现金  ¥%d      剩余欠款  ¥%d" % [game.state.cash, game.state.debt]),
		"summary assigns current money and debt to the correct fields")
	_check(game._actions.has(&"ending_records") and game._actions[0] == &"retry", "details and direct replay share the result")
	await _shot(screenshot)


func _records(expected_text: String, screenshot: String, keyboard := false) -> bool:
	if not game._actions.has(&"ending_records"):
		_check(false, "result exposes an accident journal")
		return false
	if keyboard and DisplayServer.get_name() != "headless":
		for step in 2:
			_key(KEY_TAB, true)
			_key(KEY_TAB, false)
			await _frames(3)
		_check(root.gui_get_focus_owner() == game.hud._active_buttons[2], "Tab can reach the records button")
		await _interact()
	else:
		await _pick(&"ending_records")
	_check(game.mode == Game.Mode.ENDING and _body().contains(expected_text), "visible records contain " + expected_text)
	_check(game._actions.has(&"ending_summary") and game._actions[0] == &"retry", "records allow summary and direct replay")
	if not screenshot.is_empty():
		await _shot(screenshot)
	return true


func _body() -> String:
	var body := game.hud.overlay.find_child("PanelDescription", true, false) as Label
	return body.text if body else ""
