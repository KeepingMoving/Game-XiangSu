extends Node3D
## Telegraph the roots before each environmental strike; only the lit tile deals damage.
const Kit := preload("res://remnant/world/voxel_set.gd")
const CENTRES := [Vector3(8,-3.96,-21),Vector3(-10,-4.16,-58),Vector3(0,-4.16,-66),Vector3(5,-4.16,-56)]
var _models: Array[Kit] = []
var _warnings: Array[Kit] = []
var _clock := 0.0
var _index := 0
var _struck := false
var _armed := false
var _walker: Node3D

func _ready() -> void:
	for where: Vector3 in CENTRES:
		var cue := Kit.new()
		cue.position=where
		add_child(cue)
		for n in range(16):
			var a := TAU*n/16
			cue.b(cos(a)*2.25,0.04,sin(a)*2.25,0.36,0.06,0.29,"e6b983",false,Kit.BEACON)
		cue.finish()
		cue.hide()
		_warnings.append(cue)
		var spikes := Kit.new()
		spikes.position=where
		add_child(spikes)
		for n in range(9):
			var a := TAU*n/9
			var x:=cos(a)*1.35
			var z:=sin(a)*1.35
			spikes.b(x,0.16,z,0.36,0.32,0.37,"8f8f62")
			spikes.b(x,0.46,z,0.22,0.34,0.22,"c5a96e")
			spikes.b(x,0.71,z,0.12,0.17,0.10,"b5db9d")
		spikes.finish()
		spikes.hide()
		_models.append(spikes)
	set_process(false)

func bind_target(actor: Node3D) -> void:
	_walker=actor

func arm(enabled: bool) -> void:
	if _armed == enabled: return
	_armed=enabled
	set_process(enabled)
	_clock=0
	_struck=false
	for shape in _warnings: shape.hide()
	for shape in _models: shape.hide()

func _process(delta: float) -> void:
	if not is_instance_valid(_walker): return
	_clock+=delta
	if _clock<4.0: return
	if _clock<5.5:
		_warnings[_index].show()
		return
	if not _struck:
		_struck=true
		_models[_index].show()
		if _walker.global_position.distance_to(CENTRES[_index])<2.3 and _walker.has_method("take_hit"):
			_walker.call("take_hit",16)
	if _clock>=6.4:
		_warnings[_index].hide()
		_models[_index].hide()
		_index=(_index+1)%CENTRES.size()
		_clock=0
		_struck=false
