extends "res://tests/targets.gd"
## End-to-end event path: viewport -> GUI -> game -> physics -> HUD.
## Exercises both mouse capture and touch mouse emulation, not button.pressed.emit().
var folder:String
var touch:=false
var s:Dictionary:
	get:return GlobalState.s
var controls:Control:
	get:return game.hud._stage

func check(yes:bool,about:String)->void:
	count+=1
	if yes:return
	errors+=1
	if errors<13:push_error("%s %s / %s — %s"%["touch" if touch else "mouse",s.panel,s.overlay,about])

func frames(n:int=4)->void:
	for i:int in n:await get_tree().physics_frame
	await get_tree().process_frame

func snap(tag:String)->void:
	if not folder or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var path:=folder.path_join(tag+("_m" if touch else "")+".png")
	check(get_viewport().get_texture().get_image().save_png(path)==OK,"shot "+tag)

func press(at:Vector2,down:bool,finger:int=0)->void:
	var physical:Vector2=get_viewport().get_final_transform()*at
	if touch:
		var event:=InputEventScreenTouch.new()
		event.index=finger
		event.position=physical
		event.pressed=down
		Input.parse_input_event(event)
	else:
		# Godot tracks whether a pressed button is still inside from mouse
		# motion. A release coordinate alone cannot correct OS cursor motion
		# between frames. Replay the actual end point, including outside drops.
		if down or Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:
			move_mouse(at,0 if down else MOUSE_BUTTON_MASK_LEFT)
		var mb:=InputEventMouseButton.new()
		mb.position=physical
		mb.global_position=physical
		mb.button_index=MOUSE_BUTTON_LEFT
		mb.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		mb.pressed=down
		Input.parse_input_event(mb)

func move_mouse(at:Vector2,mask:int)->void:
	var motion:=InputEventMouseMotion.new()
	motion.position=get_viewport().get_final_transform()*at
	motion.global_position=motion.position
	motion.button_mask=mask
	Input.parse_input_event(motion)

func drag(at:Vector2,offset:Vector2,finger:int)->void:
	var motion:=InputEventScreenDrag.new()
	motion.position=get_viewport().get_final_transform()*(at+offset)
	motion.relative=get_viewport().get_final_transform().basis_xform(offset)
	motion.index=finger
	Input.parse_input_event(motion)

func point(id:String)->Vector2:
	var button:=controls.find_child(id,true,false) as Control
	if not button or not button.is_visible_in_tree():
		check(false,"unavailable control "+id)
		return Vector2(-80,-80)
	return button.get_global_transform_with_canvas()*(button.size*.5)

func click(id:String,hold:int=1)->void:
	var at:=point(id)
	if at.x<0:return
	press(at,true)
	await frames(hold)
	press(at,false)
	await frames(5)

func key(code:Key)->void:
	for down:bool in [true,false]:
		var event:=InputEventKey.new()
		event.pressed=down
		event.keycode=code
		event.physical_keycode=code
		Input.parse_input_event(event)
	await frames()

func use()->void:
	if touch:await click("use")
	else:await key(KEY_E)

func fire(t:int)->void:
	if touch:await click("fire_down",t)
	else:
		press(game.hud.size*.5,true)
		await frames(t)
		press(game.hud.size*.5,false)
		await frames()

func _ready()->void:
	RuleNotebook.save_path=""
	RuleNotebook.options.mobile=false
	GlobalState.initialize()
	RuleNotebook.unlocked.clear()
	RuleNotebook.truth_ids.clear()
	RuleNotebook.checkpoint.clear()
	RuleNotebook.roll.reset({})
	RuleNotebook.watched=false
	var args:=OS.get_cmdline_user_args()
	if args.size()>0:folder=args[0]
	game=Main.instantiate()
	add_child(game)
	for mobile:bool in [false,true]:
		if not mobile and DisplayServer.get_name()=="headless":
			print("Desktop requires a real captured pointer, run again with a display")
			continue
		if args.has("mobile") and not mobile:continue
		if args.has("desktop") and mobile:continue
		touch=mobile
		game._settings("mobile",touch)
		RuleNotebook.watched=false
		GlobalState.home()
		GlobalState.director.rng.seed=404
		await frames(45)
		await journey()
		if errors>9:break
	print("INPUT FLOW • checks=",count," failures=",errors)
	get_tree().quit(1 if errors else 0)

func journey()->void:
	check(s.panel=="menu" and s.mobile==touch,"native mode")
	await click("controls")
	check(s.overlay=="controls","cover")
	if errors:return
	await click("back")
	await click("honors")
	await click("honor_tab_4")
	check(s.overlay=="honors" and game.hud._honor_tab==4,"gallery")
	await click("back")
	await click("start")
	check(s.panel=="intro","first play")
	await click("pause")
	check(s.overlay=="pause","pause tape")
	var before:float=s.elapsed
	await frames(12)
	check(s.elapsed==before,"clock really stopped")
	await click("resume")
	await click("next")
	check(s.intro_index==1,"advance section")
	await click("back")
	check(s.panel=="play" and s.night==1 and not s.overlay,"leave tape")
	if errors:return
	if touch:
		# Two fingers at once. Releasing an inactive index never clears the other.
		var a:=Vector2(311,628)
		var b:=Vector2(1316,467)
		var yaw:float=game.player.yaw
		var start:Vector3=game.player.position
		press(a,true,1)
		press(b,true,2)
		await frames()
		drag(a,Vector2(0,-120),1)
		drag(b,Vector2(54,-68),2)
		await frames(13)
		check(game.player.position.distance_to(start)>.04 and absf(yaw-game.player.yaw)>.005,"two finger movement")
		press(a,false,1)
		await frames()
		check(game.pad.look_id==2 and game.pad.move_id==-1,"release only left stick")
		press(b,false,2)
		await frames()
		check(game.pad.look_id==-1 and game.player.touch==Vector2.ZERO,"both lifted")
		await click("jobs")
	else:await key(KEY_R)
	check(s.overlay=="jobs","job shortcut")
	await click("back")
	await aim("thermos",STATIONS.thermos)
	await use()
	check(s.hand=="thermos" and s.visitor.get("id",0)==1,"first labor triggers knocking")
	if errors:return
	await aim("door",STATIONS.door)
	await use()
	check(s.panel=="peek" and s.visit_time>9.,"response reset")
	check(get_viewport().disable_3d and not game.hud._eye._stage.disable_3d,"interview renders only the hallway")
	await frames(16)
	await snap("visitor_a")
	if touch:
		await click("ask_0")
	else:
		var first:=point("ask_0")
		var outside:Vector2=game.hud.size*Vector2(.18,.34)
		press(first,true)
		await frames(1)
		move_mouse(outside,MOUSE_BUTTON_MASK_LEFT)
		await frames(1)
		press(outside,false)
		await frames(2)
		check(not s.asked,"release outside cancels question")
		press(first,true)
		await frames(1)
		move_mouse(outside,MOUSE_BUTTON_MASK_LEFT)
		await frames(1)
		press(first,false)
		await frames(5)
	check(s.asked and s.asked_ids==[0],"question")
	await click("monitor")
	check(s.monitor and game.hud._eye._pic.visible,"CCTV")
	await snap("visitor_b")
	await click("ask_1")
	await click("ask_2")
	check(s.asked_ids==[0,1,2] and s.visit_time>17.,"all questions")
	var previous:float=s.visit_time
	await click("ask_0")
	check(s.last_ask==0 and s.visitor.answer==s.visitor.replies[0] and s.visit_time<previous and s.visit_time>previous-1.,"review evidence without free time")
	await click("zoom")
	check(game.hud._eye.enlarged,"read the feet")
	await snap("big_monitor")
	await click("zoom")
	check(not game.hud._eye.enlarged,"back to portrait")
	await click("reject" if s.visitor.fake else "accept")
	check(s.panel=="play" and s.locked and not s.visitor,"door sealed")
	check(not get_viewport().disable_3d,"return to first person restores the room")
	await aim("packet",STATIONS.packet)
	if touch:await click("slot_1")
	else:await key(KEY_2)
	check(s.hand=="thermos","slot")
	await fire(14)
	check(s.hand=="thermos" and not s.brewed and is_zero_approx(s.hold),"release resets pour")
	await fire(81)
	check(s.hand=="hot" and s.brewed and not game._holding,"actual pour")
	await aim("mirror",STATIONS.mirror)
	await fire(49)
	check("supper" in s.done and s.steam=="mirror","steam")
	await frames(24)
	await snap("real_steam")
	await aim("mop",STATIONS.mop)
	await use()
	await aim("stain",[Vector3(-1.435,0,.09),Vector3(2.072,0,1.507),Vector3(-.766,0,-1.115)][s.dirt])
	await fire(90)
	check(s.ready and not s.stain and s.done.size()==2,"first chores")
	if touch:await click("book")
	else:await key(KEY_TAB)
	check(s.overlay=="book","book")
	await click("rule_4")
	check(game.hud._book==4,"open note")
	await frames(17)
	await snap("actual_book")
	await click("back")
	await aim("bed",STATIONS.bed)
	await use()
	check(s.panel=="sleep","manual bedtime")
	await frames(160)
	check(s.panel=="morning" and s.clock=="07:00","safe morning")
	await frames(176)
	check(s.panel=="play" and s.night==2,"second night")
	GlobalState.begin_night(5)
	GlobalState.knock({"id":4,"fake":true})
	await aim("door",STATIONS.door)
	await use()
	await frames(27)
	await snap("aunt")
	await click("ask_1")
	await frames(12)
	await snap("question")
	await click("accept")
	check(s.panel=="death","false aunt")
	await frames(124)
	check(s.panel=="fail" and s.receipt in RuleNotebook.unlocked,"notice arrived")
	await frames(23)
	check(controls.find_child("retry",true,false).disabled,"No interaction during archive animation")
	await frames(58)
	await snap("actual_bill")
	await click("retry")
	check(s.night==1 and s.panel=="play" and s.hand=="tool" and "T05" in s.truth_ids,"restart with notes")
