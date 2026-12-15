extends Node
## Offline gate for the official story. Use --write-movie, no dummy driver.
## Records gameplay's actual viewport, shader, audio buses and subtitle text.
## Only transport controls are hidden. No edits to the player's save files.
const FPS:=30
var stage
var g
var which:int
var length:float
var start_frame:int
var last_index:=-2
var run_seconds:=0.
var cues:Array[String]=[]

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or Engine.get_write_movie_path().is_empty() or not args or not args[0].is_valid_int():
		push_error("Render a movie with a display and an opening/ending number")
		get_tree().quit(1)
		return
	which=int(args[0])
	if which<0 or which>6 or Engine.physics_ticks_per_second!=60:
		get_tree().quit(1)
		return
	RuleNotebook.save_path=""
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path="user://editorial_"+str(Time.get_ticks_usec())+".json"
	add_child(stage)
	get_window().focus_exited.disconnect(stage._lost_focus)
	stage.set_process_input(false)
	stage._set_option("mobile",false)
	stage._set_option("low",false)
	stage._set_option("music",.6)
	stage._set_option("voice",.92)
	stage._set_option("sound",.82)
	stage.ui.projection=true
	stage.ui.inspect=true
	g=stage.story
	g.history.cases=[1,2,3,4,5,6]
	g.history.awards=[3]
	start_frame=Engine.get_process_frames()
	AudioManager.speech.spoken.connect(_line)
	g.replay(which)
	length=g.Intro.END if which==0 else g.s.end_duration+(30. if which==3 else 0.)
	if args.size()>1:length=minf(length,float(args[1]))
	stage._draw_frame(0.)
	print("TAKE ",which," / ",length," / ",get_window().size," / ",AudioServer.get_mix_rate()," / frame ",start_frame)

func _line(key:String)->void:
	cues.append(key)
	print("DUB ",key," ",run_seconds," ",g.s.age)

func _process(dt:float)->void:
	if not g:return
	var frame:=Engine.get_process_frames()-start_frame
	run_seconds=float(frame)/FPS
	# Godot interpolates idle deltas during the first frames. The lease
	# advances on physics ticks. Check its accumulated time against the reel.
	var felt:float=g.s.age
	if which>0 and g.s.ep>0:felt+=g.FILM_SECONDS[3]+(g.s.ep-1)*10.
	# Replaying the intro returns to the album on its last physics tick.
	# Hold only the final black frame so the menu never enters the output.
	if which==0 and frame>=roundi(length*FPS)-1:
		stage.set_physics_process(false)
	if which==0 and frame<roundi(length*FPS) and g.s.mode!="intro":
		push_error("The album replaced a frame of the opening")
		get_tree().quit(1)
		return
	if g.s.paused or stage._is_portrait or (run_seconds<length-.1 and absf(felt-run_seconds)>.061):
		push_error("Non-deterministic rendering clock at "+str([frame,dt,g.s.age,g.s.paused,stage._is_portrait]))
		get_tree().quit(1)
		return
	if last_index!=stage.cinema.reel_id:
		last_index=stage.cinema.reel_id
		print("CUT ",frame," / ",last_index)
	if run_seconds>=length:
		var issues:=stage.ui.bounds_errors.size() as int
		set_process(false)
		print("NEGATIVE frames=",frame," voices=",cues.size()," errors=",issues)
		if issues:print(stage.ui.bounds_errors)
		await preload("res://tests/scene_teardown.gd").release(stage)
		get_tree().quit(int(issues>0))
