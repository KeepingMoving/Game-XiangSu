extends Node
## Real time. Never use --fixed-fps or --headless for this suite.
const Tap:=preload("res://tests/audio/mix_tap.gd")
const Mix:=preload("res://room404/audio/spatial_mix.gd")
var tap:=Tap.new()
var stage
var g
var recording:=false
var errors:=0
var checks:=0
var lines:Dictionary={}
var sounds:Array=[]
var first:=0
var durations:=PackedFloat32Array()
var clock:=0.
var count:=0

func _process(dt:float)->void:
	if not recording:return
	tap.drain()
	if first>0:durations.append(float(Time.get_ticks_usec()-first)*.001)
	first=Time.get_ticks_usec()
	clock+=dt
	count+=1
	if clock>1.:
		tap.mark("sample",{"mode":g.s.mode,"night":g.s.night,"fps":count/clock,"memory":Performance.get_monitor(Performance.MEMORY_STATIC),
			"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"voice":AudioManager.speech.key_id,"lip":AudioManager.speech.openness(),"voices":AudioManager.speech.library.cache.size()})
		clock=0.
		count=0

func check(ok:bool,context:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error(context)
		tap.mark("failed",{"reason":context})

func label(message:String)->void:
	tap.mark("cue",{"name":message})
	print("TAKE ",message," ",tap.seconds())

func wait_for(seconds:float)->void:
	await get_tree().create_timer(seconds).timeout

func spoken(key:String,route:String)->void:
	var entry:Dictionary=g.sheet.voices
	lines[key]=1
	tap.mark("line",{"id":key,"route":route,"actor":entry[key][0],"duration":entry[key][1]})

func _ready()->void:
	var argv:=OS.get_cmdline_user_args()
	if argv.size()<1 or DisplayServer.get_name()=="headless" or AudioServer.get_driver_name()=="Dummy":
		push_error("Live driver and an external capture path required")
		get_tree().quit(1)
		return
	RuleNotebook.save_path=""
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path=argv[0]+"/test_profile.json"
	add_child(stage)
	get_window().focus_exited.disconnect(stage._lost_focus)
	stage.set_process_input(false)
	g=stage.story
	stage._set_option("mobile",false)
	await wait_for(1.0)
	tap.start(argv[0],["Master",Mix.AUDIO,Mix.ROOM,Mix.WORLD,Mix.DOOR,Mix.INSIDE,Mix.BEHIND,Mix.VOICE,Mix.PHONE,Mix.TV,Mix.RADIO,Mix.TAPE,Mix.MECHANICAL,Mix.FOLEY])
	recording=true
	AudioManager.speech.spoken.connect(func(key:String)->void:spoken(key,AudioManager.speech.bus))
	AudioManager.speakers.started.connect(spoken)
	AudioManager.effect_started.connect(func(key:String,scope:String,route:String,_p:Node)->void:
		tap.mark("fx",{"id":key,"route":route,"owner":scope})
		sounds.append(key))
	if argv.has("library"):
		var part:int=argv.find("part")
		if part>=0 and (part+1>=argv.size() or argv[part+1] not in ["0","1","2","3"]):
			push_error("Use library part 0 through 3")
			get_tree().quit(1)
			return
		await library(int(argv[part+1]) if part>=0 else -1)
	elif argv.has("former"):
		await former()
	elif argv.has("supper"):
		await deadline()
	elif argv.has("receiver"):
		await receiver()
	elif argv.has("porch"):
		await visits()
	else:
		if not argv.has("skip"):
			label("menu")
			await wait_for(1.45)
			stage.command("start")
			label("prologue")
			await wait_for(65.8)
			check(g.s.mode=="room" and g.s.balance==240,"end of intro")
			for item:String in ["child","announce","price","week","received","worry","default","previous","coat","keys","echo"]:
				check(lines.has("cc_"+item),"speech in intro "+item)
		else:
			stage.command("start")
			await wait_for(.1)
			stage.command("skip")
			await wait_for(.5)
		await borrow()
		await equipment()
		await later()
	await wait_for(.6)
	label("complete")
	recording=false
	durations.sort()
	tap.mark("frames",{"n":durations.size(),"median":durations[durations.size()>>1],"p95":durations[floori(durations.size()*.95)],
		"p99":durations[floori(durations.size()*.99)],"max":durations[-1]})
	tap.mark("finish",{"errors":errors,"checks":checks})
	errors+=tap.stop()
	print("STORY AUDIO checks=",checks," errors=",errors," voices=",lines.size()," events=",sounds.size()," driver=",AudioServer.get_driver_name())
	await preload("res://tests/scene_teardown.gd").release(stage)
	get_tree().quit(1 if errors else 0)

func borrow()->void:
	label("first")
	g.interact("mop")
	for i:int in 3:
		g.use("stain",1.23)
		await wait_for(.34)
	await wait_for(3.4)
	check(g.s.event=="liu" and "knock_normal" in sounds,"first arrival")
	label("borrow")
	g.interact("door")
	await wait_for(g.s.listening+.3)
	check("cc_liu0" in lines and g.s.visit_time>5.,"decision time retained")
	g.choose("pick0")
	await wait_for(g.s.voice_left+.49)
	check("cc_askliu00" in lines and "cc_ansliu00" in lines,"two-sided interview")
	g.choose("next")
	await wait_for(.69)
	g.pause()
	await wait_for(.84)
	check(AudioManager.speech.stream_paused,"pause")
	g.pause()
	await wait_for(.8)
	g.close()
	await wait_for(.3)
	check(not AudioManager.speech.busy(),"end of interview")
	label("silence")
	g.tension(100)
	await wait_for(1.32)
	g.night(2)
	await wait_for(.25)
	label("porcelain")
	g.interact("cup")
	await wait_for(2.56)
	check(sounds.count("enamel_tap")==2 and sounds.count("pipe_return")==2,"listen for return")

func equipment()->void:
	label("drama")
	g.interact("tv")
	g.choose("ch2")
	await wait_for(g.s.voice_left+1.)
	check("cc_rich" in lines and "cc_milk" in lines,"drama")
	g.choose("ch1")
	await wait_for(.83)
	g.choose("toggle_tv")
	await wait_for(.35)
	check(not AudioManager.speakers.busy(),"television off")
	g.dismiss()
	label("public_address")
	g.interact("radio")
	g.choose("fm988")
	await wait_for(g.s.radio_left+.57)
	check(g.has("fm2") and "cc_notice22" in lines,"unmuted board")
	g.choose("fm875")
	await wait_for(g.s.voice_left+.78)
	g.dismiss()
	g.night(5)
	await wait_for(.5)
	label("phone")
	g.s.event="double"
	g.Door.arrive(g)
	await wait_for(1.2)
	g.interact("phone")
	g.choose("incoming")
	await wait_for(g.s.busy+.35)
	check(g.has("check_liu") and g.s.ringing==0. and "cc_wall4" in lines,"answer")
	g.choose("phone")
	g.choose("zero")
	await wait_for(.78)
	g.choose("dial03")
	await wait_for(g.s.busy+.43)
	check(g.has("nurse_call") and "cc_phone03" in lines,"transfer")
	g.dismiss()
	label("tape")
	g.night(6)
	g.mark("qing")
	g.proof("cassette","磁带","盒带")
	g.s.circuits.light=false
	await wait_for(.31)
	g.interact("radio")
	g.choose("fm404")
	await wait_for(14.56)
	check("cc_tape" in lines and g.has("tape"),"heard tape")
	g.dismiss()

# Let the dialogue system select the old echo, including the later answer
# that used to displace it. Only night six is sent to the live audio buses.
func former()->void:
	var prior:=preload("res://scripts/story/session.gd").new(g.base)
	for who:String in ["liu","zhang"]:
		prior.night(1 if who=="liu" else 5,{} if who=="liu" else prior.pack())
		prior.s.event=who
		prior.Door.arrive(prior)
		prior.s.turn=prior.dialogs[who].rounds.size()-1
		prior.Door.open(prior)
		prior.choose("pick2" if who=="liu" else "pick1")
	g.night(6,prior.pack())
	if g.s.locked:
		g.interact("door")
		g.choose("chain")
	check(not g.s.locked and g.s.circuits.light and g.s.circuits.altar,"loose chain and live altar")
	await wait_for(.8)
	label("former")
	g.s.event="lu"
	g.s.clock="02:33"
	g.s.tv_after=true
	g.Door.arrive(g)
	await wait_for(maxf(2.22,g.s.voice_left+.41))
	check("cc_askliu22" in lines,"return of the exact first-night question")
	g.s.turn=2
	g.Door.open(g)
	await wait_for(g.s.listening+.28)
	check("cc_crowd0" in lines and "cc_crowd1" in lines and "cc_crowd2" in lines,"three voices")
	var before:=sounds.count("door_chain")
	g.choose("pick0")
	await wait_for(1.08)
	check(sounds.count("door_chain")==before+1 and g.s.locked,"relocking the door")
	var switches:=sounds.count("grid_toggle")
	g.choose("next")
	check(sounds.count("grid_toggle")==switches+1,"one switch for the forced transfer")
	check(g.s.channel==4 and g.s.circuits.tv and g.s.circuits.altar and not g.s.circuits.light,"channel four takeover")
	await wait_for(g.s.listening+.28)
	g.choose("pick0")
	await wait_for(3.51)
	check("inner_knock" in sounds and g.has("silent"),"third knock")
	await wait_for(2.46)

func later()->void:
	await former()
	g.night(7)
	await wait_for(.45)
	label("table")
	g.interact("door")
	await wait_for(g.s.voice_left+.3)
	g.choose("surname")
	await wait_for(g.s.voice_left+.4)
	check("cc_court0" in lines and "cc_courtans0" in lines,"court")
	label("last")
	g.mark("sent")
	g.mark("testimony")
	g.Court.end(g,3)
	await wait_for(43.35)
	check(g.s.ep==3 and "cc_yes" in lines and "cc_together" in lines and "cc_dumplings" in lines,"all accounted for")

func library(part:int)->void:
	# An OS escape or a scheduled visit must not pause the unattended cast
	# pass. The scene, live drivers, voice player and all buses keep running.
	# Real actions and pauses are exercised in the separate story recording.
	stage.set_physics_process(false)
	g.start(false)
	await wait_for(.8)
	var index:=0
	var keys:Array=g.sheet.voices.keys()
	keys.sort()
	if part>=0:
		var span:=ceili(keys.size()/4.)
		keys=keys.slice(part*span,(part+1)*span)
	tap.mark("cast",{"part":part,"expected":keys.size()})
	for key:String in keys:
		if index%20==0:label("batch"+str(index))
		index+=1
		var actor:String=g.sheet.voices[key][0]
		var route:String=Mix.VOICE
		if key.begins_with("cc_phone") or key.begins_with("cc_ext") or key.begins_with("cc_wall"):route=Mix.PHONE
		elif actor in ["station","committee"]:route=Mix.RADIO
		elif key=="cc_tape":route=Mix.TAPE
		elif actor in ["dramaf","rich"]:route=Mix.TV
		elif actor in ["liu","elder","rider","nurse","former"]:route=Mix.BEHIND
		AudioManager.speech.sequence("probe",[[key,route]],85)
		await wait_for(g.sheet.voices[key][1]+.20)
		check(not g.s.paused and key in lines and not AudioManager.speech.playing,key)

func deadline()->void:
	# Two outcomes from the identical post-visit snapshot. Nothing in the
	# timed commercial is advanced manually or restarted by a page.
	label("bottles")
	g.night(2)
	g.advance(22.)
	check(g.s.event=="chen","a quiet second night still receives a knock")
	g.interact("door")
	for answer:String in ["pick1","pick1","pick2"]:
		await wait_for(g.s.listening+.15)
		g.choose(answer)
		await wait_for(g.s.voice_left+.21)
		g.choose("next")
	var saved:=preload("res://scripts/story/lease_file.gd").new()
	saved.snapshot(g)
	for skip:bool in [true,false]:
		if not skip:saved.resume(g)
		check(g.s.event_index==1 and not g.s.stock.packet,"no automatic supplies")
		g.advance(22.)
		label("skipping" if skip else "hungry")
		check(g.s.event=="drama" and g.s.ad_left==30.,"full real deadline")
		if skip:
			await wait_for(4.72)
			label("denied")
			g.choose("skip_ad")
		else:
			g.choose("turn")
			await wait_for(29.)
			check(g.s.event=="drama" and g.s.ad_left>0.,"still running before expiry")
			await wait_for(1.71)
			label("expired")
		await wait_for(5.4)
		check(g.s.mode=="receipt" and g.receipt.title==(g.Supper.SKIP if skip else g.Supper.LATE),"distinct receipt")
		check(not g.has("fed_tv") and not g.s.ad_on_air,"no accidental delivery")
	check("cc_denied" in lines and "cc_starved" in lines and "cc_empty4" in lines,"heard both threats")

func visits()->void:
	# Play one trade and the next visit by someone who should remember it.
	# Time between nights is compressed, but every utterance plays in real time.
	g.night(2)
	g.interact("cabinet")
	g.choose("take_driver")
	await wait_for(.62)
	check(g.exploring() and g.s.items.driver==1,"borrow before facing Chen")
	label("elder")
	g.advance(22.)
	await wait_for(1.35)
	g.interact("door")
	for id:String in ["pick1","pick0","pick0"]:
		check(g.s.event=="chen" and g.option(id)>=0,"Chen's choice "+id)
		await wait_for(g.s.listening+.41)
		g.choose(id)
		await wait_for(g.s.voice_left+.43)
		g.choose("next")
	check(g.s.stock.packet and "loan" in g.s.proof,"a receipt and a real parcel")
	await wait_for(.65)
	label("receipt")
	g.night(4,g.pack())
	g.s.event_index=2
	await wait_for(.56)
	label("stranger")
	g.advance(22.)
	await wait_for(1.31)
	g.interact("door")
	check(g.s.event=="copy" and g.option("pick1")>=0,"question unlocked by the real loan")
	await wait_for(g.s.listening+.41)
	g.choose("pick1")
	await wait_for(g.s.voice_left+.41)
	g.choose("next")
	check(g.has("caught") and g.s.duration>4.5,"the missing detail changes the second round")
	await wait_for(g.s.listening+.42)
	g.choose("pick1")
	await wait_for(2.)
	check("enamel_tap" in sounds and "pipe_return" in sounds,"the caller falls quiet for the pipe")
	g.close()
	label("echo")

func receiver()->void:
	# Both sides of the same line, from inside the fifth-night encounter.
	g.night(5)
	g.s.event_index=1
	g.s.event="double"
	label("double")
	g.Door.arrive(g)
	await wait_for(1.75)
	g.interact("door")
	check(g.s.event=="double" and g.s.ringing==0. and g.option("pick2")>=0,"knock and ring")
	await wait_for(g.s.listening+.36)
	g.choose("pick2")
	await wait_for(g.s.voice_left+.53)
	check(g.has("leaked") and g.s.title=="听筒里的小刘","a voice travels the other way")
	check("cc_net" in lines and "cc_office" in lines and "cc_ansdouble02" in lines,"both sides of the line")
	label("on_hook")
