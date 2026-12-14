extends RefCounted
## One small shuffle bag per material. Cache per decoded resource, never per
## event, to bound both imported WAV memory and the number of live references.
const DIR:="res://room404/audio/field/"
const CAPACITY:=44
var groups:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/foley.json"))
var cached:Dictionary={}
var _bags:Dictionary={}
var _last:Dictionary={}
var _rng:=RandomNumberGenerator.new()

func _init()->void:
	_rng.randomize()

func pick(key:String)->AudioStreamWAV:
	var n:int=groups[key].count
	var bag:Array=_bags.get(key,[])
	if bag.is_empty():
		for i:int in n:bag.insert(_rng.randi_range(0,i),i+1)
		if n>1 and bag.back()==_last.get(key,0):
			var head:int=bag.pop_front()
			bag.append(head)
		_bags[key]=bag
	var take:int=bag.pop_back()
	_last[key]=take
	return sample(key,take)

func sample(key:String,take:int)->AudioStreamWAV:
	var label:="%s_%02d"%[key,take]
	if cached.has(label):
		var found:AudioStreamWAV=cached[label]
		cached.erase(label)
		cached[label]=found
		return found
	var wav:AudioStreamWAV=load(DIR+label+".wav")
	if not wav:
		push_error("Missing Foley take "+label)
		return null
	if groups[key].loop:
		wav=wav.duplicate()
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=roundi(wav.get_length()*wav.mix_rate)
	if cached.size()>=CAPACITY:cached.erase(cached.keys()[0])
	cached[label]=wav
	return wav
