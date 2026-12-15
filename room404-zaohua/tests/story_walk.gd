extends "res://tests/story_stage.gd"
## End-to-end through the production scene. Only the walk between stations and
## long waits are shortened. No item, evidence, result or unlock is injected.
var visits:=0
var answers:=0

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	RuleNotebook.save_path=""
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path="user://walk_story_"+str(Time.get_ticks_usec())+".json"
	add_child(stage)
	get_window().focus_exited.disconnect(stage._lost_focus)
	touch=args.has("mobile")
	stage.ui.inspect=true
	stage._set_option("mobile",touch)
	if args.has("low"):stage._set_option("low",true)
	await wait_frames(12)
	game=stage.story
	await press("new")
	await wait_frames(67)
	await press("skip")
	check(game.s.night==1 and game.s.balance==240,"arrival")
	for night:int in 7:
		if not errors:
			check(game.s.night==night+1,"calendar night")
			print("WALK ",night+1," ",game.s.clock," ",game.s.slots," ",game.s.friends)
			await act_night(night+1)
		if errors:break
	if not errors:
		check(visits==12 and answers==24,"all 12 callers and 24 rounds")
		check(game.s.mode=="film" and game.s.full and game.s.end_no==3,"full reunion")
		for i:int in 3:
			game.advance(game.s.end_duration+.12)
			await wait_frames(3)
			check(game.s.ep==i+1,"post-credits "+str(i))
		check(3 in game.history.awards and 18 in game.history.awards,"all telephone witnesses and reunion")
		await wait_frames(57)
		await press("forward")
		check(game.s.mode=="menu" and game.checkpoint.is_empty(),"archived")
		await press("gallery")
		await press("album")
		await press("ending3")
		await wait_frames(58)
		check(game.s.replay and game.s.end_no==3 and game.checkpoint.is_empty(),"replay without reward or lease")
		await shot("archived")
	for violation in stage.ui.bounds_errors:check(false,violation)
	for path:String in [stage.ledger.path,stage.ledger.path+".bak"]:
		if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("WALK checks=",count," failures=",errors," visitors=",visits," answers=",answers," touch=",touch)
	await preload("res://tests/scene_teardown.gd").release(stage)
	get_tree().quit(int(errors>0))

func operate(tag:String,choices:String="")->void:
	if errors:return
	check(game.exploring(),"busy "+tag+" "+game.s.page)
	if errors:return
	if tag=="stool":await aim_at(tag,Vector3(-1.282,.0,1.231))
	else:await aim_at(tag)
	if errors:return
	await use_verb()
	for id:String in choices.split(" ",false):
		if not errors:await press(id)

func apply_item(tag:String,frames:int,point:Vector3=Vector3.INF)->void:
	if errors:return
	await aim_at(tag,point,tag!="table")
	if errors:return
	var pt:Vector2=stage.ui.hits.fire.get_center()*stage.ui.u if touch else Vector2(620.,362.)
	button(pt,true)
	await wait_frames(frames)
	button(pt,false)
	await wait_frames(4)

func chores()->void:
	await operate("mop")
	for i:int in 3:
		await apply_item("stain",82,STAINS[i])
		if not errors:
			check(game.s.dirt==i+1,"stain %d, night %d, hand %s, contact %s, mouse %d, focus %s"%[
				i,game.s.night,game.s.hand,stage.aim.item,Input.mouse_mode,str(get_window().has_focus())])

func supper()->void:
	await operate("packet")
	await operate("thermos")
	await apply_item("table",68)
	if not errors:check(game.s.hand=="hot","hot bowl")
	await apply_item("mirror",60)
	if not errors:check("supper" in game.s.done,"supper")

func bless()->void:
	await operate("altar_drawer","take_incense")
	for i:int in 3:await apply_item("altar",36)
	if not errors:check(game.s.incense==3,"incense")

func radio()->void:
	await operate("radio","fm988")
	if errors:return
	await shot("radio"+str(game.s.night))
	game.advance(game.s.radio_left+.12)
	await press("close")

func toggle(keys:String)->void:
	var picks:=""
	for part:String in keys.split(" "):picks+="power_"+part+" "
	await operate("breaker",picks+"close")

func rest()->void:
	if errors:return
	game.advance(1.)
	var n:int=game.s.night
	check(game.Rest.complete(game.s),"all visits closed at the bed on night "+str(n))
	await operate("bed","sleep")
	if errors:return
	game.advance(2.3)
	await wait_frames(6)
	check(game.s.night==n+1 and game.exploring(),"sleep "+str(n)+" "+str(game.receipt))

func call_over(id:String,choices:String)->void:
	if errors:return
	if not game.s.event:game.advance(maxf(2.7,game.s.voice_left+.35))
	await wait_frames(3)
	check(game.s.event==id,"next guest "+id+" actual "+game.s.event)
	if errors:return
	check(not game.s.visited and game.s.visit_time>0. and game.s.visit_time<=10.,"still within the initial ten seconds for "+id)
	visits+=1
	await operate("door")
	for item:String in choices.split(" "):
		if errors:return
		if item.is_valid_int():answers+=1
		await press("pick"+item if item.is_valid_int() else item)
		if game.s.delay>0.:
			await shot("wait_"+id)
			game.advance(game.s.delay+.03)
		if game.s.radio_left>0.:game.advance(game.s.radio_left+.12)
		if not errors:await press("next")
	if not errors:check(not game.s.event and game.exploring(),"guest resolved "+id)

func equip()->void:
	if touch:await press("slot_0")
	else:await key(KEY_1)
	check(game.s.hand=="tool","tool is selected")

func act_night(n:int)->void:
	if n in [2,3,4,6]:await operate("table","diary close")
	match n:
		1:
			await operate("table","handover table diary")
			await shot("diary")
			await press("table")
			await press("close")
			await chores()
			await call_over("liu","2 1 0")
			await operate("trash")
			await shot("tickets")
			if not errors:await press("keep_ticket")
			if not errors:await press("close")
			await supper()
			await operate("cabinet","take_tool")
			await toggle("tv")
		2:
			await operate("shoes","right close")
			await operate("cabinet","take_driver")
			await operate("bin","bag")
			await call_over("chen","0 1 0")
			await radio()
			if errors:return
			game.advance(2.9)
			await wait_frames(4)
			check(game.s.page=="tv" and game.s.event=="drama","the CRT interrupts at the end of the bulletin")
			if errors:return
			await shot("ad")
			await press("turn")
			await operate("packet")
			await operate("thermos")
			await apply_item("table",68)
			check(game.s.event=="drama" and game.s.hand=="hot" and not game.s.ready,"a hot bowl is still ours")
			await aim_at("tv")
			check(game.s.event=="drama" and "热面" in game.s.prompt,"wait for the tenant to offer it")
			await shot("offer")
			await use_verb()
			check(game.has("fed_tv") and game.s.items.hot==0 and not game.s.event,"the TV guest took one bowl")
			await wait_frames(52)
			await shot("sip")
			await wait_frames(112)
			await toggle("light tv")
		3:
			await chores()
			await call_over("meter","numbers")
			await operate("trash","res_bill close")
			# Get the ward roster before the last chore brings the nurse to the door.
			await operate("radio","fm875")
			if errors:return
			game.advance(game.s.radio_left+.1)
			await press("close")
			check(game.has("ward") and not game.s.event,"heard the roster before the nurse arrived")
			await toggle("altar")
			await bless()
			await operate("coat","take_money")
			await supper()
			await operate("mirror","rehearse close")
			await call_over("nurse","0 1 1")
			await toggle("light")
		4:
			await operate("notice","peel close")
			await operate("cabinet","take_driver")
			await apply_item("vent",83)
			if errors:return
			await press("close")
			await call_over("wang","food")
			await operate("offering","close")
			await toggle("light")
			await equip()
			await operate("brick1","close")
			await operate("bin","bag")
			if errors:return
			game.advance(maxf(2.7,game.s.voice_left+.35))
			await operate("bed","accept")
			await radio()
			await call_over("copy","0 1 1 1")
		5:
			await chores()
			await call_over("zhang","1 0 0 0")
			await operate("table","diary table close")
			await call_over("double","0 1")
			await supper()
			await operate("mirror","clear_mirror")
			await call_over("guard","register")
			await call_over("repair","repair")
			await operate("stool","peel_leg close")
			await equip()
			await operate("brick2","close")
			await operate("brick3","close")
			await operate("pillow","close")
			await toggle("altar")
		6:
			await radio()
			await call_over("qing","match")
			await toggle("light")
			await operate("radio","fm404")
			if errors:return
			game.advance(14.1)
			await press("close")
			await operate("table","align table close")
			await operate("desk","ledger close")
			await operate("phone","dial")
			if errors:return
			for digit:String in "12345":
				if touch:await press("key"+digit)
				else:await key((KEY_0+int(digit)) as Key)
			if touch:await press("call")
			else:await key(KEY_ENTER)
			game.advance(game.s.busy+.3)
			await press("close")
			await operate("phone","send")
			if errors:return
			game.advance(game.s.busy+.2)
			await press("close")
			check(game.has("report") and game.has("sent"),"delivered evidence")
			await operate("bin","bag")
			await bless()
			await call_over("lu","0 1 0 0 0")
			if game.s.circuits.tv:await toggle("tv")
		7:
			await operate("table","letter table close")
			await operate("desk","supplement close")
			await operate("phone","extensions")
			for j:int in range(401,409):
				if errors:return
				await press("dial"+str(j))
				game.advance(game.s.busy+.1)
				await press("extensions")
			await press("dismiss")
			if errors:return
			await aim_at("door")
			await use_verb()
			await wait_frames(42)
			for k:String in ["surname","first","fourteen","warning"]:
				if errors:return
				await press(k)
				await press("continue")
			await press("hotline")
			await wait_frames(43)
			await shot("guard")
			await press("lights")
			await press("residential")
			await wait_frames(42)
			await shot("support")
			await press("hand"+str(game.s.left_slot))
			await press("pull")
			for i:int in 7:
				if errors:return
				await press("name"+str(i))
				await press("next_name")
			await press("agent")
			await press("last")
			await press("settle")
			await wait_frames(60)
			await shot("reunion")
			return
	await rest()
