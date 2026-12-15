extends "res://tests/inputs.gd"
## Feed actual viewport events, including the release that must NOT hit a second control.
var sounds:Array[String]=[]
var db:Node

func _ready()->void:
	if DisplayServer.get_name()=="headless":
		push_error("CCTV picture proof requires rendered viewport output")
		get_tree().quit(2)
		return
	RuleNotebook.save_path=""
	GlobalState.initialize()
	RuleNotebook.case_ids.clear()
	RuleNotebook.case_achievements.clear()
	db=get_node("/root/EndingDatabase")
	var args:=OS.get_cmdline_user_args()
	folder=args[0] if args else ""
	touch=args.has("mobile")
	game=Main.instantiate()
	add_child(game)
	game._settings("mobile",touch)
	if get_window().focus_exited.is_connected(game._lost_focus):
		get_window().focus_exited.disconnect(game._lost_focus)
	AudioManager.effect_started.connect(func(key:String,_scope:String,_bus:String,_p:Node)->void:sounds.append(key))
	await frames(20)
	await _interview()
	if not errors:await _paths()
	await preload("res://tests/scene_teardown.gd").release(game)
	print("CCTV INPUT • checks=",count," failures=",errors," touch=",touch)
	get_tree().quit(int(errors>0))

func _simulate_blur()->void:
	# Bind the production handler only around the injected OS event. External
	# focus changes during screenshot capture must not drive this test.
	get_window().focus_exited.connect(game._lost_focus,CONNECT_ONE_SHOT)
	get_window().focus_exited.emit()

func _guest(number:int,night:int)->void:
	GlobalState.director.rng.seed=404
	GlobalState.new_run()
	if night!=1:GlobalState.begin_night(night)
	GlobalState.director.waves.clear()
	if not PowerGridManager.circuits.tv:
		if PowerGridManager.circuits.altar:PowerGridManager.toggle("altar")
		PowerGridManager.toggle("tv")
	GlobalState.knock({"id":number,"fake":true,"variant":0})
	GlobalState.open_door()
	await frames(30)

func _interview()->void:
	await _guest(2,4)
	var remaining:float=s.visit_time
	_simulate_blur()
	await frames(4)
	check(s.overlay=="pause" and is_equal_approx(remaining,s.visit_time),"A normal focus loss must pause the visit")
	if errors:return
	await key(KEY_ESCAPE)
	check(not s.overlay and s.panel=="peek","No return to the visit")
	await snap("01_questions")
	var eye:RefCounted=game.hud._interview
	check(eye.feed.accessibility_name=="监控","Missing monitor at top left")
	if errors:return
	check(eye.feed.get_global_rect().position.x<game.hud.size.x*.1,"Monitor placement")
	# Holding a question while switching modes must never activate the
	# replacement when the mouse or touch is released.
	var held:=point("ask_2")
	press(held,true)
	await frames(2)
	await key(KEY_Q)
	press(held,false)
	await frames(5)
	check(not s.ending_id and not s.asked and s.responding,"Released a question onto a different response")
	if errors:return
	await key(KEY_Q)
	await click("respond")
	check(s.responding and s.panel=="peek","No neutral response phase")
	if errors:return
	var active_speech:Dictionary=s.duplicate()
	active_speech.door_actor="elder"
	active_speech.audible="elder"
	eye.refresh(active_speech,0.)
	check(eye.speaker.text==s.visitor.name and eye.reply.text.replace("\n","")==s.visitor.opening,"Response mode covered a speaking guest")
	active_speech.door_actor=""
	active_speech.audible=""
	active_speech.dialogue_busy=true
	eye.refresh(active_speech,0.)
	check(eye.speaker.text==s.visitor.name,"Narration flickered between two lines")
	active_speech.dialogue_busy=false
	eye.refresh(active_speech,0.)
	check(eye.speaker.text=="我","A silent moment did not expose the tenant's observation")
	var rows:Array=[]
	for i:int in 3:
		var b:=controls.find_child("response_"+str(i),true,false) as Button
		check(b!=null and b.is_visible_in_tree(),"Cannot choose row "+str(i))
		if not b:return
		check(not "禁忌" in b.accessibility_name+b.tooltip_text,"Accessible name leak")
		rows.append(b)
		check(b._body_px==rows[0]._body_px,"Response font disclosed row "+str(i)+": "+str(b._body_px)+" vs "+str(rows[0]._body_px))
		check(b.size.is_equal_approx(rows[0].size) and b.modulate==rows[0].modulate,"Unequal choice layout")
	check(is_equal_approx(rows[2].position.y-rows[1].position.y,rows[1].position.y-rows[0].position.y),"Inconsistent option spacing")
	await frames(180)
	# Align the physical case time, not the caption or the screenshot.
	GlobalState.effect.emit("alarm",null)
	await frames(24)
	GlobalState.director.elapsed=1746.
	s.visit_time=2.36
	await frames(14)
	await snap("02_decision")
	var before:=get_viewport().get_texture().get_image()
	var deadline:float=s.visit_time
	sounds.clear()
	if touch:await click("response_2")
	else:await key(KEY_3)
	check(s.ending_id=="ending_taboo_504" and s.vigilance==100,"No verdict from actual input")
	if errors:return
	var locked:float=s.visit_time
	check(absf(deadline-locked)<.06,"Missed the final click")
	await key(KEY_ESCAPE)
	_simulate_blur()
	await frames(8)
	check(s.panel=="peek" and not s.overlay and is_equal_approx(s.visit_time,locked),"Input or blur escaped freeze")
	check(eye.percent.text=="100%" and eye.picks[2].exposed,"No visible red verdict")
	await snap("03_reveal")
	while s.panel=="peek" and s.taboo_elapsed<.466:await frames(1)
	await snap("04_cut")
	await frames(9)
	check(s.panel=="ending","Missed deadline for blackout")
	await frames(13)
	await snap("05_black")
	await frames(15)
	await snap("06_signal")
	await frames(16)
	await snap("07_print")
	await frames(26)
	await _check_case("ending_taboo_504","08_taboo")
	if errors:return
	var image:Image=game.hud._ending.freeze_texture.get_image()
	check(image.get_size()==before.get_size() and not image.is_empty(),"Texture dimensions differ from viewport")
	check(s.ending_time=="03:14","Lost the in-game clock")
	var diff:=0.
	var high:=.0
	for x:int in 14:
		for y:int in 12:
			var ix:=int((.17+.02*x)*image.get_width())
			var iy:=int((.2+.04*y)*image.get_height())
			var value:=image.get_pixel(ix,iy).v
			diff+=absf(value-before.get_pixel(ix,iy).v)
			high=maxf(high,value)
	check(diff/168.<.08 and high>.22,"Wrong frame or blank image")
	check("sleep_ready" not in sounds,"A pending alarm rang after the verdict")
	check(sounds.count("signal_drop")==1 and sounds.count("breach_crack")==1 and sounds.count("forfeit_stamp")==1,"Cue count "+str(sounds))
	game.hud._resize()
	await frames(8)
	check(sounds.count("forfeit_stamp")==1,"Resize repeated the seal")
	await click("retry")
	check(s.night==1 and s.panel=="play" and not game.hud._ending,"Re-entry via the new button")

func _check_case(id:String,tag:String)->void:
	var result:Control=game.hud._ending
	check(s.ending_id==id and result!=null,"Wrong file "+id)
	if not result:return
	var data:Dictionary=db.ENDINGS[id]
	var cam:=result.get_node("%CameraFrame") as Control
	var title:=result.get_node("%Title") as Label
	var seal:=result.get_node("%SealStamp") as Control
	var text:=result.get_node("%Epitaph") as Label
	var note:=result.get_node("%Achievement") as Label
	var time:=result.get_node("%Timestamp") as Label
	check(result.freeze_texture!=null,"Missing image")
	check(title.text==data.title and text.text.replace("\n","")==data.epitaph and data.achievement_name in note.text,"Wrong verdict")
	check(time.text==("楼道监控 · 06:00" if data.is_good_ending else "监控中断 · "+s.ending_time),"Wrong timestamp "+time.text)
	check(not cam.get_global_rect().intersects(title.get_global_rect()),"Image covers title")
	check(not seal.get_global_rect().intersects(title.get_global_rect()),"Title hidden by stamp")
	check(text.get_global_rect().end.y<note.get_global_rect().position.y,"Achievement overprints narrative")
	check(controls.find_child("retry",true,false).is_visible_in_tree(),"No re-entry button")
	for key:String in ["retry","home"]:
		var b:=controls.find_child(key,true,false) as Button
		check(not b.disabled and b.get_theme_stylebox("normal") is StyleBoxEmpty,"Missing enabled frameless control")
		check(Rect2(Vector2.ZERO,game.hud.size).encloses(b.get_global_rect()),"Button outside safe area")
	await snap(tag)

func _tab_moves(sheet:String)->void:
	if touch:return
	var original:=get_viewport().gui_get_focus_owner()
	check(original and original.name=="back","No neutral keyboard focus on "+sheet)
	await key(KEY_TAB)
	var after:=get_viewport().gui_get_focus_owner()
	check(s.overlay==sheet and after and after!=original,"Tab swallowed on "+sheet+" from "+str(original)+" to "+str(after))

func _paths()->void:
	await _guest(1,1)
	await click("respond")
	await click("response_2")
	await frames(110)
	await _check_case("ending_door_open","09_door")
	await click("home")
	check(s.panel=="menu","Leave to lobby")
	await click("honors")
	await click("honor_tab_5")
	await frames(19)
	await snap("10_records")
	await click("back")
	GlobalState.new_run()
	GlobalState.begin_night(3)
	if not PowerGridManager.circuits.tv:PowerGridManager.toggle("tv")
	if PowerGridManager.overload>0.:PowerGridManager.toggle("light")
	GlobalState.director.elapsed=1080.
	await frames()
	await aim("tv",STATIONS.tv)
	await use()
	await click("channel_4")
	await frames(261)
	await _check_case("ending_tv_channel4","11_snow")
	if errors:return
	await click("retry")
	GlobalState.begin_night(5)
	await frames()
	await aim("bed",STATIONS.bed)
	await use()
	await _tab_moves("jobs")
	await click("skip_cleaning")
	await frames(80)
	await _check_case("ending_chore_neglect","12_jobs")
	if errors:return
	await click("retry")
	GlobalState.begin_night(7)
	await frames()
	await aim("desk",STATIONS.desk)
	await use()
	await click("supplement")
	await frames(17)
	await _tab_moves("supplement")
	await snap("13_contract")
	await click("sign_extension")
	await frames(80)
	await _check_case("ending_landlady_assimilate","14_extension")
	if errors:return
	await click("retry")
	GlobalState.begin_night(7)
	await frames()
	await aim("phone",STATIONS.phone)
	await use()
	await _tab_moves("phone")
	for extension:int in range(1,9):
		if errors:return
		for digit:String in "40"+str(extension):await click("dial_"+digit)
		await click("place_call")
		if extension==5:
			var phone:RefCounted=game.hud._electric
			check("分机" in phone.digits.text and "405" in phone.digits.text and "403" in phone.source.text,
				"Resident and callback extension are ambiguous")
			await snap("15_call")
		await frames(288)
		check(extension in s.verified_calls,"Extension not counted "+str(extension))
		if extension!=8:await click("hang_up")
	check(s.panel=="checkout","The last frame still shows the dial")
	await snap("15_landing")
	await frames(168)
	await _check_case("ending_true_checkout","16_checkout")
	check(s.case_ids.size()==6,"Did not register all six distinct case IDs")
