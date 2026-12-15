extends "res://room404/audio/soundscape.gd"
## Apartment sound director. Gameplay owns all outcomes and event timing.
signal effect_started(key:String,scope:String,channel:String,player:Node)
const Mix:=preload("res://room404/audio/spatial_mix.gd")
const Bank:=preload("res://room404/audio/field_bank.gd")
const DOOR_KNOCKS:=["knock_normal","knock_heavy","knock_guard"]
const Layers:=preload("res://room404/audio/room_layers.gd")
const Speakers:=preload("res://room404/audio/program_speakers.gd")
const StoryScore:=preload("res://room404/audio/story_score.gd")
const ScorePlayer:=preload("res://room404/audio/score_player.gd")
const ROUTING:={
	"click":"menu_clasp","paper_tick":"answer_leaf",
	"foley_step":"terrazzo_step","footstep_tile":"terrazzo_step","jump":"jump_push","land":"jump_land",
	"breaker_clank":"grid_toggle","paper_flip":"journal_flip","truth_unlock":"unlock","voxel_shoot":"zap",
	"voxel_shatter":"chips","heartbeat_fast":"danger_pulse","overload_alarm":"grid_overload",
	"tv_static":"channel_cut","vip_popup":"ad_jam","bsod_glitch":"altar_fault","wooden_fish":"altar_tap",
	"angel_choir":"altar_restored","noodle_slurp":"mirror_meal","glass_scratch":"glass_stress",
	"bed_creak":"bed_warning","wechat_pay":"debit","ad_printer":"ad_spit","keyboard_mech":"keyboard",
	"stamp_slam":"forfeit_stamp","alarm_clock_0700":"morning_alarm","jumpscare_sting":"breach_crack",
	"door_kick_boom":"audit_entry","wall_smash":"wall_collapse","sound_light_click":"hall_light",
	"rgb_flashbang":"flash_relay","walnut_bonk":"walnut_roll","cash_ding":"refund","phone_ring":"wall_ring",
	"pour":"pour_flask","scrub":"mop_stain","pencil":"pencil_sign"
}
const DEVICE_KEYS:=["wall_ring","lift","hang","dial_contact","dial_return","disconnect","busy_line",
	"dial_tone","channel_cut","signal_drop","tuner","tuner_lock","tv_off","tv_on","tube_snap","ad_jam","cctv_relay",
	"tape_end","show_room","radio_click"]
# The two-second receipt cut retains the material which caused the loss.
const RECEIPT_FX:={"00":"furniture_split","02":"ad_jam","G01":"signal_drop","03":"altar_tap",
	"G04":"altar_fault","04":"mirror_meal","08":"glass_stress","05":"bed_warning",
	"07":"bed_token","G03":"spring_back","09":"ad_spit","10":"mutation_shift",
	"11":"lock_pick","12":"grid_overload","13":"keyboard","V01":"door_unchain",
	"V06":"guard_rail","16":"abacus"}
const MAP := {
	"door":Vector3(0,1.35,3.85),"tv":Vector3(.2,1.12,-3.25),"bed":Vector3(-3.1,.41,-.4),
	"mirror":Vector3(3.7,1.2,-.4),"altar":Vector3(3.3,1.12,-3.4),"grid":Vector3(3.8,1.45,2.3),
	"phone":Vector3(1.87,1.452,3.875),"window":Vector3(-3.69,1.95,-.4),"radio":Vector3(-3.4,.97,-2.108),
	"west":Vector3(-4,1.4,.8),"liu":Vector3(-6.2,1.5,6.6),
	"lamp":Vector3(.2,3.,-.4),"wardrobe":Vector3(-2.75,1.15,2.7),"table":Vector3(0,.89,-.2),
	"vent":Vector3(3.91,2.15,1.03),"desk":Vector3(3.59,.61,1.07),"coat":Vector3(-2.68,1.33,3.13),
	"bin":Vector3(-1.87,.28,3.42),"strip":Vector3(-.83,.09,-2.87),"cabinet":Vector3(.88,.4,-3.1),
	"clock":Vector3(1.688,2.54,-3.87),"ceiling":Vector3(-1.1,3.96,.73),"pipe":Vector3(3.86,2.9,-.83),
	"outside":Vector3(-1.33,.8,5.45),"kitchen":Vector3(-4.19,1.73,-2.73)
}
var layers:Layers
var _hand:AudioStreamPlayer3D
var _hold_id:=-1
var _dial_left:=0.
var _foot:=0
var desk:=Mix.new()
var field:=Bank.new()
var _impact:AudioStreamPlayer3D
var _wall_call:AudioStreamPlayer3D
var _stage:="menu"
var speakers:Speakers
var _story_music:=ScorePlayer.new()
var _in_story:=false
var _combo: float = 0
var _count: int = 0

func _emitter(radius:float,pan:float)->AudioStreamPlayer3D:
	var source:=AudioStreamPlayer3D.new()
	source.unit_size=radius
	source.panning_strength=pan
	source.attenuation_filter_db=0.
	_attach(source)
	source.finished.connect(_retire.bind(source))
	return source

func _ready()->void:
	_legacy_layers=false
	super()
	# The main scene calls mix() once per frame instead of the legacy tour clock.
	set_process(false)
	speech.completed.connect(_end_line)
	speech.gesture.connect(_gesture)
	if _voices.is_empty():return
	desk.build()
	speakers=Speakers.new()
	speakers.build(self,speech.library,MAP)
	speech.bus=Mix.VOICE
	_impact=_emitter(5.5,.66)
	_wall_call=_emitter(4.7,.78)
	for key:String in field.groups:_effects[key]=field.groups[key]
	for key:String in DOOR_KNOCKS:field.sample(key,1)
	if OS.has_feature("web"):
		# Warm the first interaction without drawing from the variation bag.
		for key:String in ["room_hum","tube_idle","menu_clasp","rental_keys"]:
			for i:int in int(field.groups[key].count):field.sample(key,i+1)
		for shot:Array in GlobalState.SHOTS:
			speech.library.fetch(shot[0] if shot[0] else "st_"+shot[3])
		speech.library.fetch("dv_news_01")
	for bed:AudioStreamPlayer in _beds.values():bed.bus=Mix.MUSIC
	_story_music.build(self)
	_hand=_emitter(4.,.66)
	layers=Layers.new()
	layers.build(self,field,MAP)

func _exit_tree()->void:
	super()
	desk.release()

func scene_enter(id:String)->void:
	if _stage=="interrupt" and id=="ending":
		_stage=id
		return # The two cutoff transients must finish over black.
	var lens:bool=_stage in ["peek","play"] and id in ["peek","play"] and id!=_stage
	_stage=id
	set_intro(id=="intro")
	stop_speech()
	cancel_cues("gesture")
	if lens:return
	if speakers:speakers.clear()
	for player:Variant in _active.keys():_stop(player)
	if layers:layers.clear(id in ["play","intro","sleep","morning"])
	_hold_id=-1
	_dial_left=0.
	desk.reset()
	if id in ["menu","fail","win","finale"] and GlobalState.s.get("end_no",0)==6:
		for bed:AudioStreamPlayer in _beds.values():bed.stop()
	_combo=0.
	_count=0

func breach(code:String,tag:String)->void:
	var detail:String="strip_fault" if tag=="strip" else RECEIPT_FX.get(code,"")
	if code=="V06" and GlobalState.s.visitor.get("id",0)==8:detail="rental_keys"
	if detail:play_fx(detail,Vector3.INF,-5.5,"receipt")
	if code!="00":play_fx("breach_crack",Vector3.INF,-8.,"receipt")

func hold(job:Array,at:Vector3)->void:
	var serial:int=job[1]
	if job[0]=="start":
		cancel_cues("hold")
		_hold_id=serial
		play_fx(job[2],at,-3.,"hold")
	elif serial==_hold_id:
		cancel_cues("hold")
		_hold_id=-1

func next_shot(key:String)->void:
	# A skip removes all outstanding one-shots. The record keeps spinning.
	speech.cut()
	for player:Variant in _active.keys():
		if _active[player].intro:_stop(player)
	match key:
		"room":play_fx("contract_open",Vector3.INF,-10.)
		"offer","landlady":play_fx("pencil_sign",Vector3.INF,-10.)
		"promise":play_fx("rental_keys",Vector3.INF,-9.)
		"tv":play_fx("channel_cut",Vector3.INF,-9.)
		"shoes":play_fx("clothes",Vector3.INF,-7.)

func depart(key:String)->void:
	if speech.scope=="local" and speech.actor==key:speech.end("local")
	cancel_cues("ghost_"+key)

func _end_line(key:String)->void:
	# Do not shout "now" if the player is already clearing the contract.
	if key=="st_nut" and _stage=="boss" and GlobalState.s.boss.get("clearing",false):
		speech.end("corridor",true)
		return
	if _stage!="play" or GlobalState.s.overlay!="phone":return
	if key=="dv_out_unavailable":play_fx("busy_line")
	elif key in ["dv_out_missing","dv_out_accepted"]:play_fx("disconnect")

func cancel_cues(scope:String)->void:
	if not scope:return
	for player:Variant in _active.keys():
		if _active[player].scope==scope:_stop(player)

func _effect_level(player:Variant,entry:Dictionary)->void:
	# The mixer applies ducking once per bus, not once per source and again per bus.
	_level(player,entry.level*_gain)

func _field_take(key:String)->AudioStreamWAV:
	return field.pick(key) if field.groups.has(key) else _legacy_take(key)

func _play(key:String,db:float,point:Vector3,pitch:float,scope:String)->void:
	if _paused or _gain<=0. or _voices.is_empty():return
	if not _effects.has(key):
		push_warning("Unmapped apartment sound "+key)
		return
	var bus:=Mix.WORLD if point.is_finite() else Mix.FOLEY
	var player:Variant=null
	if key in DOOR_KNOCKS and scope!="receiver":
		bus=Mix.DOOR
		player=_impact
		db=-.35
		scope="door"
	elif key=="inner_knock":
		# A warning inside the apartment. Keep its 3D emitter out of the
		# hallway filter and the speech duck on incidental room sounds.
		bus=Mix.INSIDE
	elif scope=="hold":
		player=_hand
		if not point.is_finite():
			var camera:=get_viewport().get_camera_3d()
			point=camera.global_position-camera.global_basis.z if camera else Vector3.ZERO
	elif key=="wall_ring":
		player=_wall_call
		scope="ring"
		bus=Mix.MECHANICAL
	elif key in DEVICE_KEYS:bus=Mix.MECHANICAL
	var clip:=_field_take(key)
	if not clip:return
	if player==_impact:desk.reserve(clip.get_length()-.15)
	_start_take(key,clip,db,point,pitch,player,bus,scope)
	if effect_started.has_connections():
		if not player:player=_sources[_positional] if point.is_finite() else _voices[_cursor]
		effect_started.emit(key,scope,bus,player)

func play_fx(id:String,at:Vector3=Vector3.INF,volume:float=-3.5,scope:String="")->void:
	id=id.trim_prefix("sfx_")
	var sample:String=ROUTING.get(id,id)
	if id=="phone_guard":
		sample="knock_guard"
		scope="receiver"
	elif _stage in ["ending","interrupt"]:scope="receipt"
	var pitch:=0.
	if id in ["step1","step2","step3"]:
		sample="corridor_step" if _stage in ["boss","finale"] else "terrazzo_step"
		_foot+=1
		if _foot%3==0 and _stage in ["play","boss"]:_play("clothes",-18.,Vector3.INF,1.,"")
	if sample=="dial_contact":
		cancel_cues("dial")
		cancel_cues("receiver")
		_dial_left=.095
		scope="dial"
	elif sample=="dial_return":
		_dial_left=0.
		cancel_cues("dial")
		scope="dial"
	elif sample in ["hang","disconnect","lift","busy_line","dial_tone"]:
		if sample in ["hang","disconnect"]:
			cancel_cues("receiver")
			cancel_cues("dial")
			_dial_left=0.
		scope="receiver"
	elif scope not in ["receipt","corridor"] and sample in ["signal_drop","channel_cut","cctv_relay","show_room","tube_snap","ad_jam","tv_on"]:
		if sample in ["signal_drop","channel_cut","cctv_relay"]:cancel_cues("television")
		scope="television"
	elif sample in ["tuner","tuner_lock","radio_click","tape_end"]:scope="tuner"
	elif sample in ["keyboard","lock_pick","ad_spit"]:scope="threat"
	elif sample in ["bed_cough","bed_token"]:scope="ghost_bed"
	elif sample in ["mirror_empty","mirror_meal"]:scope="ghost_mirror"
	elif sample=="tv_occupant":scope="ghost_tv"
	if field.groups.has(sample):
		var spec:Dictionary=field.groups[sample]
		if scope!="receiver" and not at.is_finite() and MAP.has(spec.at) and _stage not in ["interrupt","ending","finale","betrayal","escape","intro","win","death"]:
			at=MAP[spec.at]
		volume+=float(spec.level)
		pitch=1.
	if sample=="wall_ring":volume-=3.8
	if sample=="altar_tap":pitch=1.+.043*PowerGridManager.incense
	if id=="voxel_shatter":
		_count=mini(_count+1,5) if _combo>0. else 0
		_combo=.45
		pitch=1.+.052*_count
	if id=="voxel_shoot" and GlobalState.s.boss.get("gold",false):pitch=1.25
	_play(sample,volume,at,pitch,scope)

func mix(s:Dictionary,dt:float,halted:bool)->void:
	speech.set_gain(s.options.voice)
	if speakers:speakers.update(dt,s.options.voice,halted,s.overlay)
	if _voices.is_empty():return
	_gain=clampf(s.options.sound,0.,1.)
	if halted!=_paused:
		pause_effects(halted)
		layers.set_paused(halted)
		_story_music.set_paused(halted)
		for music:AudioStreamPlayer in _beds.values():music.stream_paused=halted
	if halted:return
	desk.advance(s,dt,speech.busy(),speakers.busy(),get_viewport().get_camera_3d(),MAP.door)
	layers.update(s,dt,self)
	_score(s,dt)
	_combo=maxf(0.,_combo-dt)
	if _dial_left>0.:
		_dial_left-=dt
		if _dial_left<=0. and s.overlay=="phone":play_fx("dial_return")
	for voice:Variant in _active.keys():
		var entry:Dictionary=_active[voice]
		var ended:bool=entry.scope=="ring" and s.ringing<=0.
		ended=ended or (entry.scope=="television" and not s.circuits.tv)
		ended=ended or (entry.scope=="pulse" and s.remaining<=0.)
		if _gain<=0. or ended:_stop(voice)
		else:_effect_level(voice,entry)

func _score(s:Dictionary,dt:float)->void:
	var story:bool=s.get("story",false)
	if story!=_in_story:
		_in_story=story
		if story:
			for music:AudioStreamPlayer in _beds.values():music.stop()
		else:_story_music.clear()
	if story:
		_track=StoryScore.cue(s)
		_story_music.update(s,dt,_track,speakers.busy(),_impact.playing)
		return
	_track=""
	if s.panel in ["intro","menu"]:_track="night"
	elif s.panel=="boss":
		# Wind down before any phase-three timeout. Even one queued audio
		# block must not cross into the silent renewal scene. No outcome hint.
		if s.phase!=3 or s.boss.get("timer",1.)>.11:_track="audit"
	elif s.panel in ["morning","win","finale"] and s.end_no not in [5,6]:_track="dawn"
	elif s.panel=="betrayal":_track="betrayal"
	for key:String in _beds:
		var music:AudioStreamPlayer=_beds[key]
		var level:float=s.options.music
		if key=="night":level*=.24 if s.panel=="intro" else .43
		elif key=="audit":
			level*=.52
			if s.panel=="boss" and s.phase==3:
				level*=smoothstep(.14,.68,float(s.boss.get("timer",1.)))
		elif key=="betrayal":level*=.41
		else:level*=.36
		if key!=_track:level=0.
		if key==_track and not music.playing:
			music.volume_db=-80.
			music.play()
		if not music.playing:continue
		music.pitch_scale=1.08 if key=="audit" and s.phase==3 else 1.
		var rate:=.27 if key=="night" and not _track else .87
		music.volume_linear=move_toward(music.volume_linear,level,dt*rate) if s.options.music>0. else 0.
		if key!=_track and (music.volume_linear<.0001 or (key=="audit" and s.panel=="boss")):music.stop()

func _gesture(key:String)->void:
	play_fx(key,MAP.door,-2.5,"gesture")

func end_interview()->void:
	speech.end("door")
	cancel_cues("gesture")

func interview(job:Array)->void:
	if _paused:return
	cancel_cues("gesture")
	var ask:String=job[0]
	var reply:String=job[1]
	var dialogue:Array=[]
	if ask:dialogue.append([ask,Mix.VOICE])
	if GlobalState.s.options.voice<=0. and reply.begins_with("@"):
		_gesture(reply.substr(1))
		return
	dialogue.append([reply,Mix.BEHIND])
	speech.sequence("goodbye" if job[2] else "door",dialogue,84)

func say(key:String)->void:
	if _paused:return
	var panel:String=GlobalState.s.panel
	var rank:int=100 if panel in ["death","intro","escape","finale","betrayal"] else 60
	var owner:="story" if rank==100 else "local"
	if key.begins_with("hw_") or key.begins_with("put_"):rank=24
	if key=="now":rank=92
	if key in ["st_power","st_fee","st_left","st_liu","st_tv","st_nut","st_dumpling"]:rank=72
	if panel=="boss":
		speech.exchange(key,Mix.VOICE,rank)
		return
	if panel=="intro":speech.cut()
	speech.sequence(owner,[[key,Mix.VOICE]],rank)

func program(job:Array)->void:
	var device:String=job[0]
	var key:String=job[1]
	if device=="phone":
		cancel_cues("ring")
		if not key:
			cancel_cues("receiver")
			speech.end("phone")
			return
		var call:Array=[]
		if key=="dv_out_accepted":call.append(["dv_out_report",Mix.VOICE])
		call.append([key,Mix.PHONE])
		speech.sequence("phone",call,94,.21)
	elif speakers:
		if device=="tv" and not key and not PowerGridManager.circuits.tv:
			cancel_cues("television")
			cancel_cues("ghost_tv")
			if speech.actor=="tv" and speech.scope=="local":speech.end("local")
		speakers.tune(device,key,float(job[2]))

func leave_game()->void:
	scene_enter("")
	_story_music.clear()
	_in_story=false
	for music:AudioStreamPlayer in _beds.values():music.stop()
	if speakers:speakers.clear()
	if layers:layers.clear()
