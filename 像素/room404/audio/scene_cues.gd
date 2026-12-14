extends RefCounted
## Sound marks relative to the action that owns them. Reset on a scene cut.
var _pending: Array[Dictionary] = []
var _sound: Node
var _room: Node3D
var _clock := 0.0
var _next_line := ""
var _at := 0.

func bind(sound: Node, room: Node3D) -> void:
	_sound = sound
	_room = room

func reset() -> void:
	_clock = 0
	_pending.clear()
	quiet()

func quiet() -> void:
	_next_line = ""
	_sound.stop_speech()

func settle(won: bool) -> void:
	# A quick last hit can land before the elder finishes his instruction.
	_pending.clear()
	if won:
		_next_line = "relief"
		_at = _clock+.94
	else:
		line(.96,"deposit")

func line(delay: float, key: String) -> void:
	quiet()
	if delay<=0.:
		_sound.say(key)
	else:
		_next_line = key
		_at = _clock + delay

func _queue(after: float, key: String, tag: String, db := -3.) -> void:
	_pending.append({"at":_clock+after,"key":key,"where":_room.targets.get(tag,Vector3.INF),"db":db})

func advance(delta: float) -> void:
	_clock += delta
	if not _next_line.is_empty() and _clock >= _at:
		_sound.say(_next_line)
		_next_line = ""
	for i in range(_pending.size()-1,-1,-1):
		var event: Dictionary = _pending[i]
		if event.at <= _clock:
			_sound.cue(event.key,event.db,event.where)
			_pending.remove_at(i)

func enter(events: Array[int]) -> void:
	reset()
	for id in events:
		match id:
			2,12: _queue(.17,"knock","green",1)
			3:
				_queue(.02,"startup","tv",0)
				_queue(.71,"zap","tv",.5)
				_queue(1.01,"latch","tv",-4)
			4: _queue(.09,"zap","altar",0)
			5:
				_queue(.33,"glass","mirror",-5)
				_queue(.81,"slurp","mirror",.7)
			6:
				_queue(.1,"paper","bed",-6)
				_queue(.38,"cough","bed",0)
			7:
				_queue(.0,"crack","ceiling",0)
				_queue(.5,"thud","ceiling",1)
				_queue(.73,"thud","ceiling",-7)
			8:
				_queue(.09,"slide","bed",-5)
				_queue(.38,"coin","bed",1)
			9:
				_queue(.28,"glass","mirror",0)
				_queue(.67,"whisper","mirror",0)
			10,14:
				_queue(.0,"slide","green",0)
				_queue(.36,"flutter","green",-2)
				if id==14:
					_queue(.71,"latch","green",-6)
			11: _queue(.11,"zap","table",-1)
			13: _queue(.09,"zap","breaker",-2)
			15:
				_queue(.0,"rumble","",0)
				_queue(.13,"whoosh","",-4)
				_queue(.39,"crack","",0)

func use(tag: String, game: Variant, was_peeking: bool) -> void:
	if was_peeking:
		quiet()
	elif game.panel=="peek":
		line(0.,"bargain" if 12 in game.events else "rounds")
	elif not game.feedback.is_empty():
		match tag:
			"altar": line(.38,"restored")
			"ceiling": line(.17,"nuts")
			"bed": line(.12,"gift")
			"mirror": line(.09,"noodles")
			"tv": line(.19,"shy")
	match tag:
		"altar":
			_queue(.13,"tap",tag,-1)
			if game.incense==3:
				_queue(.29,"spark",tag,0)
		"ceiling": _queue(.0,"knock",tag,0)
		"bed": _queue(.0,"paper",tag,-2)
		"mirror":
			if game.feedback.is_empty() and 5 in game.events:
				_queue(.13,"slurp",tag,-3)
		"tv": _queue(.11,"zap",tag,-4)
		"breaker": _queue(.06,"switch",tag,0)
		"green","red":
			if was_peeking or game.panel=="peek":
				_sound.cue("click")
				if game.panel=="peek" and 12 in game.events:
					_queue(.37,"unlock","",-4)
			elif game.boss==0:
				_sound.cue("latch",-3)

func boss_step(round_id: int) -> void:
	match round_id:
		1:
			line(.49,"bill")
			_sound.cue("kick")
			_queue(.38,"thud","green",0)
		2:
			_queue(.06,"cough","bed",-6)
			line(.62,"hide_it")
		3:
			line(.06,"now")
			_sound.cue("sparkle")
			_queue(.24,"thud","boss",0)
			_queue(.4,"flutter","contract",-3)

func interface_cue(key: String) -> void:
	match key:
		"flip": _sound.cue("paper",-2)
		"item": _sound.cue("spark",-6)
		"paper","stamp": _sound.cue(key,-2)
