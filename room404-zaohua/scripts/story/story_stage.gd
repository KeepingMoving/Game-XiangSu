extends "res://scripts/main.gd"
## Scene adapter for the fixed seven nights. The menu owns only this story.
const Session:=preload("res://scripts/story/session.gd")
const File:=preload("res://scripts/story/lease_file.gd")
const Surface:=preload("res://scripts/story/story_screen.gd")
const CameraCuts:=preload("res://scripts/story/story_camera.gd")
const Detail:=preload("res://scripts/story/house_props.gd")
const Landing:=preload("res://scripts/story/contract_landing.gd")
const Eye:=preload("res://scripts/ui/peephole.gd")
const End:=preload("res://scenes/ui/EndingScreen.tscn")
const Mix:=preload("res://room404/audio/spatial_mix.gd")
var story:Session
var ledger:=File.new()
var ui:=Surface.new()
var props:=Detail.new()
var cinema:=preload("res://scripts/story/cinema/reel_director.gd").new()
var cuts:=CameraCuts.new()
var landing:Landing
var _door_eye:Eye
var eye:Eye:
	get:
		if _door_eye:return _door_eye
		if ui.surfaces.page=="tv" and is_instance_valid(ui.surfaces.appliance.picture):return ui.surfaces.appliance.picture
		return null
var outcome:Control
var freeze:ImageTexture
var eye_shadow:=ColorRect.new()
var _eye_signature:=""
var _revision:=-1
var _press_id:=-2
var _pressed:=""
var _was_mode:=""
var _firing:=-3
var _ready_to_inspect:=false
var _autosave:=0.
var _was_active:=false
var _last_scene:=""
var _mix_profile:=preload("res://scripts/story/story_mix.gd").new()
var _touch_moved:=false

func _ready()->void:
	# Story input runs in _input. Keep native GUI dispatch, skip Main's second pass.
	set_process_unhandled_input(false)
	GlobalState.initialize()
	GlobalState.home()
	story=Session.new(GlobalState.s)
	ledger.load_into(story)
	story.sheet.install(AudioManager.speech.library)
	story.committed.connect(_save_point)
	story.respawn.connect(_spawn)
	story.settle.connect(_capture)
	story.sound.connect(_sound)
	story.line.connect(_speech)
	ui.name="CarbonPaper"
	# The mirror camera owns layer 19. The inspection camera, like the
	# first-person camera, must never show its displaced double.
	lens.cull_mask&=~room.looking_glass.PERSON
	hud.hide()
	hud.process_mode=Node.PROCESS_MODE_DISABLED
	eye_shadow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	eye_shadow.color=Color("0a0d0e")
	eye_shadow.hide()
	$Canvas.add_child(eye_shadow)
	eye_shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$Canvas.add_child(ui)
	add_child(cinema)
	cinema.mount($Canvas,ui,lens)
	player.stepped.connect(_walk)
	player.fell.connect(_spawn)
	player.focus_filter=_interactive
	player.light_query=_lights
	player.ghost_query=_ghost
	get_window().focus_exited.connect(_lost_focus)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_quality()
	_spawn()
	props.build(room)
	if OS.has_feature("web"):
		await _prepare_story_frames()
		if not is_inside_tree():return
	_audio_route()
	_draw_frame(0.)
	if OS.has_feature("web"):
		await RenderingServer.frame_post_draw
		if not is_inside_tree():return
	elif get_tree().current_scene==self and Engine.get_process_frames()==0 and DisplayServer.get_name()!="headless":
		# Only a native cold launch. The web shell lights the same plate during
		# download and rehearsal. Embeds and a return from Classic go straight in.
		var plate=load("res://scripts/story/boot/power_on.tscn").instantiate()
		AudioManager.mix(story.s,0.,false)
		plate.lamp_lit.connect(_cold_lamp,CONNECT_ONE_SHOT)
		add_child(plate)
		await plate.finished
		if not is_inside_tree():return
	_configured=true
	print("404 WATCH READY ",ProjectSettings.get_setting("application/config/version")," CARBON · 04")
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.dispatchEvent(new Event('room404-ready'))",true)
		Zaohua.game_loaded()

func _cold_lamp()->void:
	if story.s.options.sound<=0.:return
	var view:=get_viewport().get_camera_3d()
	var at:=view.global_position-view.global_basis.z if view else Vector3.INF
	AudioManager.play_fx("lamp_wake",at,-3.,"plate")

# On the single-threaded web build the first shader compile can starve the
# mixer for an entire syllable. Rehearse behind the loader on a disconnected
# session: no save hooks, real visitors, sound, pointer capture or lease clock.
func _prepare_story_frames()->void:
	var preview:=Session.new(GlobalState.s)
	preview.night(1)
	var draft:=preview.s
	draft.mobile=DeviceAdapter.is_mobile
	draft.low=RuleNotebook.options.low
	var curtain:=ColorRect.new()
	curtain.color=Color("090d0e")
	$Canvas.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var patches:=Control.new()
	$Canvas.add_child(patches)
	$Canvas.move_child(patches,curtain.get_index())
	_warm_camera_materials(patches)
	# WebGL compiles a new lighting variant as the camera crosses the
	# threshold. Use the real edit, including its normalized camera travel.
	preview.mode("intro")
	var previous:=-1.
	for at:float in [0.,.89,1.97,4.,7.4,14.6,16.1,19.1,23.5,34.6,39.,41.64,42.12,43.7,48.1]:
		draft.age=at
		preview.Intro.tick(preview,previous,at)
		previous=at
		if at<16.:
			cinema.warm(draft.low,at)
		else:
			if cinema.outside:cinema.warm_done()
			room.present(draft,0.)
			props.present(draft,0.)
			cuts.frame(draft,lens,player.camera,0.)
			if not draft.low:cinema.interior(cuts.mark,cuts.iris)
		ui.refresh(preview,aim,0.)
		await RenderingServer.frame_post_draw
		if not is_inside_tree():return
	cinema.warm_done()
	preview.mode("room")
	draft.intro_shot=""
	draft.caption=""
	draft.mutter=0.
	room.present(draft,0.)
	props.present(draft,0.)
	cuts.frame(draft,lens,player.camera,0.)
	ui.refresh(preview,aim,0.)
	hand.configure(draft.mobile,true,false)
	hand.visible=true
	for item:String in ["thermos","tool"]:
		hand.equip(item,1,true,0.)
		hand.animate(0.,false,false)
		for i:int in 2:
			await RenderingServer.frame_post_draw
			if not is_inside_tree():return
	hand.visible=false
	# Each restored paper surface has its own glyph sizes and materials.
	# Compile them before audio unlock, with the same disconnected lease.
	for id:String in ["table","diary","book","cabinet","tv","phone","radio","breaker"]:
		if id=="book":preview.journal(id)
		elif id=="diary":
			preview.interact("table")
			preview.choose("diary")
		else:preview.interact(id)
		ui.refresh(preview,aim,0.)
		await RenderingServer.frame_post_draw
		if not is_inside_tree():return
		preview.dismiss()
	draft.event="liu"
	preview.Door.arrive(preview)
	preview.Door.open(preview)
	_door_display(draft,0.)
	ui.refresh(preview,aim,0.)
	for i:int in 2:
		await RenderingServer.frame_post_draw
		if not is_inside_tree():return
	_door_display(story.s,0.)
	patches.queue_free()
	curtain.queue_free()
	_last_loadout=[]

func _notification(what:int)->void:
	# Godot also invokes Main._notification, which already routes system Back.
	if not _configured:return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST]:
		_cache_lease()
		_release()
		if what==NOTIFICATION_APPLICATION_PAUSED:_lost_focus()

func _exit_tree()->void:
	if _configured:_cache_lease()
	if story:
		_mix_profile.stop(AudioManager.desk.ids)
		story.sheet.uninstall(AudioManager.speech.library)
	super()

func _cache_lease()->void:
	if not story:return
	if story.s.mode=="room":
		ledger.snapshot(story)
		if not ledger.save(story):push_warning("Unable to save the new tenant's current night.")

func _save_point()->void:
	if story.s.mode in ["menu","intro","breach","receipt"] or story.checkpoint.is_empty():ledger.pending={}
	if ledger.pending.get("night",0)!=story.s.night:ledger.pending={}
	if not ledger.save(story):story.hint("本次记录未能保存，请检查可用空间。")

func _spawn()->void:
	_release()
	_last_scene=""
	AudioManager.stop_speech()
	if AudioManager.speakers:AudioManager.speakers.clear()
	player.spawn(false)
	player.position=Vector3(1.48,.015,2.24)
	player.yaw=.426
	player.pitch=-.107
	player.look(Vector2.ZERO,1.)
	_ready_to_inspect=false
	fragments.reset()
	aim={"use":"","fire":"","mark":"","point":Vector3.ZERO,"item":""}
	_last_loadout=[]
	_was_mode=""
	_autosave=0.

func _interactive(id:String)->bool:
	return not story.Room.prompt(story.s,id).is_empty()

func _lights()->bool:
	return story.s.circuits.light

func _ghost(tag:String)->bool:
	return story.s.ghosts.has(tag)

func _walk(id:String)->void:
	var s:=story.s
	if id.begins_with("step") and s.stain and player.position.distance_to(room.targets.get("stain",Vector3.INF))<.91:id="wet_step"
	AudioManager.play_fx(id,Vector3.INF,-6.)

func _audio_route()->void:
	var s:=story.s
	var scene:String="interrupt" if s.mode=="breach" else s.panel
	if _last_scene==scene:return
	_mix_profile.start(AudioManager.desk.ids)
	AudioManager.scene_enter(scene)
	_last_scene=scene

func _sound(id:String,at:String)->void:
	_audio_route()
	if id in ["tuner_lock","reel_drag"] and story.s.radio==0:return
	if id=="wall_ring" and story.s.ringing<=0.:return
	if id=="dial_return" and not story.s.off_hook:return
	var pos:Vector3=room.targets.get(at,AudioManager.MAP.get(at,Vector3.INF))
	if at=="inside":pos=player.global_position+Vector3(.04,1.37,-.65)
	# The exterior and ending sets have their own listener and Foley.
	if story.s.mode=="film" or (story.s.mode=="intro" and story.s.age<16.):pos=Vector3.INF
	var gain:float=-4. # The dedicated door bus owns knock gain.
	if id=="channel_cut" and story.s.event=="lu":gain=-.5
	AudioManager.play_fx(id,pos,gain,"hold" if id in ["mop_stain","vent_turn","fog_glass","offer_rub","pour_flask"] else "")

func _speech(who:String,words:String,src:String)->void:
	_audio_route()
	# The film editor places each recorded line on its actor's entrance.
	if story.s.mode=="film" and words:return
	story.sheet.deliver(AudioManager,who,words,src,story.s.ask)

func _layout()->void:
	super()
	if _configured:_release()

func _lost_focus()->void:
	if not _configured:return
	_release()
	if not story.s.paused and story.s.mode not in ["menu","shoes","breach","receipt"]:
		story.pause()
		_mouse()

func _release()->void:
	_holding=false
	_tap=false
	_pressed=""
	_press_id=-2
	_firing=-3
	pad.reset()
	if ui:ui.pressed=""
	if story:story.cancel_hold()
	AudioManager.cancel_cues("hold")
	player.clear_input()

func _control()->bool:
	return _configured and not _is_portrait and story.exploring() and not ui.options_open and not ui.controls_open

func _capture()->void:
	var tex:=get_viewport().get_texture()
	if DisplayServer.get_name()=="headless" or not tex:return
	var img:=tex.get_image()
	if img and not img.is_empty():
		freeze=ImageTexture.create_from_image(img)

func _set_option(id:String,value:Variant)->void:
	if id not in RuleNotebook.options:return
	RuleNotebook.options[id]=value
	if id=="mobile":DeviceAdapter.select(value)
	if id=="low":_quality()
	story.s.options=RuleNotebook.options
	story.s.mobile=DeviceAdapter.is_mobile
	story.s.low=RuleNotebook.options.low
	_adjusting=.42

func _menu(id:String)->void:
	var s:=story.s
	match id:
		"new":
			if not story.checkpoint.is_empty():
				story.show("new_run","重新签约？","会从第一夜重新入住。\n已解锁的成就和结局保留。",[["start","签一份新租约"],["return","先不签"]])
			else:command("start")
		"continue_run":ledger.resume(story)
		"gallery":story.show("dossier","","")
		"prologue":story.replay(0)
		"failures":_failure_file(0)
		"medals":story.Diary.listing(story,"awards",0)
		"album":
			var rows:Array=[]
			for i:int in 6:
				var ok:bool=i+1 in story.history.cases
				rows.append(["ending"+str(i+1),"%02d　"%[i+1]+(story.book.cases[i] if ok else "未归档"),"",ok])
			rows.append(["gallery","返回"])
			story.show("record","退租记录","",rows,"四栋　／　档案室")
		"close","return","back":story.clear()
		_:
			if id.begins_with("more_failures_") and story.option(id)>=0:_failure_file(int(id.get_slice("_",2)))
			elif id.begins_with("folio:") and story.option(id)>=0:story.Diary.act(story,id)
			elif id.begins_with("ending") and story.option(id)>=0:
				var n:=int(id.right(1))
				story.replay(n)

func _failure_file(index:int)->void:
	var found:Array=story.history.failures.duplicate()
	found.reverse()
	var pages:=maxi(1,ceili(found.size()/12.))
	var entries:=PackedStringArray()
	for i:int in range(index*12,mini(found.size(),index*12+12)):
		entries.append("No. %02d　　%s"%[found.size()-i,found[i]])
	var rows:Array=[["gallery","翻回档案袋"]]
	if pages>1:rows.push_front(["more_failures_"+str((index+1)%pages),"换一页"])
	story.show("failures","违约档案","\n".join(entries),rows,"第 %d / %d 页"%[index+1,pages])

func command(id:String)->void:
	if not _configured or _is_portrait and id!="fire_up":return
	var s:=story.s
	if id=="fire_up":
		_holding=false
		_firing=-3
		if not _tap:
			story.cancel_hold()
			AudioManager.cancel_cues("hold")
		return
	if s.mode=="receipt":
		if s.age<1.08:return
		if id=="retry":
			ledger.pending={}
			story.retry()
			_save_point()
		elif id=="home":story.home()
		else:return
		_mouse()
		return
	if s.mode=="breach" or s.mode=="sleep":return
	if ui.controls_open:
		if id in ["return","back","pause","dismiss","controls"]:
			ui.controls_open=false
			story.revision+=1
			_sound("journal_flip","")
		return
	if id=="controls" and (s.mode=="menu" or s.paused):
		ui.controls_open=true
		story.revision+=1
		_sound("journal_flip","")
		return
	if ui.options_open:
		if id in ["return","back","pause","dismiss","options"]:
			ui.options_open=false
			story.revision+=1
		elif id=="low":_set_option("low",not s.options.low)
		elif id=="touch":_set_option("mobile",not s.mobile)
		elif id.begins_with("more_") or id.begins_with("less_"):
			var key:=id.substr(5)
			_set_option(key,clampf(s.options[key]+(.05 if id.begins_with("more") else -.05),0.,1.))
		_mouse()
		return
	if id=="options" and (s.mode=="menu" or s.paused):
		ui.options_open=true
		story.revision+=1
	elif s.paused:
		match id:
			"pause","back","return":story.pause()
			"home":_cache_lease();story.home()
			"restart":
				if s.replay:story.back_to_album()
				else:ledger.pending={};story.retry();_save_point()
	elif id=="start" and s.mode=="menu":
		ledger.pending={}
		story.start()
		_sound("rental_keys","")
	elif s.mode=="menu":
		_sound("menu_clasp","")
		_menu(id)
	elif s.mode=="shoes":
		if id=="turn_out":story.choose(id)
	elif id=="pause":story.pause()
	elif id=="back" and not s.delay:
		story.close()
	elif id=="skip":story.skip()
	elif id=="dismiss" and s.mode=="room":story.dismiss()
	elif id=="use" and _control():
		# Looking and confirming can happen between two physics ticks.
		if s.event=="drama" or s.hand=="tool":aim=_current_aim()
		story.interact(aim.use)
	elif id=="jump" and _control() and not s.hiding:player.jump()
	elif id=="fire_down" and _control() and not s.hiding:
		_holding=true
		_tap=true
	elif id.begins_with("slot_") and _control():
		var slot:int=(s.selected+(1 if id=="slot_next" else 3))%4 if id in ["slot_next","slot_prev"] else int(id.right(1))
		_release()
		story.select(slot)
	elif id=="monitor" and s.mode=="peek" and s.delay==0.:
		if s.night<4:story.hint("三台的监控还没接通。",2.8)
		elif not s.circuits.tv:story.hint("电视没通电。",2.8)
		else:
			s.monitor=not s.monitor
			story.fx("cctv_relay","door")
			if s.event=="copy" and s.monitor:
				story.mark("seen")
				s.cue="三台拍到了他藏在背后的左手。红色的柄。"
	elif id=="zoom" and eye:eye.zoom()
	elif id=="hear" and s.mode=="peek" and s.delay==0. and s.event!="guard":
		story.fx("answer_leaf")
		var role:String=story.dialogs.get(s.event,{}).get("actor",s.event)
		if s.event=="lu" and s.turn==0:role="landlady"
		_speech(role,s.dialogue,"door")
	elif id=="leave" and s.mode=="peek":story.Door.leave(story)
	elif id=="book" and story.exploring():story.journal(id)
	elif id=="book" and s.mode=="room" and s.page==id:story.dismiss()
	elif not s.mode=="film" or s.age>=.84:story.choose(id)
	story.sync()
	if not _control():_release()
	_mouse()

func _input(event:InputEvent)->void:
	if not _configured or _is_portrait:return
	var s:=story.s
	if s.mode=="receipt":
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:command("home")
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code:int=event.keycode
		var handled:=true
		match code:
			KEY_ESCAPE:command("back")
			KEY_F:
				if s.mode=="peek":command("monitor")
			KEY_V:
				if s.mode=="peek" and s.page=="talk":command("hear")
			KEY_KP_0,KEY_KP_1,KEY_KP_2,KEY_KP_3,KEY_KP_4,KEY_KP_5,KEY_KP_6,KEY_KP_7,KEY_KP_8,KEY_KP_9:
				if s.page=="phone" and s.label=="拨号盘":command("key"+str(code-KEY_KP_0))
			KEY_TAB:
				if s.mode=="room":
					if s.page=="book" or s.page=="journal" or s.page=="papers" or s.page=="history":command("dismiss")
					else:command("book")
			KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT:
				if ui.nav:
					var delta:=1 if code in [KEY_DOWN,KEY_RIGHT] else -1
					var i:=ui.nav.find(ui.hover)
					ui.hover=ui.nav[posmod(i+delta,ui.nav.size()) if i>=0 else 0]
			KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE:
				if _control():command("jump" if code==KEY_SPACE else "use")
				elif not s.paused and s.page=="phone" and s.label=="拨号盘" and code in [KEY_ENTER,KEY_KP_ENTER]:command("call")
				elif s.mode=="intro" and not s.paused:command("skip")
				elif ui.revision==story.revision and not ui.nav.is_empty():
					var sel:String=ui.armed if ui.armed else ui.hover
					if not sel or sel not in ui.nav:
						sel=s.list[0][0] if s.list and s.list[0][0] in ui.nav and not ui.options_open and not s.paused else ui.nav[0]
					if s.mode in ["peek","table","audit","roll"] and s.list.size()>1 and not ui.hover and not ui.armed:
						ui.hover=sel
					else:command(sel)
			KEY_0,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:
				var num:int=code-KEY_0
				if _control() and num in [1,2,3,4]:command("slot_"+str(num-1))
				elif s.page=="phone" and s.label=="拨号盘":command("key"+str(num))
				elif s.page=="phone" and num==0 and s.label!="拨号盘":command("zero")
				elif s.page=="operator" and s.label=="0　/　内线":command("dial0"+str(num))
				elif num>0 and num<=s.list.size() and not s.paused and not ui.options_open:command(s.list[num-1][0])
			KEY_BACKSPACE:
				if s.page=="phone" and s.label=="拨号盘":command("erase")
			_:handled=false
		if handled:get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if _slide_option(event.position,-1):return
		if _control() and not s.mobile and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not s.hiding:
			player.look(event.screen_relative,.00245*_sensitivity())
		else:ui.hover=ui.hit(event.position)
		return
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			command("book" if _control() else "back")
			return
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			command("slot_next" if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else "slot_prev")
			return
		if event.button_index!=MOUSE_BUTTON_LEFT:return
		if _control() and not s.mobile:
			if event.pressed and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
				return
			command("fire_down" if event.pressed else "fire_up")
			return
		_pointer(event.position,event.pressed,-1,false)
	elif event is InputEventScreenTouch:
		# A release can belong to the gesture that dismissed the cold plate.
		if event.pressed and not s.mobile:_set_option("mobile",true);_mouse()
		if not _pointer(event.position,event.pressed,event.index,true) and _control():pad.accept(event,player)
	elif event is InputEventScreenDrag:
		if s.queued=="still" and event.screen_relative.length()>3.:_touch_moved=true
		if event.index==_press_id:
			_slide_option(event.position,event.index)
			return
		if _control():pad.accept(event,player)

func _slide_option(pos:Vector2,pointer:int)->bool:
	if pointer!=_press_id or not _pressed.begins_with("bar_") or _revision!=story.revision:return false
	if not ui.options_open or _pressed not in ui.hits:return false
	var rect:Rect2=ui.hits[_pressed]
	_set_option(_pressed.substr(4),clampf((pos.x/ui.u-rect.position.x)/rect.size.x,.0,1.))
	return true

func _pointer(pos:Vector2,down:bool,pointer:int,touchscreen:bool)->bool:
	var id:=ui.hit(pos)
	if not down and pointer==_firing:
		command("fire_up")
		ui.pressed=""
		_press_id=-2
		return true
	if down:
		if not id:return false
		if _press_id!=-2:return true
		_press_id=pointer
		_pressed=id
		ui.pressed=id
		_revision=story.revision
		if _slide_option(pos,pointer):return true
		if id=="fire":
			_firing=pointer
			command("fire_down")
		return true
	if pointer!=_press_id:return false
	var slider:=_slide_option(pos,pointer)
	_press_id=-2
	ui.pressed=""
	if slider or not id or id!=_pressed or _revision!=story.revision:return true
	var s:=story.s
	var choice:bool=s.mode in ["peek","table","audit","roll"] or s.page in ["mat","mirror","strip","sleep","new_run"] or id=="skip_ad"
	if s.page=="bed":choice=id in ["accept","decline"]
	if s.page=="draft":choice=id!="close"
	if (touchscreen or s.mobile) and choice and not s.paused and story.option(id)>=0 and s.list.size()>1:
		if ui.armed!=id:
			ui.armed=id
			ui.hover=id
			story.fx("answer_leaf")
			return true
	ui.armed=""
	command(id)
	return true

func _current_aim()->Dictionary:
	var point:=player.scan(room.targets,story.s.mobile)
	if story.s.hand=="tool":
		# Both inputs and their prompts use the same visible contact. Keep
		# ordinary aim assist for unobstructed objects and other equipment.
		var visible_tags:Dictionary={}
		for key:String in ["use","item","fire"]:
			var tag:String=point[key]
			# A physical hit on a visible edge is enough. Only an assisted
			# candidate needs another sight line to its center.
			if tag==point.mark or not story.Room.can_clear(story.s,tag):continue
			if not tag in visible_tags:
				visible_tags[tag]=room.targets.has(tag) and player.visible_contact(tag,room.targets[tag])
			if not visible_tags[tag]:point[key]=""
	return story.Room.focus(story.s,point,player.camera.global_position,player.REACH_V4)

func _physics_process(dt:float)->void:
	if not _configured or _is_portrait:return
	var s:=story.s
	if s.paused:return
	_wait=maxf(0.,_wait-dt)
	var active:bool=_control() and not s.hiding
	if active:
		player.advance(dt,_sensitivity())
		aim=_current_aim()
		if s.night==7:
			if player.position.z<2.84 or absf(player.position.x)>1.32:_ready_to_inspect=true
			if _ready_to_inspect and player.position.z>3.22 and absf(player.position.x)<.93:
				_ready_to_inspect=false
				story.Court.begin(story)
				active=false
		if active and (_holding or _tap) and _wait<=0.:
			_tap=false
			var tag:String=aim.get("item","")
			if not tag:tag=aim.use
			if s.hand=="tool" and aim.fire.begins_with("brick"):tag=aim.fire
			var charge:int=s.f.get("tool_uses",0)
			story.use(tag,dt)
			if s.f.get("tool_uses",0)<charge:
				hand.fire()
				fragments.beam(player.camera.global_transform*Vector3(.27,-.18,-.63),aim.point,false)
				AudioManager.play_fx("voxel_shoot",Vector3.INF,-9.)
				if tag.begins_with("brick") and tag in room.targets:fragments.burst(aim.point,27,"brick")
			if s.hold<=0.:
				_holding=false
				_wait=.18
				if hand.held.visible:hand.held.act()
		elif not _holding:story.cancel_hold()
	elif _was_active:_release()
	_was_active=active
	fragments.advance(dt)
	var moved:=player.moving if active else false
	if s.queued=="still":
		if s.mobile and _touch_moved:moved=true
		for key:int in [KEY_W,KEY_A,KEY_S,KEY_D]:
			if Input.is_key_pressed(key):moved=true
	story.advance(dt,aim.get("mark","") if active else "",moved)
	_touch_moved=false
	if active:
		_autosave+=dt
		if _autosave>=35.:
			_cache_lease()
			_autosave=0.

func _door_display(s:Dictionary,dt:float)->void:
	ui.camera_rect=Rect2()
	var live:bool=(s.mode=="peek" and not s.hiding or (s.mode=="breach" and s.page=="talk")) and s.visitor
	eye_shadow.visible=live
	if not live or not is_instance_valid(ui) or DisplayServer.get_name()=="headless":
		if _door_eye:
			_door_eye.hide()
			_door_eye.queue_free()
			_door_eye=null
			_eye_signature=""
		return
	var key:=str([s.event,s.mobile])
	if _eye_signature!=key:
		if _door_eye:_door_eye.hide();_door_eye.queue_free()
		_door_eye=Eye.new()
		var window_span:Vector2=get_viewport().get_visible_rect().size
		_door_eye.size=Vector2.ONE*minf(window_span.y*1.086,window_span.x*.654)
		_eye_signature=key
		$Canvas.add_child(_door_eye)
		$Canvas.move_child(_door_eye,ui.get_index())
		_door_eye.setup(s.visitor.get("id",0),s.visitor.get("fake",false),s.mobile,4,false)
		_door_eye.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_door_eye.set_taped(s.taped)
	var size:=get_viewport().get_visible_rect().size
	var d:=minf(size.y*1.086,size.x*.654)
	if _door_eye.size!=Vector2(d,d):
		_door_eye.size=Vector2(d,d)
		_door_eye.set_taped(s.taped)
	_door_eye.position=Vector2(size.x*.361-d*.5,size.y*.489-d*.5)
	if s.mode=="breach":_door_eye.interrupt(smoothstep(.19,.56,s.age))
	else:
		if s.taped!=_door_eye._taped:_door_eye.set_taped(s.taped)
		_door_eye.update_frame(dt,s.monitor,0.,AudioManager.speech.openness() if AudioManager.speech.bus==Mix.BEHIND else 0.)
		if s.monitor:
			if not _door_eye.enlarged and not _door_eye._taped:_door_eye._pic.position=Vector2(.025*d,.297*d)
			ui.camera_rect=Rect2(_door_eye.position+_door_eye._pic.position,_door_eye._pic.size)

func _ending(s:Dictionary)->void:
	if s.mode=="receipt":
		if not outcome:
			outcome=End.instantiate()
			$Canvas.add_child(outcome)
			outcome.selected.connect(command)
			var origin:=Vector2(.361,.49) if s.cut and s.visitor else Vector2(.5,.5)
			outcome.present(story.receipt,freeze,s.clock,origin,.97,s.mobile,true,s.age)
		else:outcome.seek(s.age)
	elif outcome:
		outcome.hide()
		outcome.queue_free()
		outcome=null
		freeze=null

func _process(dt:float)->void:
	if not _configured:return
	if _adjusting>0.:
		_adjusting-=dt
		if _adjusting<=0.:RuleNotebook.save()
	_draw_frame(dt)

func _draw_frame(dt:float)->void:
	var s:=story.s
	s.options=RuleNotebook.options
	s.mobile=DeviceAdapter.is_mobile
	s.low=s.options.low
	var stopped:bool=_is_portrait or s.paused
	var t:float=0. if stopped else dt
	var stage_mode:String=s.mode
	if stage_mode!=_was_mode:
		if _was_mode=="peek" and stage_mode!="breach":AudioManager.end_interview()
		if stage_mode=="room" and story.s.night==7 and _was_mode=="menu":_ready_to_inspect=false
		if not _control():_release()
		_was_mode=stage_mode
	_audio_route()
	if stage_mode=="receipt" or (stage_mode=="peek" and not s.hiding) or (stage_mode=="breach" and s.visitor and s.page=="talk"):
		get_viewport().disable_3d=true
	else:get_viewport().disable_3d=false
	var trial:bool=stage_mode in ["audit","roll"]
	if cinema.frame(s,stopped):
		room.hide()
		props.hero.person.hide()
		props._portrait_light.hide()
		if landing:landing.hide()
	elif stage_mode not in ["receipt","breach"]:
		room.visible=not trial
		if landing:landing.visible=trial
		if trial:
			if not landing:
				landing=Landing.new()
				add_child(landing)
				landing.build(room,story.book.roll)
			landing.frame(lens,s,t,AudioManager.speech.openness() if AudioManager.speech.actor=="landlady" else 0.)
		else:
			var display:Dictionary=s
			if stage_mode=="menu":
				display=s.duplicate()
				display.panel="menu"
				display.mood="cozy"
				display.circuits={"light":true,"tv":true,"altar":not s.cover}
			elif stage_mode=="sleep" and s.unfinished and s.age>=story.Rest.IMPACT:
				# The flying grille and corridor light are confined to this shot.
				display=s.duplicate()
				display.phase=1
				display.circuits={"light":false,"tv":false,"altar":s.circuits.altar}
				display.mood="blackout"
			s.tenant_lips=AudioManager.speech.openness() if AudioManager.speech.actor=="tenant" and s.speaker=="我" else 0.
			room.present(display,t)
			props.present(s,t)
			if stage_mode=="menu":lens.frame(display,player.camera,room.targets,t)
			else:
				cuts.frame(s,lens,player.camera,t)
				if stage_mode=="intro" and not s.low:cinema.interior(cuts.mark,cuts.iris)
			room.looking_glass.frame(player.camera,s,t)
			room.set_speech(AudioManager.speech.actor,AudioManager.speech.openness())
	_door_display(s,t)
	_ending(s)
	if s.mode!="breach":
		hand.visible=_control() and not s.hiding
		pad.visible=hand.visible and s.mobile
		if s.get("supper_left",0.)>0.:hand.visible=false
	if hand.visible:
		var payload:=[s.mobile,s.circuits.light,false]
		if _last_loadout!=payload:
			hand.configure(s.mobile,s.circuits.light,false)
			_last_loadout=payload
		hand.equip(s.hand,s.items.get(s.hand,1),s.circuits.light,s.hold)
		hand.animate(t,player.moving,false)
	if s.mode=="room":
		s.prompt=story.Room.prompt(s,aim.use)
		s.verb=story.Room.item_hint(s,aim.get("item",""))
		s.aim_item=aim.get("item","")
		s.hold_seconds=story.Room.duration(s,s.aim_item)
	var spoken:String=AudioManager.speech.key_id
	ui.answering=story.sheet.lead_text if spoken in story.sheet.lead_keys else ""
	ui.aside=story.sheet.aside_text if spoken in story.sheet.aside_keys else ""
	ui.refresh(story,aim,t)
	AudioManager.mix(s,dt,stopped)
	_mouse()
