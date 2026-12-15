extends Node
var stage
var game
var out:=""
var count:=0
var errors:=0
var touch:=false
var sounds:Array[String]=[]
var previous_rev:=0
const Stations:=preload("res://tests/targets.gd")
const STAINS:=[Vector3(-1.435,0,.09),Vector3(2.072,0,1.507),Vector3(-.766,0,-1.115)]

func check(ok:bool,context:String)->void:
	count+=1
	if not ok:
		errors+=1
		push_error(context)

func wait_frames(n:int=3)->void:
	for i:int in n:await get_tree().process_frame

func shot(label:String)->void:
	if not out or DisplayServer.get_name()=="headless":return
	await wait_frames(4)
	await RenderingServer.frame_post_draw
	var snap:=get_viewport().get_texture().get_image()
	check(snap.save_png(out+"/"+label+".png")==OK,"write screen "+label)

func _ready()->void:
	var argv:=OS.get_cmdline_user_args()
	if not argv.is_empty():
		out=argv[0]
		DirAccess.make_dir_recursive_absolute(out)
	var launch:String=ProjectSettings.get_setting("application/run/main_scene")
	stage=load(launch).instantiate()
	if not "story" in stage:
		push_error("New story is not the official game entry")
		get_tree().quit(1)
		return
	RuleNotebook.save_path=""
	touch=argv.has("mobile")
	stage.ledger.path="user://test_story_render_"+str(Time.get_ticks_usec())+".json"
	add_child(stage)
	if get_window().focus_exited.is_connected(stage._lost_focus):
		get_window().focus_exited.disconnect(stage._lost_focus)
	stage.ui.inspect=true
	stage._set_option("mobile",touch)
	AudioManager.effect_started.connect(func(key:String,_scope:String,_bus:String,_p:Node)->void:sounds.append(key))
	await wait_frames(14)
	game=stage.story
	check(game.s.mode=="menu","menu loaded")
	check(stage.props.hero.person.visible and stage.props._portrait_light.visible,"menu portrait is lit")
	if argv.has("warm"):
		var original:Dictionary=game.s.duplicate(true)
		var old_history:Dictionary=game.history.duplicate(true)
		var old_sounds:=sounds.size()
		stage.set_physics_process(false)
		stage.set_process(false)
		var pages:Array[String]=[]
		var rehearsal:Dictionary={}
		var observe:=func()->void:
			if stage.cinema.outside:
				var t:float=stage.cinema.outside.time
				if t<.4:rehearsal.rain=true
				if t>=.9 and t<3.1:rehearsal.roof=true
				if t>=6. and t<10.7:rehearsal.mobile=true
			var view=stage.ui.game
			if view and view.s.mode=="intro":
				if view.s.intro_shot=="shoes" and view.s.intro_t>.1:rehearsal.crossing=true
				if view.s.intro_shot=="sign":rehearsal.door=true
			var current:String=stage.ui.surfaces.page
			if current and current not in pages:pages.append(current)
		RenderingServer.frame_post_draw.connect(observe)
		await stage._prepare_story_frames()
		RenderingServer.frame_post_draw.disconnect(observe)
		for page:String in ["field","table","diary","book","drawer","tv","phone","radio","grid"]:
			check(page in pages,"browser warmup must render "+page+" before the first click")
		stage.set_physics_process(true)
		stage.set_process(true)
		check(game.history==old_history and game.checkpoint.is_empty(),"web rehearsal cannot begin a lease")
		check(game.s==original and sounds.size()==old_sounds,"rehearsal never plays a line or changes player state")
		for cut:String in ["rain","roof","mobile","crossing","door"]:
			check(rehearsal.has(cut),"cold WebGL variants were not drawn before the voice "+cut)
		check(stage.cinema.outside==null and not stage.cinema.grade.visible,"the title screen keeps no active outdoor camera")
		check(stage.eye==null and not stage.hand.visible,"rehearsal releases props")
		await wait_frames(3)
		check(stage.ui.game==game and stage.ui.hits.has("new"),"input returned to the real menu")
	await shot("menu")
	await press("gallery")
	await shot("portrait")
	await press("return")
	await press("new")
	await wait_frames(3)
	check(game.s.mode=="intro","intro starts")
	for cut:Array in [[9.,"lane"],[13.,"tank"],[16.43,"sign"],[18.17,"four"],[19.04,"hero"],[19.5,"glance"],[20.9,"sewing"],[22.55,"lookup"],
			[22.8,"snip"],[24.,"winding"],[24.88,"curl"],[25.39,"coin"],[26.7,"host"],[30.53,"transfer"],[33.07,"bill"],[35.48,"blue"],[36.84,"offset"],[38.4,"strip"],
			[43.,"shoes"],[45.62,"coat"],[48.49,"bolt"],[51.38,"ring"],[59.27,"flip"],[62.88,"reverse"]]:
		game.advance(float(cut[0])-game.s.age)
		await shot(cut[1])
		if cut[1]=="glance":
			check(stage.props.hero.person.visible and stage.props._portrait_light.visible,"sewing portrait is lit")
			check(stage.props.hero.head.rotation.x>.14,"eyes follow the button")
		if cut[1]=="lookup":check(stage.props.hero.head.rotation.y<-.08,"look back at the owner")
		if cut[1]=="snip":check(stage.props.inserts.thread.visible,"last piece of thread")
		if cut[1]=="curl":check(stage.props.inserts.coil.multimesh.visible_instance_count==32,"two loops of thread")
		if cut[1]=="coin":check(stage.props.inserts.coil.position.y<.04,"thread saved inside the purse")
		if cut[1]=="offset":check(is_equal_approx(stage.props.tissue.position.z,.115),"one line of carbon overhang")
	await press("skip")
	await wait_frames(5)
	check(game.s.mode=="room" and game.s.cover,"first night")
	await shot("first")
	if not argv.has("short"):
		await survey()
		if not errors:await arrival()
		if not errors:await scenes()
	for item in stage.ui.bounds_errors:check(false,item)
	for name:String in [stage.ledger.path,stage.ledger.path+".bak"]:
		if FileAccess.file_exists(name):DirAccess.remove_absolute(ProjectSettings.globalize_path(name))
	print("CARBON STAGE ",count," errors=",errors)
	await preload("res://tests/scene_teardown.gd").release(stage)
	get_tree().quit(0 if not errors else 1)

func button(at:Vector2,down:bool)->void:
	var point:Vector2=get_viewport().get_final_transform()*at
	if touch:
		var t:=InputEventScreenTouch.new()
		t.pressed=down
		t.position=point
		t.index=7
		Input.parse_input_event(t)
	else:
		var m:=InputEventMouseButton.new()
		m.button_index=MOUSE_BUTTON_LEFT
		m.position=point
		m.global_position=point
		m.pressed=down
		m.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(m)

func press(id:String,one:bool=false)->void:
	await wait_frames(2)
	if not stage.ui.hits.has(id):
		check(false,"missing control "+id+" on "+game.s.mode+"/"+game.s.page+" "+str(stage.ui.hits.keys()))
		return
	var focus:Vector2=stage.ui.hits[id].get_center()*stage.ui.u
	button(focus,true)
	await wait_frames(2)
	button(focus,false)
	await wait_frames(3)
	if touch and not one and stage.ui.armed==id:
		button(focus,true)
		await wait_frames(1)
		button(focus,false)
		await wait_frames(3)

func key(code:Key)->void:
	for down:bool in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=code
		k.pressed=down
		Input.parse_input_event(k)
		await wait_frames(2)

func aim_at(tag:String,at:Vector3=Vector3.INF,assert_item:bool=false)->void:
	await wait_frames(2)
	var loc:Dictionary={"packet":Vector3(.52,0.,1.64),"trash":Vector3(-.55,0.,1.66),"cup":Vector3(.32,0.,1.232),"receipt":Vector3(.256,0.,1.407),"shoes":Vector3(1.857,0.,1.853)}
	if at==Vector3.INF:at=loc.get(tag,Stations.STATIONS.get(tag,Vector3.ZERO))
	var avatar:Node=stage.player
	avatar.position=at+.018*Vector3.UP
	avatar.velocity=Vector3.ZERO
	await wait_frames(3)
	if not tag in stage.room.targets:check(false,"world missing "+tag);return
	var diff:Vector3=stage.room.targets[tag]-avatar.camera.global_position
	avatar.yaw=atan2(-diff.x,-diff.z)
	avatar.pitch=asin(diff.normalized().y)
	avatar.look(Vector2.ZERO,1.)
	await wait_frames(4)
	check(stage.aim.use==tag or (tag=="receipt" and stage.aim.use=="table"),"ray "+tag+" hit "+str(stage.aim))
	if assert_item:check(stage.aim.item==tag,"held item contact "+tag+" got "+str(stage.aim.item))

func use_verb()->void:
	if touch:await press("use")
	else:await key(KEY_E)
	await wait_frames(2)

func survey()->void:
	check(not "packet" in stage.room.targets and not stage.props.p.packet.visible,"no food before a favour")
	for tag:String in ["thermos","table","cup","receipt","shoes","bin","tv","radio","bed","desk","coat","cabinet","door","breaker","mirror","phone","strip","mop","wardrobe","vent"]:
		await aim_at(tag)
	await aim_at("table")
	await use_verb()
	await shot("table")
	await press("handover")
	await shot("rules")
	await press("dismiss")
	await aim_at("mirror")
	await shot("looking")
	if touch:await press("book")
	else:await key(KEY_TAB)
	await shot("notebook")
	check(not "jobs" in stage.ui.hits,"no checklist on the tenant desk")
	await press("close")
	await aim_at("table")
	await use_verb()
	await press("diary")
	await wait_frames(25)
	await shot("diary")
	await press("close")

func arrival()->void:
	await aim_at("mop")
	await use_verb()
	check(game.s.hand=="mop","physically equipped mop")
	for i:int in 3:
		await aim_at("stain",STAINS[i],true)
		var pt:Vector2=stage.ui.hits.fire.get_center()*stage.ui.u if touch else Vector2(620.,362.)
		button(pt,true)
		await wait_frames(83)
		button(pt,false)
		await wait_frames(4)
		check(game.s.dirt==i+1,"held mop "+str(i))
	await wait_frames(158)
	check("knock_normal" in sounds,"spatial knock")
	await aim_at("door")
	await use_verb()
	check(game.s.mode=="peek","look into live peephole")
	await wait_frames(32)
	await shot("liu")
	await press("pick0")
	await shot("reply")
	await press("next")
	await press("pick2")
	await press("next")
	await shot("before")
	if touch:
		await press("pick3",true)
		check(game.s.cut==false and game.s.mode=="peek" and stage.ui.armed=="pick3","tap to preview")
		await shot("armed")
	await press("pick3",true)
	check(game.s.mode=="breach","taboo case")
	await wait_frames(11)
	await shot("taboo")
	await wait_frames(113)
	check(game.s.mode=="receipt" and stage.freeze!=null,"capture before cut")
	await shot("receipt")
	check("breach_crack" in sounds and "forfeit_stamp" in sounds,"impact and seal")
	stage.command("retry")
	await wait_frames()
	check(game.s.mode=="room" and game.s.night==1,"retry with new lease")

func bed_choices()->void:
	for id:String in ["accept","decline"]:
		game.night(4)
		game.s.event_index=1
		game.s.done=["notice","bin"]
		game.advance(2.6)
		await aim_at("bed")
		await use_verb()
		check(game.s.event=="sun" and game.s.page=="bed","bedside decision open")
		if touch:
			await press(id,true)
			check(stage.ui.armed==id and game.s.event=="sun" and game.s.page=="bed" and not game.has("sun"),"preview box "+id)
		if game.s.page=="bed":await press(id,true)
		check(game.exploring() and game.s.event=="" and ("box" in game.s.proof)==(id=="accept"),"commit box "+id)

func dark_traces()->void:
	var first_night:={"T02":4,"T03":3,"T04":2,"T08":1}
	for n:int in [1,2,3,4,7]:
		game.night(n)
		for lit:bool in [true,false]:
			game.s.circuits.light=lit
			await wait_frames(3)
			for tag:String in first_night:
				var active:bool=not lit and n>=first_night[tag] and n<7
				var readable:bool=not game.Room.prompt(game.s,tag).is_empty()
				var part:Node3D=stage.room._parts[tag]
				check(readable==active and part.visible==active and (tag in stage.room.targets)==active,"trace visibility %d/%s/%s"%[n,lit,tag])
				if not active:continue
				var label:Label3D=part.find_children("*","Label3D",true,false)[0]
				game.interact(tag)
				check(label.text.replace("\n","")==game.s.toast,"physical trace matches clue "+tag)

func scenes()->void:
	await bed_choices()
	await dark_traces()
	for id:String in ["chen","nurse","copy","zhang","double","meter","guard","repair","wang","qing","lu"]:
		var n:int={"chen":2,"nurse":3,"copy":4,"zhang":5,"double":5,"meter":3,"wang":4,"guard":5,"repair":5,"lu":6,"qing":6}[id]
		game.night(n)
		game.s.event=id
		game.s.circuits.tv=true
		game.Door.arrive(game)
		game.Door.open(game)
		await wait_frames(22)
		await shot(id)
		if id=="copy":
			await press("monitor")
			await shot("watch")
			check(stage.eye._pic.visible and stage.eye._pic.size.x>135.,"legible camera")
			await press("zoom")
			await shot("zoom")
			check(stage.eye.enlarged,"zoom camera")
		if id=="nurse":
			await press("pick0")
			await press("next")
			await shot("split")
	for n:int in [3,4,5,6]:
		game.night(n)
		game.s.cover=false
		game.s.circuits.light=false
		await wait_frames(20)
		if n>=4:
			check(not game.Room.prompt(game.s,"brick1"),"no tool prompt before discovery")
			await aim_at("cabinet")
			await use_verb()
			await press("take_tool")
			check(game.s.f.tool_uses==4 and game.s.hand=="tool","equip from the drawer")
		if n==4:
			await aim_at("brick1")
			await aim_at("notice")
			await use_verb()
			await press("keep_notice")
			check("coupon4" in game.s.proof and not "blue407" in game.s.proof,"keep upper notice in the desk")
			await aim_at("altar_drawer")
			await aim_at("altar")
		if n==5 or n==6:
			await aim_at("brick2")
			await aim_at("brick3")
			await aim_at("pillow")
		if n==5:
			await aim_at("window")
			check(stage.props._linen.is_visible_in_tree(),"rail carries a physical towel")
			await shot("rail")
			await use_verb()
			await press("cloth")
			check(game.has("towel") and not stage.props._linen.visible,"one cloth on the rail")
		if n==3 or n==5:
			game.s.circuits.light=true
			game.s.ghosts.mirror="real" if n==3 else "fake"
			await aim_at("mirror")
			await use_verb()
			await wait_frames(38)
			await shot("mirror"+str(n))
		if n==6:
			game.s.circuits.light=true
			await aim_at("phone")
			await use_verb()
			await press("dial")
			for m:String in ["1","2","3","4","5"]:await press("key"+m)
			await shot("number")
			await press("call")
			await shot("hotline")
			await press("close")
	game.night(4)
	game.s.circuits.tv=true
	game.s.circuits.light=false
	await wait_frames(5)
	await aim_at("tv")
	await use_verb()
	await press("ch3")
	await shot("emptyhall")
	check(stage.eye!=null and stage.eye._feed_only,"empty corridor feed")
	await press("close")
	game.night(7)
	await wait_frames(8)
	await aim_at("desk")
	await aim_at("table")
	await aim_at("phone")
	await use_verb()
	await press("extensions")
	await shot("switchboard")
	await press("dismiss")
	await aim_at("door")
	await use_verb()
	await wait_frames(43)
	await shot("court")
	for k:String in ["surname","button","phone","reverse"]:
		await press(k)
		await press("continue")
	await shot("signature")
	await press("tear")
	await wait_frames(56)
	await shot("meters")
	await press("lights")
	await wait_frames(39)
	await shot("carbon")
	await press("residential")
	await wait_frames(38)
	await shot("hands")
	await press("hand"+str(game.s.left_slot))
	await wait_frames(39)
	await shot("imprint")
	await press("pull")
	for i:int in 7:
		await press("name"+str(i))
		await press("next_name")
	await wait_frames(35)
	await shot("name")
	await press("agent");await press("last");await press("settle")
	await wait_frames(58)
	await shot("none")
	check(game.s.end_no==5,"rendered ending 5")
	game.night(7)
	game.mark("report")
	game.mark("sent")
	game.mark("testimony")
	game.Court.end(game,3)
	await wait_frames(56)
	await shot("end03")
	for i:int in 3:
		await press("forward")
		await wait_frames(55)
		await shot("reunion"+str(i))
		check(not stage.props.hero.person.visible and not stage.props._portrait_light.visible,"real-time epilogue hides portrait "+str(i))
	check(3 in game.history.awards,"three-act unlock")
	for n:int in [1,2,4,6]:
		game.night(7)
		game.Court.end(game,n)
		await wait_frames(58)
		if n==6:
			await shot("turn_out")
			await press("turn_out")
			await wait_frames(58)
		await shot("end0"+str(n))
	check(game.history.cases.size()==6,"render all endings")

	game.night(5)
	game.home()
	var before:Dictionary=game.history.duplicate(true)
	await press("gallery")
	await press("album")
	await shot("case-list")
	await press("ending3")
	await wait_frames(61)
	check(game.s.mode=="film" and game.s.full and game.s.replay,"reopen complete film")
	for i:int in 3:
		game.advance(game.s.end_duration+.02-game.s.age)
		await wait_frames(37)
		check(game.s.ep==i+1,"archived automatic transition "+str(i))
	await shot("screening")
	await key(KEY_ESCAPE)
	check(game.history==before and game.s.page=="dossier","return without re-award")
	await press("return")
	await press("continue_run")
	check(game.s.mode=="room" and game.s.night==5,"replay preserves the active lease")
