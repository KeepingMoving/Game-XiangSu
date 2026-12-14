extends SceneTree
## Replay the cinematic without claiming any real player profile.
const MAIN := preload("res://room404/main.tscn")
var failures := 0
var stage: Variant
var played: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, problem: String) -> void:
	if not condition:
		failures += 1
		push_error("交房演出 " + problem)

func _run() -> void:
	stage = MAIN.instantiate()
	stage.save_path = ""
	root.add_child(stage)
	await process_frame
	stage._action("start")
	if not "tour" in stage or stage.tour == null:
		push_error("第一次办理入住应进入交房动画")
		quit(1)
		return
	_check(stage.game.panel=="menu" and stage.game.events.is_empty(), "片头提前抽签")
	var movie: Variant = stage.tour
	var seen := {}
	movie.cued.connect(func(key: String): played.append(key))
	for i in 10:
		await process_frame
	stage._focus_lost()
	var at: float = movie.time
	for i in 6:
		await process_frame
	_check(is_equal_approx(at,movie.time) and movie.paused, "切出应用后时间没有停止")
	_key(KEY_SPACE)
	_check(not movie.paused, "继续失败")
	for i in 400:
		if not stage.tour:
			break
		seen[movie.shot] = true
		movie.advance(.11)
	_check(seen.size()>=7 and "tv" in seen and "green" in seen and "red" in seen, "漏镜头")
	for key in ["stamp","keys","startup","zap","fragments","unlock","paper"]:
		_check(played.has(key), "漏声音 " + key)
	_check(played.count("stamp")==1 and played.count("fragments")==1, "声音重复")
	_check(stage.tour==null and stage.game.events==[1] and stage.game.night==1, "放映后没有回到第一晚")
	_check(stage.game.unlocked.is_empty() and stage.game.friends.is_empty(), "演示修改了档案")
	_check(stage.player.camera.current and stage.hud.visible and not stage._attack, "首局控制权")
	stage._action("menu")
	stage._action("start")
	_check(stage.tour==null and stage.game.panel=="play", "二次入住反复播放")
	stage._action("menu")
	stage._action("replay")
	_key(KEY_ESCAPE)
	_check(stage.tour==null and stage.game.panel=="menu" and stage.overview.current, "重播跳过后未返回封面")
	stage._action("toggle_mobile")
	stage._action("replay")
	_check(stage.tour != null, "触屏重播")
	var skip: Vector2 = stage.tour.overlay.skip_rect().get_center()
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.pressed = down
		event.position = skip
		root.push_input(event,true)
	await process_frame
	_check(stage.tour==null and stage.hud.visible and stage.game.panel=="menu", "触屏跳过")
	stage._action("replay")
	for i in 300:
		if not stage.tour:
			break
		stage.tour.advance(.1)
	_check(stage.tour==null and stage.game.panel=="menu" and stage.overview.current, "完整重播后没有回到主菜单")
	stage.queue_free()
	await process_frame
	await process_frame
	await _check_saved_viewing()
	if failures==0:
		print("ROOM404 TOUR PASS | first stay, focus, synced cues, replay, keyboard, touch, clean handoff")
	quit(1 if failures else 0)

func _check_saved_viewing() -> void:
	var base := "user://tour_test_%s" % Time.get_ticks_usec()
	var settings := ConfigFile.new()
	settings.set_value("options","music",.38)
	_check(settings.save(base+".cfg")==OK,"无法创建独立旧版设置")
	for launch in 2:
		stage = MAIN.instantiate()
		stage.save_path = base+".json"
		stage.options_path = base+".cfg"
		root.add_child(stage)
		await process_frame
		_check(is_equal_approx(stage.options.music,.38),"旧版音量丢失")
		_check(is_equal_approx(stage.options.voice,.85 if launch==0 else .31),"角色音量未保存")
		stage._action("start")
		if launch==0:
			_check(stage.tour!=null,"升级后初次观看")
			_key(KEY_ENTER)
			stage._setting("voice",.31)
		_check(stage.tour==null and stage.game.panel=="play","跨启动跳过记录")
		stage.queue_free()
		await process_frame
		await process_frame
	_check(not FileAccess.file_exists(base+".json"),"片头意外写入游戏档案")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(base+".cfg"))

func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)
