extends "res://tests/inputs.gd"
## Drive the shipping MainMenu, controllers and mixer in real time.
## Seed and observation positions are fixtures. One use key starts the first visit.
const Recorder:=preload("res://tests/audio/mix_tap.gd")
const Teardown:=preload("res://tests/scene_teardown.gd")
var rec:=Recorder.new()
var case_id:String
var _ready_to_record:=false
var _old_buses:Array[String]=[]
var _events:Dictionary={}
var _played:Dictionary={}
var _seed:=404
var _dt_ms:=PackedFloat32Array()
var _max_active:=0
var _tick_usec:=0
var _output:=""
var _save_video:=false
var _capture_clock:=-1.
var _frame_number:=0
var _mouth_frames:=0
var _wrong_mouth:=0

func _process(_dt:float)->void:
	if not _ready_to_record:return
	var stamp:=Time.get_ticks_usec()
	if _tick_usec!=0:_dt_ms.append(float(stamp-_tick_usec)/1000.)
	_tick_usec=stamp
	_max_active=maxi(_max_active,AudioManager._active.size())
	if s.panel=="peek" and s.get("lips",0.)>.11:
		if s.door_actor:_mouth_frames+=1
		if s.door_actor and (s.door_actor=="tenant" or AudioManager.speech.scope!="door" or s.door_actor!=GlobalState.script_book.GUESTS[s.visitor.id]):_wrong_mouth+=1
	rec.drain()
	if _save_video and rec.seconds()>=_capture_clock:
		_capture_clock=rec.seconds()+1./25.
		_frame_number+=1
		var frame:=get_viewport().get_texture().get_image()
		rec.mark("image",{"n":_frame_number,"line":AudioManager.speech.key_id,"mouth":s.get("lips",0.),
			"actor":s.get("door_actor",""),"panel":s.panel})
		if frame.save_jpg(_output.path_join("screen_%05d.jpg"%_frame_number),.93)!=OK:
			_save_video=false
			check(false,"video frame")

func _tap(name:String)->void:
	if AudioServer.get_bus_index(name)>=0:return
	var i:=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(i,name)
	_old_buses.append(name)

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or not args[0].is_absolute_path() or DisplayServer.get_name()=="headless" or AudioServer.get_driver_name()=="Dummy":
		push_error("Expected a real display and audio device, then -- <absolute output folder> <case>")
		get_tree().quit(2)
		return
	case_id=args[1]
	_output=args[0]
	touch=args.has("touch")
	_save_video=args.has("video")
	RuleNotebook.save_path=""
	RuleNotebook.options.mobile=touch
	DeviceAdapter.select(touch)
	GlobalState.initialize()
	RuleNotebook.watched=false
	RuleNotebook.checkpoint={}
	GlobalState.director.rng.seed=_seed
	game=Main.instantiate()
	add_child(game)
	# Unattended runs must not change timing when another desktop app gets
	# focus. The dedicated focus case retains and exercises the real listener.
	if case_id!="focus" and get_window().focus_exited.is_connected(game._lost_focus):
		get_window().focus_exited.disconnect(game._lost_focus)
	# A unity-gain probe bus for the original unseparated mixer.
	if AudioServer.get_bus_index("404Door")<0:
		_tap("ProbeVoice")
		_tap("ProbeSpatial")
		AudioManager.speech.bus="ProbeVoice"
		for player:AudioStreamPlayer3D in AudioManager._sources:player.bus="ProbeSpatial"
	await frames(12)
	if case_id=="control":
		# Same schedule, listener, ducking and events. Remove only the door's
		# send to the output. Its post-effect tap is intentionally still live.
		var door_bus:=AudioServer.get_bus_index("404Door")
		if door_bus>=0:AudioServer.set_bus_mute(door_bus,true)
		else:AudioManager._effects.erase("knock")
	rec.start(args[0],["Master","ProbeVoice","ProbeSpatial","Room404Background","404Door","404Voice","404BehindDoor","404Phone","404Television","404Radio","404World","404Foley","404Music","404Tape","404Device"])
	_ready_to_record=true
	GlobalState.effect.connect(_effect)
	GlobalState.panel_changed.connect(_panel_note)
	AudioManager.speech.spoken.connect(_spoken)
	AudioManager.speakers.started.connect(_device)
	AudioManager.effect_started.connect(_foley)
	AudioManager.speech.completed.connect(_ended)
	rec.mark("initial",{"seed":_seed,"case":case_id,"options":s.options,"source_count":AudioManager._effects.size()})
	await run_case()
	await wait(.35)
	GlobalState.effect.disconnect(_effect)
	GlobalState.panel_changed.disconnect(_panel_note)
	AudioManager.speech.spoken.disconnect(_spoken)
	AudioManager.speakers.started.disconnect(_device)
	AudioManager.effect_started.disconnect(_foley)
	AudioManager.speech.completed.disconnect(_ended)
	_dt_ms.sort()
	if not _dt_ms.is_empty():
		rec.mark("profile",{"max_active":_max_active,"cache":AudioManager.speech.library.cache.size(),
			"cache_misses":AudioManager.speech.library.misses,"voice_peak_us":AudioManager.speech.library.worst_usec,
			"bus_total":AudioServer.bus_count,"nodes":AudioManager.get_child_count(),"msec_p95":_dt_ms[int(_dt_ms.size()*.95)],
			"msec_median":_dt_ms[int(_dt_ms.size()*.5)],"msec_worst":_dt_ms[-1],"output_latency":AudioServer.get_output_latency(),
			"memory":OS.get_static_memory_usage(),"peak_memory":OS.get_static_memory_peak_usage(),
			"mouth_frames":_mouth_frames,"wrong_mouth":_wrong_mouth})
		check(_wrong_mouth==0,"jaw misattribution")
	rec.mark("finish",{"errors":errors,"checks":count})
	_ready_to_record=false
	errors+=rec.stop()
	GlobalState.home()
	await Teardown.release(game)
	for bus:String in _old_buses:AudioServer.remove_bus(AudioServer.get_bus_index(bus))
	print("MIX PROOF ",case_id," errors=",errors," checks=",count," device=",AudioServer.get_driver_name())
	get_tree().quit(int(errors>0))

func wait(seconds:float)->void:
	await get_tree().create_timer(seconds,true,false,true).timeout

func _panel_note(panel:String)->void:
	rec.mark("panel",{"panel":panel,"night":s.night})

func _foley(id:String,scope:String,bus:String,player:Variant)->void:
	_played[id]=_played.get(id,0)+1
	rec.mark("impact",{"key":id,"scope":scope,"bus":bus,"path":player.stream.resource_path,
		"duration":player.stream.get_length(),"rate":player.pitch_scale,"db":player.volume_db,
		"position":str(player.global_position) if player is AudioStreamPlayer3D else "local"})

func _device(id:String,bus:String)->void:
	rec.mark("on_air",{"key":id,"bus":bus,"duration":GlobalState.script_book.duration(id),
		"actor":GlobalState.lines[id][0],"caption":s.broadcast if bus=="404Television" else s.station})

func _ended(id:String)->void:rec.mark("last_word",{"key":id})

func _spoken(key_id:String)->void:
	rec.mark("spoken",{"key":key_id,"actor":AudioManager.speech.actor,"scope":AudioManager.speech.scope,"route":AudioManager.speech.bus,"duration":AudioManager.speech.stream.get_length()})

func _effect(kind:String,value:Variant)->void:
	if kind in ["voice","sfx","program","interview","cancel_audio","hold_audio","depart","at","shot"]:
		var id:=str(value)
		_events[id]=_events.get(id,0)+1
		rec.mark(kind,{"id":id,"panel":s.panel,"night":s.night})
		if id.begins_with("knock"):
			var target:Vector3=AudioManager.MAP.door
			var listener:Camera3D=get_viewport().get_camera_3d()
			var info:Dictionary={"source":str(target),"camera":str(listener.global_position) if listener else "missing",
				"distance":listener.global_position.distance_to(target) if listener else -1.,"disable_3d":get_viewport().disable_3d,
				"visitor":s.visitor.get("id",0),"muted":AudioServer.is_bus_mute(0),"gain":AudioManager._gain,
				"paused":AudioManager._paused,"overlay":s.overlay}
			for player:Variant in AudioManager._active:
				var item:Dictionary=AudioManager._active[player]
				if item.key in ["knock","heavy"] or item.key.begins_with("knock_"):
					info.merge({"key":item.key,"db":player.volume_db,"length":player.stream.get_length(),"bus":player.bus})
			rec.mark("door_path",info)

func run_case()->void:
	match case_id:
		"first","control","paid","skip","legacy","handover":await first_night()
		"inspection":await inspection()
		_:check(false,"unknown case "+case_id)

func first_night()->void:
	rec.mark("sign")
	await click("start")
	check(s.panel=="intro","signed")
	if case_id=="handover":
		# No skip or artificial time step. Keep this take independent of the
		# early-exit and mute/control pair, including the first weather roll.
		var deadline:=Time.get_ticks_msec()+55000
		while s.panel=="intro" and Time.get_ticks_msec()<deadline:
			await get_tree().process_frame
		check(s.panel=="play" and s.night==1 and not s.visitor,"full handover before first chore")
		rec.mark("handover_complete")
	else:
		await wait(7.72 if case_id in ["first","control"] else .36)
		await click("back")
	check(s.panel=="play","enter room")
	await wait(1.35)
	await aim("thermos",STATIONS.thermos)
	rec.mark("E.pickup",{"wave":GlobalState.director.waves[0],"weather":s.weather})
	await use()
	check(s.visitor.get("id",0)==1 and s.hand=="thermos","thermos labor schedules rider")
	await wait(.035 if case_id=="skip" else 1.65)
	await aim("door",STATIONS.door)
	rec.mark("E.peek")
	await use()
	check(s.panel=="peek","visitor recognized")
	rec.mark("opening",{"text":s.visitor.opening})
	await wait(4.28)
	for i:int in 3:
		await click("ask_"+str(i))
		rec.mark("q"+str(i+1),{"q":s.visitor.questions[i],"answer":s.visitor.answer,"time":s.visit_time})
		await wait([5.48,4.93,5.21][i])
	var before:float=s.visit_time
	await click("ask_0")
	check(s.visit_time<before,"no bonus on reread")
	await wait(.22)
	await click("reject" if s.visitor.fake else "accept")
	rec.mark("sealed",{"caption":s.caption})
	await wait(5.2)
	check(s.panel=="play" and s.locked,"correctly resolved")

func inspection()->void:
	GlobalState.new_run()
	await wait(.65)
	for id:int in [2,3,7,6]:
		GlobalState.begin_night(4)
		var dark:bool=not PowerGridManager.circuits.light
		game.player.position=Vector3(-2.1,.02,-1.75)
		game.player.yaw=.07
		game.player.look(Vector2.ZERO,1.)
		s.curtain=true
		s.weather="雨夜"
		await wait(.7)
		rec.mark("far",{"id":id,"dark":dark,"tv":s.circuits.tv})
		GlobalState.knock({"id":id,"fake":false,"phone":id==3})
		await wait(1.98)
		if id==3:
			GlobalState.interact("phone")
			rec.mark("answered",{"caption":s.call_text})
			await wait(5.28)
			GlobalState.action("back")
		if id==6:
			GlobalState.open_door()
			await wait(.5)
			for i:int in 3:
				GlobalState.answer("ask_"+str(i))
				rec.mark("gesture",{"action":s.visitor.answer})
				await wait(3.18)
		GlobalState.home()
		await wait(.24)
	GlobalState.new_run()
	GlobalState.interact("tv")
	GlobalState.action("channel_2")
	rec.mark("drama")
	await wait(15.16)
