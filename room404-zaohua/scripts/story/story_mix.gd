extends RefCounted
## Scene-local compensation after the hardware and door filters. Values are
## measured on the recorded output (off-axis in-room listening vs. close mic).
## The game-wide compressor/limiter and all three user controls remain in place.
const Mix:=preload("res://room404/audio/spatial_mix.gd")
# Apply requested linear ratios once, after the door filter and before the master limiter.
const GAIN:={Mix.DOOR:2.,Mix.MUSIC:1.3}
const TRIM_DB:={Mix.MUSIC:0.,Mix.BEHIND:9.,Mix.PHONE:7.,Mix.RADIO:8.,Mix.TAPE:9.,Mix.TV:5.,Mix.VOICE:-2.,Mix.DOOR:3.,Mix.INSIDE:4.5}
var installed:Array=[]
var old_cutoff:Vector2

func _attach(index:int,effect:AudioEffect)->void:
	AudioServer.add_bus_effect(index,effect)
	installed.append([index,effect])

func start(buses:Dictionary)->void:
	if buses.is_empty() or not installed.is_empty():return
	var behind:int=buses[Mix.BEHIND]
	var high:AudioEffectHighPassFilter=AudioServer.get_bus_effect(behind,0)
	var low:AudioEffectLowPassFilter=AudioServer.get_bus_effect(behind,1)
	old_cutoff=Vector2(high.cutoff_hz,low.cutoff_hz)
	high.cutoff_hz=300.
	low.cutoff_hz=2500.
	_attach(buses[Mix.DOOR],high.duplicate())
	_attach(buses[Mix.DOOR],low.duplicate())
	for label:String in TRIM_DB:
		var trim:=AudioEffectAmplify.new()
		trim.volume_db=TRIM_DB[label]+linear_to_db(GAIN.get(label,1.))
		_attach(buses[label],trim)

func stop(buses:Dictionary)->void:
	if buses.is_empty() or installed.is_empty():return
	for pair:Array in installed:
		var bus:int=pair[0]
		for i:int in AudioServer.get_bus_effect_count(bus):
			if AudioServer.get_bus_effect(bus,i)==pair[1]:
				AudioServer.remove_bus_effect(bus,i)
				break
	installed.clear()
	AudioServer.get_bus_effect(buses[Mix.BEHIND],0).cutoff_hz=old_cutoff.x
	AudioServer.get_bus_effect(buses[Mix.BEHIND],1).cutoff_hz=old_cutoff.y
