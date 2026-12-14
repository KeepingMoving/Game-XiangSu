extends RefCounted
## Kept by the three output channels. Only active and recently used dialogue is
## resident. Curves are evaluated at 50 Hz, independently of the mobile clock.
const DIR:="res://room404/audio/voices/"
const HZ:=50
const LIMIT:=24
var files:Dictionary={}
var cache:Dictionary={}
var misses:=0
var worst_usec:=0

func _init()->void:
	for file:String in ResourceLoader.list_directory(DIR):
		if not file.ends_with(".wav"):continue
		var pair:=file.get_basename().split("-",false,1)
		if pair.size()!=2 or files.has(pair[1]):
			push_error("Invalid voice ID "+file)
			continue
		files[pair[1]]=[pair[0],DIR+file]

func fetch(key:String)->Dictionary:
	if cache.has(key):
		var hit:Dictionary=cache[key]
		cache.erase(key)
		cache[key]=hit
		return hit
	if not files.has(key):
		push_error("Missing voice ID "+key)
		return {}
	var before:=Time.get_ticks_usec()
	var wav:AudioStreamWAV=load(files[key][1])
	if not wav or wav.stereo or wav.format!=AudioStreamWAV.FORMAT_16_BITS or wav.loop_mode!=AudioStreamWAV.LOOP_DISABLED or wav.mix_rate!=32000:
		push_error("Expected dry mono 32 kHz PCM16 "+key)
		return {}
	var entry:={"actor":files[key][0],"sample":wav,"levels":_envelope(wav)}
	misses+=1
	worst_usec=maxi(worst_usec,Time.get_ticks_usec()-before)
	if cache.size()>=LIMIT:cache.erase(cache.keys()[0])
	cache[key]=entry
	return entry

func _envelope(wav:AudioStreamWAV)->PackedFloat32Array:
	var pcm:=wav.data
	var step:=2*roundi(float(wav.mix_rate)/HZ)
	var curve:=PackedFloat32Array()
	for start:int in range(0,pcm.size(),step):
		var power:=0.
		var count:=0
		for k:int in range(start,mini(pcm.size(),start+step),16):
			var amplitude:=pcm.decode_s16(k)/32768.
			power+=amplitude*amplitude
			count+=1
		curve.append(smoothstep(.009,.158,sqrt(power/maxi(count,1))))
	curve.append(0.)
	return curve
