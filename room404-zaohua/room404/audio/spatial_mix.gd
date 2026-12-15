extends RefCounted
## Owned by the apartment AudioManager. The three player preferences act at
## source, before any signal can be sent to a device bus or its side chain.
const ROOM:="Room404Background"
const DOOR:="404Door"
const INSIDE:="404Entry"
const VOICE:="404Voice"
const BEHIND:="404BehindDoor"
const PHONE:="404Phone"
const TV:="404Television"
const RADIO:="404Radio"
const TAPE:="404Tape"
const WORLD:="404World"
const FOLEY:="404Foley"
const MUSIC:="404Music"
const MECHANICAL:="404Device"
const AUDIO:="404Output"
const PASSBANDS:={BEHIND:[92.,3080.],PHONE:[273.,3710.],TV:[135.,6680.],RADIO:[214.,4750.],TAPE:[161.,5120.]}

var ids:Dictionary={}
var _room_filter:=AudioEffectLowPassFilter.new()
var _walls:=AudioEffectLowPassFilter.new()
var _pan:=AudioEffectPanner.new()
var _last:Dictionary={}
var _cabinet:=0.
var _duck:=0.
var _speech:=0.
var _door:=0.
var _program:=0.
var _urgent:=0.

func build()->void:
	for label:String in [AUDIO,ROOM,MUSIC,DOOR,INSIDE,FOLEY,WORLD,VOICE,BEHIND,PHONE,TV,RADIO,TAPE,MECHANICAL]:
		var index:=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(index,label)
		ids[label]=index
		AudioServer.set_bus_send(index,"Master" if label==AUDIO else AUDIO)
	var ceiling:=AudioEffectHardLimiter.new()
	ceiling.ceiling_db=-2.
	ceiling.release=.12
	AudioServer.add_bus_effect(ids[AUDIO],ceiling)
	for label:String in PASSBANDS:
		var bass:=AudioEffectHighPassFilter.new()
		bass.cutoff_hz=PASSBANDS[label][0]
		bass.resonance=.24
		var treble:=AudioEffectLowPassFilter.new()
		treble.cutoff_hz=PASSBANDS[label][1]
		treble.resonance=.28
		AudioServer.add_bus_effect(ids[label],bass)
		AudioServer.add_bus_effect(ids[label],treble)
	AudioServer.add_bus_effect(ids[BEHIND],_pan)
	_room_filter.resonance=.24
	_walls.resonance=.24
	_room_filter.cutoff_hz=20000.
	_walls.cutoff_hz=20000.
	AudioServer.add_bus_effect(ids[ROOM],_room_filter)
	AudioServer.add_bus_effect(ids[WORLD],_walls)

func release()->void:
	var keys:=ids.keys()
	keys.reverse()
	for label:String in keys:
		var i:=AudioServer.get_bus_index(label)
		if i>0:AudioServer.remove_bus(i)
	ids.clear()

func reset()->void:
	_door=0.
	_urgent=0.
	_cabinet=0.
	_speech=0.
	_program=0.
	_duck=0.

func reserve(seconds:float)->void:
	_urgent=maxf(_urgent,seconds)

func _fader(label:String,db:float)->void:
	if _last.get(label,-200.)==db:return
	_last[label]=db
	AudioServer.set_bus_volume_db(ids[label],db)

func _ramp(current:float,active:bool,dt:float)->float:
	return move_toward(current,1. if active else 0.,dt/(.045 if active else .38))

func advance(s:Dictionary,dt:float,foreground:bool,program:bool,listener:Camera3D,door:Vector3)->void:
	_urgent=maxf(0.,_urgent-dt)
	_door=_ramp(_door,_urgent>0.,dt)
	_speech=_ramp(_speech,foreground,dt)
	_program=_ramp(_program,program,dt)
	_duck=maxf(_speech,_door)
	_cabinet=move_toward(_cabinet,1. if s.hiding else 0.,dt*6.)
	_walls.cutoff_hz=lerpf(19400.,1620.,_cabinet)
	var muffled:float=450. if s.mood=="eerie" else lerpf(19400.,1360.,_cabinet)
	_room_filter.cutoff_hz=lerpf(_room_filter.cutoff_hz,muffled,1.-exp(-dt*23.))
	AudioServer.set_bus_mute(ids[ROOM],s.void_audio)
	_fader(ROOM,-maxf(8.*_duck,4.5*_program)-(3. if s.mood=="blackout" else 0.))
	_fader(FOLEY,-maxf(8.5*_door,5.*_speech))
	_fader(WORLD,-maxf(7.*_door,5.*_speech)-_cabinet*3.)
	_fader(MECHANICAL,-maxf(8.*_door,maxf(9.5*_speech,6.*_program)))
	_fader(MUSIC,-7.4*_speech)
	_fader(TV,-maxf(10.*_speech,8.5*_door)-_cabinet*6.)
	_fader(RADIO,-maxf(10.*_speech,8.5*_door)-_cabinet*6.)
	_fader(TAPE,-maxf(9.*_speech,8.*_door)-_cabinet*6.)
	# The peep lens lives in its own viewport. Keep the apartment listener
	# even there and limit lateral loss for the near-field dialogue.
	if listener:
		var offset:=door-listener.global_position
		var lateral:=offset.normalized().dot(listener.global_basis.x)
		_pan.pan=lateral*(.11 if s.panel=="peek" else .39)
		_fader(BEHIND,-clampf((offset.length()-1.8)*.82,0.,4.)-_cabinet*2.)
