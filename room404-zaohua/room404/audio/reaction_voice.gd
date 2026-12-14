extends AudioStreamPlayer
## A single cancellable lane. Switching owners discards pending cues, including
## gestures. The next reply is tied to the end of the actual question sample.
signal spoken(key:String)
signal completed(key:String)
signal gesture(key:String)
const Library:=preload("res://room404/audio/voice_cache.gd")
const FADE:=.033
var library:Library
var actor:=""
var key_id:=""
var scope:=""
var priority:=0
var levels:=PackedFloat32Array()
var _gain:=.85
var _latency:=0.
var halted:=false
var _release:=0.
var _gap:=0.
var _queue:Array=[]
var _owner:=""
var _rank:=0

func _ready()->void:
	if not library:library=Library.new()
	playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	_latency=AudioServer.get_output_latency()
	finished.connect(_finished_line)
	set_gain(_gain)

func set_gain(value:float)->void:
	_gain=clampf(value,0.,1.)
	volume_linear=_gain*(_release/FADE if _release>0. else 1.)
	if _gain<=0. and (not actor.is_empty() or not _queue.is_empty()):cut()

func say(key:String)->void:
	sequence("story",[[key,bus]],60)

func busy()->bool:
	return not actor.is_empty() or not _queue.is_empty()

## Corridor actors react within a fraction of one another. Preserve the line
## already on air. A newer hint may replace a waiting one, never stack forever.
func exchange(key:String,route:String,rank:int)->void:
	if not busy() or _owner!="corridor":
		sequence("corridor",[[key,route]],rank)
		return
	if _gain<=0. or halted or stream_paused or key_id==key:return
	for cue:Array in _queue:
		if cue[0]==key:return
	if _queue.size()>=2:_queue.pop_front()
	_queue.append([key,route])

func sequence(owner:String,cues:Array,rank:int,delay:float=0.)->bool:
	if _gain<=0. or halted or stream_paused or cues.is_empty():return false
	if busy() and rank<_rank and owner!=_owner:return false
	_queue=cues.duplicate()
	_owner=owner
	_rank=rank
	_gap=delay
	if playing and not actor.is_empty():
		if _release<=0.:_release=FADE
	elif _gap<=0.:
		_next()
	return true

func end(owner:String="",immediate:bool=false)->void:
	if owner!="" and owner!=_owner:return
	_queue.clear()
	_gap=0.
	if immediate or not playing:cut()
	elif _release<=0.:_release=FADE

func _process(dt:float)->void:
	if halted or stream_paused:return
	if _release>0.:
		_release=maxf(0.,_release-dt)
		volume_linear=_gain*_release/FADE
		if _release>0.:return
		stop()
		_forget()
	if not actor.is_empty() or _queue.is_empty():return
	_gap=maxf(0.,_gap-dt)
	if _gap<=0.:_next()

func _next()->void:
	if _queue.is_empty():return
	var item:Array=_queue.pop_front()
	var id:String=item[0]
	if id.begins_with("@"):
		gesture.emit(id.substr(1))
		return
	var entry:=library.fetch(id)
	if entry.is_empty():
		cut()
		return
	bus=item[1]
	actor=entry.actor
	scope=_owner
	key_id=id
	priority=_rank
	levels=entry.levels
	stream=entry.sample
	volume_linear=_gain
	play()
	spoken.emit(key_id)

func openness()->float:
	if actor.is_empty() or stream_paused:return 0.
	var time:=maxf(0.,get_playback_position()+AudioServer.get_time_since_last_mix()-_latency)
	var position:=time*Library.HZ
	var frame:=floori(position)
	if frame+1>=levels.size():return 0.
	return lerpf(levels[frame],levels[frame+1],position-frame)

func _finished_line()->void:
	if playing:return
	var last:=key_id
	_forget()
	completed.emit(last)
	_release=0.
	_gap=.085

func _forget()->void:
	actor=""
	key_id=""
	scope=""
	priority=0
	levels=PackedFloat32Array()
	stream=null

func cut()->void:
	_queue.clear()
	_release=0.
	_gap=0.
	_owner=""
	_rank=0
	if playing or stream_paused:stop()
	_forget()

func _exit_tree()->void:
	cut()
