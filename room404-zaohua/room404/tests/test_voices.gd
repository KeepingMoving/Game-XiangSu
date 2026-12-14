extends SceneTree
## Exercise actual game-to-sound dispatch and the PCM driving the poses.
const MAIN := preload("res://room404/main.tscn")
const Dialogue := preload("res://room404/rules/dialogue.gd")
var stage: Variant
var failures := 0
var heard: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error("404 speech " + reason)

func _frames(number: int) -> void:
	for i in number:
		await physics_frame

func _use(tag: String) -> void:
	stage.focus.use = tag
	stage._interact()

func _enter(night: int, id: int) -> void:
	stage.game._enter(night,[id],{})
	stage._sync()

func _run() -> void:
	stage = MAIN.instantiate()
	stage.save_path = ""
	root.add_child(stage)
	await _frames(3)
	if not stage.sound.has_method("say"):
		push_error("missing character channel")
		quit(1)
		return
	var channel: Variant = stage.sound.speech
	channel.spoken.connect(func(key: String): heard.append(key))
	_check(is_equal_approx(stage.options.voice,.85),"voice default")
	stage._action("replay")
	var spoken_count := 0
	for shot in stage.tour.SHOTS:
		var previous_end := -.5
		for cue in shot[3]:
			if cue.size()!=2:
				continue
			var clip: AudioStreamWAV = channel.library.fetch(cue[1]).sample
			_check(cue[0]-previous_end>=.20,"overlapping words "+cue[1])
			previous_end = cue[0]+clip.get_length()
			_check(previous_end+.24<=shot[1],"line cut at shot change "+cue[1])
			spoken_count += 1
	_check(spoken_count==8,"intro count")
	for i in 400:
		if not stage.tour:
			break
		stage.tour.advance(.10)
	_check(heard==["rent","offer","promise","vip","green","flyers","report","realize"],"intro " + str(heard))
	_check(channel.actor.is_empty(),"residual voice on menu")
	stage._action("start")
	stage.tour.advance(.55)
	stage._focus_lost()
	_check(channel.stream_paused,"focus pause")
	stage.tour.finish()
	_check(channel.actor.is_empty() and not channel.stream_paused,"skip")
	await _frames(45)
	_check(heard.back()=="welcome","first night")
	_enter(2,8)
	stage.focus.fire = "bed"
	stage._fire()
	await _frames(26)
	_check(heard.back()=="debt" and stage.game.feedback.contains(Dialogue.words("debt")),"bed bill")
	for entry in [[3,"tv","shy",1],[5,"mirror","noodles",1],[6,"bed","gift",1],
			[7,"ceiling","nuts",2],[4,"altar","restored",3]]:
		_enter(2,entry[0])
		for i in entry[3]:
			_use(entry[1])
		await _frames(25)
		_check(heard.back()==entry[2],"interaction " + str(entry))
		_check(stage.game.feedback.contains(Dialogue.words(entry[2])),"spoken subtitle " + str(entry))
		var count := heard.size()
		_use(entry[1])
		await _frames(25)
		_check(heard.size()==count,"duplicate response " + str(entry))
	for id in [2,12]:
		_enter(3,id)
		_use("green")
		_check(heard.back()==("rounds" if id==2 else "bargain"),"visitor")
		_use("green")
		_check(channel.actor.is_empty(),"peek exit")
	_use("breaker")
	_use("wardrobe")
	_check(stage.game.panel=="hiding" and channel.actor.is_empty(),"wardrobe")
	stage.game.friends = {"bed":true,"mirror_me":true,"tv_ghost":true}
	stage.game._enter(7,[],{})
	stage._sync()
	_use("green")
	await _frames(38)
	_check(heard.back()=="bill","audit")
	_use("breaker")
	await _frames(47)
	_check(heard.back()=="hide_it","blackout")
	for i in 3:
		_use("altar")
	await _frames(33)
	_check(heard.back()=="now","contract")
	for i in 12:
		stage.game.shoot("contract")
	stage._sync()
	await _frames(120)
	_check(heard.back()=="relief","winning")
	_enter(1,1)
	stage.game.shoot("stool")
	stage._sync()
	await _frames(84)
	_check(heard.back()=="deposit","receipt")
	var all := {}
	for key in heard:
		all[key] = true
	_check(all.size()==22 and all.size()==Dialogue.TABLE.data.size() and channel.library.files.size()==all.size()+JSON.parse_string(FileAccess.get_file_as_string("res://data/recordings.json")).size(),"missing voice")
	for key in all:
		stage.sound.say(key)
		_check(channel.actor==Dialogue.actor(key) and channel.stream is AudioStreamWAV,key)
		_check(channel.stream.get_length()>.7 and channel.stream.mix_rate==32000,"line format "+key)
		var curve := Array(channel.levels)
		_check(curve.size()>10 and curve.max()>.35 and curve.min()<.05,"envelope " + key)
		# Let the audio thread consume each replacement before the next audition.
		await _frames(4)
	stage._setting("voice",0.)
	_check(channel.actor.is_empty() and stage.options.sound==.84,"mute")
	stage.sound.say("vip")
	_check(channel.actor.is_empty(),"muted line started")
	stage.queue_free()
	# Allow the last mixer buffers to drain even in fast headless runs.
	for i in 10:
		OS.delay_msec(10)
		await process_frame
	if failures==0:
		print("ROOM404 VOICES PASS | 22 lines, 9 actors, duration, subtitles, PCM, pause, mute, interruptions")
	quit(1 if failures else 0)
