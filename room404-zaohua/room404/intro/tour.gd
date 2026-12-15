extends Node3D
## The preview has its own timeline. No preview command goes to rules/game.gd.
signal finished(replay: bool)
signal cued(key: String)
const Lease := preload("res://room404/intro/lease.gd")
const Captions := preload("res://room404/intro/captions.gd")
const Dialogue := preload("res://room404/rules/dialogue.gd")
const DESK := Vector3(18,0,0)
const VIP_START := 3.02
const CLEAR_AT := 3.16
# Minimum tail room is checked against each exported WAV in test_voices.
# Each cue belongs to one shot. Two fields denote a spoken line,
# a third field gives the trim in dB for a prop or environment effect.
const SHOTS := [
	["lease",4.10,[1],[[.03,"paper",-5],[.13,"sign",-5],[.30,"rent"],[1.09,"stamp",0],[2.06,"keys",0]]],
	["landlady",4.20,[1],[[.32,"offer"],[.78,"paper",-6],[2.25,"flutter",-8]]],
	["tv",6.18,[3],[[.01,"startup",-4],[.23,"promise"],[1.12,"whisper",-8],[2.74,"zap",-2],[VIP_START,"vip"],[3.76,"latch",-7]]],
	["green",3.86,[1],[[.19,"green"],[.72,"unlock",-1],[1.38,"door",-4]]],
	["evidence",3.94,[10],[[.06,"slide",-1],[.40,"flyers"],[.48,"flutter",-4],[CLEAR_AT,"pulse",-4],[CLEAR_AT+.07,"fragments",-2]]],
	["red",4.08,[1],[[.24,"report"],[.80,"latch",-3],[1.52,"door",-5],[3.59,"thud",-4]]],
	["rules",4.35,[1],[[.08,"paper",-3],[.36,"realize"],[3.62,"knock",-6],[3.85,"clock",-5]]],
]
var camera := Camera3D.new()
var overlay := Captions.new()
var lease := Lease.new()
var time := 0.0
var paused := false
var shot := ""
var replay := false
var _total := 0.0
var _index := -1
var _cue_index := 0
var _t := 0.0
var _running := false
var _room: Node3D
var _sound: Node
var _shards: MultiMeshInstance3D
var _hand: Control
var _low := false
var _was_portrait := false
var _await_click := false

func begin(host: Node, review: bool) -> void:
	replay = review
	_low = host.options.low
	_room = host.room
	_sound = host.sound
	_shards = host.shards
	_hand = host.hand
	overlay.mobile = host.options.mobile
	host.canvas.add_child(overlay)
	lease.position = DESK
	if OS.has_feature("web"):
		lease.use_room_material(_room.surface_material())
	add_child(lease)
	lease.light.shadow_enabled = not _low
	add_child(camera)
	camera.near = .018
	camera.far = 16.
	camera.make_current()
	_sound.set_intro(true)
	_room.set_diorama(false)
	_shards.reverse = false
	_running = true
	for record in SHOTS:
		_total += record[1]
	_next()
	advance(0.)

func _next() -> void:
	_sound.stop_speech()
	_index += 1
	_cue_index = 0
	if _index >= SHOTS.size():
		finish()
		return
	shot = SHOTS[_index][0]
	overlay.shot = shot
	lease.visible = shot=="lease"
	_hand.visible = shot=="evidence"
	_shards.reset()
	_room.sync({"panel":"tour","night":1,"events":SHOTS[_index][2],"power":true,
		"low":_low,"mobile":overlay.mobile,"boss":0,"resolved":[],"incense":0,"knocks":0,"hits":0})

func _process(dt: float) -> void:
	if not _running:
		return
	var portrait := overlay.size.x < overlay.size.y
	if portrait!=_was_portrait:
		_was_portrait = portrait
		if portrait:
			set_paused(true)
	if not portrait:
		advance(minf(dt,.125))

func advance(dt: float) -> void:
	if not _running or paused or _await_click:
		return
	time += dt
	_t += dt
	while _running:
		var row: Array = SHOTS[_index]
		var cues: Array = row[3]
		while _cue_index<cues.size() and _t>=cues[_cue_index][0]:
			var cue: Array = cues[_cue_index]
			_cue_index += 1
			if cue.size()==2:
				_sound.say(cue[1])
			else:
				_sound.cue(cue[1],cue[2])
			cued.emit(cue[1])
			if cue[1]=="pulse":
				_hand.fire()
			if cue[1]=="fragments":
				_room.destroy("flyer")
				_shards.burst(Vector3(0,.21,3.14),28 if _low else 60,Color("f8c42a"))
		if _t < row[1]:
			break
		if OS.has_feature("web") and not overlay.mobile and not replay and _index==SHOTS.size()-1:
			# A browser grants pointer lock only from a gesture.
			_await_click = true
			overlay.tip = "点击进入第一晚"
			overlay.line = "用鼠标环顾房间，按 Tab 查看《凶宅守则》。"
			overlay.speaker = ""
			overlay.cursor = 1.
			overlay.fade = 0.
			overlay.queue_redraw()
			return
		_t -= row[1]
		_next()
	if not _running:
		return
	var duration: float = SHOTS[_index][1]
	var u := _t/duration
	_room.tour_pose(shot,u)
	_film(smoothstep(.0,1.,u))
	if _hand.visible:
		_hand.animate(dt,false,false)
	overlay.elapsed = time
	overlay.shot_fraction = u
	overlay.cursor = time/_total
	overlay.fade = maxf(1.-smoothstep(0.,.22,_t),smoothstep(duration-.16,duration,_t))
	_dialogue()
	overlay.queue_redraw()

func _look(from: Vector3, to: Vector3, fov: float) -> void:
	camera.position = from
	camera.look_at(to)
	camera.fov = fov

func _film(s: float) -> void:
	match shot:
		"lease":
			lease.pose(_t)
			var shake := exp(-absf(_t-1.12)*29.)*.012
			_look(DESK+Vector3(-.09,.86+shake,.224).lerp(Vector3(.082,.96,.153),s),
				DESK+Vector3(-.109,0,.018).lerp(Vector3(.003,0,.024),s),43.)
		"landlady":
			_look(Vector3(.48,1.84,-.34).lerp(Vector3(.01,1.81,.15),s),Vector3(0,1.87,2.85),53.)
		"tv":
			var catch := smoothstep(2.30,2.85,_t)
			var tilt := .13*smoothstep(2.98,3.91,_t)
			_look(Vector3(1.15,1.63,.14).lerp(Vector3(.39,1.53,-.38),s),
				Vector3(.2,1.48+tilt,-3.18),49.-catch*1.5)
		"green":
			_look(Vector3(.58,1.59,.47).lerp(Vector3(.08,1.54,1.12),s),Vector3(0,1.53,3.82),61.)
		"evidence":
			var recoil := exp(-absf(_t-CLEAR_AT-.03)*12.)
			_look(Vector3(.31,1.45,1.36).lerp(Vector3(.0,1.24,1.86),s),
				Vector3(0,.19+recoil*.11,3.18),49.+recoil*2.)
		"red":
			_look(Vector3(-1.76,1.58,-.49).lerp(Vector3(-2.38,1.56,-.92),s),Vector3(-2.5,1.52,-3.85),58.)
		"rules":
			_look(Vector3(.38,1.28,.50).lerp(Vector3(0,1.6,2.2),s),
				Vector3(-.10,.965,-.42).lerp(Vector3(0,1.695,-3.0),s),48.+22.*s)

func _dialogue() -> void:
	var touch := overlay.mobile
	match shot:
		"lease":
			_caption("租客  ·  我","rent","幸福小区  4 栋 404 室")
		"landlady":
			_caption("房东  ·  王姨","offer","弄坏家具，三百押金就没了")
		"tv":
			if _t<VIP_START-.10:
				_caption("房东  ·  王姨","promise","先环顾房间，找出异常")
			else:
				_caption("室友  ·  卡顿姐","vip","翻守则再动手   ·   交好至少 3 位室友")
		"green":
			_caption("房东  ·  王姨","green","靠近门，点「交互」" if touch else "走近门，按 E 交互")
		"evidence":
			_caption("房东  ·  王姨","flyers","对准违规物，点「开枪」" if touch else "对准违规物，按鼠标左键")
		"red":
			_caption("房东  ·  王姨","report","遇到新公告，只认端正的蓝章")
		"rules":
			_caption("租客  ·  我","realize",
				"左侧移动   右侧环顾   点「守则」查规矩" if touch else "WASD 移动     鼠标环顾     Tab 查看守则")

func _caption(who: String, key: String, tip: String) -> void:
	overlay.speaker = who
	overlay.line = Dialogue.words(key)
	overlay.tip = tip

func set_paused(value: bool) -> void:
	if not _running or (_was_portrait and not value):
		return
	paused = value
	overlay.paused = value
	overlay.queue_redraw()
	_room.set_process(not value)
	_shards.set_physics_process(not value)
	_sound.pause_effects(value)

func handle(event: InputEvent) -> void:
	if not _running or _was_portrait:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE or event.keycode==KEY_ENTER:
			finish()
		elif event.keycode==KEY_SPACE or event.keycode==KEY_P:
			set_paused(not paused)
	elif (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION) or event is InputEventScreenTouch:
		if not event.pressed:
			return
		if overlay.skip_rect().has_point(event.position):
			finish()
		elif paused or overlay.pause_rect().has_point(event.position):
			set_paused(not paused)
		elif _await_click:
			finish()

func finish() -> void:
	if not _running:
		return
	_was_portrait = false
	set_paused(false)
	_running = false
	_sound.set_intro(false)
	_shards.reset()
	_room.end_tour()
	_hand.visible = false
	overlay.hide()
	overlay.queue_free()
	hide()
	finished.emit(replay)
	queue_free()
