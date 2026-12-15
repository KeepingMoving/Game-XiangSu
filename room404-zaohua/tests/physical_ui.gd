extends "res://tests/story_stage.gd"
## Start the shipping scene. A shortcut to the old lease does not restore the current one.
const InkLabel:=preload("res://scripts/ui/action_label.gd")
const Dispatch:=preload("res://scripts/ui/dispatch.gd")
const Fibre:=preload("res://scripts/ui/fibre.gdshader")

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	RuleNotebook.save_path=""
	touch=args.has("mobile")
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path="user://test_layout_"+str(Time.get_ticks_usec())+".json"
	add_child(stage)
	stage.ui.inspect=true
	get_window().focus_exited.disconnect(stage._lost_focus)
	stage._set_option("mobile",touch)
	game=stage.story
	await wait_frames(32)
	await shot("00_lease")
	check((stage.lens.cull_mask&stage.room.looking_glass.PERSON)==0,"the reflection-only body must not occlude object inserts")
	check(stage.lens.projection==Camera3D.PROJECTION_ORTHOGONAL and stage.room._cutaway,"current lease opens the moving cutaway")
	check(_buttons("tag")>0 and _buttons("strip")>=2 and _buttons("metal")>=2,"original key / two files / two metal plates")
	check(_materials()>5,"layered paper and green board")
	_actions(["new","options","controls","gallery","medals","prologue"])
	await _no_footer()
	if not errors:
		await _lobby()
		await press("new")
		await wait_frames(66)
		await press("skip")
	else:
		game.night(1)
	await wait_frames(25)
	await shot("01_room")
	check(_field()!=null,"segmented clock, pockets and contextual use")
	await _single_dispatch()
	await _system_back()
	check("jobs" not in stage.ui.hits,"no checklist touch target in the room")
	if touch:
		_actions(["slot_0","slot_1","slot_2","slot_3","book","pause","fire","jump","use"])
		await _between_frames()
		if args.has("resize"):
			check(stage.ui.bounds_errors.is_empty(),"resize "+str(stage.ui.bounds_errors))
			print("RESIZED ",count," failures=",errors)
			await _finish_layout()
			get_tree().quit(1 if errors else 0)
			return
	game.interact("cabinet")
	await wait_frames(21)
	await shot("02_drawer")
	check(_materials()>=5 and _buttons("index")>=1,"wood drawer with illustrated pickup")
	_actions(["take_tool","close"])
	check("take_noodles" not in stage.ui.hits,"the cabinet cannot replenish a meal")
	game.dismiss()
	game.journal("book")
	await wait_frames(20)
	await shot("03_notebook")
	check(_materials()>=5,"bound inventory book")
	game.dismiss()
	game.interact("phone")
	await wait_frames(20)
	await shot("04_repair")
	check(game.s.page=="phone" and not game.s.off_hook and not "dial" in stage.ui.hits and "close" in stage.ui.hits,
		"wall telephone is visible before reconnection but has no service")
	game.dismiss()
	if not errors:
		await _house()
		if not args.has("paper"):await _appliances()
		if not errors:await _after_dark()
	check(stage.ui.bounds_errors.is_empty(),"surface bounds "+str(stage.ui.bounds_errors))
	print("PHYSICAL UI ",count," failures=",errors," ",get_window().size)
	await _finish_layout()
	get_tree().quit(1 if errors else 0)

func _click(code:MouseButton)->void:
	for down:bool in [true,false]:
		var button_event:=InputEventMouseButton.new()
		button_event.position=get_viewport().get_final_transform()*stage.ui.size*.5
		button_event.global_position=button_event.position
		button_event.button_index=code
		button_event.pressed=down
		Input.parse_input_event(button_event)
		await wait_frames(2)

func _single_dispatch()->void:
	var avatar=stage.player
	check(game.exploring(),"start input probe while walking")
	var delta:=Vector2(32.,0.)
	if touch:
		var where:Vector2=stage.ui.size*Vector2(.62,.47)
		button(where,true)
		await wait_frames(2)
		var drag:=InputEventScreenDrag.new()
		drag.index=7
		var transform:=get_viewport().get_final_transform()
		drag.position=transform*(where+delta)
		drag.relative=transform.basis_xform(delta)
		drag.screen_relative=drag.relative
		stage.set_physics_process(false)
		Input.parse_input_event(drag)
		await wait_frames(2)
		check(avatar.touch_turn.is_equal_approx(delta),"one pan, exactly one turn "+str(avatar.touch_turn))
		button(where+delta,false)
		await wait_frames(2)
		check(stage.pad.look_id==-1,"release pan")
		avatar.clear_input()
		stage.set_physics_process(true)
	else:
		var slot:int=game.s.selected
		await _click(MOUSE_BUTTON_WHEEL_DOWN)
		check(game.s.selected==(slot+1)%4,"one notch advances one slot, got "+str(game.s.selected))
		await _click(MOUSE_BUTTON_WHEEL_UP)
		check(game.s.selected==slot,"reverse notch returns to same slot")
		var motion:=InputEventMouseMotion.new()
		motion.position=get_viewport().get_final_transform()*stage.ui.size*.5
		motion.global_position=motion.position
		motion.relative=delta
		motion.screen_relative=delta
		var expected:float=delta.x*.00245*stage._sensitivity()
		# Only measure this event. Physical cursor motion in an adjacent
		# frame is not part of the requested 32 px turn.
		Input.flush_buffered_events()
		var facing:float=avatar.yaw
		Input.parse_input_event(motion)
		Input.flush_buffered_events()
		check(absf(facing-avatar.yaw-expected)<.0001,"one mouse move, turn "+str(facing-avatar.yaw)+" expected "+str(expected))
		avatar.yaw=facing
		avatar.look(Vector2.ZERO,1.)
		await _click(MOUSE_BUTTON_RIGHT)
		check(game.s.page=="book","one right click opens the book, got "+game.s.page)
		await _click(MOUSE_BUTTON_RIGHT)
		check(game.exploring(),"second right click returns to the room")

func _system_back()->void:
	game.interact("tv")
	await wait_frames(4)
	check(game.s.page=="tv","TV open before system back")
	stage.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_frames(3)
	check(game.exploring(),"system back closes TV only")
	stage.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_frames(3)
	check(game.s.paused,"system back pauses the room once")
	stage.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_frames(3)
	check(game.exploring(),"second back resumes the room")
	game.interact("phone")
	stage.command("pause")
	await wait_frames(4)
	stage.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_frames(3)
	check(not game.s.paused and game.s.page=="phone","back returns from pause to the same phone")
	await press("close")

func _finish_layout()->void:
	for path:String in [stage.ledger.path,stage.ledger.path+".bak"]:
		if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await preload("res://tests/scene_teardown.gd").release(stage)

func _between_frames()->void:
	# A window can be resized after the game tick but before CanvasItem draws.
	var view:Control=stage.ui
	var original:=view.size
	stage.set_process(false)
	for dimensions:Vector2 in [Vector2(2531,1080),Vector2(1920,1080),Vector2(1200,1920),original]:
		view.size=dimensions
		await RenderingServer.frame_post_draw
		if dimensions.x<dimensions.y:
			check(not view.hits and not view.surfaces.root,"portrait disables field controls immediately")
		else:
			_actions(["book","pause","jump","fire","use"])
			check(absf(view.hits.use.end.x*view.u-dimensions.x)<dimensions.x*.05,"right edge follows resize")
	stage.set_process(true)
	await wait_frames(3)

func _actions(ids:Array)->void:
	for id:String in ids:
		check(stage.ui.hits.has(id),"click target "+id+" on "+game.s.mode+"/"+game.s.page)
		if not stage.ui.hits.has(id):continue
		var at:Vector2=stage.ui.hits[id].get_center()*stage.ui.u
		check(stage.ui.hit(at)==id,"reachable "+id+" at "+str(at))

func _field()->Control:
	for child:Node in stage.ui.find_children("*","Control",true,false):
		if child is Dispatch and child.is_visible_in_tree():return child
	return null

func _buttons(kind:String)->int:
	var n:=0
	for child:Node in stage.ui.find_children("*","Button",true,false):
		if child is InkLabel and child.is_visible_in_tree() and child.kind==kind:n+=1
	return n

func _materials()->int:
	var n:=0
	for child:Node in stage.ui.find_children("*","ColorRect",true,false):
		if child.is_visible_in_tree() and child.material is ShaderMaterial and child.material.shader==Fibre:n+=1
	return n

func _drag_volume()->void:
	var rail:Rect2=stage.ui.hits.bar_voice
	var center:Vector2=rail.get_center()*stage.ui.u
	var outside:Vector2=Vector2(rail.end.x+100.,rail.get_center().y)*stage.ui.u
	var point:Vector2=get_viewport().get_final_transform()*outside
	button(center,true)
	await wait_frames(2)
	if touch:
		var drag:=InputEventScreenDrag.new()
		drag.position=point
		drag.index=7
		Input.parse_input_event(drag)
	else:
		var motion:=InputEventMouseMotion.new()
		motion.position=point
		motion.global_position=point
		motion.button_mask=MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(motion)
	await wait_frames(2)
	check(is_equal_approx(game.s.options.voice,1.),"voice reaches the maximum during drag beyond the rail")
	button(outside,false)
	await wait_frames(2)
	check(stage._press_id==-2 and is_equal_approx(game.s.options.voice,1.),"release outside rail ends drag")
	await press("bar_voice")
	check(absf(game.s.options.voice-.5)<.03,"next tap still works after dragging beyond slider")

func _no_footer()->void:
	for id:String in ["quit","classic"]:
		check(id not in stage.ui.hits and id not in stage.ui.nav,"removed menu target "+id)
	for node:Node in stage.find_children("*","BaseButton",true,false):
		check(node.name not in ["quit","classic"],"removed menu focus target "+str(node.name))
	var before:Dictionary=game.checkpoint.duplicate(true)
	# Use the original hit centers in design units on both aspect ratios.
	for edge:float in [649.5,286.5]:
		var point:Vector2=Vector2(stage.ui.w-edge,stage.ui.h-82.)*float(stage.ui.u)
		button(point,true)
		await wait_frames(2)
		button(point,false)
		await wait_frames(3)
		check(game.s.mode=="menu" and not game.s.page and game.checkpoint==before,"former corner is inert")

func _lobby()->void:
	await press("controls")
	await wait_frames(16)
	await shot("05_controls")
	await press("return")
	await press("options")
	await wait_frames(18)
	await shot("06_settings")
	_actions(["touch","low","bar_voice","bar_music","bar_sound","bar_sensitivity","return"])
	await press("bar_voice")
	check(absf(game.s.options.voice-.5)<.03,"tap slider, using scaled rail")
	await _drag_volume()
	await press("return")
	await press("prologue")
	await wait_frames(66)
	check(game.s.replay and game.s.mode=="intro","preview before signing")
	await press("skip")
	check(game.s.mode=="menu" and game.checkpoint.is_empty(),"preview does not sign a new lease")
	if game.s.page:await press("return")
	await press("gallery")
	await wait_frames(18)
	await shot("07_dossier")
	await press("album")
	await wait_frames(18)
	await shot("08_ends")
	await press("gallery")
	await press("return")
	await press("medals")
	await wait_frames(18)
	await shot("09_achievements")
	await press("close")
	if game.s.page:await press("return")

func _snapshot_page(id:String)->void:
	await wait_frames(19)
	if game.s.mode in ["room","menu"] and game.s.page and not game.s.paused:
		var targets:Array=[]
		for row:Array in game.s.list:
			if row.size()>=4 and not row[3]:
				check(row[0] not in stage.ui.hits,"disabled "+str(row[0]))
			else:targets.append(row[0])
		_actions(targets)
	for child:Node in stage.ui.find_children("*","Label",true,false):
		if not child.is_visible_in_tree() or not child.text:continue
		if child.autowrap_mode!=TextServer.AUTOWRAP_OFF:
			check(child.get_line_count()<=child.get_visible_line_count(),"%s: %d/%d lines visible in %s"%[id,child.get_visible_line_count(),child.get_line_count(),child.text.left(28)])
		else:
			var font:Font=child.get_theme_font("font")
			var span:=font.get_multiline_string_size(child.text,0,-1,child.get_theme_font_size("font_size"))
			check(span.x<=child.size.x+2.,"%s: %.1f/%.1f wide in %s"%[id,span.x,child.size.x,child.text.left(21)])
	if id:await shot(id)

func _prop(tag:String)->bool:
	return tag in stage.room._parts and stage.room._parts[tag].is_visible_in_tree()

func _unobstructed(where:Vector3,detail:String)->void:
	var view:Vector2=stage.get_viewport().get_visible_rect().size
	var uv:Vector2=stage.lens.unproject_position(where)/view
	var paper_left:=1.-859.*minf(view.x/1920.,view.y/1080.)/view.x
	check(not stage.lens.is_position_behind(where) and uv.x>.012 and uv.x<paper_left-.01 and uv.y>.02 and uv.y<.98,
		"inspect "+detail+" is visible to the left of paper "+str(uv))

func _house()->void:
	game.interact("table")
	await _snapshot_page("10_table")
	check("calendar" not in stage.ui.hits,"today's leaf is already visible")
	await press("diary")
	await _snapshot_page("11_day")
	check(game.s.page=="diary" and game.has("read1"),"turning the leaf reveals the writing")
	await press("table")
	await wait_frames(24)
	await press("diary")
	await _snapshot_page("12_letter")
	await press("table")
	await wait_frames(24)
	await press("handover")
	await _snapshot_page("13_handover")
	await press("dismiss")
	game.journal("book")
	await _snapshot_page("15_book")
	check("jobs" not in stage.ui.hits and "awards" not in stage.ui.hits,"no checklist or achievements in the personal binder")
	await press("contract")
	await _snapshot_page("")
	await press("book")
	await press("history")
	await _snapshot_page("16_empty")
	await press("book")
	await press("close")
	game.interact("thermos")
	await _snapshot_page("17_flask")
	check(game.s.hand=="thermos" and stage.hand.visible,"picked 3D flask")
	game.interact("cabinet")
	await wait_frames(14)
	var area:Rect2=stage.ui.hits.take_tool
	var top:Vector2=(area.position+area.size*Vector2(.5,.27))*stage.ui.u
	button(top,true)
	await wait_frames(1)
	button(top,false)
	await wait_frames(4)
	check(game.s.hand=="tool" and game.s.f.get("tool_uses",0)>0,"one press on the illustration picks up the tool")
	await _snapshot_page("18_tool")
	game.night(2,game.pack())
	game.interact("cabinet")
	await wait_frames(15)
	check("take_tool" not in stage.ui.hits,"a carried tool cannot appear in the drawer again")
	await press("take_driver")
	check(game.s.hand=="driver" and game.s.items.driver==1,"ordinary cabinet pickup still occupies one pocket")
	game.interact("mop")
	game.interact("desk")
	await _snapshot_page("19_desk")
	_actions(["stow_1","stow_2","stow"])
	await press("stow_1")
	check(not game.Belt.has(game.s,"thermos") and game.s.selected==3,"store any object, keeping the selected pocket")
	await press("stow")
	check(not game.Belt.has(game.s,"mop") and "mop" in game.Belt.stowed(game.s),"return to the tray")
	await _snapshot_page("20_return")
	await press("take_mop")
	check(game.s.items.mop==1 and game.s.hand=="mop","take it back without duplicating")
	game.night(1)
	for obj:String in ["bin","bed","door","strip","wardrobe","shoes"]:
		if obj=="shoes":game.night(2)
		game.interact(obj)
		check(game.s.page!="","inspecting "+obj)
		await _snapshot_page("21_"+obj)
		if obj=="bed":check("jobs" not in stage.ui.hits,"bed has no checklist")
		if obj=="shoes":
			check(_prop("milk_receipt"),"the slip actually protrudes from beneath the shoe")
			for x:float in [1.0,2.79]:_unobstructed(Vector3(x,.12,3.328),"shoes")
			await press("right")
			await wait_frames(3)
			check(not _prop("milk_receipt") and "milk" in game.s.proof,"put away the physical slip")
		if obj=="door":
			_unobstructed(Vector3(-.67,1.34,3.78),"door chain")
		if obj=="strip":
			check(_prop("water_edge"),"wet strip has a wet edge")
			game.s.wet=false
			await _snapshot_page("21_dry")
			check(not _prop("water_edge"),"dry strip")
		await press("close")
	stage.command("pause")
	await _snapshot_page("22_pause")
	await press("options")
	await press("controls")
	await press("return")
	check(stage.ui.options_open and not stage.ui.controls_open and game.s.paused,"help returns to paused settings")
	await press("return")
	await press("pause")
	check(game.exploring(),"unpause")
	game.night(4)
	for obj:String in ["cabinet","coat","altar_drawer"]:
		game.interact(obj)
		await _snapshot_page("23_"+obj)
		await press("close")
	game.interact("notice")
	await _snapshot_page("24_notice")
	await press("peel")
	await _snapshot_page("25_seal")
	await press("close")
	game.journal("book")
	await press("papers")
	await _snapshot_page("26_papers")
	await press("folio:papers:0:0")
	await _snapshot_page("27_paper")
	await press("folio:papers:0:-1")
	await press("dismiss")
	game.night(3)
	game.s.ghosts.mirror="real"
	game.interact("mirror")
	await _snapshot_page("28_mirror")
	await press("close")
	game.night(4)
	game.s.done=["notice","bin"]
	game.s.event_index=1
	game.advance(2.6)
	await wait_frames(76)
	game.interact("bed")
	await _snapshot_page("29_bed")
	check(game.s.event=="sun" and stage.room._parts.smoke.visible,"real bed encounter")
	_unobstructed(stage.room.targets.bed,"outstretched hand")
	await press("close")
	game.night(5)
	game.interact("stool")
	await _snapshot_page("21_stool")
	await press("close")
	for tag:String in ["ads","pink","qr"]:
		game.s.trash=tag
		game.interact("mat")
		await _snapshot_page("30_"+tag)
		await press("reject")
	game.night(7)
	for k:String in game.s.items:
		game.s.items[k]=3 if k=="incense" else 1
	game.s.slots=["","driver","incense","mop"]
	game.s.selected=1
	game.sync()
	game.interact("desk")
	await _snapshot_page("31_full_desk")
	await press("supplement")
	await _snapshot_page("32_supplement")
	await press("close")
	game.history.awards=[1,5,7,11,15]
	game.history.failures=["门禁失守","迟到的答复"]
	game.home()
	await _snapshot_page("33_continue")
	await _no_footer()
	await press("new")
	await _snapshot_page("34_cancel")
	var before:Dictionary=game.checkpoint.duplicate(true)
	check(not before.is_empty(),"existing lease before signing")
	if touch:
		await press("start",true)
		check(stage.ui.armed=="start" and game.s.page=="new_run" and game.checkpoint==before,"one tap cannot overwrite the lease")
	await press("return")
	check(game.s.mode=="menu" and not game.s.page and game.checkpoint==before,"cancelling a new lease keeps the checkpoint")
	await press("medals")
	await _snapshot_page("35_medals")
	await press("folio:awards:0:0")
	await _snapshot_page("36_medal")
	await press("folio:awards:0:-1")
	await press("folio:awards:1:-1")
	await _snapshot_page("37_next")
	await press("close")
	await press("gallery")
	await press("failures")
	await _snapshot_page("38_cases")
	await press("gallery")
	await press("return")

func _appliances()->void:
	game.night(1)
	game.interact("breaker")
	await _snapshot_page("40_sealed_grid")
	await press("power_tv")
	check(not game.s.circuits.tv,"breaker opens TV circuit")
	await press("close")
	game.interact("tv")
	await _snapshot_page("41_dead")
	await press("toggle_tv")
	await _snapshot_page("42_news")
	await press("close")
	game.night(4)
	game.interact("breaker")
	await press("power_light")
	await press("power_tv")
	await _snapshot_page("43_grid")
	await press("close")
	game.interact("tv")
	for i:int in [1,2,3,4,1]:
		await press("ch"+str(i))
		check(game.s.channel==i,"tune "+str(i))
		await _snapshot_page("44_ch"+str(i))
		if i==3:check(stage.eye!=null and stage.eye._feed_only,"live TV in a cabinet")
		else:check(stage.eye==null,"released corridor capture")
	await press("close")
	game.interact("radio")
	for station:String in ["fm988","fm875","fm404","fm0"]:
		await press(station)
		await _snapshot_page("45_"+station)
	await press("close")
	game.night(5)
	game.interact("phone")
	await _snapshot_page("46_phone")
	await press("dial")
	for digit:String in ["1","1","0"]:
		await press("key"+digit)
	await press("erase")
	await press("key4")
	check(game.s.dial=="114","dial and undo once")
	await _snapshot_page("47_dial")
	await press("call")
	await _snapshot_page("48_answer")
	await press("close")
	check(not game.s.off_hook and game.s.page=="","proper hangup")
	game.night(7)
	game.interact("phone")
	await press("extensions")
	await _snapshot_page("49_switchboard")
	await press("dial402")
	await _snapshot_page("50_call")
	await press("close")
	check(game.s.confirmed.is_empty(),"interrupted calls do not confirm")
	game.interact("phone")
	await press("extensions")
	await press("dial402")
	game.advance(10.)
	await _snapshot_page("51_completed")
	check("402" in game.s.confirmed,"completed call")
	await press("extensions")
	await press("dismiss")
	check(game.exploring(),"close live operator")

func _after_dark()->void:
	game.night(1)
	await wait_frames(5)
	game.advance(22.)
	await wait_frames(5)
	check(game.s.event=="liu" and game.s.visit_time>9.,"first warning has a full countdown")
	await shot("bell")
	await aim_at("bed")
	await use_verb()
	check(game.s.page=="sleep" and game.option("sleep")>=0 and game.option("jobs")==-1,"the bed keeps its voluntary choice")
	await shot("bed_bell")
	await press("sleep")
	check(game.s.mode=="sleep" and game.s.unfinished=="liu" and not stage.hand.visible,"committed to the break-in")
	if errors:return
	await wait_frames(45)
	await shot("footfall")
	await wait_frames(27)
	check(game.s.mode=="sleep" and stage.props.p.grille.visible and not stage.props.p.door.visible,"the grille is physically displaced")
	check(stage.props.intruder.figure and stage.props.intruder.figure.visible,"a figure follows the fallen grille")
	await shot("door_burst")
	await wait_frames(18)
	await shot("rush")
	await wait_frames(12)
	await shot("beside")
	await wait_frames(110)
	check(game.s.mode=="receipt" and stage.freeze!=null and game.s.night==1,"an actual bedside frame reaches the archive")
	await shot("no_sleep")
	stage.command("retry")
	await wait_frames(6)
	check(game.exploring() and not stage.props.intruder.figure.visible and stage.props.p.door.visible and not stage.props.p.grille.visible,"retry rebuilds a closed door without the intruder")
	check(not stage.outcome and game.s.night==1 and not game.s.event,"no stale overlay or free visit")
	game.advance(21.)
	game.advance(7.8)
	await wait_frames(4)
	await shot("bell_urgent")
	game.advance(3.)
	await wait_frames(105)
	check(game.s.mode=="receipt" and game.receipt.title=="无人应门","unanswered knock has a distinct archive entry")
	stage.command("retry")
	await wait_frames(6)
