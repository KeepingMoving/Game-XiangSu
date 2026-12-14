extends Node
## Rendered smoke test. Uses the real scene, transitions and camera; no saved profile is modified.
const Main:=preload("res://scenes/MainMenu.tscn")
var game:Node
var folder:String
var mobile:=false
var args:PackedStringArray
var gs:Node
var s:Dictionary:
	get:return gs.s

func frames(n:int)->void:
	for i:int in n: await get_tree().process_frame

func snap(label:String,n:int=24)->void:
	await frames(n)
	await RenderingServer.frame_post_draw
	var file:String=folder.path_join(label+("_m" if mobile else "")+".png")
	var err:=get_viewport().get_texture().get_image().save_png(file)
	assert(err==OK)
	print("shot ",label)

func look(origin:Vector3,at:Vector3)->void:
	var g:Node=game.player
	g.position=origin
	g.velocity=Vector3.ZERO
	var d:Vector3=(at-g.camera.global_position).normalized()
	g.yaw=atan2(-d.x,-d.z)
	g.pitch=asin(d.y)
	g.look(Vector2.ZERO,1.)

func _ready()->void:
	args=OS.get_cmdline_user_args()
	if args.is_empty():get_tree().quit(2);return
	folder=args[0]
	mobile=args.has("mobile")
	gs=GlobalState
	gs.initialize()
	RuleNotebook.save_path=""
	RuleNotebook.checkpoint={}
	RuleNotebook.options.mobile=mobile
	RuleNotebook.options.low=args.has("low")
	DeviceAdapter.select(mobile)
	gs.home()
	game=Main.instantiate()
	add_child(game)
	await frames(2)
	await run()
	get_tree().quit()

func run()->void:
	await snap("menu",50)
	gs.director.rng.seed=40
	gs.new_run()
	await snap("room",35)
	if args.has("menu"):return
	if args.has("arena"):
		s.friends=["tv","bed","elder","mirror","altar","wang","liu","guard"]
		gs.begin_night(7)
		gs.open_door()
		var target:Node=game.arena
		await snap("collect",22)
		await snap("chase",102)
		for k:int in 8:target.fire("boss_meter")
		await frames(8)
		look(Vector3(.83,.01,1.33),Vector3(-4.,1.44,1.4))
		await snap("phase_b",57)
		for k:int in 8:target.fire("boss_abacus")
		await frames(4)
		look(Vector3(7.76,.03,3.63),Vector3(7.8,1.53,-3.48))
		await snap("stairs",128)
		for i:int in 2:target.fire("boss_shadow")
		await snap("relay",39)
		for i:int in 2:target.fire("boss_mirror")
		await snap("charged",45)
		return
	if args.has("portraits"):
		gs.begin_night(5)
		PowerGridManager.toggle("altar")
		PowerGridManager.toggle("tv")
		for i:int in range(1,9):
			for fake:bool in [false,true]:
				s.channel=1
				gs.knock({"id":i,"fake":fake,"variant":0})
				gs.open_door()
				var code:="portrait_"+str(i)+("_f" if fake else "")
				await snap(code,19)
				if fake:
					gs.action("ask_2")
					if not s.monitor:gs.action("monitor")
					await frames(29)
					game.hud._choose("zoom")
					await snap("full_"+str(i),9)
				gs.door.clear()
				await frames(2)
		return
	if args.has("mirror"):
		look(Vector3(2.14,.035,-.39),Vector3(3.78,1.34,-.4))
		await snap("self",24)
		gs.take("thermos")
		await snap("self_kettle",16)
		look(Vector3(2.21,.03,-1.055),Vector3(3.78,1.32,-.4))
		await snap("silver",14)
		look(Vector3(1.88,.035,.66),Vector3(3.78,1.35,-.4))
		await snap("reflected",14)
		gs.labor.charge("mirror",1.18)
		await snap("fog",51)
		s.steam_left=0.
		gs.director.mirror_fake=false
		gs.reveal("mirror")
		await snap("guest",23)
		return
	if args.has("tape"):
		gs.start_intro(false)
		for i:int in gs.SHOTS.size():
			gs.advance(1.03)
			await snap("film_"+str(i),7)
			gs.action("next")
		gs.knock({"id":4,"fake":true})
		gs.open_door()
		gs.action("accept")
		gs.advance(.93)
		await snap("breach",6)
		gs.advance(1.32)
		gs.action("retry")
		gs.new_run()
		gs.lie_down()
		gs.advance(2.54)
		gs.advance(.9)
		await snap("alarm",6)
		return
	if args.has("case"):
		RuleNotebook.unlocked.clear()
		gs.home()
		gs.action("archive")
		await snap("empty",27)
		gs.action("back")
		gs.new_run()
		for i:int in [0,1,3,6,7,8,9,10,12,13,14,15,16,17]:RuleNotebook.unlocked.append(i)
		gs.lose("02","tv")
		gs.advance(2.1)
		await snap("receipt",32)
		game.hud._choose("photos")
		await snap("album_a",18)
		game.hud._choose("more")
		await snap("album_b",15)
		game.hud._choose("photo_15")
		await snap("case15",15)
		gs.new_run()
		gs.begin_night(7)
		gs.betray()
		await frames(3)
		gs.advance(15.02)
		await snap("betrayal",34)
		return
	if args.has("escape"):
		for id:int in [2,3]:
			gs.begin_night(7)
			gs.finale(id)
			for tm:float in ([.02,.61,.84,1.63,2.45,3.12,4.39,8.87] if id==2 else [.0,.32,.47,.86,1.53,4.71,7.91]):
				s.elapsed=tm
				await snap("move_%d_%d"%[id,roundi(100*tm)],3)
			gs.home()
			await frames(3)
		return
	if args.has("finals"):
		for id:int in [1,2,3,4,5,6]:
			gs.begin_night(7)
			gs.finale(id)
			for j:int in 2:
				s.elapsed=([1.6,2.3,4.8,1.29,6.1,1.786] if j==0 else [9.54,8.91,9.24,8.918,8.98,12.278])[id-1]
				await snap("end_"+str(id)+"_"+str(j),8)
			if id!=5:
				gs.win()
				await snap("result_"+str(id),24)
			gs.home()
			await frames(3)
		return
	if args.has("paper"):
		gs.action("pause")
		await snap("pause",18)
		gs.action("settings")
		await snap("settings",16)
		gs.action("back")
		gs.action("controls")
		await snap("controls",17)
		gs.action("back")
		gs.action("resume")
		gs.action("jobs")
		await snap("jobs",19)
		gs.action("back")
		gs.action("book")
		await snap("blankbook",19)
		gs.action("book")
		gs.learn("T05")
		gs.action("book")
		await snap("book",17)
		gs.action("honors")
		await snap("honors",17)
		game.hud._choose("honor_tab_4")
		await snap("collection",18)
		gs.action("back")
		gs.action("book")
		gs.begin_night(3)
		PowerGridManager.blackout()
		gs.action("book")
		game.hud._choose("rule_"+str(s.corrupt_ids[1]))
		await snap("corrupt",18)
		return
	if args.has("electronics"):
		gs.begin_night(4)
		for tag:String in ["breaker","tv","radio","phone","notice","table","altar_drawer","cabinet","desk","bin","pillow"]:
			gs.interact(tag)
			if tag=="tv":
				gs.action("channel_2")
				await snap("ch2")
				gs.action("channel_3")
				await snap("ch3")
				gs.action("channel_4")
				await snap("ch4")
				gs.action("channel_1")
			if tag=="phone":
				for k:String in "404":gs.action("dial_"+k)
			if tag=="breaker":
				gs.action("switch_tv")
				await snap("overload")
				gs.action("switch_light")
			if tag=="radio":
				for k:int in 5:gs.action("tune_right")
			await snap("ui_"+tag,18)
			if tag=="notice":
				gs.action("peel")
				await snap("seal",20)
			if tag=="table":
				gs.action("flip")
				await snap("flip")
			gs.action("back")
		return
	if args.has("hand"):
		for item:String in ["thermos","hot","mop","driver","money","incense","dumpling","tape","smoke"]:
			gs.take(item,3 if item=="incense" else 1)
			gs.sync()
			if item=="hot":gs.say("汤真香。这碗要是再晚来一会儿，我都该打卡上班了。","周明")
			await snap("hand_"+item,20)
			s.caption=""
		return
	look(Vector3(1.8,.03,1.97),Vector3(-.49,1.105,-1.86))
	await snap("angle")
	look(Vector3(1.51,.03,-.95),Vector3(-.2,1.29,3.91))
	await snap("entry")
	look(Vector3(.86,.03,1.71),Vector3(-.16,.63,-.32))
	await snap("table")
	look(Vector3(-1.05,.03,1.35),Vector3(-3.61,1.32,-.57))
	await snap("bunk")
	look(Vector3(1.51,.03,-.95),Vector3(3.26,1.44,-3.48))
	await snap("shrine")
	PowerGridManager.toggle("light")
	await snap("dark")
