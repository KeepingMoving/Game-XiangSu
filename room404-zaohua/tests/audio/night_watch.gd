extends "res://tests/story_stage.gd"
## Simultaneous post-filter, post-trim and final stereo output, on a live driver.
const Mix:=preload("res://room404/audio/spatial_mix.gd")
var tap:=preload("res://tests/audio/mix_tap.gd").new()

func _process(_dt:float)->void:
	tap.drain()

func effect(key:String,_scope:String,bus:String,_player:Node)->void:
	tap.mark("fx",{"key":key,"bus":bus})
	sounds.append(key)

func listen(seconds:float)->void:
	await get_tree().create_timer(seconds).timeout

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if not args or AudioServer.get_driver_name()=="Dummy" or DisplayServer.get_name()=="headless":
		push_error("Expected a real output driver, display and external folder")
		get_tree().quit(1)
		return
	RuleNotebook.save_path=""
	stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	stage.ledger.path=args[0]+"/overnight.json"
	add_child(stage)
	stage.set_process_input(false)
	get_window().focus_exited.disconnect(stage._lost_focus)
	game=stage.story
	RuleNotebook.options.merge({"sound":1.,"voice":1.,"music":1.},true)
	await listen(.85)
	game.night(1)
	await listen(1.4)
	tap.start(args[0],["Master",Mix.DOOR,Mix.MUSIC,Mix.INSIDE,Mix.FOLEY,Mix.WORLD,Mix.BEHIND],[Mix.DOOR,Mix.MUSIC])
	AudioManager.effect_started.connect(effect)
	tap.mark("room")
	await listen(2.)
	game.advance(22.)
	check(game.s.event=="liu","scheduled first knock")
	await listen(1.86)
	game.interact("door")
	tap.mark("voice")
	await listen(maxf(2.9,game.s.listening+.06))
	game.close()
	game.interact("bed")
	tap.mark("bed")
	game.choose("sleep")
	await listen(4.4)
	check(game.s.mode=="receipt" and stage.freeze and game.s.night==1,"real night one stayed put")
	check("morning_alarm" not in sounds and "door_chain" in sounds and "furniture_split" in sounds,"wrong bedside sound")
	tap.mark("restart")
	stage.command("retry")
	await listen(2.1)
	check(game.exploring() and game.s.night==1,"real retry")
	for id:String in ["copy","guard"]:
		game.night(4 if id=="copy" else 5)
		game.s.event_index=2
		await listen(1.45)
		tap.mark(id)
		game.advance(22.)
		check(game.s.event==id,"missed "+id)
		await listen(2.25)
	tap.mark("end",{"errors":errors})
	AudioManager.effect_started.disconnect(effect)
	errors+=tap.stop()
	await preload("res://tests/scene_teardown.gd").release(stage)
	print("NIGHT WATCH ",count," failures=",errors," audio=",AudioServer.get_driver_name())
	get_tree().quit(1 if errors else 0)
