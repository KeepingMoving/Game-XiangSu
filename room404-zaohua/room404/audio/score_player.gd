extends RefCounted
## Two streamed decks on the existing music bus. Only the incoming and
## outgoing compressed assets are held. Films play once, even on a held shot.
const Mix:=preload("res://room404/audio/spatial_mix.gd")
const Policy:=preload("res://room404/audio/story_score.gd")
const FOLDER:="res://room404/audio/"
var _decks:Array[AudioStreamPlayer]=[]
var _keys:=["",""]
var _source:=0
var _elapsed:=0.
var _duration:=.88
var _start:=Vector2.ZERO
var _gains:=Vector2.ZERO
var _focus:=1.
var _target:=0.
var _clock_check:=0.
var _movie_writer:=not Engine.get_write_movie_path().is_empty()

func build(owner:Node)->void:
	for i:int in 2:
		var deck:=AudioStreamPlayer.new()
		deck.name="StoryMusic"+str(i)
		deck.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
		deck.bus=Mix.MUSIC
		owner.add_child(deck)
		_decks.append(deck)

func set_paused(value:bool)->void:
	for deck:AudioStreamPlayer in _decks:deck.stream_paused=value

func _free_deck(i:int)->void:
	var deck:=_decks[i]
	deck.stop()
	deck.stream=null
	deck.stream_paused=false
	_keys[i]=""
	_gains[i]=0.

func clear()->void:
	for i:int in _decks.size():
		if _keys[i]:_free_deck(i)
	_target=0.
	_focus=1.

func _select(s:Dictionary,key:String)->void:
	# Never leave the menu playing under the opening thunder. Skipping a
	# screening cancels its tail, even if it began during a previous fade.
	var film:bool=s.mode in ["film","intro"]
	if s.mode in ["intro","menu"] or _keys[_source]=="prologue":clear()
	if _keys[1-_source]==key:
		_source=1-_source
	else:
		# On a rapid third choice, retain the louder of the two outgoing cues.
		_source=0 if _gains.x<=_gains.y else 1
		_free_deck(_source)
		var path:=FOLDER+("night.ogg" if key=="night" else "score/"+key+".ogg")
		var clip:AudioStreamOggVorbis=load(path)
		_keys[_source]=key
		if clip:
			clip.loop=not film
			var deck:=_decks[_source]
			deck.stream=clip
			deck.volume_linear=0.
			# The film clock may already be a few frames into the first cut.
			if not film or s.age<clip.get_length():deck.play(s.age if film else 0.)
		else:push_error("Missing story score "+path)
	_elapsed=0.
	_clock_check=.22
	_duration=.37 if film else .88
	_start=_gains
	_target=Policy.level(s,key)

func _sync_film(age:float,dt:float)->void:
	# A first-time exterior draw can stall the physics clock while a live
	# audio device keeps rendering. MovieWriter already owns both clocks.
	if _movie_writer:return
	_clock_check-=dt
	if _clock_check>0.:return
	_clock_check=.22
	var deck:=_decks[_source]
	if not deck.stream:return
	if not deck.playing:
		# The device can hit EOF while a frame is late. Recover once the
		# reel catches up, but never replay the tail on a held title.
		if not deck.stream_paused and age<deck.stream.get_length()-.24:
			deck.play(age)
			_clock_check=.92
		return
	var position:=deck.get_playback_position()
	if position<=0. or absf(position-age)<.20:return
	if age<deck.stream.get_length():deck.seek(age)
	else:deck.stop()
	_clock_check=.92

func update(s:Dictionary,dt:float,key:String,programme:bool,knocking:bool)->void:
	if not key and (s.mode!="sleep" or s.void_audio):
		clear()
		return
	if key and key!=_keys[_source]:_select(s,key)
	if s.mode in ["intro","film"]:_sync_film(s.age,dt)
	# Foreground speech is already ducked on the music bus. A TV / radio
	# programme or knock has a separate route, so give it room at source.
	var focus:=.43 if knocking or programme else 1.
	# The same television line is much quieter once the tenant turns away
	# from its close-up. Keep her audible while the player cooks and serves.
	if programme and s.overlay not in ["tv","radio"]:focus=.17
	_focus=move_toward(_focus,focus,dt*(12. if focus<_focus else 1.35))
	_target=move_toward(_target,Policy.level(s,key),dt*.42)
	_elapsed+=dt
	var progress:=smoothstep(0.,_duration,_elapsed)
	var master:=clampf(s.options.music,0.,1.)*_focus
	for i:int in 2:
		if not _keys[i]:continue
		_gains[i]=lerpf(_start[i],_target if i==_source else 0.,progress)
		if (not key or i!=_source) and _gains[i]<=.00001:
			_free_deck(i)
			continue
		_decks[i].volume_linear=master*_gains[i]
