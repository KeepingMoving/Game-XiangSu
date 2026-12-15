extends Control
## Presentation-only state. The game owns all clock, inventory and outcome changes.
signal action(id:String)
signal feedback(key:String)
signal setting(key:String,value:Variant)
const Print := preload("res://room404/ui/print_shop.gd")
const Leasing := preload("res://scripts/ui/tenancy.gd")
const Field := preload("res://scripts/ui/dispatch.gd")
const Eye := preload("res://scripts/ui/peephole.gd")
const Interview := preload("res://scripts/ui/interview.gd")
const Cinema:=preload("res://scripts/ui/lease_cinema.gd")
var _movie:Cinema
const Electric:=preload("res://scripts/ui/electrics.gd")
const Findings:=preload("res://scripts/ui/findings.gd")
var _electric:Electric
const Book := preload("res://scripts/ui/notebook.gd")
const Ink:=preload("res://scripts/ui/ink.gd")
const Honors:=preload("res://scripts/ui/honors.gd")
const Resolution:=preload("res://scripts/ui/resolution.gd")
var _resolution:Resolution
const Receipt := preload("res://scripts/ui/receipt_modal.gd")
const Ending:=preload("res://scripts/ui/EndingScreen.gd")
const EndingScene:=preload("res://scenes/ui/EndingScreen.tscn")
const Files:=preload("res://scripts/finals/incident_record.gd")
var _ending:Ending
var _freeze:ImageTexture
var _focus:=Vector2(.5,.5)
var _span:=1.
var _ending_age:=0.
var _stamped:=false
var _serial:=0


var _p := Print.new(_choose)
var _lease := Leasing.new(_p)
var _stage: Control
var _field: Field
var _interview:Interview
var _eye: Eye
var _last: Dictionary
var _view := ""
var _last_case:=-1
var _key: Array = []
var _contacts := {}
var _chosen := -1
var _grid := false
var _page := 0
var _book := 0
var _honor_tab:=0
var _honor_row:=0
var _stamp:Control
var _honor:Label
var _ink:=Ink.new(_p)
var _was_unread := false
var _timer: Label
var _timer_fill: ColorRect
var _question: Button
var _monitor: Button
var _line: Label
var _drag := -1
var _from := Vector2.ZERO

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_window().focus_exited.connect(release_contacts)
	resized.connect(_resize)

func _resize()->void:
	_key.clear()

## Read the *previously presented* frame now, before any black veil or text.
## Store just one GPU texture per result; no screenshots go to the save file.
func capture_frame(source:String)->void:
	_serial+=1
	_ending_age=0.
	_stamped=false
	_focus=Vector2(.5,.5)
	_span=1.
	_freeze=null
	if not is_inside_tree() or DisplayServer.get_name()=="headless":return
	var freeze_img:Image=get_viewport().get_texture().get_image()
	if not freeze_img or freeze_img.is_empty():return
	_freeze=ImageTexture.create_from_image(freeze_img)
	if source=="peek" and is_instance_valid(_eye):
		var box:=_eye.get_global_rect()
		_focus=box.get_center()/size
		_focus.y+=.018
		_span=clampf(box.size.y*.613/size.y,.46,.668)
	elif _view=="tv" and _electric:
		_focus=(_electric.face.get_global_transform_with_canvas()*Vector2(557,425))/size
	elif _view=="jobs":
		_focus=(_stage.get_global_transform_with_canvas()*(_stage.size*.5-Vector2(311.,0)))/size
		_span=.93

func _show_record(s:Dictionary)->void:
	var row:=Files.describe(s)
	if row.is_empty():return
	if s.mobile:_p.flat(_stage,Rect2(-_stage.position/_stage.scale,size/_stage.scale),Color("0a0b0b"))
	_ending=EndingScene.instantiate()
	_stage.add_child(_ending)
	_ending.selected.connect(_choose)
	var when:String=s.get("ending_time","")
	if not when:when=s.get("fail_clock","") if s.panel=="fail" else s.clock
	if not when:when=s.clock
	_ending.present(row,_freeze,when,_focus,_span,s.mobile,s.get("taboo_index",-1)>=0 or s.panel=="fail",_ending_age)

func present(s:Dictionary,dt:float)->void:
	_last=s
	if _freeze and s.panel not in ["death","fail","betrayal","win","ending"] and not s.get("ending_id",""):
		_freeze=null
	if not is_node_ready() or size.x<1 or size.y<1: return
	var overlay:=str(s.get("overlay",""))
	var view:=overlay if overlay else str(s.get("panel","menu"))
	if size.y>size.x: view="portrait"
	var changed:=_view!=view or view=="fail" and _last_case!=int(s.receipt)
	_last_case=int(s.get("receipt",-1))
	if changed:
		release_contacts()
		_view=view
		if view=="honors":
			_honor_row=0
			_honor_tab=0
		if view in ["archive","fail"]:
			_grid=view=="archive"
			_chosen=int(s.receipt) if view=="fail" else (-1 if s.unlocked.is_empty() else int(s.unlocked[0]))
			_page=1 if _chosen>8 else 0
		if view=="book" and (_was_unread or s.get("unread",false) or s.get("note_flash",0)>0.) and not s.truth_ids.is_empty():
			_book=clampi(int(str(s.truth_ids[-1]).trim_prefix("T"))-1,0,9)
	_was_unread=bool(s.get("unread",false))
	var stamp: Array=[view,s.get("night",0),s.get("mobile",false),s.get("safe_margins",Vector4.ZERO)]
	match view:
		"peek": stamp.append_array([s.visitor.get("id",0),s.visitor.get("fake",false),s.visitor.get("variant",0)])
		"settings": stamp.append_array([s.options.get("low",false),s.options.get("quick",false)])
		"menu": stamp.append_array([s.unlocked.size(),s.get("checkpoint",false)])
		"calendar": stamp.append_array([s.flipped,s.cal_under])
		"honors": stamp.append_array([_honor_tab,_honor_row,s.final_ids.size(),s.ach_ids.size(),s.get("case_ids",[]).size()])
		"book": stamp.append_array([_book,s.truth_ids.size(),s.altar_level,s.notice,s.circuits.light,s.items.get("dumpling",0),s.get("ate",false)])
		"tv": stamp.append_array([s.visitor.get("id",0),s.visitor.get("fake",false),s.visitor.get("variant",0)])
		"drawer": stamp.append_array([s.drawer,s.slots.duplicate(),s.items.duplicate(),s.plate_time>0])
		"notice": stamp.append_array([s.notice,s.circuits.light])
		"archive": stamp.append_array([_page,_chosen,_grid])
		"ending","fail","win":stamp.append_array([_serial,s.get("ending_id",""),s.get("end_no",0)])
	if stamp!=_key:
		_key=stamp
		_build(s,changed)
	_refresh(s,dt)

func _safe(mobile:bool)->Rect2:
	var box:=Rect2(Vector2.ZERO,size)
	if not mobile: return box
	if _last.has("safe_margins"):
		var margins:Vector4=_last.safe_margins
		var safe:=box.grow_individual(-margins.x,-margins.y,-margins.z,-margins.w)
		if safe.size.x>size.x*.65 and safe.size.y>size.y*.65: return safe
	var cut:=DisplayServer.get_display_safe_area()
	var window:=get_window()
	if not cut.has_area(): return box
	var fit:=get_global_transform_with_canvas().affine_inverse()*get_viewport().get_stretch_transform().affine_inverse()
	var inside:=box.intersection(Rect2(fit*Vector2(cut.position-window.position),fit.basis_xform(Vector2(cut.size))))
	if inside.size.x<box.size.x*.75 or inside.size.y<box.size.y*.75: return box
	return inside

func _build(s:Dictionary,changed:bool)->void:
	if _stage:
		_stage.hide()
		_stage.queue_free()
	_field=null
	_eye=null
	_interview=null
	_electric=null
	_movie=null
	_resolution=null
	_ending=null
	_timer=null
	_timer_fill=null
	_line=null
	var rect:=_safe(s.mobile)
	var k:=minf(rect.size.x/1920.,rect.size.y/1080.)
	_stage=_p.layer(self,Rect2(rect.position,rect.size/k))
	_stage.pivot_offset=Vector2.ZERO
	_stage.scale=Vector2.ONE*k
	_stage.name="HUD_Mobile" if s.mobile else "HUD_Desktop"
	_stamp=null
	if not _view in ["play","boss"]:
		_stage.mouse_filter=Control.MOUSE_FILTER_STOP
	if _view in ["pause","controls","settings","calendar","power","book","tv","radio","phone","drawer","supplement","notice","jobs","honors","collection"]:
		_p.flat(_stage,Rect2(Vector2.ZERO,_stage.size),Color("0C0705B6"))
	match _view:
		"portrait":
			_p.flat(_stage,Rect2(Vector2.ZERO,_stage.size),_p.DARK)
			_p.centered(_stage,Rect2(0,_stage.size.y*.5-135,1920,270),"请旋转手机至横屏入住 404 室",104,_p.MILK)
		"menu":
			_lease.cover(_stage,s,changed)
		"play","boss":
			_field=Field.new()
			_p.place(_field,_stage,Rect2(Vector2.ZERO,_stage.size))
			_field.setup(_p,s.mobile)
			for id: String in _contacts.values(): _field.highlight(id,true)
		"pause": _lease.pause(_stage)
		"controls": _lease.controls(_stage,s.mobile)
		"settings": _lease.settings(_stage,s.options,setting.emit)
		"archive":
			Receipt.new(_p).compose(_stage,s,_chosen,_grid,_page,s.mobile or size.x<1.45*size.y,changed)
		"book": Book.new(_p).compose(_stage,s,_book)
		"jobs": Book.new(_p).jobs(_stage,s)
		"honors": Honors.new(_p).compose(_stage,s,_honor_tab,_honor_row)
		"power","radio","tv","phone":
			_electric=Electric.new(_p)
			_electric.build(_stage,s,_view,changed)
		"calendar": Findings.new(_p).calendar(_stage,s)
		"notice": Findings.new(_p).notice(_stage,s)
		"drawer": Findings.new(_p).drawer(_stage,s)
		"supplement": Findings.new(_p).supplement(_stage)
		"peek": _peek(s)
		"win","fail","ending":_show_record(s)
		"finale":
			_resolution=Resolution.new(_p)
			_resolution.cinema(_stage,s)
		"intro","death","morning","sleep","betrayal","escape":
			_movie=Cinema.new(_p)
			_movie.build(_stage,s)
	# Give keyboard traversal a neutral, visible starting point. Never put
	# Enter on a signature or a refusal when a sheet first opens.
	if not s.mobile and (_view in ["supplement","drawer","phone"] or _view=="jobs" and s.get("bedside_list",false)):
		var leave:=_stage.find_child("back",true,false) as Button
		if leave and leave.is_visible_in_tree():leave.grab_focus()
	if _view in ["book","calendar","power","drawer","supplement","phone","radio","tv","notice","jobs","honors"]:
		_timer=_p.centered(_stage,Rect2(_stage.size.x*.5-675,_stage.size.y*.5+473,1350,62),"",34,_p.GOLD)
		_outline(_timer)

func _caption(button: Variant, text:String)->void:
	if button==null or button.caption==text: return
	button.caption=text
	button.accessibility_name=text
	button.queue_redraw()

func _outline(label:Label)->void:
	label.add_theme_constant_override("outline_size",8)
	label.add_theme_color_override("font_outline_color",Color("130D0AE8"))

func _choose(id:String)->void:
	if _last.get("ending_id","") and id not in ["retry","home"]:return
	if id in ["bill","photos","prev","more"] or id.begins_with("photo_") or id.begins_with("rule_"):
		feedback.emit("journal_flip")
	elif id.begins_with("honor_") or id.begins_with("toggle_"):feedback.emit("paper_tick")
	elif id=="zoom":feedback.emit("peephole_shift")
	match id:
		"toggle_quick": setting.emit("quick",not bool(_last.options.get("quick",false)))
		"toggle_mobile": setting.emit("mobile",not bool(_last.mobile))
		"toggle_low": setting.emit("low",not bool(_last.options.low))
		"zoom":
			if _eye:_eye.zoom()
		"bill": _grid=false
		"photos": _grid=true
		"prev","more": _page=1-_page
		"album": action.emit("archive")
		"menu": action.emit("home")
		"back":
			if _view=="pause": action.emit("resume")
			else: action.emit("back")
		_:
			if id.begins_with("honor_tab_"):
				_honor_tab=int(id.right(1))
				_honor_row=0
			elif id.begins_with("honor_row_"):
				_honor_row=int(id.right(1))
			elif id.begins_with("photo_"):
				_chosen=int(id.trim_prefix("photo_"))
				_grid=false
			elif id.begins_with("rule_"):
				_book=int(id.trim_prefix("rule_"))
			else: action.emit(id)

func _peek(s:Dictionary)->void:
	if s.mobile:
		# Cover the areas outside the safe inset as well as the live UI.
		_p.flat(_stage,Rect2(-_stage.position/_stage.scale,size/_stage.scale),Color("0d1816"))
	_interview=Interview.new(_p)
	_interview.build(_stage,s)
	_eye=_interview.eye
	_line=_interview.reply
	_timer=_interview.clock
	_monitor=_interview.feed
	_timer_fill=_interview.timer_line
	_question=_interview.picks[0]

func _stamp_award(s:Dictionary)->void:
	var t:float=s.get("stamp_time",0.)
	if t<=0.:
		if _stamp:_stamp.hide()
		return
	if _stamp==null:
		_stamp=_p.layer(_stage,Rect2(0,0,363,69),-1.55)
		_p.shadow(_stamp,Rect2(0,0,363,69),Vector2(5,5))
		_ink.texture(_stamp,Rect2(0,0,363,69),5,Color("961f18"))
		_p.flat(_stamp,Rect2(9,6,344,2),Color("e7b778"))
		_p.flat(_stamp,Rect2(9,60,344,2),Color("e7b778"))
		_honor=_ink.label(_stamp,Rect2(14,0,335,69),"",29,Ink.CREAM,true,1)
	_stamp.show()
	var amount:=smoothstep(0.,.24,minf(2.2-t,t))
	_stamp.position=Vector2(_stage.size.x-404.+416.*(1.-amount),157. if _view in ["play","boss","finale"] else 25.)
	_stamp.modulate.a=amount
	_honor.text=s.stamp_text

func _refresh(s:Dictionary,dt:float)->void:
	if _ending:
		_ending_age=s.elapsed if s.panel=="ending" else _ending_age+dt
		_ending.seek(_ending_age)
		if _ending_age>=Ending.SEAL_HIT and not _stamped:
			_stamped=true
			feedback.emit("forfeit_stamp")
		return
	if _view!="peek":_stamp_award(s)
	if _movie:
		_movie.refresh(s,dt)
		return
	if _resolution:
		_resolution.refresh(s)
		return
	if _field:
		_field.update_frame(s,dt)
		return
	if _interview:
		_interview.refresh(s,dt)
		return
	if _timer: _timer.text=_threats(s)
	if _electric:
		_electric.refresh(s,dt)
		return

func _threats(s:Dictionary,include_door:bool=true)->String:
	var alerts:Array[String]=[]
	if s.get("overload",0)>0: alerts.append("电表过载   %04.1fs"%s.overload)
	if include_door and s.get("visit_time",0)>0: alerts.append("有人敲门   %04.1fs"%s.visit_time)
	for tag:String in s.get("ghost_time",{}):
		if s.ghost_time[tag]>0:
			alerts.append("%s   %04.1fs"%[{"bed":"床底","mirror":"镜中","tv":"电视"}.get(tag,"室内"),s.ghost_time[tag]])
	if _view=="power" and s.overload>0: alerts.remove_at(0)
	return "      /      ".join(alerts)

func touch_hit(point:Vector2)->bool:
	return _field!=null and _field.at(point)!=""

func release_contacts()->void:
	var was_firing:bool="fire_down" in _contacts.values()
	if _field:
		for id:String in _contacts.values(): _field.highlight(id,false)
	_contacts.clear()
	_drag=-1
	if was_firing: action.emit("fire_up")

func _input(event:InputEvent)->void:
	if not is_visible_in_tree(): return
	if _view=="archive" and (_grid or not _last.mobile):
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			_page=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else 0
			get_viewport().set_input_as_handled()
			return
		if event is InputEventScreenTouch and event.pressed:
			_drag=event.index
			_from=event.position
		if event is InputEventScreenDrag and event.index==_drag and absf(event.position.y-_from.y)>52:
			_page=1 if event.position.y<_from.y else 0
			_drag=-1
	if not _field or not _last.mobile: return
	if event is InputEventScreenDrag and _contacts.has(event.index):
		get_viewport().set_input_as_handled()
		return
	var finger:int
	var pressed:bool
	var point:Vector2
	if event is InputEventScreenTouch:
		finger=event.index
		pressed=event.pressed and not event.canceled
		point=event.position
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:
		finger=-1
		pressed=event.pressed
		point=event.position
	else:
		return
	if pressed:
		var tag:=_field.at(point)
		if tag:
			get_viewport().set_input_as_handled()
			_contacts[finger]=tag
			_field.highlight(tag,true)
			_choose(tag)
	elif _contacts.has(finger):
		var tag:=str(_contacts[finger])
		_contacts.erase(finger)
		get_viewport().set_input_as_handled()
		if tag not in _contacts.values():
			_field.highlight(tag,false)
			if tag=="fire_down": action.emit("fire_up")
