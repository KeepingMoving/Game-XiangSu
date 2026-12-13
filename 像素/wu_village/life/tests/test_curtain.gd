extends "play_case.gd"
## 取票后加载动画必须有机会刷新。后台只能取得资源，节点组装与切场均由首页完成。
var _entered:=0

func _landed(_level:Node)->void:
	_entered+=1

func open(path:String):
	var entry=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	entry.life_dir=path
	entry.entered.connect(_landed)
	root.add_child(entry)
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	return entry

func exercise()->void:
	var path:="user://curtain_"+str(Time.get_ticks_usec())
	var entry=await open(path)
	var frames:=0
	var took:=0
	var shown:=0
	var old:float=entry.runner.elapsed
	var stop:=Time.get_ticks_msec()+45000
	while not root.has_node("Life") and Time.get_ticks_msec()<stop:
		if not is_instance_valid(entry) or not entry.loading: break
		if entry.runner.visible and entry.runner.elapsed>old: shown+=1
		old=entry.runner.elapsed
		if entry.preparing_village(): took+=1
		if frames==17: tap(KEY_ENTER)
		frames+=1
		OS.delay_msec(2)
		await process_frame
	print("curtain frames ",frames," preparing ",took," runner ",shown)
	check(took>0 and shown>=10,"资源准备期间继续画跑猫")
	game=root.get_node_or_null("Life")
	check(game!=null and game.ready_for_play and _entered==1,"票只用一次，完整进村")
	if game:
		await ticks(6)
		check(game.people.all.size()==21 and game.street.get_node("Houses").get_child_count()==56,"人和门无缺")
		game.free()
	elif is_instance_valid(entry): entry.free()
	await ticks(3)
	var other=await open(path+"_cancel")
	await ticks(14)
	if is_instance_valid(other): other.free()
	await ticks(7)
	check(_entered==1 and not root.has_node("Life") and not FileAccess.file_exists(path+"_cancel/day0.sav"),"关闭帷幕时不得在后台开局或写进度")
	finished=true
