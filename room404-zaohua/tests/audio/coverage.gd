extends "res://tests/audio/week.gd"
## Branch capture. Each fixture sets a story condition, invokes the matching
## gameplay action and leaves its real output in the Master recording.
func run_case()->void:
	match case_id:
		"calibration":await _calibration()
		"callers":await _callers()
		"bulletins":await _bulletins()
		"exchange":await _exchange()
		"hints":await _answers()
		"objects":await _objects()
		"ritual":await _ritual()
		"reread":await _reread()
		"damage":await _damage()
		"layers":await _layers()
		"tv_edge":await _tv_edge()
		_:await super()

func _calibration()->void:
	# Laboratory comparison only. This is never evidence for a game trigger.
	# Keep the same position, recording and gain. Measure before and after
	# each real bus, separately from the real call/peek/TV/tuner routes.
	RuleNotebook.options.sound=0.
	RuleNotebook.options.music=0.
	GlobalState.sync()
	await wait(1.)
	var speaker:=AudioStreamPlayer.new()
	speaker.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	speaker.volume_db=-3.
	add_child(speaker)
	for key:String in ["dv_call_5","dv_out_accepted"]:
		speaker.stream=AudioManager.speech.library.fetch(key).sample
		for bus:String in ["404Voice","404BehindDoor","404Phone","404Television","404Radio","404Tape"]:
			speaker.bus=bus
			check(speaker.bus==bus,"calibration bus "+bus)
			rec.mark("calibration",{"key":key,"bus":bus,"duration":speaker.stream.get_length()})
			speaker.play()
			await wait(speaker.stream.get_length()+.38)
			check(not speaker.playing,"full calibration sequence "+bus)
	speaker.queue_free()

func _verify(key:String)->void:
	await spoken_out(.31)
	check(key in _complete,"reached final syllable of "+key)
	_complete.erase(key)

func _callers()->void:
	for id:int in [1,2,3,4,5,7,0]:
		await reset_to(4)
		await aim("phone",STATIONS.phone)
		gs.knock({"id":id if id else 1,"fake":id!=0,"phone":true})
		await wait(1.71)
		await use()
		rec.mark("verified_phone",{"caller":s.caller,"text":s.call_text})
		check(s.at_phone and not AudioManager._wall_call.playing,"answer mutes bell")
		await _verify("dv_call_"+(str(id) if id else "owner"))
		gs.action("hang_up")
		gs.action("back")
		await wait(.65)

func _bulletins()->void:
	for number:int in range(1,9):
		await reset_to(4)
		s.news=director.NEWS[number]
		s.advert=number<3
		s.override_rule=Sleep.NONE if number%2 else Sleep.ONLY_ALTAR
		await aim("tv",STATIONS.tv)
		gs.interact("tv")
		await switch_to("light",false)
		await switch_to("tv",true)
		rec.mark("bulletin",{"number":number,"news":s.news,"rule":s.override_rule})
		await wait(7.93 if s.advert else 3.95)
		gs.action("back")
		await switch_to("tv",false)
		await wait(.42)
	for rule:String in [Sleep.ONLY_ALTAR,Sleep.NONE,""]:
		await reset_to(4)
		s.proposed_rule=rule
		s.override_rule=rule
		s.spoken_rule=""
		await aim("radio",STATIONS.radio)
		gs.interact("radio")
		for i:int in 5:
			gs.action("tune_right")
			await wait(.11)
		rec.mark("rule",{"expected":rule,"actual":s.station})
		await wait(4.72)
		gs.action("radio_off")
		gs.action("back")
		await wait(.54)

func _exchange()->void:
	for number:int in [1,2,3,4,5,6,7,8]:
		for what:String in ["reject","angry","return"]:
			await reset_to(4)
			if what!="reject":gs.take("money" if what=="angry" else "mop")
			gs.knock({"id":number,"fake":false})
			await wait(1.48)
			gs.open_door()
			await wait(.24)
			if what=="reject":
				gs.action("reject")
			else:
				gs.action("give")
				gs.action("present_"+str(s.selected))
			check(not s.visitor and s.panel=="play","resolution")
			rec.mark("exchange",{"number":number,"decision":what,"caption":s.caption})
			if number!=6:await _verify("v%02d_out_%s"%[number,what])
			else:
				check(not AudioManager.speech.busy(),"no voiced patrol rejection")
				await wait(.91)

func _answers()->void:
	for fake:bool in [false,true]:
		for num:int in [1,3]:
			await reset_to(4)
			s.weather="雨夜" if fake else "无风无雨"
			s.meter=485
			gs.knock({"id":num,"fake":fake,"variant":0})
			await wait(1.54)
			gs.open_door()
			await wait(.49)
			gs.action("ask_0")
			await _verify(gs.script_book.reply(num,s.visitor.answer))
	for row:Array in [[1,"altar"],[2,"altar"],[2,"fallback"],[3,"fallback"],[5,"altar"],[5,"off"],[2,"empty"],[3,"bad"],[3,"money"]]:
		var n:int=row[0]
		var tag:String=row[1]
		await reset_to(4)
		s.override_rule={"altar":Sleep.ONLY_ALTAR,"off":Sleep.NONE}.get(tag,"")
		s.proposed_rule=""
		if n==5:s.override_rule=Sleep.opposite(s.override_rule)
		if n==2 and tag!="empty":gs.take("driver")
		if tag=="money":gs.take("money")
		gs.knock({"id":n,"fake":tag=="money","variant":0,"misled":n==5})
		await wait(1.45)
		gs.open_door()
		await wait(.32)
		if tag=="money":
			gs.action("give")
			gs.action("present_"+str(s.selected))
		else:
			gs.action("accept")
			if n==3:gs.action("reading_"+str((s.meter+int(tag=="bad"))%2))
		rec.mark("tip",{"guest":n,"text":s.caption,"rule":s.override_rule})
		await _verify("v%02d_out_%s"%[n,("tip_"+tag) if tag in ["altar","off","fallback"] else tag])

func _objects()->void:
	for row:Array in [
		["mirror","st_glass"],["strip","st_strip"],["stain","st_wet"],["stain","hw_mud"],
		["vent","hw_vent"],["altar","hw_drawer"],["altar","hw_ember"],["packet","st_pour"]]:
		await reset_to(3)
		s.wet=row[1]=="st_wet"
		if row[1]=="st_pour":gs.interact("thermos")
		if row[1]=="hw_ember":gs.take("smoke")
		gs.interact(row[0])
		await _verify(row[1])
	await reset_to(4)
	gs.interact("breaker")
	gs.action("switch_light")
	gs.action("switch_light")
	gs.action("back")
	await wait(.91)
	check("lamp_wake" in _played,"switch on")
	await switch_to("altar",false)
	gs.take("incense",3)
	gs.labor.use_item("altar")
	await _verify("hw_unlit")
	gs.take("hot")
	gs.labor.use_item("window")
	await _verify("hw_curtain")
	gs.take("thermos")
	s.stock.packet=false
	gs.labor.use_item("packet")
	await _verify("hw_empty")
	for item:String in ["thermos","noodles","dumpling"]:
		await reset_to(3)
		for other:String in ["white","driver",item]:gs.take(other)
		gs.take("mop")
		await _verify("put_"+item)
	await reset_to(5)
	director._unpaid=true
	director.labor(s,"thermos")
	director.labor(s,"brew")
	director.labor(s,"packet")
	await _verify("nuts")
	for variant:String in ["pass","stare","st_tip1","st_tip2"]:
		await reset_to(4)
		director.mirror_fake=false
		if variant=="stare":await aim("mirror",STATIONS.mirror)
		s.override_rule=Sleep.NONE if variant=="st_tip1" else ""
		s.proposed_rule=""
		gs.buildup("mirror")
		await wait(2.49)
		check(s.ghosts.get("mirror")=="real","mirror reveal")
		if variant=="pass":
			await wait(3.25)
			await _verify("noodles")
		elif variant=="stare":
			await wait(DeviceAdapter.deadline(float(RuleNotebook.ghosts.mirror.timeout))-.49)
			await _verify("st_soggy")
		else:
			gs.take("hot")
			gs.labor.use_item("mirror")
			await _verify(variant)

func _ritual()->void:
	gs.new_run()
	for who:String in ["bed","altar","elder","guard"]:gs.befriend(who)
	gs.take("smoke")
	gs.begin_night(7)
	await frames()
	gs.open_door()
	game.set_physics_process(false)
	PowerGridManager.toggle("light")
	PowerGridManager.toggle("altar")
	_user.circuits=PowerGridManager.circuits
	_user.mobile=DeviceAdapter.is_mobile
	_position(Vector3(0.,0.,2.54))
	await _arena_time(2.92)
	_position(Vector3(.15,0.,6.52))
	await _strike("boss_meter",8)
	check(s.phase==2,"ritual phase")
	await spoken_out()
	if s.phase==2:
		# Wait out the wall-break animation, which owns the X coordinate.
		await _arena_time(1.25)
		battle._boss.root.position=Vector3(5.2,0.,5.4)
		await _arena_time(.13)
		check("guard_board" in _played,"corridor patrol signal")
		gs.action("slot_"+str(Belt.index_of(s,"smoke")))
		gs.labor.use_item("altar")
		await _verify("st_left")
	gs.home()
	game.set_physics_process(true)
	await wait(.44)

func _damage()->void:
	# Damaging the power strip is a property receipt, distinct from a water accident.
	await reset_to(4)
	await aim("strip",STATIONS.strip)
	check(game.aim.fire=="strip","power strip collider")
	await fire(3)
	check(s.panel=="death" and s.death_tag=="strip" and not s.accident,"property damage")
	await wait(2.64)
	check(s.panel=="fail" and s.receipt==0 and "st_fail_strip" in _complete,"power strip cut")
	rec.mark("damage",{"tag":s.death_tag,"code":s.receipt,"accident":s.accident})

func _reread()->void:
	await reset_to(4)
	s.meter=486
	gs.knock({"id":3,"fake":true,"variant":0})
	await wait(1.54)
	gs.open_door()
	await wait(.49)
	gs.action("ask_0")
	await _verify("v03_b1_even")
	await reset_to(4)
	await aim("door",STATIONS.door)
	gs.knock({"id":6,"fake":false})
	await wait(1.67)
	await use()
	for i:int in 3:
		gs.action("ask_"+str(i))
		await spoken_out(1.52)
	var count_before:int=s.asked_ids.size()
	var before:float=s.visit_time
	gs.action("ask_0")
	await wait(.47)
	gs.action("listen")
	await wait(1.65)
	check(s.visit_time<before and s.asked_ids.size()==count_before,"chalk replay gives no time")
	check(_played.get("knock_guard")==1 and _played.get("guard_chalk")==2,"three taps and one chalk repeat")
	gs.home()
	await wait(.53)

func _tv_edge()->void:
	await reset_to(1)
	await inspect("tv")
	await _tune(2)
	await wait(3.57)
	rec.mark("late_power_cut",{"drama":s.drama})
	await switch_to("tv",false)
	await wait(.27)
	check(not AudioManager.speakers.tv.playing and s.drama==0.,"silence at power cut")
	await switch_to("tv",true)
	rec.mark("tv_return")
	await wait(3.70)
	check(s.broadcast==Media.CHIME[0] and s.drama<4.,"full announcer on power return")
	gs.befriend("tv")
	await wait(.07)
	check(s.broadcast==Media.CHIME[0],"no partial cameo before actor")
	await wait(.42)
	check(s.broadcast==Media.CHIME[1],"next male line")
	await wait(4.12)
	check(s.broadcast.begins_with("晓雪"),"next full cameo")
	await wait(2.79)
	await switch_to("tv",false)
	await click("back")

func _measure_layer(node:String,key:String)->void:
	await wait(.76)
	var data:Dictionary=AudioManager.layers.channels[node]
	var player:Variant=data.source
	check(data.key==key and player.playing,"loop "+key)
	if data.key!=key or not player.playing:return
	var duration:float=player.stream.get_length()
	var phase:float=player.get_playback_position()
	rec.mark("loop_start",{"key":key,"lane":node,"bus":player.bus,"seek":phase,"duration":duration})
	await wait(duration-phase+.52)
	rec.mark("loop_end",{"key":data.key,"seek":player.get_playback_position()})
	check(data.key==key and player.playing,"wrap "+key)

func _layers()->void:
	await reset_to(1)
	var prior:float=s.options.voice
	s.options.voice=0.
	await switch_to("tv",false)
	await _measure_layer("air","room_hum")
	for part:Array in [["雨夜","window_rain"],["大风","window_wind"]]:
		s.weather=part[0]
		await inspect("window")
		await _measure_layer("weather",part[1])
		await inspect("window")
		await wait(.67)
	await switch_to("tv",true)
	await inspect("tv")
	await _tune(3)
	await _measure_layer("shell","tube_idle")
	await _tune(4)
	await _measure_layer("snow","snow_floor")
	await click("back")
	await switch_to("tv",false)
	await inspect("phone")
	await _measure_layer("receiver","line_air")
	await click("back")
	await inspect("radio")
	await click("tune_right")
	await _measure_layer("dial","tuner_search")
	await click("radio_off")
	for i:int in 3:await click("tune_left")
	await _measure_layer("dial","radio_air")
	await click("radio_off")
	await switch_to("light",false)
	await click("tune_right")
	await _measure_layer("dial","tape_bed")
	await click("radio_off")
	await click("back")
	s.options.voice=prior
	await wait(.45)
