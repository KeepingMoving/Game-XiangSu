extends Control
## Field-only instruments. Read the live session; all actions go back to the scene owner.
signal action_requested(id: String)
signal walking_changed(axis: Vector2)

const Frame = preload("res://remnant/ui/hud_frame.gd")
const Pad = preload("res://remnant/ui/direction_pad.gd")
const Map = preload("res://remnant/ui/station_map.gd")
const Prompt = preload("res://remnant/ui/world_prompt.gd")
const Objects = preload("res://remnant/world_interaction.gd")
const Desk = preload("res://remnant/ui/desk_view.gd")
const PORTRAIT = preload("res://remnant/ui/art/cheng_qian.webp")
const GEAR = preload("res://remnant/ui/art/loadout.webp")
const GOLD := Color("#e7bf79")
const BONE := Color("#f2ebda")
const AQUA := Color("#88dbc8")
const MUTED := Color("#b9b4a1")
const RED := Color("#d9684c")
const REGIONS := {"gun":Vector2i(0,0),"fire":Vector2i(1,0),"jade":Vector2i(0,1),"compass":Vector2i(1,1)}

var minimap := Map.new()
var prompt := Prompt.new()
var health := ProgressBar.new()
var endurance := ProgressBar.new()
var energy: Array[ColorRect]=[]
var hp_text: Label
var area_text: Label
var goal: Label
var objective_detail: Label
var timer: Label
var lamp: Button
var ammo: Label
var weapon: Label
var gear_slots: Array[TextureRect]=[]
var gear_names: Array[Label]=[]
var keyline: Label
var subtitle: Label
var gun: TextureRect
var status: Label
var reload_button: Button
var _hud_reticle := Vector2(-100,-100)
var _hit := false
var _target_camera: Camera3D
var _target_point := Vector3.ZERO
var _texture_regions := {}

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for id: String in REGIONS:
		var tex:=AtlasTexture.new()
		tex.atlas=GEAR
		tex.region=Rect2(Vector2(REGIONS[id])*240,Vector2(240,240))
		_texture_regions[id]=tex
	var shade:=ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var lens:=ShaderMaterial.new()
	lens.shader=preload("res://remnant/ui/lens_shade.gdshader")
	shade.material=lens
	_build_vitals()
	_build_navigation()
	_build_loadout()
	add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var radio:=_place(Control.new(),self,Rect2(-230,-96,460,45),Vector2(0.5,1))
	subtitle=_label(radio,Rect2(0,0,460,45),14,BONE)
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode=TextServer.AUTOWRAP_ARBITRARY

func _place(node: Control, host: Control, bounds: Rect2, anchor := Vector2.ZERO) -> Control:
	host.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	node.anchor_left=anchor.x
	node.anchor_right=anchor.x
	node.anchor_top=anchor.y
	node.anchor_bottom=anchor.y
	node.offset_left=bounds.position.x
	node.offset_top=bounds.position.y
	node.offset_right=bounds.end.x
	node.offset_bottom=bounds.end.y
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return node

func _frame(pos: Rect2, anchor := Vector2.ZERO) -> Control:
	return _place(Frame.new(),self,pos,anchor)

func _label(parent: Control,bounds: Rect2,px: int,tint: Color,caption := "") -> Label:
	var label:=Label.new()
	_place(label,parent,bounds)
	label.text=caption
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",tint)
	label.add_theme_color_override("font_outline_color",Color("#121819e6"))
	label.add_theme_constant_override("outline_size",3)
	return label

func _texture(parent: Control, bounds: Rect2, source: Texture2D) -> TextureRect:
	var v:=TextureRect.new()
	v.texture=source
	v.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	v.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(v,parent,bounds)
	return v

func _meter(node: ProgressBar,parent: Control,rect: Rect2,tint: Color) -> void:
	_place(node,parent,rect)
	node.show_percentage=false
	for type in ["background","fill"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("#322c27") if type=="background" else tint
		style.set_border_width_all(1)
		style.border_color=Color("#937651") if type=="background" else tint.lightened(0.15)
		node.add_theme_stylebox_override(type,style)

func _command(host: Control,bounds: Rect2,caption: String,id: String,hint: String) -> Button:
	var button:=Button.new()
	_place(button,host,bounds)
	button.text=caption
	button.mouse_filter=Control.MOUSE_FILTER_STOP
	button.focus_mode=Control.FOCUS_NONE
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.tooltip_text=hint
	button.add_theme_font_size_override("font_size",11)
	button.add_theme_color_override("font_color",GOLD)
	button.add_theme_color_override("font_hover_color",Color.WHITE)
	var normal:=StyleBoxFlat.new()
	normal.bg_color=Color("#151a18e8")
	normal.set_border_width_all(1)
	normal.border_color=Color("#79694f")
	button.add_theme_stylebox_override("normal",normal)
	var hovered:=normal.duplicate() as StyleBoxFlat
	hovered.bg_color=Color("#39372b")
	button.add_theme_stylebox_override("hover",hovered)
	button.add_theme_stylebox_override("pressed",hovered)
	button.pressed.connect(func():action_requested.emit(id))
	return button

func _hotspot(host: Control,bounds: Rect2,id: String,hint: String) -> void:
	var hit:=Button.new()
	_place(hit,host,bounds)
	hit.flat=true
	hit.focus_mode=Control.FOCUS_NONE
	hit.mouse_filter=Control.MOUSE_FILTER_STOP
	hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	hit.tooltip_text=hint
	for state in ["normal","hover","pressed","focus"]:
		hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	hit.pressed.connect(func():action_requested.emit(id))

func _build_vitals() -> void:
	var plate:=_frame(Rect2(15,16,232,65))
	_texture(plate,Rect2(4,4,57,57),PORTRAIT)
	_label(plate,Rect2(71,4,57,21),16,BONE,"程潜")
	hp_text=_label(plate,Rect2(118,5,102,18),12,BONE)
	hp_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_meter(health,plate,Rect2(71,29,149,7),Color("#bf553f"))
	_meter(endurance,plate,Rect2(71,39,149,3),Color("#c1a266"))
	_label(plate,Rect2(71,45,33,15),10,MUTED,"灵韵")
	for i in 3:
		var pip:=ColorRect.new()
		_place(pip,plate,Rect2(111+i*13,49,7,7))
		pip.pivot_offset=Vector2.ONE*3.5
		pip.rotation=PI/4
		energy.append(pip)
	status=_label(plate,Rect2(157,44,63,15),11,RED)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var task:=_frame(Rect2(15,89,236,75))
	area_text=_label(task,Rect2(10,5,216,18),13,GOLD)
	goal=_label(task,Rect2(10,25,216,22),14,BONE)
	objective_detail=_label(task,Rect2(10,47,215,19),12,MUTED)

func _build_navigation() -> void:
	var chart:=_frame(Rect2(-171,16,155,133),Vector2(1,0))
	_place(minimap,chart,Rect2(5,5,145,100))
	timer=_label(chart,Rect2(10,106,91,20),13,GOLD)
	_command(chart,Rect2(102,106,45,20),"线路","map","查看路线与撤离条件")
	_label(chart,Rect2(124,6,19,18),11,BONE,"N")
	_hotspot(chart,Rect2(4,4,147,100),"map","打开车站线路")
	var walk:=_frame(Rect2(15,-73,206,59),Vector2(0,1))
	var pad:=Pad.new()
	_place(pad,walk,Rect2(6,8,65,44))
	pad.mouse_filter=Control.MOUSE_FILTER_STOP
	pad.axis_changed.connect(func(axis: Vector2):walking_changed.emit(axis))
	keyline=_label(walk,Rect2(79,5,124,22),11,BONE)
	lamp=_command(walk,Rect2(79,30,73,21),"手电","torch_click","切换手电，扫过物件可见反光")
	_command(walk,Rect2(156,30,40,21),"暂停","pause","暂停行动")

func _build_loadout() -> void:
	var kit:=_frame(Rect2(-290,-83,275,69),Vector2(1,1))
	gun=_texture(kit,Rect2(7,11,56,46),_texture_regions.gun)
	weapon=_label(kit,Rect2(66,4,90,18),11,MUTED)
	ammo=_label(kit,Rect2(65,18,98,28),21,BONE)
	_command(kit,Rect2(66,46,50,17),"行囊","bag","打开行囊和任务专槽")
	reload_button=_command(kit,Rect2(8,47,49,16),"换弹","reload_click","装填当前武器")
	for i in 2:
		var x:=159+i*55
		var icon:=_texture(kit,Rect2(x,6,41,39),null)
		gear_slots.append(icon)
		gear_names.append(_label(kit,Rect2(x-1,46,54,15),10,GOLD))
		_hotspot(kit,Rect2(x-3,4,52,60),"relic_click/"+str(i),"使用此栏装备的奇物")

func update_readings(game, session, keys, mission: String, transmission: String) -> void:
	var actor=session.walker
	hp_text.text="HP  %d / 100" % actor.hp
	health.value=actor.hp
	endurance.value=actor.stamina
	status.text="流血" if actor.bleeding else ("蹲行" if actor.crouched else "")
	for i in energy.size(): energy[i].color=AQUA if i<game.relic_charges else Color("#3e514a")
	area_text.text="◇  青铜诡面站   /   "+Desk.visit_name(game.visit)
	var lines:=mission.split(" · ",true,1)
	goal.text=lines[0].strip_edges()
	objective_detail.text=lines[1].strip_edges() if lines.size()>1 else session.area_name()
	var seconds:=ceili(game.time_left)
	timer.text="%02d:%02d   %s" % [seconds/60,seconds%60,"坍塌" if game.sealed else "剩余"]
	timer.modulate=RED if game.time_left<60 else Color.WHITE
	keyline.text="%s%s%s%s / 方向键 移动" % [keys.key_name("up"),keys.key_name("left"),keys.key_name("down"),keys.key_name("right")]
	lamp.text="%s 手电 · %s" % [keys.key_name("torch"),"亮" if actor.lamp_on else "灭"]
	lamp.modulate=Color.WHITE if actor.lamp_on else Color("#aebcb8")
	weapon.text=actor.weapon_name
	reload_button.text=keys.key_name("reload")+" 换弹"
	if actor.is_reloading(): weapon.text="正在装填…"
	gun.visible=actor.weapon_name=="老式左轮"
	ammo.text="%02d / %d" % [actor.ammo,actor.reserve]
	ammo.modulate=RED if actor.ammo==0 else Color.WHITE
	for i in 2:
		var id: String=game.profile.equipped[i]
		var wait:=ceili(float(game.cooldowns.get(id,0)))
		gear_slots[i].texture=_texture_regions.get(id)
		gear_slots[i].modulate=Color("#7d8a85") if wait>0 else Color.WHITE
		var hotkey: String=keys.key_name("relic1" if i==0 else "relic2")
		gear_names[i].text=hotkey+" "+("%ds"%wait if wait>0 else {"fire":"胸针","jade":"镇魂玉","compass":"罗盘","":"空槽"}.get(id,""))
	subtitle.text=transmission
	if game.shaft_state=="running" and not game.sealed:
		subtitle.text="坚守装置   %d s   ·   %s" % [ceili(game.shaft_left),"返回四米内" if game.away_time>=2 else "保持在四米内"]
	var contact: String=session.hold_id if session.hold_id else session.closest()
	var reflection := false
	if contact.is_empty():
		contact=session.light_contact()
		reflection=not contact.is_empty()
	if contact:
		var point: Vector3=session.landmarks[contact]
		_target_camera=actor.camera
		_target_point=point
		var duration: float=game.interaction_seconds(contact)
		var caption: String=Objects.LABELS.get(contact,contact)
		if reflection: caption="反光 · "+caption
		elif duration>0.0: caption="长按 · "+caption
		prompt.update_target(actor.camera.unproject_position(point),caption,"" if reflection else keys.key_name("interact"),reflection,session.held/duration if session.hold_id and duration>0 else 0.0)
	else:
		_target_camera=null
		prompt.update_target(Vector2.ZERO,"","",false,0)
	_hit=session.hit_time>0
	var tracks: Array=[]
	for enemy in session.enemies.values():
		if not is_instance_valid(enemy): continue
		if game.monitor_left>0 and session.station.area_at(enemy.position) in ["C1","C2"]:
			tracks.append(enemy.position)
	var marks: Array=[]
	for id in Objects.MINIMAP_IDS:
		if session.available(id):
			var at: Vector3=session.landmarks[id]
			if session.explored.has(Vector2i(floori(at.x/5),floori(at.z/5))): marks.append({"position":at})
	if session.beacon_left>0 and session.landmarks.has(session.beacon_id):
		var at: Vector3=session.landmarks[session.beacon_id]
		marks.append({"position":at})
		subtitle.text="罗盘指向%s  ·  %d m" % [Objects.LABELS[session.beacon_id],roundi(actor.position.distance_to(at))]
	if minimap.walls.is_empty(): minimap.walls=session.station.map_walls()
	minimap.refresh(actor.position,actor.aim_direction(),marks,tracks,session.explored)
	queue_redraw()

func _process(_delta: float) -> void:
	if not is_visible_in_tree(): return
	if is_instance_valid(_target_camera) and _target_camera.is_inside_tree():
		var at:=_target_camera.unproject_position(_target_point)
		if at.distance_squared_to(prompt.anchor)>0.04:
			prompt.anchor=at
			prompt.queue_redraw()
	var cursor:=get_local_mouse_position()
	if cursor.distance_squared_to(_hud_reticle)>0.2:
		_hud_reticle=cursor
		queue_redraw()

func _draw() -> void:
	if not Rect2(Vector2.ZERO,size).grow(-6).has_point(_hud_reticle): return
	if get_viewport().gui_get_hovered_control()!=null: return
	var ink:=Color("#f8e9c6ad") if not _hit else RED
	for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		draw_line(_hud_reticle+d*5,_hud_reticle+d*10,Color("#091211"),3)
		draw_line(_hud_reticle+d*5,_hud_reticle+d*10,ink,1)
