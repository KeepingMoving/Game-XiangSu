extends Node
## Exercise the production scene, autoloads, actual focus rays and UI controls.
const Main := preload("res://scenes/MainMenu.tscn")
var game: Node
var errors: int = 0
var output: String
var started: int

func check(value: bool, what: String) -> void:
	if not value:
		push_error("CHECK: "+what)
		errors+=1

func frames(n: int=3) -> void:
	for i: int in n: await get_tree().physics_frame
	await get_tree().process_frame

func snap(label: String) -> void:
	await frames(32 if label in ["tour","mobile","receipt","win","menu"] else 5)
	if GlobalState.s.mobile:
		var stage: Control = game.hud._stage
		print("LAYOUT ",label," margins=",GlobalState.s.safe_margins," stage=",stage.get_global_rect()," viewport=",game.hud.size)
		check(game.hud.get_global_rect().encloses(stage.get_global_rect().grow(-1.)),"mobile stage exceeds viewport")
		if game.hud._field:
			for key: String in game.hud._field.buttons:
				var r: Rect2 = game.hud._field.buttons[key].get_global_rect()
				check(game.hud.get_global_rect().encloses(r),"hidden mobile control "+key)
	if output.is_empty(): return
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(output.path_join(label+".png"))==OK,"capture "+label)

func aim(at: Vector3, target: String, fire: bool=false) -> void:
	game.player.position = at+Vector3(0,.02,0)
	await frames()
	var diff: Vector3 = game.room.targets[target]-game.player.camera.global_position
	game.player.yaw = atan2(-diff.x,-diff.z)
	game.player.pitch = asin(diff.normalized().y)
	game.player.look(Vector2.ZERO,1.)
	await frames()
	var hit: String = game.aim.fire if fire else game.aim.use
	check(hit==target,"aimed %s but got %s at %s"%[target,hit,at])

func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size(): output = args[0]
	RuleNotebook.save_path = ""
	RuleNotebook.watched = false
	RuleNotebook.checkpoint.clear()
	RuleNotebook.unlocked.clear()
	RuleNotebook.truth_ids.clear()
	GlobalState.director.rng.seed = 91
	game = Main.instantiate()
	add_child(game)
	await frames(22)
	await snap("menu")
	game.command("start")
	await frames(9)
	check(GlobalState.s.panel=="intro","intro from check-in")
	game.command("pause")
	var before: float = GlobalState.s.elapsed
	await frames()
	check(GlobalState.s.elapsed==before,"pause during intro")
	game.command("resume")
	game.command("next")
	await snap("tour")
	game.command("back")
	await frames(6)
	check(GlobalState.s.panel=="play","skip")
	await snap("room")
	await aim(Vector3(0,0,1.5),"table")
	game.command("use")
	check(GlobalState.s.overlay=="calendar","calendar")
	game.command("flip")
	check(GlobalState.s.labors.is_empty() and GlobalState.s.done.is_empty(),"free exploration must not bring a visitor")
	await snap("calendar")
	game.command("back")
	await aim(Vector3(2.44,0,2.32),"breaker")
	game.command("use")
	await snap("power")
	game.command("switch_light")
	game.command("back")
	await frames(29)
	await aim(Vector3(.21,0,-1.7),"T04")
	check("T04" in RuleNotebook.truth_ids,"discover hidden letters")
	await snap("blackout")
	game.command("book")
	await snap("book")
	game.command("book")
	PowerGridManager.toggle("light")
	await aim(Vector3(0,0,2.32),"door")
	GlobalState.knock({"id":4,"fake":true})
	game.command("use")
	game.command("ask")
	game.command("monitor")
	await snap("peek")
	check(GlobalState.s.asked and GlobalState.s.monitor,"peek actions")
	game.command("reject")
	check(GlobalState.s.defense=="hide","exit to closet")
	PowerGridManager.toggle("light")
	await aim(Vector3(-1.8,0,2.33),"wardrobe")
	game.command("use")
	await frames(8)
	check(GlobalState.s.hiding,"in wardrobe")
	GlobalState.advance(5.1)
	check(GlobalState.s.visitor.is_empty() and GlobalState.s.locked,"hidden resolution")
	game._settings("mobile",true)
	GlobalState.begin_night(4)
	await snap("mobile")
	await aim(Vector3(2.4,0,2.27),"breaker")
	game.command("use")
	game.command("switch_light")
	game.command("back")
	await frames(31)
	await aim(Vector3(1.54,0,-2.15),"brick2",true)
	game.command("fire_down")
	await frames(25)
	check(not game._holding,"resolved brick must disarm held action before next target")
	game.command("fire_up")
	await frames(6)
	check(GlobalState.s.panel=="play","held clear must stop at wall behind loot")
	check("T07" in RuleNotebook.truth_ids and GlobalState.s.items.money>0,"dark brick loot")
	check(game.fragments._pool.size()==25,"25 mobile fragments")
	await frames(4)
	GlobalState.lose("09","door")
	GlobalState.advance(2.6)
	await snap("receipt")
	game.command("retry")
	check(GlobalState.s.night==1 and "T07" in RuleNotebook.truth_ids,"new lease")
	game._settings("mobile",false)
	GlobalState.s.friends=["bed","mirror","tv"]
	GlobalState.begin_night(7)
	await frames()
	game.command("use")
	await frames(8)
	check(game.arena!=null and GlobalState.s.phase==1,"arena armed")
	if game.arena:
		check(GlobalState.prompt("altar")=="","off-phase ritual prompt hidden")
		check(not game.player.may_assist("boss_body","boss_ally"),"aim assistance may not change a direct body hit")
		check(not game.player.may_assist("wall","boss_ally"),"aim assistance may not snap onto allies")
		check(game.player.may_assist("wall","boss_meter"),"nearby legal target can be selected")
		await snap("boss")
		game._boss_event("lose",null)
		GlobalState.advance(2.6)
		await frames()
		game.command("retry")
		await frames()
		check(game.arena!=null and GlobalState.s.boss.get("deposit")==300,"arena retry")
		game._boss_event("win",null)
		check(GlobalState.s.panel=="escape","contract shatter and retreat")
		await frames(5)
		GlobalState.advance(3.2)
		check(GlobalState.s.panel=="finale" and GlobalState.s.end_no==1,"family scene before payout")
		GlobalState.advance(GlobalState.s.end_duration+.01)
		check(GlobalState.s.panel=="win","cash payout")
		GlobalState.advance(3.2)
		await snap("win")
	game.command("home")
	await frames()
	check(GlobalState.s.panel=="menu" and not game.arena,"back home")
	# Fixed-step headless playback can advance the entire payout inside one mixer buffer.
	# Tear down the real scene first and let the audio driver retire its pending voice.
	check(not AudioManager.speech.playing and AudioManager.speech.stream==null,"voice released on home")
	game.queue_free()
	await get_tree().process_frame
	var barrier:=Time.get_ticks_usec()+maxi(90000,roundi(4.e6*AudioServer.get_time_to_next_mix()))
	while Time.get_ticks_usec()<barrier:
		OS.delay_usec(1500)
		await get_tree().process_frame
	print("WATCH INTEGRATION errors=",errors)
	get_tree().quit(1 if errors else 0)
