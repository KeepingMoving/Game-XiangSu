extends "res://tests/story_stage.gd"
## Leave only the previous visit and the two chores behind the fixture.
## All pickups, cooking, looking, slot changes and handovers use the live scene.
const NEAR:=Vector3(.153,.018,-1.71)
const FACE:=Vector3(.195,1.28,-2.839)
var _use_position:=Vector2.ZERO

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if args:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	RuleNotebook.save_path=""
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path="user://supper_story_"+str(Time.get_ticks_usec())+".json"
	add_child(stage)
	if not stage._configured:
		push_error("Production stage failed to assemble")
		get_tree().quit(1)
		return
	get_window().focus_exited.disconnect(stage._lost_focus)
	touch=args.has("mobile")
	stage.ui.inspect=true
	stage._set_option("mobile",touch)
	if args.has("low"):stage._set_option("low",true)
	AudioManager.effect_started.connect(func(id:String,_scope:String,_bus:String,source:Node)->void:
		if id=="ready_yawn":sounds.append(id)
		if id in ["serve_hot","slurp"]:
			sounds.append(id)
			check(source is AudioStreamPlayer3D and source.stream and source.global_position.distance_to(stage.room.targets.tv)<.1,"live spatial sample at the tube "+id))
	await wait_frames(10)
	game=stage.story
	if not args.has("route"):
		await _first_night()
		await _arrive()
		if game.s.page=="tv":
			await shot("ad")
			await press("turn")
		await _serve()
		await _dark_room()
		await _skip_and_wait()
	await _fallback_route()
	for violation in stage.ui.bounds_errors:check(false,violation)
	for path:String in [stage.ledger.path,stage.ledger.path+".bak"]:
		if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("SUPPER checks=",count," failures=",errors," touch=",touch)
	await preload("res://tests/scene_teardown.gd").release(stage)
	get_tree().quit(int(errors>0))

func _first_night()->void:
	game.night(1)
	await wait_frames(8)
	check(game.exploring() and game.s.toast_left<=0.,"the first night starts without a task banner")
	await shot("first")
	check(not "jobs" in stage.ui.hits and not "packet" in stage.room.targets,"no task list or free noodles")
	await key(KEY_R)
	check(game.exploring() and not game.s.page,"retired checklist key")
	await aim_at("stain",STAINS[0])
	await use_verb()
	check(game.s.toast and not "拖把" in game.s.toast and not "长按" in game.s.toast,"stain examination is a physical observation")

func _arrive(dark:bool=false)->void:
	game.night(2)
	if dark:
		await aim_at("breaker")
		await use_verb()
		await press("power_tv")
		await press("power_light")
		await press("close")
		check(not game.s.circuits.tv and not game.s.circuits.light,"both circuits were off")
	check(preload("res://tests/story_parcel.gd").earn(game),"the delivery was earned")
	game.done("bin")
	game.done("radio")
	await wait_frames(3)
	if touch:_use_position=stage.ui.hits.use.get_center()*stage.ui.u
	game.advance(2.6)
	await wait_frames(6)
	check(game.s.page=="tv" and game.s.event=="drama" and "skip_ad" in stage.ui.hits,"the full-screen ad can be left or skipped")

func _look(from:Vector3,to:Vector3)->void:
	var player:Node=stage.player
	player.position=from
	player.velocity=Vector3.ZERO
	await wait_frames(3)
	_turn_to(to)
	await wait_frames(5)

func _turn_to(to:Vector3)->void:
	var player:Node=stage.player
	var delta:Vector3=to-player.camera.global_position
	player.yaw=atan2(-delta.x,-delta.z)
	player.pitch=asin(delta.normalized().y)
	player.look(Vector2.ZERO,1.)

func _step_forward()->void:
	var start:Vector3=stage.player.position
	await _walk_forward(12)
	check(start.z-stage.player.position.z>.55,"walking the last metre with the joystick or W")
	check(game.s.event=="drama" and game.s.items.hot==1,"walking never hands over the meal")
	_turn_to(FACE)
	await wait_frames(5)
	check(stage.aim.use=="tv","within reach after walking "+str(stage.player.position))

func _ticks(n:int)->void:
	for i:int in n:await get_tree().physics_frame

func _walk_forward(ticks:int)->void:
	if touch:
		var point:Vector2=stage.ui.size*Vector2(.17,.78)
		button(point,true)
		await wait_frames(2)
		var drag:=InputEventScreenDrag.new()
		drag.index=7
		drag.position=get_viewport().get_final_transform()*(point+Vector2.UP*133.)
		drag.relative=Vector2.UP*133.
		Input.parse_input_event(drag)
		await _ticks(ticks)
		button(point+Vector2.UP*133.,false)
	else:
		for down:bool in [true,false]:
			var move:=InputEventKey.new()
			move.keycode=KEY_W
			move.physical_keycode=KEY_W
			move.pressed=down
			Input.parse_input_event(move)
			if down:await _ticks(ticks)
	await _ticks(12)

func _walk_to(x:float,z:float)->void:
	var start:Vector3=stage.player.position
	var dest:=Vector3(x,start.y,z)
	_turn_to(dest+Vector3.UP*1.6)
	await _walk_forward(roundi(start.distance_to(dest)*Engine.physics_ticks_per_second/stage.player.SPEED))
	check(stage.player.position.distance_to(dest)<.28,"walk around the table to %s, reached %s"%[dest,stage.player.position])

func _focus(tag:String)->void:
	if not tag in stage.room.targets:
		check(false,"missing world target "+tag)
		return
	_turn_to(FACE if tag=="tv" else stage.room.targets[tag])
	await _ticks(24)
	check(stage.aim.use==tag,"aim at %s from %s, got %s"%[tag,stage.player.position,stage.aim])

func _fallback_route()->void:
	# Refuse the loan before the ad and start beside the far radio.
	game.night(2)
	game.advance(22.)
	game.interact("door")
	for answer:String in ["pick1","pick1","pick2"]:
		game.choose(answer)
		if game.s.delay>0.:game.advance(game.s.delay+.04)
		game.choose("next")
	await aim_at("radio")
	game.advance(22.)
	# Once the ad starts, no relocation, fast-forward, inventory edit or direct command.
	check(game.s.ad_left==30. and not game.s.stock.packet and not game.s.items.noodles and not game.s.items.thermos,"no ingredients on refusal")
	var began:float=game.s.elapsed
	var wall_start:=Time.get_ticks_msec()
	await _ticks(240)
	await press("turn")
	await _walk_to(1.85,-1.88)
	await _walk_to(1.85,1.85)
	await _focus("shoes")
	await use_verb()
	await press("right")
	await _ticks(120)
	await press("close")
	await _walk_to(.32,1.23)
	await _focus("cup")
	await use_verb()
	await _ticks(180)
	await press("pair")
	await _ticks(120)
	await press("close")
	check(game.s.stock.packet and "return_stub" in game.s.proof,"the parcel comes from the two bottles")
	await _walk_to(.52,1.64)
	await _focus("packet")
	await use_verb()
	await _walk_to(-.35,1.51)
	await _focus("thermos")
	await use_verb()
	check(game.s.items.noodles==1 and game.s.hand=="thermos","pick up both ingredients")
	_turn_to(stage.room.targets.table)
	await _ticks(24)
	var fire:Vector2=stage.ui.hits.fire.get_center()*stage.ui.u if touch else Vector2(620,330)
	button(fire,true)
	await _ticks(68)
	button(fire,false)
	await _ticks(12)
	check(game.s.hand=="hot" and game.s.event=="drama","carry the freshly brewed bowl back")
	await _walk_to(1.85,1.51)
	await _walk_to(1.85,-1.71)
	await _walk_to(.15,-1.71)
	await _focus("tv")
	var elapsed:float=game.s.elapsed-began
	var left:float=game.s.ad_left
	var wall:=(Time.get_ticks_msec()-wall_start)*.001
	check(left>0. and is_equal_approx(elapsed+left,30.) and not game.has("fed_tv"),"no frozen pages or automatic delivery")
	await use_verb()
	check(game.has("fed_tv") and not game.s.items.hot and not game.s.event,"finish the bottle route in time")
	print("SUPPER bottle route before handover %.2f s, %.2f s left, wall %.2f s, touch=%s"%[elapsed,left,wall,touch])

func _miss(label:String)->void:
	check(not game.s.prompt and not stage.aim.use,label+" no E target "+str(stage.aim))
	if touch:
		check("use" not in stage.ui.hits,label+" no active touch target")
		button(_use_position,true)
		await wait_frames(2)
		button(_use_position,false)
		await wait_frames(2)
	else:await key(KEY_E)
	check(game.exploring() and game.s.event=="drama" and not game.has("fed_tv"),label+" pressing does nothing")
	if game.s.page:game.dismiss()
	await wait_frames(3)

func _serve()->void:
	await wait_frames(64)
	var countdown:Label3D
	for label:Label3D in stage.props.p.tv.find_children("*","Label3D",true,false):
		if label.is_visible_in_tree() and "秒" in label.text:countdown=label
	check(countdown!=null and not stage.props.p.vip.visible,"the seconds are on the TV, with no floating billboard")
	await _look(Vector3(.257,.018,-.8),Vector3(.203,1.532,-3.188))
	await shot("tube")
	await _look(NEAR,FACE)
	check(not stage.ui.surfaces.field._speaker.visible,"the voice does not cover the room with an avatar card")
	await _miss("no tool issued")
	if touch:await press("slot_1")
	else:await key(KEY_2)
	check(not game.s.hand,"the selected pocket really is empty")
	await _miss("empty")
	await shot("empty")
	await _look(NEAR,Vector3(.418,.821,-2.791))
	await _miss("her outstretched hand")
	await aim_at("packet")
	await use_verb()
	check(game.s.hand=="noodles","picked up the dry packet")
	await _look(NEAR,FACE)
	await _miss("dry")
	await shot("dry")
	await aim_at("thermos")
	await use_verb()
	check(game.s.hand=="thermos","picked up the flask")
	await _look(NEAR,FACE)
	await _miss("flask")
	check(not game.s.verb,"no use hint over the hungry guest")
	await aim_at("table")
	var fire:Vector2=stage.ui.hits.fire.get_center()*stage.ui.u if touch else Vector2(620,330)
	button(fire,true)
	await wait_frames(68)
	button(fire,false)
	await wait_frames(4)
	check(game.s.hand=="hot" and game.s.items.hot==1 and game.s.event=="drama" and not game.s.ready,"must still deliver the bowl")
	check(game.s.toast_left<=0. and not "递" in game.s.caption,"no delivery orders when the bowl is ready")
	await shot("brewed")
	var slot:int=game.s.selected
	await _look(Vector3(1.26,.018,1.17),FACE)
	await _miss("distant")
	await _look(Vector3(.153,.018,-.68),FACE)
	await _miss("ordinary object reach but too far to hand over a bowl")
	await _step_forward()
	# Move off the guest between two physics frames, or while a finger
	# is still on the button. An old aim must not count on release.
	if touch:
		button(_use_position,true)
		await wait_frames(2)
	_turn_to(Vector3(.643,1.353,-3.175))
	if touch:button(_use_position,false)
	else:await key(KEY_E)
	await wait_frames(3)
	check(game.s.event=="drama" and game.s.items.hot==1,"recheck the ray when the interaction is submitted")
	await _look(NEAR,Vector3(.643,1.353,-3.175))
	check(stage.aim.use!="tv","the round channel knob is not her face")
	await key(KEY_E)
	check(game.s.event=="drama" and game.s.items.hot==1,"no misplaced handover via the bezel")
	await _look(NEAR,Vector3(.211,1.782,-3.35))
	check(stage.aim.use!="tv","a nearby wall does not accept the bowl")
	await _look(NEAR,FACE)
	if touch:await press("slot_0")
	else:await key(KEY_1)
	await _miss("other slot")
	if touch:await press("slot_"+str(slot))
	else:await key((KEY_1+slot) as Key)
	await wait_frames(12)
	check(game.s.items.hot==1 and game.s.event=="drama" and stage.aim.use=="tv" and game.s.prompt=="递热面","only a short prompt without auto-feeding")
	await shot("offer")
	await use_verb()
	check(game.has("fed_tv") and not game.s.event and not game.s.items.hot and game.s.ad_left==0. and not game.s.ad_on_air,"one deliberate handover")
	if not game.has("fed_tv"):return
	check(stage.props.p.visitor.visible and not stage.props.p.vip.visible,"the guest stays to receive the bowl")
	if countdown:check(not countdown.is_visible_in_tree(),"the clock disappears on handover")
	await wait_frames(22)
	await shot("catch")
	_turn_to(Vector3(.418,.821,-2.791))
	await wait_frames(4)
	check(not stage.aim.use and not game.s.prompt and (not touch or "use" not in stage.ui.hits),"a second tap must not target the drawer through her arms")
	if touch:
		button(_use_position,true)
		await wait_frames(2)
		button(_use_position,false)
		await wait_frames(2)
	else:await key(KEY_E)
	check(game.exploring() and not game.s.items.hot and game.s.friends.count("tv")==1,"repeating the input does not disturb her meal")
	if game.s.page:game.dismiss()
	_turn_to(FACE)
	await wait_frames(26)
	var caption:Control=stage.ui.surfaces.field._speaker
	check(not caption.visible and game.s.caption and game.s.toast_left<=0.,"no caption card or objective obscures the handover")
	check(stage.props.p.supper_bowl.is_visible_in_tree(),"a bowl reaches the screen")
	var bowl:Node3D=stage.props.p.supper_bowl
	var lips:Node3D=stage.props.p.visitor.get_node("Torso/Head/Mouth")
	var rim:=bowl.to_global(Vector3(0,.181,-.147))
	check(rim.distance_to(lips.global_position)<.16,"the rim rises to her mouth, gap "+str(rim.distance_to(lips.global_position)))
	await shot("sip")
	var left:float=game.s.supper_left
	stage._lost_focus()
	await wait_frames(8)
	check(game.s.paused and game.s.supper_left==left,"focus loss freezes the sip")
	stage.command("pause")
	await wait_frames(115)
	check(not stage.props.p.visitor.visible and not stage.props.p.vip.visible and game.s.ready,"the guest returns to the picture")
	check(sounds==["serve_hot","slurp"],"one transfer and one sip "+str(sounds))
	await shot("after")

func _dark_room()->void:
	await _arrive(true)
	check(game.s.circuits.tv and not game.s.circuits.light,"only the old tube comes back on")
	await press("turn")
	await wait_frames(65)
	await _look(NEAR,FACE)
	await _miss("unlit room")
	await shot("dark")
	await aim_at("T04")
	await use_verb()
	check(game.s.toast_left>0. and not "面" in game.s.toast and not "跳过" in game.s.toast,"hidden inscription contains no solution")
	await shot("writing")
	stage._lost_focus()
	await wait_frames(6)
	var remaining:float=game.s.ad_left
	await press("home")
	check(game.s.mode=="menu" and stage.ledger.pending.get("event")=="drama","menu stores the current ad")
	await press("continue_run")
	check(game.exploring() and game.s.event=="drama" and game.s.ad_left<=remaining and game.s.ad_left>remaining-.5,"resume does not reset or settle the ad")
	check(game.s.toast_left<=0. and not game.s.circuits.light and game.s.circuits.tv,"resume preserves the circuits and adds no instructions")
	check(not game.s.caption,"resume does not repeat an interrupted subtitle")
	await wait_frames(56)
	check(stage.props.p.visitor.visible,"the resident returns to the screen on resume")
	await shot("resumed")

func _skip_and_wait()->void:
	await _arrive()
	if game.s.page!="tv":return
	if touch:
		await press("skip_ad",true)
		check(stage.ui.armed=="skip_ad" and game.s.mode=="room","first touch previews a lethal choice")
	await press("skip_ad",true)
	check(game.s.mode=="breach","skip kills immediately")
	var reason:String=game.receipt.title
	game.advance(.61)
	game.advance(1.51)
	await wait_frames(3)
	await shot("skip")
	stage.command("retry")
	await wait_frames(5)
	check(game.s.night==2 and not game.s.event and not game.s.items.hot and not game.has("fed_tv"),"retry is clean")
	await _arrive()
	await press("turn")
	if touch:await press("book")
	else:await key(KEY_TAB)
	check(game.s.page=="book","journal opened")
	var left:float=game.s.ad_left
	stage._lost_focus()
	await wait_frames(15)
	check(game.s.paused and game.s.ad_left==left,"focus loss pauses the ad")
	stage.command("pause")
	await wait_frames(15)
	check(game.s.ad_left<left-.1 and game.s.page=="book","time runs under the journal")
	await shot("journal")
	game.advance(game.s.ad_left-.23)
	await wait_frames(7)
	game.advance(game.s.ad_left)
	check(game.s.mode=="breach" and game.receipt.title!=reason,"the journal cannot avert a timeout")
	game.advance(.61)
	game.advance(1.51)
	await wait_frames(4)
	await shot("timeout")
