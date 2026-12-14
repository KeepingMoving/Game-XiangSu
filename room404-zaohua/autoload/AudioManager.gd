extends "res://room404/audio/soundscape.gd"
## 3D Foley is pooled by the base mixer. Only the music and the two room
## loops use the low pass bus. Spoken dialogue always keeps its full bandwidth.
const FOL := {
	"foley_step":"step2",
	"footstep_tile":"step1","breaker_clank":"switch","wardrobe_creak":"cabinet","paper_flip":"paper",
	"truth_unlock":"unlock","voxel_shoot":"zap","voxel_shatter":"fragments","knock_normal":"knock",
	"knock_heavy":"heavy","lock_pick":"latch","heartbeat_fast":"pulse","overload_alarm":"electric",
	"tv_static":"crt","vip_popup":"sign","bsod_glitch":"freeze","wooden_fish":"tap",
	"angel_choir":"sparkle","noodle_slurp":"slurp","glass_scratch":"glass","bed_creak":"creak",
	"wechat_pay":"coin","ad_printer":"printer","keyboard_mech":"typing","stamp_slam":"stamp",
	"alarm_clock_0700":"twins","jumpscare_sting":"crack","door_kick_boom":"kick","wall_smash":"collapse",
	"sound_light_click":"click","rgb_flashbang":"spark","walnut_bonk":"thud","cash_ding":"coin"
}
const MAP := {
	"door":Vector3(0,1.35,3.85),"tv":Vector3(.2,1.12,-3.25),"bed":Vector3(-3.1,.41,-.4),
	"mirror":Vector3(3.7,1.2,-.4),"altar":Vector3(3.3,1.12,-3.4),"grid":Vector3(3.8,1.45,2.3),
	"phone":Vector3(1.87,1.452,3.875),"window":Vector3(-3.69,1.95,-.4),"radio":Vector3(-3.4,.97,-2.108),
	"west":Vector3(-4,1.4,.8),"liu":Vector3(-6.2,1.5,6.6)
}
const EMITTERS := {
	"phone_ring":"phone","curtain":"window","tape_hiss":"radio","bed_chime":"bed","tube_crack":"tv",
	"breaker_clank":"grid","overload_alarm":"grid","knock_normal":"door","knock_heavy":"door",
	"lock_pick":"door","ad_printer":"door","keyboard_mech":"door","door_kick_boom":"door",
	"vip_popup":"tv","tv_static":"tv","bsod_glitch":"altar","wooden_fish":"altar",
	"noodle_slurp":"mirror","glass_scratch":"mirror","bed_creak":"bed","wall_smash":"west","rgb_flashbang":"liu"
}
var _outside:AudioStreamPlayer3D
var _condition:=""
var _filter: AudioEffectLowPassFilter
var _pulse: float = 0
var _clock: float = 0
var _bus: int = -1
var _combo: float = 0
var _count: int = 0

func _ready() -> void:
	super()
	if _voices.is_empty(): return
	_bus = AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(_bus,"Room404Background")
	_filter = AudioEffectLowPassFilter.new()
	_filter.cutoff_hz = 20000.
	_filter.resonance = .25
	AudioServer.add_bus_effect(_bus,_filter)
	for bed: AudioStreamPlayer in _beds.values(): bed.bus = "Room404Background"
	_outside=AudioStreamPlayer3D.new()
	_outside.bus="Room404Background"
	_outside.unit_size=2.41
	_outside.max_distance=12.
	_outside.position=MAP.window
	_outside.volume_db=-58.
	add_child(_outside)
	_tv.bus = "Room404Background"
	_rain.bus = "Room404Background"
	# The original static effect is also used by the room's looping TV.
	var tv: AudioStreamWAV = _effects.crt.duplicate()
	tv.loop_mode = AudioStreamWAV.LOOP_DISABLED
	_effects.one_static = tv

func _exit_tree() -> void:
	super()
	if _bus>=0: AudioServer.remove_bus(_bus)

func play_fx(id: String, at: Vector3 = Vector3.INF, volume: float=-3.5) -> void:
	id = id.trim_prefix("sfx_")
	if not at.is_finite() and EMITTERS.has(id): at = MAP[EMITTERS[id]]
	var sample: String = FOL.get(id,id)
	var pitch: float = 0
	if id=="tv_static": sample = "one_static"
	if id in ["pencil","paper_tick","stamp_light"]: volume-=3.5
	if id=="phone_ring": volume-=4.1
	if id=="wooden_fish": pitch = 1.+.15*PowerGridManager.incense
	if id=="voxel_shatter":
		_count = mini(_count+1,5) if _combo>0 else 0
		_combo = .45
		pitch = 1.+.075*_count
	if id.begins_with("step"): pitch = randf_range(.92,1.08)
	if id=="voxel_shoot" and GlobalState.s.boss.get("gold",false):
		pitch = 1.25
	cue(sample,volume,at,pitch)

func mix(s: Dictionary, dt: float, halted: bool) -> void:
	speech.set_gain(s.options.voice)
	if _voices.is_empty(): return
	if halted != _paused:
		pause_effects(halted)
		for bed: AudioStreamPlayer in _beds.values(): bed.stream_paused = halted
	_outside.stream_paused=halted
	if halted: return
	var weather:String=s.weather if s.panel in ["play","peek","sleep"] and s.get("curtain",false) else ""
	if weather!=_condition:
		_condition=weather
		if weather in ["大风","雨夜"]:
			var loop:AudioStreamWAV=_effects["rain" if weather=="雨夜" else "wind"].duplicate()
			loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
			loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
			_outside.stream=loop
			_outside.play()
	var level:=float(s.options.sound)*.46*(.55 if speech.actor else 1.) if weather in ["大风","雨夜"] else 0.
	_outside.volume_linear=move_toward(_outside.volume_linear,level,dt*1.4)
	if _outside.playing and level==0. and _outside.volume_linear<.001:_outside.stop()
	_combo = maxf(0,_combo-dt)
	_gain = s.options.sound
	_track = ""
	if s.panel in ["intro","menu"]: _track="night"
	elif s.panel=="boss": _track="audit"
	elif s.panel in ["morning","win","finale"] and s.end_no!=6: _track="dawn"
	elif s.panel=="betrayal": _track="betrayal"
	set_intro(s.panel=="intro")
	_ambience = s.options.music * (.42 if s.panel!="boss" else .53)
	if _beds.has(_track):
		var bed: AudioStreamPlayer = _beds[_track]
		bed.pitch_scale = 1.08 if s.panel=="boss" and s.phase==3 else 1.
		if not bed.playing:
			bed.play()
			if s.panel=="boss": bed.volume_linear = _ambience
	var target: float = 450. if s.mood=="eerie" else 20000.
	_filter.cutoff_hz = lerpf(_filter.cutoff_hz,target,1.-exp(-dt*23.))
	AudioServer.set_bus_mute(_bus,s.void_audio)
	AudioServer.set_bus_volume_db(_bus,-3. if s.mood=="blackout" else 0.)
	_screen_gain = (.4 if s.ghosts.has("tv") else .12) if s.circuits.tv else 0.
	_room_level()
	for voice: Variant in _active.keys():
		if _gain<=0. or _active[voice].key=="phone_ring" and s.ringing<=0.:_stop(voice)
		elif _active[voice].key in ["pour","scrub","turn_screw"] and s.hold<=0 and s.panel=="play":_stop(voice)
		else: _effect_level(voice,_active[voice])
	_pulse -= dt
	_clock -= dt
	if s.remaining>0 and s.remaining<5. and _pulse<=0. and s.panel in ["play","peek","boss"]:
		_pulse = .35+.09*s.remaining
		play_fx("heartbeat_fast",Vector3.INF,-4.-s.remaining*1.4)
	if s.panel=="play" and _clock<=0. and not s.void_audio:
		_clock = 1.0
		play_fx("clock",Vector3(1.68,2.54,-3.87),-14.)
