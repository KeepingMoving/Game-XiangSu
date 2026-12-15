extends RefCounted
## Stationary sources. Sources are reused for the life of one apartment. Power
## edges and changes of receiver state own the streams, never a menu redraw.
const Mix:=preload("res://room404/audio/spatial_mix.gd")
const Bank:=preload("res://room404/audio/field_bank.gd")
const NEIGHBOURS:=["pipe_drain","kitchen_sink","distant_gate","upstairs_chair"]
var _field:Bank
var channels:Dictionary={}
var _rng:=RandomNumberGenerator.new()
var _neighbour:=0.
var _next:=0
var _breathing:=0.
var _clock:=0.
var _pulse:=0.
var _paused:=false
var _hiding:=false
var _compressed:=false
var _variations:Dictionary={}

func build(owner:Node,bank:Bank,positions:Dictionary)->void:
	_field=bank
	_rng.randomize()
	# Each channel only ever owns one loop. A radio cannot be on two stations.
	for label:String in ["air","weather","shell","snow","dial","receiver"]:
		var source:Variant
		if label in ["air","receiver"]:source=AudioStreamPlayer.new()
		else:
			source=AudioStreamPlayer3D.new()
			source.unit_size=2.95
			source.panning_strength=.82
			source.attenuation_filter_db=0.
			source.position=positions.window if label=="weather" else (positions.radio if label=="dial" else positions.tv)
		source.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
		source.bus=Mix.ROOM if label in ["air","weather"] else Mix.MECHANICAL
		source.volume_db=-80.
		owner.add_child(source)
		channels[label]={"source":source,"key":"","gain":0.}
	restart()

func restart()->void:
	_neighbour=_rng.randf_range(9.,16.)
	_next=_rng.randi_range(0,NEIGHBOURS.size()-1)
	_breathing=0.
	_clock=.53
	_pulse=.0
	_hiding=false

func set_paused(paused:bool)->void:
	if paused==_paused:return
	_paused=paused
	for data:Dictionary in channels.values():data.source.stream_paused=paused

func _stop(data:Dictionary)->void:
	data.source.stop()
	data.source.stream=null
	data.key=""
	data.gain=0.

func clear(keep_room:bool=false)->void:
	for label:String in channels:
		if not keep_room or label not in ["air","weather"]:_stop(channels[label])
	restart()

func _stream(key:String)->AudioStream:
	if not _compressed:return _field.pick(key)
	var count:int=_field.groups[key].count
	var i:int=(_variations.get(key,_rng.randi_range(0,count-1))+1)%count
	_variations[key]=i
	var ogg:AudioStreamOggVorbis=load("res://room404/audio/air/%s_%02d.ogg"%[key,i+1])
	return ogg

func _loop(label:String,key:String,volume:float,dt:float)->void:
	var data:Dictionary=channels[label]
	var fade:=label in ["air","weather"]
	var source:Variant=data.source
	if data.key!=key:
		if data.key and fade and data.gain>.0001 and volume>0.:
			key=""
		else:
			_stop(data)
			if not key or volume<=0.:return
			source.stream=_stream(key)
			data.key=key
			source.volume_db=-80.
			source.play()
	if not data.key:return
	var target:=volume*db_to_linear(_field.groups[data.key].level) if key else 0.
	var step:=dt*(.62 if fade else 1.64)
	data.gain=move_toward(data.gain,target,step) if volume>0. else 0.
	source.volume_linear=data.gain
	if source is AudioStreamPlayer3D:source.max_db=linear_to_db(maxf(.00001,data.gain))
	if data.gain<=.00001 and target<=0.:_stop(data)

func update(s:Dictionary,dt:float,host:Node)->void:
	if s.get("ending_id",""):return
	if _compressed!=s.get("story",false):
		clear()
		_compressed=s.get("story",false)
	var inside:bool=s.panel in ["play","peek","sleep"]
	var watch:bool=s.panel in ["play","peek"] and s.night<7
	var tv:bool=watch and s.circuits.tv
	var gain:float=s.options.sound
	var window:bool=inside and s.curtain
	var weather:="" if not window else str({"大风":"window_wind","雨夜":"window_rain"}.get(s.weather,""))
	var dial:=""
	if watch and s.radio!=0:
		dial="tuner_search"
		if s.radio==988:dial="radio_air"
		elif s.radio==404 and not s.circuits.light:dial="tape_bed"
	# A pressure cut removes ambient emitters too. Muting a bus leaves the
	# TV shell and line hiss in the device bus, and the dry source pre-fader.
	if _compressed and s.void_audio:
		for channel:Dictionary in channels.values():
			if channel.key:_stop(channel)
		_rhythm(s,dt,host,watch)
		return
	var volume:float=gain*(1. if inside else (.55 if s.panel=="boss" else .29))
	if s.panel in ["win","fail","death","finale","betrayal","escape"]:volume=0.
	_loop("air","room_hum" if volume>0. else "",volume,dt)
	_loop("weather",weather,gain,dt)
	_loop("shell","tube_idle" if tv else "",gain,dt)
	_loop("snow","snow_floor" if tv and s.channel==4 else "",gain,dt)
	_loop("dial",dial,gain,dt)
	_loop("receiver","line_air" if s.overlay=="phone" and s.off_hook else "",gain,dt)
	_rhythm(s,dt,host,watch)

func _rhythm(s:Dictionary,dt:float,host:Node,watch:bool)->void:
	if s.hiding and not _hiding:_breathing=.21
	if not s.hiding and _hiding:host.cancel_cues("breath")
	_hiding=s.hiding
	if _hiding:
		_breathing-=dt
		if _breathing<=0.:
			_breathing=_rng.randf_range(1.92,2.64)
			host.play_fx("hide_breath",Vector3.INF,-3.,"breath")
	_pulse-=dt
	if s.remaining>0 and s.remaining<5. and _pulse<=0. and s.panel in ["play","peek","boss"]:
		_pulse=.35+.09*s.remaining
		host.play_fx("danger_pulse",Vector3.INF,-4.-s.remaining*1.4,"pulse")

	if not watch or (_compressed and s.void_audio):return
	_clock-=dt
	if _clock<=0.:
		_clock+=1.
		if not s.void_audio:host.play_fx("clock_tick")
	# Identity-free detail. Never hint at a visitor or add footsteps to CCTV.
	_neighbour-=dt
	if _neighbour<=0. and s.panel=="play" and not s.visitor and not s.overlay and not s.hiding and not s.ghosts and not s.builds:
		_neighbour=_rng.randf_range(13.,26.)
		host.play_fx(NEIGHBOURS[_next])
		_next=(_next+_rng.randi_range(1,NEIGHBOURS.size()-1))%NEIGHBOURS.size()
