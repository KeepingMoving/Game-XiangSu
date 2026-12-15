extends "res://tests/inputs.gd"
## Deterministic actor setup. After the knock, all interactions use the game GUI.
## Real-time WASAPI for signal checks, or Movie Maker for an in-engine preview.
const Tap:=preload("res://tests/audio/mix_tap.gd")
const Teardown:=preload("res://tests/scene_teardown.gd")
var rec:=Tap.new()
var active:=false
var cues:Array[String]=[]
var capture_count:=0
var _tracked:=""

func _process(_dt:float)->void:
	if not active:return
	rec.drain()
	if s.ending_id:
		var label:="cut" if s.taboo_elapsed>=.4 else "ink"
		if s.panel=="ending":
			label="black"
			if s.elapsed>=.35:label="signal"
			if s.elapsed>=.6:label="copy"
			if s.elapsed>=.9:label="seal"
			if s.elapsed>=1.08:label="ready"
		if _tracked!=label:
			_tracked=label
			rec.mark(label,{"time":s.clock,"left":s.visit_time,"guard":s.vigilance,"frame":Engine.get_process_frames()})

func _cue(key:String,scope:String,bus:String,_player:Node)->void:
	if not active:return
	cues.append(key)
	rec.mark("cue",{"key":key,"bus":bus,"scope":scope,"frame":Engine.get_process_frames()})

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path() or DisplayServer.get_name()=="headless":
		push_error("Record with a display and an absolute output directory")
		get_tree().quit(2)
		return
	RuleNotebook.save_path=""
	RuleNotebook.roll.reset({})
	RuleNotebook.case_ids.clear()
	RuleNotebook.case_achievements.clear()
	RuleNotebook.options.mobile=false
	RuleNotebook.options.quick=false
	DeviceAdapter.select(false)
	GlobalState.initialize()
	GlobalState.director.rng.seed=404
	game=Main.instantiate()
	add_child(game)
	get_window().focus_exited.disconnect(game._lost_focus)
	GlobalState.new_run()
	GlobalState.begin_night(4)
	GlobalState.director.waves.clear()
	if not PowerGridManager.circuits.tv:
		if PowerGridManager.circuits.altar:PowerGridManager.toggle("altar")
		PowerGridManager.toggle("tv")
	GlobalState.director.elapsed=1740.
	# Set the starting position before the first frame of the recording.
	game.player.position=STATIONS.door+Vector3.UP*.018
	game.player.yaw=PI
	game.player.look(Vector2.ZERO,1.)
	await frames(32)
	await RenderingServer.frame_post_draw
	await aim("door",STATIONS.door)
	rec.start(args[0],["Master","404Foley","404Device","404Voice","404BehindDoor","404Music","404Door"])
	active=true
	AudioManager.effect_started.connect(_cue)
	AudioManager.speech.spoken.connect(func(key:String)->void:rec.mark("dialogue",{"id":key}))
	GlobalState.effect.connect(_effect)
	GlobalState.knock({"id":2,"fake":true,"variant":0})
	await frames(74)
	await use()
	check(s.panel=="peek","The door did not open")
	if errors==0:
		await frames(279)
		await click("ask_2")
		await frames(244)
		await click("respond")
		# Trace over two neutral alternatives before committing to the last row.
		for n:int in [0,1,2]:
			var mouse:=InputEventMouseMotion.new()
			mouse.position=get_viewport().get_final_transform()*point("response_"+str(n))
			mouse.global_position=mouse.position
			Input.parse_input_event(mouse)
			if n!=2:await frames(57)
		while s.panel=="peek" and s.visit_time>2.15:await frames(1)
		await click("response_2")
		await frames(295)
		check(s.panel=="ending" and s.ending_id=="ending_taboo_504","No direct file")
		check(capture_count==1,"Duplicate capture")
		for id:String in ["signal_drop","breach_crack","forfeit_stamp"]:
			check(cues.count(id)==1,"Wrong count for "+id)
	active=false
	rec.mark("finish",{"errors":errors,"captures":capture_count})
	errors+=rec.stop()
	await Teardown.release(game)
	print("CCTV REEL • checks=",count," failures=",errors," driver=",AudioServer.get_driver_name())
	get_tree().quit(int(errors>0))

func _effect(kind:String,_payload:Variant)->void:
	if kind=="freeze_frame":
		capture_count+=1
		rec.mark("decision",{"left":s.visit_time,"frame":Engine.get_process_frames()})
