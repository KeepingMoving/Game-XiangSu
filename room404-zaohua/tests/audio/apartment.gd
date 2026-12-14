extends "res://tests/audio/broadcast.gd"
## Real-time, scripted sound stages. Time only advances in the running game.
## Conditions are set explicitly; no fabricated voice or effect calls here.
func run_case()->void:
	folder=_output
	if case_id.begins_with("visit"):
		await _visits(case_id.trim_prefix("visit").to_int())
		return
	match case_id:
		"holds":await _holds()
		"ghosts":await _ghosts()
		"items":await _items()
		"sleep":await _sleep()
		"power":await _power()
		"changes":await _changes()
		"steps":await _steps()
		"default_save":await _migration()
		"focus":await _focus()
		_:await super()

func spoken_out(extra:float=.15)->void:
	var age:=Time.get_ticks_msec()
	await frames(2)
	while AudioManager.speech.busy() and Time.get_ticks_msec()-age<12600:
		await get_tree().process_frame
	check(not AudioManager.speech.busy(),"speech or queue eventually retired")
	await wait(extra)

func _visits(number:int)->void:
	# Real touch events allow time for the slowest two performances. The same
	# authored 12+5 s clock is used in tests/inputs.gd and the mobile release.
	for fake:bool in [false,true]:
		await reset_to(4)
		if number==2 and not fake:
			await inspect("cabinet")
			await click("pickup_driver")
			check(s.hand=="driver","brought driver")
		await aim("door",STATIONS.door)
		var fixture:={"id":number,"fake":fake,"variant":0,"misled":false}
		rec.mark("visit",fixture)
		gs.knock(fixture)
		await wait(1.93)
		await use()
		rec.mark("greet",{"words":s.visitor.opening})
		await spoken_out(.42 if number==6 else .16)
		for i:int in 3:
			check(s.panel=="peek" and not s.visitor.is_empty(),"waiting for interview "+str(i))
			if s.panel!="peek":return
			await click("ask_"+str(i))
			rec.mark("answer",{"visitor":number,"fake":fake,"question":s.visitor.questions[i],
				"words":s.visitor.answer,"time":s.visit_time,"i":i})
			var act:bool=gs.script_book.reply(number,s.visitor.answer).begins_with("@")
			await spoken_out(1.49 if act else .135)
		check(s.panel=="peek" and s.asked_ids.size()==3,"all three without timeout")
		if s.panel!="peek":return
		if fake and number in [2,4,5]:await switch_to("light",false)
		await click("reject" if fake else "accept")
		if number==3 and not fake:await click("reading_"+str(s.meter%2))
		rec.mark("response",{"words":s.caption,"who":s.speaker,"defense":s.defense})
		if fake:
			match number:
				2,4,5:
					if number==4:gs.interact("wardrobe")
					await wait(5.42)
				3,7:
					await wait(.9)
					gs.fire("trash")
				6:
					gs.take("incense",3)
					for i:int in 3:
						gs.labor.use_item("altar")
						await wait(.51)
		await spoken_out(.76)
		check(s.panel=="play" and not s.visitor,"visit resolved "+str(number))

func _action(tag:String,station:Vector3,seconds:float)->void:
	await aim(tag,station)
	check(game.aim.item==tag,"right use target for "+tag)
	var item:String=s.hand
	rec.mark("press",{"item":item,"tag":tag})
	await fire(int(60*seconds*.34))
	check(not game._holding and is_zero_approx(s.hold),"released "+item)
	rec.mark("released",{"item":item})
	await wait(.53)
	rec.mark("finish_press",{"item":item,"tag":tag})
	await fire(ceili(60*seconds)+9)
	check(is_zero_approx(s.hold),"completed "+item)
	rec.mark("done",{"item":item})
	await wait(.84)

func _holds()->void:
	await reset_to(1)
	await inspect("thermos")
	await _action("packet",STATIONS.packet,1.15)
	check(s.brewed and s.hand=="hot","cooked")
	await _action("mirror",STATIONS.mirror,.62)
	check(s.steam=="mirror","fogged")
	await inspect("mop")
	await _action("stain",POS_STAIN[s.dirt],1.32)
	check(s.wiped and not s.stain,"floor dry")
	await reset_to(4)
	await inspect("cabinet")
	await click("pickup_driver")
	await _action("vent",STATIONS.vent,.72)
	check(s.vent_open,"vent cover")
	gs.take("smoke")
	await frames()
	await _action("altar",STATIONS.altar,1.)
	check(not Belt.has(s,"smoke"),"box consumed")
	await spoken_out()
	await reset_to(4)
	gs.take("hot")
	await aim("mirror",STATIONS.mirror)
	game.command("fire_down")
	await wait(.26)
	game.command("slot_0")
	await frames()
	check(not s.hold and AudioManager._hold_id==-1,"switch stops evaporation")
	gs.take("smoke")
	await aim("altar",STATIONS.altar)
	game.command("fire_down")
	await wait(.28)
	game.command("pause")
	rec.mark("paused_hold")
	await wait(.52)
	game.command("resume")
	await frames()
	check(not s.hold and AudioManager._hold_id==-1,"pause releases hold")
	game.command("fire_down")
	await wait(.21)
	gs.home()
	await wait(.6)
	check(AudioManager._hold_id==-1,"reset cancels")

func _items()->void:
	await reset_to(4)
	for tag:String in ["desk","altar_drawer","cabinet","bin","coat","pillow","table","notice"]:
		await inspect(tag)
		await wait(.82)
		if tag=="table":
			await click("flip")
			await wait(.83)
			gs.action("glass")
		if tag=="notice":
			gs.action("peel")
			await wait(.87)
		if tag=="altar_drawer" or tag=="bin":
			gs.action("old_bill")
			await wait(.47)
		if tag=="bin":gs.action("bin_out")
		if s.overlay:gs.action("back")
		await wait(.31)
	for item:String in Belt.EMPTY:
		rec.mark("take",{"item":item})
		gs.take(item)
		check(Belt.hand(s)==item,"pickup "+item)
		await spoken_out(.55)
	await inspect("desk")
	gs.action("store_"+str(s.selected))
	await wait(.45)
	gs.action("back")
	gs.take("dumpling")
	gs.labor.use_item("")
	await spoken_out()
	for slot:int in 4:
		gs.action("slot_"+str(slot))
		await wait(.33)
	for tag:String in ["book","jobs","honors"]:
		gs.action(tag)
		await wait(.65)
		gs.action("back")
		await wait(.29)
	await inspect("window")
	await wait(1.06)
	await inspect("window")
	await wait(1.)
	await inspect("door")
	await spoken_out()
	await inspect("door")
	await spoken_out()

func _ghosts()->void:
	for fake:bool in [false,true]:
		await reset_to(3)
		s.meter=485 if fake else 484
		s.bed_fake=fake
		director.mirror_fake=fake
		await aim("bed",STATIONS.bed)
		rec.mark("bed_warning",{"fake":fake})
		gs.buildup("bed")
		await wait(3.1)
		check(s.ghosts.bed==("fake" if fake else "real"),"bed reveal")
		if fake:
			gs.take("money")
			gs.labor.use_item("bed")
		else:await use()
		await spoken_out(.67)
		await aim("mirror",STATIONS.mirror)
		rec.mark("glass_warning",{"fake":fake})
		gs.buildup("mirror")
		await wait(3.02)
		check(s.ghosts.mirror==("fake" if fake else "real"),"glass reveal")
		if fake:
			gs.fire("mirror")
		else:
			gs.take("noodles")
			gs.labor.use_item("mirror")
			await spoken_out()
			gs.take("hot")
			gs.labor.use_item("mirror")
		await spoken_out(.84)
		check(not s.ghosts,"roommates finished")

func _changes()->void:
	await reset_to(4)
	for tag:String in ["stool","wire","white"]:
		s.anomaly=tag
		await wait(.39)
		if tag=="white":gs.interact("altar")
		else:gs.fire("table" if tag=="wire" else "stool")
		await wait(.84)
	await switch_to("light",false)
	for i:int in range(1,4):
		gs.fire("brick"+str(i))
		await wait(1.21)
	check(s.bricks.is_empty(),"all three hiding places")
	gs.knock({"id":2,"fake":true})
	await wait(1.5)
	gs.open_door()
	gs.action("give")
	gs.action("present_"+str(Belt.index_of(s,"tape")))
	await spoken_out(.71)
	check(s.tape_saved and not s.visitor,"peephole taped")
	gs.knock({"id":3,"fake":true})
	await wait(1.71)
	gs.open_door()
	gs.action("reject")
	await wait(.96)
	gs.action("slot_"+str(Belt.index_of(s,"money")))
	gs.labor.use_item("trash")
	await spoken_out(.7)
	check(s.trash=="" and not s.visitor,"QR rejected")

func _sleep()->void:
	await reset_to(1)
	for job:String in s.jobs:gs.complete(job)
	await wait(1.78)
	await inspect("bed")
	check(s.panel=="sleep","sleep starts")
	await wait(6.06)
	check(s.night==2 and s.panel=="play","morning")
	await reset_to(3)
	for job:String in s.jobs:gs.complete(job)
	await wait(1.62)
	gs.interact("bed")
	rec.mark("bad_night")
	await wait(4.62)
	check(s.panel=="fail","failed sleep, wrong electricity")

func _power()->void:
	await reset_to(4)
	await inspect("breaker")
	await click("switch_light")
	await click("back")
	await inspect("wardrobe")
	check(s.hiding,"hidden")
	await wait(3.03)
	gs.knock({"id":2,"fake":true})
	await wait(1.82)
	gs.interact("")
	gs.door.clear()
	await wait(.93)
	await switch_to("altar",false)
	rec.mark("decay",{"deadline":DeviceAdapter.deadline(25.)})
	await wait(DeviceAdapter.deadline(25.)-.32)
	check(PowerGridManager.level==1 and PowerGridManager.decay_left()>0.,"no early altar loss")
	await wait(.65)
	check(PowerGridManager.level==2,"lost altar")
	await switch_to("altar",true)
	await inspect("altar_drawer")
	await click("pickup_incense")
	for i:int in 3:
		gs.labor.use_item("altar")
		await wait(.7)
	await spoken_out(.59)
	check(PowerGridManager.level==0,"restored")
	gs.take("white")
	gs.labor.use_item("altar")
	await wait(1.12)
	await reset_to(2)
	await switch_to("altar",true)
	rec.mark("overload",{"deadline":DeviceAdapter.deadline(4.)})
	await wait(DeviceAdapter.deadline(4.)-.3)
	check(s.panel=="play" and PowerGridManager.overload>0.,"no early blackout")
	await wait(.64)
	check(s.panel=="death","two-second receipt cut")
	await wait(2.38)
	check(s.panel=="fail","overload consequence")

func _steps()->void:
	await reset_to(1)
	s.weather="雨夜"
	await inspect("window")
	await wait(2.21)
	await inspect("window")
	await wait(.83)
	s.weather="大风"
	await inspect("window")
	await wait(2.24)
	await inspect("window")
	await wait(.89)
	s.weather="无风无雨"
	await inspect("window")
	await wait(.96)
	await aim("door",STATIONS.door)
	await key(KEY_SPACE)
	await wait(1.)
	for binding:Key in [KEY_A,KEY_D,KEY_W,KEY_S]:
		for down:bool in [true,false]:
			var ev:=InputEventKey.new()
			ev.pressed=down
			ev.keycode=binding
			ev.physical_keycode=binding
			Input.parse_input_event(ev)
			await wait(.71 if down else .15)
	await wait(2.02)

func _migration()->void:
	var path:=RuleNotebook.save_path
	RuleNotebook.save_path=_output.path_join("profile.json")
	var file:=FileAccess.open(RuleNotebook.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":4,"truths":["T01"],"unlocked":[0],"options":{"sound":.0,"music":.32,"voice":.0},"watched":true}))
	file.close()
	RuleNotebook.read_profile()
	check("T01" in RuleNotebook.truth_ids and 0 in RuleNotebook.unlocked,"migrated achievements")
	rec.mark("legacy",RuleNotebook.options)
	check(RuleNotebook.options.sound==0. and RuleNotebook.options.voice==0.,"preserve opt-out")
	await reset_to(1,false)
	await inspect("thermos")
	await wait(1.62)
	await inspect("door")
	await wait(1.2)
	gs.home()
	RuleNotebook.save_path=path

func _focus()->void:
	await reset_to(1)
	await inspect("tv")
	await _tune(2)
	await wait(.69)
	get_window().focus_exited.emit()
	await frames()
	check(s.overlay=="pause","focus loss pauses")
	var frozen:float=AudioManager.speakers.tv.get_playback_position()
	rec.mark("focus_lost",{"position":frozen})
	await wait(.732)
	check(absf(AudioManager.speakers.tv.get_playback_position()-frozen)<.11,"freeze programme")
	game.command("resume")
	await wait(.439)
	var new_time:float=AudioManager.speakers.tv.get_playback_position()
	rec.mark("focus_resumed",{"position":new_time})
	check(new_time>frozen and new_time-frozen<.64,"playhead resumed")
	await wait(1.74)
