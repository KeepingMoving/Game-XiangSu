extends RefCounted
## Test-only tap. Writes engine output, never an input device. Values are
## unclipped float32 stereo interleaved at the mixer's actual sample rate.
var _taps:Dictionary={}
var _log:FileAccess
var _rate:int
var _start:int
var _failures:int=0

# Optional additional probes sit immediately before a scene's output trim.
func start(path:String,names:Array,before_trim:Array=[])->void:
	DirAccess.make_dir_recursive_absolute(path)
	_log=FileAccess.open(path.path_join("trace.jsonl"),FileAccess.WRITE)
	_rate=roundi(AudioServer.get_mix_rate())
	_start=Time.get_ticks_usec()
	for bus:String in names:
		var channel:=AudioServer.get_bus_index(bus)
		if channel<0:continue
		var tap:=AudioEffectCapture.new()
		tap.buffer_length=3.
		var file:=FileAccess.open(path.path_join(bus+".f32"),FileAccess.WRITE)
		_taps[bus]=[tap,file,channel,-1]
		if bus in before_trim:
			for idx:int in AudioServer.get_bus_effect_count(channel):
				if AudioServer.get_bus_effect(channel,idx) is AudioEffectAmplify:
					var dry:=AudioEffectCapture.new()
					dry.buffer_length=3.
					var name:="before_"+bus
					_taps[name]=[dry,FileAccess.open(path.path_join(name+".f32"),FileAccess.WRITE),channel,idx]
					break
	# File opens may span multiple WASAPI blocks. Attach the prepared taps
	# under one short mixer lock and do no file I/O inside that lock.
	AudioServer.lock()
	for name:String in _taps:
		AudioServer.add_bus_effect(_taps[name][2],_taps[name][0],_taps[name][3])
	AudioServer.unlock()
	mark("record",{"synchronized":true,"hz":_rate,"driver":AudioServer.get_driver_name(),"device":AudioServer.output_device,
		"display":DisplayServer.get_name(),"buses":_taps.keys(),"build":OS.has_feature("template")})

func drain()->void:
	for pair:Array in _taps.values():
		var tap:AudioEffectCapture=pair[0]
		var n:=tap.get_frames_available()
		if n>0:pair[1].store_buffer(tap.get_buffer(n).to_byte_array())

func seconds()->float:
	return float(_taps.Master[0].get_pushed_frames())/_rate

func mark(label:String,values:Dictionary={})->void:
	if not _log:return
	var row:=values.duplicate()
	row.t=seconds()
	row.wall=(Time.get_ticks_usec()-_start)/1000000.
	row.event=label
	_log.store_line(JSON.stringify(row))
	_log.flush()

func stop()->int:
	drain()
	var final:Dictionary={}
	AudioServer.lock()
	var frames:int=_taps.Master[0].get_pushed_frames()
	for name:String in _taps:
		var bus:int=_taps[name][2]
		var tap:AudioEffectCapture=_taps[name][0]
		var available:=tap.get_frames_available()
		var tail:=tap.get_buffer(available) if available>0 else PackedVector2Array()
		final[name]=[tap.get_pushed_frames(),tap.get_discarded_frames(),tail]
		for i:int in AudioServer.get_bus_effect_count(bus):
			if AudioServer.get_bus_effect(bus,i)==tap:
				AudioServer.remove_bus_effect(bus,i)
				break
	AudioServer.unlock()
	for name:String in _taps:
		var file:FileAccess=_taps[name][1]
		var end:Array=final[name]
		if end[2].size()>0:file.store_buffer(end[2].to_byte_array())
		mark("bus_stop",{"bus":name,"frames":end[0],"lost":end[1]})
		if end[1]>0 or end[0]!=frames or file.get_position()!=frames*8:_failures+=1
		file.close()
	if frames<.3*_rate:_failures+=1
	_taps.clear()
	_log.close()
	_log=null
	return _failures
