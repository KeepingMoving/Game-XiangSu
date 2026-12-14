extends "res://tests/audio/finals.gd"
## A single lease using the real scheduler, inventory, grid and bed validator.
## Use interactions directly where walking would introduce path variance.
func run_case()->void:
	folder=_output
	if case_id.begins_with("rapid"):
		await _rapid()
		return
	match case_id:
		"week":await _week()
		"quick":await _quick()
		"restore":await _restore()
		"wet":await _wet()
		"support":await _support()
		"cycling":await _cycling()
		"movie":
			await _replay()
			await _liu()
		"end1fast":await _ending(1)
		_:await super()

func _rapid()->void:
	gs.new_run()
	gs.befriend("bed")
	gs.begin_night(7)
	gs.open_door()
	await wait(.17)
	gs.lose("16","boss")
	await wait(.11)
	gs.finale(1)
	await wait(.13)
	check(AudioManager.speech.actor=="tenant" and AudioManager.speech.playing,"ending line in flight")
	rec.mark("exit_during_line")

func _cycling()->void:
	var children:=AudioManager.get_child_count()
	var buses:=AudioServer.bus_count
	var first:=0
	for n:int in 16:
		gs.new_run()
		gs.interact("tv")
		for i:int in 6:
			gs.action("channel_"+str(i%4+1))
			await frames(3)
		gs.action("back")
		gs.knock({"id":5,"fake":true,"phone":true})
		await wait(.16)
		gs.interact("phone")
		await wait(.18)
		gs.action("back")
		gs.begin_night(7)
		gs.finale(1)
		await wait(.19)
		gs.home()
		await wait(.56)
		var memory:=OS.get_static_memory_usage()
		var nodes:=AudioManager.get_child_count()
		rec.mark("cycle",{"round":n+1,"nodes":nodes,"ram":memory,"buses":AudioServer.bus_count,
			"voices":AudioManager.speech.library.cache.size(),"field":AudioManager.field.cached.size()})
		if n==3:first=memory
		check(nodes==children and buses==AudioServer.bus_count,"fixed player count")
		check(not AudioManager.speech.busy() and not AudioManager.speakers.busy() and not AudioManager._active,"empty on return")
		if n>3:check(memory-first<2048*1024,"bounded after warmup")

func _quick()->void:
	await frames(14)
	await click("settings")
	await frames(16)
	await click("toggle_quick")
	await frames(17)
	check(s.options.quick,"short interview selected")
	await snap("short")
	await click("back")
	await reset_to(4)
	gs.knock({"id":1,"fake":false})
	await wait(1.59)
	gs.open_door()
	await spoken_out()
	gs.action("ask_0")
	await frames()
	check(AudioManager.speech.actor=="rider","starts with visitor")
	await spoken_out()
	gs.home()
	await frames()
	game._settings("quick",false)
	await frames()
	check(not s.options.quick,"ordinary interviews restored")

func _restore()->void:
	RuleNotebook.save_path=_output.path_join("checkpoint.json")
	gs.new_run()
	gs.befriend("bed")
	gs.begin_night(7)
	gs.open_door()
	await wait(1.07)
	game.command("pause")
	await wait(.46)
	gs.home()
	await wait(.72)
	RuleNotebook.read_profile()
	check(RuleNotebook.checkpoint and s.panel=="menu","recovered checkpoint")
	gs.action("start")
	check(s.panel=="boss","resume seventh night")
	await wait(3.36)
	gs.lose("16","boss")
	await wait(2.6)
	gs.action("retry")
	await wait(1.11)
	gs.home()
	await wait(1.31)
	check(not AudioManager.speech.busy() and not AudioManager.speakers.busy(),"no remaining dialogue")
	RuleNotebook.save_path=""

func _wet()->void:
	await reset_to(3)
	s.wet=true
	s.dirt=2
	s.stain=true
	await frames(4)
	var mark:Vector3=game.room.targets.stain
	rec.mark("wet_steps",{"spot":str(mark)})
	game.player.position=Vector3(mark.x,.02,mark.z+.69)
	game.player.yaw=0.
	game.player.look(Vector2.ZERO,1.)
	# Place the player near a footfall. Verify a real movement contact.
	game.player._stride=game.player.STEP-.29
	game.player.touch=Vector2(0.,-.68)
	await wait(.57)
	game.player.touch=Vector2.ZERO
	await wait(.62)
	check(_played.get("wet_step",0)>0,"step over a wet footprint")
	for item:String in Belt.EMPTY:
		gs.take(item)
		await wait(.56)
		gs.interact("desk")
		gs.action("store_"+str(s.selected))
		gs.action("back")
		await wait(.49)
	gs.home()
	await wait(.7)

func _support()->void:
	gs.new_run()
	for who:String in Belt.ALLOWED:gs.befriend(who)
	gs.begin_night(7)
	await frames()
	gs.open_door()
	game.set_physics_process(false)
	_user.circuits=PowerGridManager.circuits
	_user.mobile=DeviceAdapter.is_mobile
	_position(Vector3(0.,0.,2.54))
	# Exercise the actual proximity predicates without depending on navigation.
	battle._boss.root.position=Vector3(-6.2,0.,6.8)
	await _arena_time(.08)
	await spoken_out(.29)
	check("st_liu" in _complete,"Liu at 403")
	await _arena_time(2.53)
	battle.damage()
	await spoken_out(.29)
	check("st_debit200" in _complete,"200 left")
	_position(Vector3(-1.8,0.,6.8))
	await _arena_time(.06)
	await spoken_out(.36)
	check("st_dumpling" in _complete,"Aunt Wang at 402")
	check(_locations.get("bowl_drop",Vector3.ZERO).z>6.,"ceramic at 402")
	_position(Vector3(0.,0.,2.54))
	await _arena_time(2.39)
	battle.damage()
	await spoken_out(.26)
	await _arena_time(2.16)
	battle.damage()
	await spoken_out(.29)
	check("st_debit100" in _complete,"100 left")
	gs.home()
	game.set_physics_process(true)
	await wait(.82)

func _equip(item:String)->void:
	var slot:int=Belt.index_of(s,item)
	if slot>0:gs.action("slot_"+str(slot))
	elif s.items[item]:
		gs.interact("desk")
		gs.action("pickup_"+item)
	elif item in ["incense","driver"]:
		gs.interact("cabinet" if item=="driver" else "altar_drawer")
		gs.action("pickup_"+item)
	else:gs.interact(item)
	await frames(3)
	check(Belt.hand(s)==item,"belt "+item)

func _burn()->void:
	await switch_to("tv",false)
	await switch_to("altar",true)
	if s.items.incense<3:
		gs.interact("altar_drawer")
		gs.action("pickup_incense")
	await _equip("incense")
	for j:int in 3:
		gs.labor.use_item("altar")
		await wait(.38)

func _guest()->void:
	var v:Dictionary=s.visitor
	rec.mark("scheduled",{"night":s.night,"number":v.id,"fake":v.fake,"time":s.visit_time})
	if s.ringing>0.:
		gs.interact("phone")
		await wait(1.18)
		gs.action("back")
	if v.id==2 and not v.fake:await _equip("driver")
	gs.open_door()
	check(s.panel=="peek","scheduled peek")
	await wait(.89)
	gs.action("ask_0")
	await wait(1.09)
	if v.fake:
		gs.action("reject")
		match int(v.id):
			2,4,5:
				await switch_to("light",false)
				if v.id==4:gs.interact("wardrobe")
				await wait(5.26)
				if s.hiding:gs.interact("wardrobe")
			3,7:
				gs.action("slot_0")
				gs.fire("trash")
			6:await _burn()
	else:
		gs.action("accept")
		if v.id==3:gs.action("reading_"+str(s.meter%2))
		if v.id==4:gs.interact("offering")
	check(s.panel=="play" and (not s.visitor or s.visitor!=v),"scheduled visit settled")
	await wait(.31)

func _quiet()->void:
	for i:int in 135:
		await wait(.1)
		if s.panel!="play":
			check(false,"night "+str(s.night)+" receipt "+str(s.receipt))
			return
		if "bed" in s.ghosts:
			if s.ghosts.bed=="real":gs.interact("bed")
			else:gs.fire("bed")
		if s.ghosts.get("mirror")=="fake":gs.fire("mirror")
		if s.visitor:
			await _guest()
			continue
		if s.ghosts or s.builds:continue
		if s.ready and (director.next<director.waves.size() or s.handled!=director.waves.size()):continue
		return
	check(false,"pending event "+str(s.defense))

func _job(job:String)->void:
	rec.mark("task",{"job":job,"night":s.night})
	match job:
		"supper":
			await _equip("thermos")
			await _quiet()
			await _equip("thermos")
			await aim("packet",STATIONS.packet)
			await fire(78)
			check(Belt.hand(s)=="hot","hot water")
			await aim("mirror",STATIONS.mirror)
			await fire(45)
		"floor":
			if s.wet:await switch_to("tv",false)
			await _equip("mop")
			await aim("stain",POS_STAIN[s.dirt])
			await fire(88)
		"radio":
			gs.interact("radio")
			for j:int in 5:
				gs.action("tune_right")
				await wait(.13)
			await wait(.75)
			gs.action("back")
		"bin":
			gs.interact("bin")
			gs.action("bin_out")
		"altar":await _burn()
		"calendar":
			gs.interact("table")
			gs.action("flip")
			gs.action("back")
		"notice":
			gs.interact("notice")
			gs.action("peel")
			gs.action("back")
	check(job in s.done,"finished "+job)
	await _quiet()

func _week()->void:
	await click("start")
	await wait(.81)
	await click("back")
	for night:int in range(1,7):
		rec.mark("evening",{"night":s.night,"jobs":s.jobs,"forecast":s.weather,"visits":director.waves.size()})
		check(s.night==night and s.panel=="play","night "+str(night))
		if errors:return
		for job:String in s.jobs:
			await _job(job)
			if errors:return
		if s.anomaly=="white":gs.interact("altar")
		elif s.anomaly=="wire":gs.fire("table")
		elif s.anomaly=="stool":gs.fire("stool")
		await wait(.61)
		check(s.ready and s.locked and not s.anomaly and s.handled==director.waves.size(),"ready")
		if Sleep.requirement(s):
			await switch_to("light",false)
			await switch_to("tv",false)
			await switch_to("altar",Sleep.requirement(s)==Sleep.ONLY_ALTAR)
		await wait(.93)
		gs.interact("bed")
		check(s.panel=="sleep","lying down")
		await wait(6.)
		if errors:return
	check(s.night==7 and s.panel=="play" and RuleNotebook.checkpoint,"7th night checkpoint")
	rec.mark("morning_7",{"crew":s.friends,"clock":s.clock})
	await wait(1.73)
	gs.open_door()
	await wait(4.08)
	check(s.panel=="boss" and not s.solo,"inspection")
