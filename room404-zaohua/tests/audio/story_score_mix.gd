extends "res://tests/story_stage.gd"
## Run with WASAPI and -- <empty external folder>. Captures actual bus PCM.
const Tap:=preload("res://tests/audio/mix_tap.gd")
const Mix:=preload("res://room404/audio/spatial_mix.gd")
var tap:=Tap.new()
var overlap:=0.
var longest:=0.
var tv_lines:Array[String]=[]
const CUTS:=[6.,16.,37.26,48.,58.]
var next_cut:=0
var clock_marks:Dictionary={}
var recording:=false

func _process(dt:float)->void:
	tap.drain()
	var live:=players()
	overlap=overlap+dt if live.size()>1 else 0.
	longest=maxf(overlap,longest)
	if live.size()>2:check(false,"more than two simultaneous music streams")
	if recording and game and game.s.mode=="film" and game.s.age>=4.:
		var slug:String="epilogue"+str(game.s.ep) if game.s.ep else "film"+str(game.s.end_no)
		if not clock_marks.has(slug):
			clock_marks[slug]=true
			var position:float=live[0].get_playback_position() if live.size()==1 else -1.
			tap.mark("reel_clock",{"name":slug,"age":game.s.age,"at":position})
			check(absf(position-game.s.age)<.23,"score out of sync in "+slug)
	if recording and game and game.s.mode=="intro" and next_cut<CUTS.size() and game.s.age>=CUTS[next_cut]:
		var pos:float=live[0].get_playback_position() if live.size()==1 else -1.
		tap.mark("cut",{"anchor":CUTS[next_cut],"age":game.s.age,"at":pos})
		check(absf(pos-game.s.age)<.23,"lost picture sync at "+str(CUTS[next_cut]))
		next_cut+=1

func check(ok:bool,why:String)->void:
	super(ok,why)
	if not ok:tap.mark("failed",{"reason":why})

func players()->Array:
	var live:=[]
	for p:Node in AudioManager.get_children():
		if p is AudioStreamPlayer and p.bus==Mix.MUSIC and p.playing:live.append(p)
	return live

func segment(label:String,seconds:float,expect_music:bool=true)->void:
	tap.mark("cue",{"name":label})
	await get_tree().create_timer(seconds).timeout
	var live:=players()
	check(live.size()==(1 if expect_music else 0),"wrong active voice count in "+label)
	tap.mark("state",{"name":label,"track":AudioManager._track,"voices":live.size(),
		"at":live[0].get_playback_position() if live else -1.,"age":game.s.age})

func splice()->void:
	# Seek just before the last granule. The decoder itself must wrap.
	var live:=players()
	if live.size()!=1:return
	var player:AudioStreamPlayer=live.front()
	var track:String=AudioManager._track
	check(player.stream.loop,"not set to loop "+track)
	player.seek(player.stream.get_length()-.44)
	tap.mark("splice",{"name":track})
	await get_tree().create_timer(1.04).timeout
	check(player.playing and absf(player.get_playback_position()-.6)<.18,"loop did not wrap "+track)

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless" or AudioServer.get_driver_name()=="Dummy":
		push_error("Live audio driver, display and external capture folder required")
		get_tree().quit(1)
		return
	RuleNotebook.save_path=""
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path=args[0]+"/score_test.json"
	add_child(stage)
	stage.set_process_input(false)
	if get_window().focus_exited.is_connected(stage._lost_focus):
		get_window().focus_exited.disconnect(stage._lost_focus)
	stage._set_option("mobile",false)
	game=stage.story
	RuleNotebook.options.merge({"music":.6,"sound":.82,"voice":.92},true)
	await get_tree().create_timer(.6).timeout
	if args.has("drift"):
		await drift()
		await preload("res://tests/scene_teardown.gd").release(stage)
		print("SCORE CLOCK checks=",count," errors=",errors)
		get_tree().quit(1 if errors else 0)
		return
	tap.start(args[0],["Master",Mix.MUSIC,Mix.VOICE,Mix.TV,Mix.BEHIND,Mix.DOOR])
	recording=true
	AudioManager.speakers.started.connect(func(line_id:String,bus:String)->void:
		if bus==Mix.TV:
			tv_lines.append(line_id)
			tap.mark("television",{"id":line_id}))
	game.start(false)
	await segment("night1",3.)
	if not errors:
		await interactions()
		await screening()
	check(longest>0. and longest<1.1,"missing or unbounded crossfade")
	tap.mark("finish",{"errors":errors,"checks":count,"max_overlap":longest})
	recording=false
	errors+=tap.stop()
	await preload("res://tests/scene_teardown.gd").release(stage)
	check(players().is_empty(),"music survived the stage")
	print("SCORE MIX checks=",count," errors=",errors," driver=",AudioServer.get_driver_name())
	get_tree().quit(1 if errors else 0)

func drift()->void:
	# Reproduce a renderer stall during the silent leader without stalling
	# WASAPI or relying on whether shaders are already cached on this PC.
	game.replay(0)
	await get_tree().create_timer(.65).timeout
	var deck:AudioStreamPlayer=players().front()
	deck.seek(game.s.age+1.27)
	await get_tree().create_timer(1.35).timeout
	check(absf(deck.get_playback_position()-game.s.age)<.15,"decoder ran ahead during initialization")
	deck.seek(game.s.age)
	game.advance(1.21)
	await get_tree().create_timer(1.35).timeout
	check(absf(deck.get_playback_position()-game.s.age)<.15,"movie seek left the score behind")
	deck.seek(game.s.age+.105)
	await get_tree().create_timer(.65).timeout
	check(deck.get_playback_position()-game.s.age>.06,"small mixer jitter caused a new seek")
	# A live mixer can finish the file early while the video thread stalls.
	game.skip()
	game.history.cases=[1]
	game.replay(1)
	await get_tree().create_timer(.91).timeout
	deck=players().front()
	check(AudioManager._track=="handover","natural stop test must be in a held finale")
	var end_at:=deck.stream.get_length()
	game.advance(end_at-3.9-game.s.age)
	await get_tree().create_timer(.64).timeout
	deck.stop()
	await get_tree().create_timer(1.6).timeout
	check(deck.playing and absf(deck.get_playback_position()-game.s.age)<.15,"cold end after a stalled frame")
	await get_tree().create_timer(2.24).timeout
	check(game.s.mode=="film" and game.s.age>end_at and not deck.playing,"a natural tail must not restart")

func interactions()->void:
	var g=game
	var current:AudioStreamPlayer=players().front()
	var pos:=current.get_playback_position()
	g.interact("table");g.choose("diary")
	await segment("diary",1.55)
	check(current.get_playback_position()>pos+.8,"diary rewound the theme")
	g.dismiss()
	g.pause()
	await segment("pause",1.,false)
	check(current.stream_paused and absf(current.get_playback_position()-pos-1.55)<.21,"pause advances score")
	g.pause()
	stage._set_option("music",0.)
	await segment("slider",1.)
	stage._set_option("music",.6)
	await segment("resumed",2.4)
	check(current.get_playback_position()>pos+4.6,"slider or pause restarted the music")
	await splice()
	g.done("floor")
	g.advance(3.)
	await segment("arrival",2.4)
	await splice()
	g.tension(55)
	await segment("pressure",1.,false)
	g.tension(-55)
	await segment("recovery",2.4)
	g.night(1)
	g.s.hiding=true
	await segment("closet",1.,false)
	g.s.hiding=false
	await segment("outside",2.3)
	g.s.tape_left=5.
	await segment("cassette",1.,false)
	g.s.tape_left=0.
	await segment("unspool",2.3)
	for n:int in range(2,8):
		g.night(n)
		await segment("night"+str(n),3.8)
		await splice()
		if n==2:
			check(preload("res://tests/story_parcel.gd").earn(g),"the meal was earned")
			g.done("bin")
			g.done("radio")
			g.advance(3.)
			check(g.s.event=="drama","second night did not enter the ad")
			await segment("opera",4.8)
			check(not tv_lines.is_empty() and tv_lines[0]=="cc_empty1","missing opening hunger call")
			if g.s.page=="tv":g.choose("turn")
			await segment("hunger",g.s.hunger_wait+6.5)
			check("cc_empty2" in tv_lines,"no second call in the room")
			await splice()
			await supper()
		if n==3:
			g.s.cover=false
			g.s.circuits.altar=true
			g.take("incense",3)
			g.use("altar",.6)
			await segment("incense",5.)
			await splice()
		if n==5:
			g.s.event="double"
			g.Door.arrive(g)
			await segment("knock",2.4)
			g.interact("door")
			await segment("interview",3.)
		if n==6:
			g.s.event="lu"
			g.Door.arrive(g)
			await segment("inner",2.9)
	g.Court.begin(g)
	await segment("debt",8.)
	await splice()
	g.Court.split(g,"tear")
	await segment("audit",4.2)
	await splice()
	g.mode("roll")
	g.Court.roll(g)
	await segment("roll",4.2)
	await splice()
	g.fail("带水试电","违约","退租。",true)
	await segment("breach",1.9,false)

func supper()->void:
	# Keep each pickup, kettle and bowl impact separate in the recording.
	# The same ray positions and keyboard events drive story_walk.tscn.
	for target:String in ["packet","thermos"]:
		await aim_at(target)
		stage.command("use")
		await wait_frames(2)
		await get_tree().create_timer(.47).timeout
	await aim_at("table")
	stage.command("fire_down")
	await get_tree().create_timer(1.12).timeout
	stage.command("fire_up")
	check(game.s.hand=="hot","failed to make a hot bowl")
	await get_tree().create_timer(.65).timeout
	await aim_at("tv")
	stage.command("use")
	await wait_frames(2)
	check(game.has("fed_tv"),"did not feed the actor")
	await segment("fed",11.)
	check("cc_warm" in tv_lines and "cc_fringe" in tv_lines,"missing reply after handover")

func screening()->void:
	var g=game
	g.home()
	await segment("menu",2.)
	g.replay(0)
	await segment("prologue",64.8)
	g.skip()
	await segment("skip",2.)
	for n:int in range(1,7):
		g.home()
		g.history.cases.append(n)
		g.replay(n)
		await segment("film"+str(n),[15.,16.,15.,14.,15.,14.][n-1]-.35)
		if n==3:
			g.s.full=true
			for i:int in range(1,4):
				# Let the same automatic transition used in play advance each reel.
				await get_tree().create_timer(maxf(.03,g.s.end_duration-g.s.age+.055)).timeout
				check(g.s.ep==i,"automatic cut to epilogue "+str(i))
				await segment("epilogue"+str(i),9.58)
	await segment("hold",2.45,false)
	g.back_to_album()
	await segment("album",2.)
	stage.set_process(false)
	var original:Dictionary=g.s.duplicate(true)
	original.story=false
	original.panel="menu"
	AudioManager._score(original,.6)
	await get_tree().create_timer(.33).timeout
	check(players().size()==1 and AudioManager._beds.night.playing,"original lease owns music")
	AudioManager._score(g.s,.6)
	await get_tree().create_timer(.38).timeout
	check(players().size()==1 and not AudioManager._beds.night.playing,"story lease owns music again")
	stage.set_process(true)
