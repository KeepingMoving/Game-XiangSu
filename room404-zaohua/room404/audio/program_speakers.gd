extends RefCounted
## Spatial programme lanes. Both share the cast cache and are stopped on loss
## of power. Neither is allowed to move the visitor's lips.
const Mix:=preload("res://room404/audio/spatial_mix.gd")
var tv:=AudioStreamPlayer3D.new()
var radio:=AudioStreamPlayer3D.new()
signal started(key:String,room_bus:String)
var _cache:RefCounted
var _active:Dictionary={}
var _paused:=false
var _gain:=1.

func build(host:Node,cache:RefCounted,positions:Dictionary)->void:
	_cache=cache
	for emitter:AudioStreamPlayer3D in [tv,radio]:
		emitter.position=positions.tv if emitter==tv else positions.radio
		emitter.bus=Mix.TV if emitter==tv else Mix.RADIO
		emitter.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
		emitter.unit_size=4.45
		emitter.panning_strength=.66
		emitter.attenuation_filter_db=0.
		emitter.max_db=-3.
		host.add_child(emitter)

func tune(device:String,key:String,delay:float=.0)->void:
	var player:=tv if device=="tv" else radio
	var job:Dictionary=_active.get(player,{})
	if job.get("key","")==key and not key:return
	# An incoming slot replaces any earlier pending slot, including during a fade.
	_active[player]={"key":key,"route":Mix.TV if player==tv else (Mix.TAPE if key.begins_with("dv_tape") else Mix.RADIO),
		"fade":.039 if player.playing else 0.,"delay":delay,"started":false}

## One programme may contain a presenter, an off-mic interruption and a reply.
## Each new tune() replaces this whole queue, including any old channel's tails.
func tune_series(device:String,keys:Array,route:String,delay:float)->void:
	if keys.is_empty():return
	tune(device,keys[0],delay)
	var player:=tv if device=="tv" else radio
	_active[player].route=route
	_active[player].remaining=keys.slice(1)

func clear()->void:
	for emitter:AudioStreamPlayer3D in [tv,radio]:
		if emitter.is_inside_tree():
			emitter.stop()
			emitter.stream=null
	_active.clear()

func busy()->bool:
	return _gain>0. and (tv.playing or radio.playing)

func update(dt:float,volume:float,paused:bool,overlay:String)->void:
	if paused!=_paused:
		for emitter:AudioStreamPlayer3D in [tv,radio]:emitter.stream_paused=paused
		_paused=paused
	if paused:return
	_gain=volume
	for emitter:AudioStreamPlayer3D in [tv,radio]:
		if not _active.has(emitter):continue
		var job:Dictionary=_active[emitter]
		var other:bool=overlay=="radio" if emitter==tv else overlay=="tv"
		var base:=.87 if overlay==("tv" if emitter==tv else "radio") else (.053 if other else .187)
		if tv.playing and radio.playing and not overlay and emitter==tv:base=.053
		var level:=volume*base*(1.1 if job.route==Mix.TAPE else 1.)
		if job.fade>0.:
			job.fade=maxf(0.,job.fade-dt)
			emitter.volume_linear*=float(job.fade)/.039
			emitter.max_db=linear_to_db(maxf(.00001,emitter.volume_linear))
			if job.fade>0.:continue
			emitter.stop()
			emitter.stream=null
		if not job.started:
			job.delay=maxf(0.,job.delay-dt)
			if job.delay>0.:continue
			if not job.key:
				_active.erase(emitter)
				continue
			var entry:Dictionary=_cache.fetch(job.key)
			if entry.is_empty():
				_active.erase(emitter)
				continue
			emitter.bus=job.route
			emitter.stream=entry.sample
			emitter.volume_linear=level
			emitter.max_db=linear_to_db(maxf(.00001,level))
			emitter.play()
			job.started=true
			started.emit(job.key,job.route)
		elif not emitter.playing:
			emitter.stream=null
			if job.get("remaining",[]).is_empty():
				_active.erase(emitter)
			else:
				job.key=job.remaining.pop_front()
				job.started=false
				job.delay=.085
		else:
			emitter.volume_linear=move_toward(emitter.volume_linear,level,dt*4.)
			emitter.max_db=linear_to_db(maxf(.00001,emitter.volume_linear))
