extends "res://room404/world/room.gd"
## 404 Room, new single-entrance lease. The controller passes immutable facts
## into present(); only this view owns prop poses and active physics masks.
const Fixtures:=preload("res://scripts/apartment/fixtures.gd")
var fixtures:=Fixtures.new()
var looking_glass:=preload("res://scripts/apartment/looking_glass.gd").new()
const Shell := preload("res://scripts/apartment/shell.gd")
const Evidence := preload("res://scripts/apartment/evidence.gd")
const Lighting := preload("res://scripts/apartment/lighting.gd")
const Cast := preload("res://room404/world/resident_motion.gd")
const Palette := preload("res://scripts/apartment/palette_model.gd")
const ApartmentFinish := preload("res://scripts/apartment/apartment.gdshader")
const ENTRY := Vector3(0,0,3.95)
const CLOSET := Vector3(-3.3,0,2.7)
const WALL := 1
const USE := 4
const BREAKABLE := 8
const PERMANENT := {
	"tv":"Anchor_TV", "altar":"Anchor_Altar", "bed":"Anchor_Bed",
	"wardrobe":"Anchor_Wardrobe", "mirror":"Anchor_Mirror",
	"breaker":"Anchor_Breaker", "door":"Door_Main", "table":"Anchor_Table",
	"brick1":"SecretBricks_1", "brick2":"SecretBricks_2", "brick3":"SecretBricks_3",
	"west_plug":"Wall_West_Breakable",
}
const ALL_ON := {"light":true,"tv":true,"altar":true}
var _channel_key:=-100
var _mood: Lighting
var _tube: ShaderMaterial
var _candle: ShaderMaterial
var _seams: ShaderMaterial
var _meter: Label3D
var _notice: Label3D
var _dots: Array[Label3D]
var _batons: Array[Node3D]
var _traces: Array[Label3D]
var _glows: Array[StandardMaterial3D]
var _bodies: Dictionary = {}
var _presented: int = -1
var _time_open: float = 0.
var _reveal: float = 0.
var _shutter: float = 0.
var _ticks: Dictionary = {}
var _offering_elapsed: float = 0.
var _payout_elapsed: float = 0.
var _rods: Array[Node3D] = []
var _sparks: Array[Node3D] = []
var _candles: Array[MeshInstance3D] = []
var _embers: Array[Node3D] = []
var _sticks: int = 0
var _last_night: int = 0
var _opened: bool = false


func _use_legacy_flask()->bool: return false

func _ready() -> void:
	# Advance from the host's clock exclusively. Losing focus or pausing
	# cannot move a resident or advance a camera cue in the background.
	set_process(false)
	_prepare_material()
	var grain: Texture2D = _surface.get_shader_parameter("grain")
	_surface.shader = ApartmentFinish
	preload("res://scripts/apartment/finishes.gd").apply(_surface)
	_surface.set_shader_parameter("grain",grain)
	_tube = _surface.duplicate() as ShaderMaterial
	_candle = _surface.duplicate() as ShaderMaterial
	_seams = _surface.duplicate() as ShaderMaterial
	_shell()
	_objects()
	_decorate()
	fixtures.create(self)
	_characters()
	_anomalies()
	_evidence()
	_lighting()
	_index_actors()
	if DisplayServer.get_name()!="headless":looking_glass.build(_parts.mirror,_surface,_fade)
	present({"panel":"menu" if showroom else "play","night":1},0.)


func _model(key: String, at := Vector3.ZERO, angle := .0, parent := "") -> M:
	var mount: Node3D = self if parent.is_empty() else _parts[parent]
	var model: M = Palette.new(mount,key.to_pascal_case(),_surface,FONT,at,angle)
	model.root.set_meta("fade",_fade)
	_parts[key] = model.root
	return model


func _shell() -> void:
	A.base(_model("floor"))
	A.wall(_model("north",Vector3(0,0,-4)),"north")
	Shell.north_memorial(_model("lunar",Vector3(-2.5,0,-4)))
	A.wall(_model("east",Vector3(4,0,0),-90),"east")
	Shell.fixed_wall(_model("south",Vector3(0,0,4),180),true)
	Shell.door_surround(_model("south_plug",Vector3(0,0,4),180))
	Shell.shattered_edge(_model("south_damage",Vector3(0,0,4),180),1.1,3.14)
	Shell.fixed_wall(_model("west",Vector3(-4,0,0),90),false)
	var plug: M = _model("west_plug",Vector3(-4,0,.8),90)
	Shell.segment(plug,-1.5,1.5,2.8)
	plug.flush()
	Shell.shattered_edge(_model("west_damage",Vector3(-4,0,.8),90),1.5,2.8)
	A.window(_model("window",Vector3(-4,0,-.4),90))
	var door: M = _model("door",ENTRY,180)
	A.door(door,true)
	# Expand only visual geometry. BoxShape3D keeps an orthonormal basis.
	for child: Node in door.root.get_children():
		if child is StaticBody3D:
			var box: BoxShape3D = child.get_child(0).shape
			box.size.x = 1.50
		elif child is Node3D:
			child.position.x *= 1.26
			child.scale.x *= 1.26
		if child is Label3D:
			child.text = "幸福小区"
	Shell.bolt(_model("bolt",ENTRY,180))
	var roof: M = _model("roof")
	roof.b(0,3.708,0,8.4,.216,8.4,"E6DEC8",M.PAINT)
	roof.collider("wall",0,3.7,0,8.5,.2,8.5)
	roof.flush()
	A.lamp(_model("bulb",TABLE))
	var halo: M = _model("halo",TABLE)
	halo.pool(Vector3(0,2.831,0),Vector2(1.57,1.57),"FFD27D",.25,true)
	halo.pool(Vector3(0,2.831,0),Vector2(.67,.67),"FFD27D",.49,true)
	_model("base_shadow").pool(Vector3(0,-.5,0),Vector2(16,16),"232126",.90)


func _objects() -> void:
	var tv: M = _model("tv",TV)
	tv.material = _tube
	F.television(tv)
	var altar: M = _model("altar",SHRINE,-45)
	altar.material = _candle
	F.shrine(altar)
	for i: int in 3:
		var rod: Node3D = altar.root.get_node("Stick"+str(i))
		_rods.append(rod)
		_sparks.append(rod.get_node("Spark"))
	for element: Node in altar.root.get_children():
		if element is MeshInstance3D and element.material_override.billboard_mode!=BaseMaterial3D.BILLBOARD_DISABLED:
			_candles.append(element)
	F.bed(_model("bed",BED))
	F.wardrobe(_model("wardrobe",CLOSET,90))
	F.mirror(_model("mirror",MIRROR,-90))
	_meter = Shell.panel(_model("breaker",SWITCH,-90))
	var demo: M = _model("lesson",Vector3(3.812,1.923,2.3),-90)
	demo.label("关灯后　找发光的字",0,0,0,.078,"26E070",true)
	demo.pool(Vector3.ZERO,Vector2(1.16,.314),"26E070",.15,true)
	for i: int in 3:
		var lever: M = _model("lever"+str(i),Vector3(.181*(i-1),-.06,.183),0,"breaker")
		Shell.lever(lever)
		_batons.append(lever.root)
		_dots.append(lever.label("–",0,.083,.096,.04,"26E070",true))
	_date = F.table(_model("table",TABLE))
	_model("date_hit",Vector3(-.094,1.,-.405)).collider("table",0,0,0,.32,.374,.16)
	F.stool(_model("stool",Vector3(-.944,0,-.055),-14),"stool")
	F.stool(_model("stool2",SEAT,18),"stool2")
	Actors.general(_model("general",SHRINE,-45))
	Actors.pixel_general(_model("mosaic",SHRINE,-45))
	Evidence.frugal(_model("frugal",SHRINE,-45))
	Evidence.payout(_model("cash",Vector3(.013,.79,.003),29))


func _anomalies() -> void:
	Incidents.missing_table(_model("missing",TABLE))
	Incidents.ads(_model("flyer",Vector3(0,0,3.183),180),false)
	Incidents.ads(_model("pink",Vector3(0,0,3.183),180),true)
	for i: int in 3:
		var pieces: M = _model("paper"+str(i),Vector3(0,.19,3.184))
		for j: int in 9:
			var angle: float = j*2.4+i*1.7
			pieces.b(.53*sin(angle),.24*absf(sin(angle*4.7)),.28*cos(angle),.089,.012,.112,
				"2E5873" if j%2 else "FFD27D",M.PAINT,j*42.,i*33.,j*71.)
		pieces.flush(false)
	Evidence.code(_model("qr",Vector3(0,.256,3.187),180))
	_parts.qr.rotation.x = .951
	Evidence.fifth_leg(_model("fifth",Vector3.ZERO,0,"stool"))
	Evidence.white_sticks(_model("white",Vector3.ZERO,0,"altar"))
	var reach: Node3D = _parts.bill.get_node("Reach")
	for item: Node in reach.get_children():
		if item is MultiMeshInstance3D:
			item.visible = false
	var fake_hand: M = _model("fake_hand")
	Evidence.fake_hand(fake_hand)
	fake_hand.root.reparent(reach,false)
	Evidence.empty_bowl(_model("bowl",Vector3(0,.923,.288),0,"demon"))
	for band: int in 3:
		var lights: M = _model("embers"+str(band))
		Evidence.embers(lights,band)
		_embers.append(lights.root)
	for i: int in 4:
		var yaw: float = 90.*i
		var pos: Vector3 = Vector3(0,2.74,-3.63).rotated(Vector3.UP,deg_to_rad(yaw))
		Incidents.warning(_model("warning"+str(i),pos,yaw))
	# Foliage would cover the two new sockets on the north wall.
	_parts.fern.position = Vector3(-2.10,0,-3.44)


func _evidence() -> void:
	for tag: String in Evidence.BRICKS:
		var angle: float = 90. if tag=="brick1" else 0.
		var panel: M = _model(tag,Evidence.BRICKS[tag],angle)
		panel.material = _seams
		Evidence.brick(panel,tag)
		_collect_glow(panel.root)
		Evidence.cubby(_model(tag+"_open",Evidence.BRICKS[tag],angle))
	for tag: String in Evidence.TRACES:
		var spec: Array = Evidence.TRACES[tag]
		var trace: M = _model(tag,spec[0],spec[1])
		if tag=="T03":
			trace.root.rotation.x = PI*.5
		Evidence.trace(trace,tag)
		_collect_glow(trace.root)
	_notice = Evidence.placard(_model("notice",Vector3(-1.955,1.783,3.878),180))
	for seal: String in ["real","fake"]:
		Evidence.seal(_model(seal,Vector3(.34,-.333,.07),0,"notice"),seal=="real")


func _collect_glow(group: Node3D) -> void:
	for child: Node in group.get_children():
		if child is Label3D:
			_traces.append(child)
		elif child is MeshInstance3D:
			_glows.append(child.material_override)


func _lighting() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("272021")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 1.04
	_env.tonemap_white = 2.79
	_env.adjustment_enabled = true
	_env.adjustment_saturation = .94
	var atmosphere: WorldEnvironment = WorldEnvironment.new()
	atmosphere.environment = _env
	add_child(atmosphere)
	_light("bulb",Vector3(0,2.95,-.2),"FFD27D",1.8,9.5)
	_light("tv",Vector3(.2,1.05,-3.),"72B5E8",.55,4.5)
	_light("altar",Vector3(3.1,1.35,-3.2),"FF4522",.60,3.2)
	_light("green",Vector3(0,2.4,3.6),"26E070",.24,3.25)
	_lights.bulb.name = "Light_MainBulb"
	_lights.tv.name = "Light_CRT"
	_lights.altar.name = "Light_Altar"
	_lights.green.name = "Light_DoorSign"
	_lights.bulb.shadow_bias = .075
	_lights.bulb.shadow_normal_bias = .75
	_lights.bulb.shadow_opacity = .81
	_lights.bulb.shadow_blur = 1.62
	_lights.bulb.light_size = .112
	_mood = Lighting.new(_env,_lights,[_surface,_tube,_candle])


func _index_actors() -> void:
	for key: String in PERMANENT:
		_parts[key].name = PERMANENT[key]
	for key: String in _parts:
		var group: Node3D = _parts[key]
		for part: Node in group.get_children():
			if not part is StaticBody3D:
				continue
			var tag: String = part.get_meta("tag","")
			var layers: int = WALL | USE | BREAKABLE
			match tag:
				"green":
					tag = "door"
					layers = WALL | USE
				"flyer","trash":
					tag = "trash"
					layers = USE | BREAKABLE
				"floor","wall","ceiling":
					layers = WALL
				"boss":
					layers = 0
				"notice","brick1","brick2","brick3":
					layers = USE | BREAKABLE
				"T02","T03","T04","T08":
					layers = USE
				"breaker":
					layers = WALL | USE
			if tag in Fixtures.SMALL or key=="rainglass": layers=USE
			if key in ["smoke","bill","vip","premium","date_hit","fifth"]:
				layers = USE | BREAKABLE
			part.set_meta("tag",tag)
			part.set_meta("live_layers",layers)
			part.collision_mask = 0
			part.collision_layer = layers
			if not _bodies.has(key):
				_bodies[key] = []
			_bodies[key].append(part)


func _show(key: String, enabled: bool) -> void:
	var part: Node3D = _parts[key]
	if part.visible==enabled:
		return
	part.visible = enabled
	if _bodies.has(key):
		for item: StaticBody3D in _bodies[key]:
			item.collision_layer = item.get_meta("live_layers") if enabled else 0


func set_diorama(value: bool) -> void:
	if _cutaway!=value:
		_cutaway = value
		_presented = -1


func present(s: Dictionary, dt: float) -> void:
	var panel: String = s.get("panel","play")
	var night: int = s.get("night",1)
	var circuits: Dictionary = s.get("circuits",ALL_ON)
	var ghosts: Dictionary = s.get("ghosts",{})
	var phase: int = s.get("phase",0)
	var mood: String = s.get("mood","cozy")
	# The guided tour demonstrates the switches and loose flyers without
	# changing real circuit timers, trash, or the homeowner's saved discoveries.
	if panel=="intro":
		var shot: String = s.get("intro_shot","")
		var t: float = s.get("intro_t",0.)
		if shot=="breaker":
			circuits = {"light":t<.47,"tv":true,"altar":false}
			mood = "cozy" if circuits.light else "blackout"
		elif shot=="ads":
			s = s.duplicate()
			s.trash = "ads" if t>=.075 and t<.78 else ""
	var preview: bool = panel=="menu" or panel in ["win","finale"] and s.get("end_no",1)==1
	var low: bool = s.get("low",false)
	_elapsed += dt
	if night!=_last_night or preview!=_cutaway:
		_last_night = night
		_cutaway = preview
		_ticks.clear()
		_shutter = 0.
		_reveal = 0.
		_presented = -1
		_opened = false
		_sticks = 0
		_offering_elapsed = 4.
		_payout_elapsed = 0.
	_ending = panel in ["win","finale"] and s.get("end_no",1)==1
	_powered = preview or circuits.get("light",true)
	_price_alarm = mood=="overload"
	var visual_id: int = hash([night,panel,phase,ghosts,s.get("bricks"),s.get("broken"),
		s.get("anomaly"),s.get("trash"),s.get("notice"),s.get("meter"),s.get("altar_level"),
		s.get("dirt"),s.get("bagged"),s.get("vent_open"),s.get("stain"),s.get("wiped"),s.get("weather"),
		s.get("offering"),s.get("stock"),s.get("items"),s.get("slots"),s.get("intro_shot"),s.get("locked"),s.get("walnut"),circuits,mood,low])
	if visual_id!=_presented:
		_presented = visual_id
		_refresh_layout(s,ghosts,night,panel,phase)
		_mood.set_mood(mood,circuits,preview,low)
	var channel:int=s.get("channel",1)
	var tv_key:=channel+int(s.get("noise",false))*10+int(s.get("ad_on_air",false))*20
	if tv_key!=_channel_key:
		_channel_key=tv_key
		_tube.set_shader_parameter("channel",channel)
		_tube.set_shader_parameter("disturbed",s.get("noise",false))
		_tube.set_shader_parameter("advertisement",s.get("ad_on_air",false))
	_mood.advance(dt)
	if panel=="intro" and s.get("intro_shot","")=="ads":
		var burst: float = clampf((float(s.get("intro_t",.0))-.78)/.22,.0,1.)
		for i: int in 3:
			var paper: Node3D = _parts["paper"+str(i)]
			paper.visible = burst>0. and burst<1.
			paper.position = Vector3((i-1)*burst,.19+(.36+i*.17)*sin(burst*PI),3.18-.41*burst)
			paper.rotation.y = burst*(i+1)*1.54
			paper.scale = Vector3.ONE*maxf(.001,1.-smoothstep(.41,1.,burst))
	fixtures.animate(s,dt,_cutaway,phase)
	_animate_grid(s,circuits,dt)
	_animate_cast(s,dt)
	_animate_entry(dt)


func _refresh_layout(s: Dictionary, ghosts: Dictionary, night: int, panel: String, phase: int) -> void:
	var door_gone: bool = phase>=1 and not _cutaway
	var west_gone: bool = phase>=2 and not _cutaway
	var broken: Array = s.get("broken",[])
	var trash: String = s.get("trash","")
	var anomaly: String = s.get("anomaly","")
	var quality: int = 0 if _cutaway else s.get("altar_level",0)
	var notice: String = s.get("notice","")
	var betrayal: bool = panel=="betrayal"
	var intro: bool = panel=="intro"
	var active: bool = not _cutaway and not intro
	var force_guest: bool = _ending or betrayal
	var is_dark: bool = (active or intro) and not _powered
	_arrange_snapshot()
	_date.text = str(14+night)
	_show("base_shadow",_cutaway)
	for key: String in ["south","east","roof","breaker","bulb"]:
		_show(key,not _cutaway)
	_show("halo",_powered and not _cutaway)
	_show("dust",_powered and active and not s.get("low",false))
	_show("lesson",intro and is_dark and s.get("intro_shot","")=="breaker")
	for i: int in 3:
		_show("paper"+str(i),false)
	_show("south_plug",not door_gone and not _cutaway)
	_show("south_damage",door_gone)
	_show("door",not door_gone and not _cutaway)
	_show("bolt",not door_gone and not _cutaway and s.get("locked",true))
	_show("west_plug",not west_gone)
	_show("west_damage",west_gone)
	_show("bed",not ("bed" in broken and panel in ["death","fail"] and s.get("death_tag","")=="bed"))
	_show("wardrobe","wardrobe" not in broken)
	_show("window",not west_gone)
	_show("mat",trash.is_empty())
	_show("shoes",not door_gone)
	_parts.bed.position = BED + Vector3(0,0,-.7 if west_gone else .0)
	_parts.wardrobe.position = CLOSET + Vector3(0,0,.33 if west_gone else .0)
	if door_gone and not _opened:
		_time_open = 0.
	_opened = door_gone
	_show("grille",door_gone)
	_show("frame",false)
	_show("plug",false)
	_show("boss",betrayal or (intro and s.get("intro_shot","") in ["landlady","promise"]))
	_show("tv","tv" not in broken)
	_show("visitor",(_cutaway or betrayal or ghosts.has("tv")) and _parts.tv.visible)
	_show("vip",ghosts.has("tv") and not _cutaway and _parts.tv.visible)
	_show("premium",_ending)
	_show("mirror",("mirror" not in broken and not _cutaway) or _ending)
	_show("worker",_parts.mirror.visible and (ghosts.get("mirror","")=="real" or force_guest))
	_show("demon",_parts.mirror.visible and ghosts.get("mirror","")=="fake" and not force_guest)
	_show("smoke",ghosts.get("bed","")=="real" or betrayal)
	_show("bill",ghosts.get("bed","")=="fake" and not betrayal)
	_show("withdraw",false)
	_show("white",anomaly=="white")
	_show("general",quality==0)
	_show("frugal",quality==1)
	_show("mosaic",quality==2)
	_show("gold",s.get("mood","")=="gold")
	for i: int in _embers.size():
		_embers[i].visible = _parts.gold.visible and (i==0 or not s.get("low",false))
	for flame: MeshInstance3D in _candles:
		flame.visible = _cutaway or s.get("circuits",ALL_ON).get("altar",true)
	_show("stool","stool" not in broken)
	_show("stool2","stool2" not in broken)
	_show("fifth",anomaly=="stool" and _parts.stool.visible)
	_show("table",anomaly!="wire" and "table" not in broken)
	_show("date_hit",_parts.table.visible)
	_show("missing",anomaly=="wire" and "table" not in broken)
	_show("flyer",trash=="ads")
	_show("pink",trash=="pink")
	_show("qr",trash=="qr")
	_show("ceiling",s.get("walnut",false))
	_show("elder",_parts.ceiling.visible or force_guest)
	_show("walnut",_parts.ceiling.visible)
	_show("report",betrayal)
	_show("report2",betrayal)
	for key: String in ["cash","tenant","elder_body","okay","praise"]:
		_show(key,_ending)
	for i: int in 4:
		_show("warning"+str(i),_price_alarm)
	_meter.text = "%05d" % int(s.get("meter",404))
	_show("notice",not notice.is_empty() and not _cutaway and "notice" not in broken)
	_notice.text = Evidence.message(s.get("notice_text",""))
	_show("real",is_dark and notice.begins_with("NTC_REAL"))
	_show("fake",is_dark and notice.begins_with("NTC_FAKE"))
	targets.clear()
	for tag: String in ["tv","altar","wardrobe","breaker","mirror","stool","stool2"]:
		if _parts[tag].visible:
			targets[tag] = TARGETS[tag]+(_parts.wardrobe.position-CLOSET if tag=="wardrobe" else Vector3.ZERO)
	targets.bed = TARGETS.bed+(_parts.bed.position-BED)
	if _parts.bill.visible or _parts.smoke.visible:
		targets.bed = BED+Vector3(1.37,.534 if _parts.bill.visible else .29,.014)
	if _parts.table.visible or _parts.missing.visible:
		targets.table = TARGETS.table if _parts.table.visible else Vector3(0,.743,-.2)
	if _parts.door.visible:
		targets.door = Vector3(0,1.533,3.78)
	if _parts.notice.visible:
		targets.notice = Vector3(-1.955,1.783,3.802)
	if not trash.is_empty():
		targets.trash = Vector3(0,.251 if trash=="qr" else .126,3.183)
	var bricks: Array = s.get("bricks",[])
	for tag: String in Evidence.BRICKS:
		var available: bool = night>=3 and night<7 and tag in bricks and tag not in broken
		_show(tag,is_dark and available)
		_show(tag+"_open",night>=3 and night<7 and tag in broken)
		if _parts[tag].visible:
			targets[tag] = Evidence.BRICKS[tag]+(.098*(_parts[tag] as Node3D).basis.z)
	for tag: String in Evidence.TRACES:
		_show(tag,is_dark and not door_gone and (tag!="T02" or _parts.wardrobe.visible))
		if _parts[tag].visible:
			targets[tag] = Evidence.TRACES[tag][0]+(Vector3(.71,0,0) if tag=="T02" else Vector3.ZERO)


	fixtures.layout(s,_cutaway,phase)

func _animate_grid(s: Dictionary, circuits: Dictionary, dt: float) -> void:
	var lit: bool = _powered
	var tick: float = _elapsed
	for i: int in 3:
		var on: bool = circuits.get(Lighting.CIRCUITS[i],true)
		var baton: Node3D = _batons[i]
		baton.rotation.x = move_toward(baton.rotation.x,.0 if on else 2.28,dt*14.)
		_dots[i].modulate = Color("26E070") if on else Color("232126")
	_meter.modulate = Color("FF3B30") if _price_alarm else Color("FFD27D")
	if _price_alarm:
		_meter.modulate.a = .70+.25*sin(tick*TAU*(1.2 if s.get("low",false) else 14.))
		for i: int in 4:
			var crawl: Vector3 = Vector3(2.29*sin(tick*.693+i),2.75+.17*sin(tick*2.23+i),-3.622)
			_parts["warning"+str(i)].position = crawl.rotated(Vector3.UP,i*PI*.5)
	var next: float = move_toward(_reveal,.0 if lit else 1.,dt/.4)
	if next!=_reveal:
		_reveal = next
		_seams.set_shader_parameter("powered",_reveal)
		for label: Label3D in _traces:
			label.modulate.a = _reveal
			label.outline_modulate.a = _reveal
		for glow: StandardMaterial3D in _glows:
			glow.albedo_color.a = .27*_reveal
	_shutter = move_toward(_shutter,.0 if lit or s.get("hiding",false) else 1.,dt*3.)
	_parts.wardrobe.get_node("Right").rotation.y = _shutter*1.25
	var count: int = s.get("incense",0)
	if count==0 and _parts.gold.visible:
		count = 3
	if count!=_sticks:
		_sticks = count
		_offering_elapsed = 0.
	_offering_elapsed += dt
	var spot: bool = s.get("altar_level",0)==2 or _sticks>0
	for i: int in 3:
		var stick: Node3D = _rods[i]
		stick.visible = not _parts.white.visible and (not spot or i<count)
		var current: bool = spot and i==_sticks-1
		stick.position.y = 1.144+(.243*(1.-smoothstep(.0,.18,_offering_elapsed)) if current else .0)
		var spark: Node3D = _sparks[i]
		spark.visible = current and _offering_elapsed>.11 and _offering_elapsed<1.19
		if spark.visible:
			spark.position.y = .273+.153*_offering_elapsed
			spark.rotation.y = _offering_elapsed*5.15
			spark.scale = Vector3.ONE*maxf(.002,1.-smoothstep(.3,1.19,_offering_elapsed))
	if _parts.mosaic.visible:
		_parts.mosaic.rotation.z = .043*sin(floorf(_elapsed*3.)*2.)
	if _parts.gold.visible:
		_parts.gold.rotate_object_local(Vector3.BACK,.714*dt)
		_parts.gold.scale = Vector3.ONE*(1.03+.074*sin(tick*4.8))
		for band: int in _embers.size():
			_embers[band].position.y = fposmod(tick*2.8+1.57*band,4.7)-.55
			_embers[band].rotation.y = tick*.238
	if _parts.dust.visible:
		_parts.dust.rotation.y = tick*.128
		_parts.dust.position.y = 2.585+.112*sin(.91*tick)


func _animate_cast(s: Dictionary, dt: float) -> void:
	for key: String in ["visitor","worker","demon","bill","smoke","walnut","flyer","pink"]:
		_ticks[key] = float(_ticks.get(key,0.))+dt if _parts[key].visible else .0
	if _parts.boss.visible:
		Cast.landlady(_parts,s.get("intro_t",.5),true,0)
		if s.get("panel","")=="intro" and s.get("intro_shot")=="promise":
			var slip:=_parts.boss.get_node("Coat/Offer") as Node3D
			slip.position+=Vector3(-.08,-.27,-.12)
		if s.get("panel","")=="betrayal":
			_parts.boss.get_node("Coat/Offer/Lease").hide()
	if _parts.visitor.visible:
		var progress:float=s.get("intro_t",0.)*2.8 if s.get("panel")=="intro" else float(_ticks.visitor)/1.25
		Cast.television(_parts,1. if _cutaway else progress,_elapsed,0.,_ending)
	if _parts.worker.visible:
		Cast.noodles(_parts,_ticks.worker,.0,_ending)
	if _parts.demon.visible:
		Cast.impostor(_parts.demon,_ticks.demon)
	var arm_time: float = maxf(_ticks.smoke,_ticks.bill)
	Cast.bed_guest(_parts,arm_time,30.)
	if arm_time>.0:
		var arm: Node3D = _parts.bill if _parts.bill.visible else _parts.smoke
		var reach: float = clampf(floorf(arm_time*.5),.0,5.)*.054
		arm.position.x = BED.x+reach
		targets.bed.x = BED.x+1.37+reach
	if _parts.walnut.visible:
		Cast.walnut(_parts,_ticks.walnut,false,0,30.)
	if _parts.missing.visible:
		_parts.missing.position.x = .027*sin(_elapsed*31.37)
	if _parts.flyer.visible or _parts.pink.visible:
		var t: float = maxf(_ticks.flyer,_ticks.pink)
		var slide: float = smoothstep(.016,.45,t)
		for key: String in ["flyer","pink"]:
			_parts[key].position.z = 3.183+.599*(1.-slide)
	if _ending:
		_parts.wave.rotation.z = .448*sin(_elapsed*4.419)
		_parts.tenant_head.rotation.y = .162*sin(.81*_elapsed)
		_payout_elapsed += dt
		var t: float = minf(1.,_payout_elapsed/.52)
		var air: float = sin(PI*clampf((_payout_elapsed-.52)/.23,.0,1.))
		_parts.cash.position.y = .79+1.43*(1.-t*t)+.156*air


func _animate_entry(dt: float) -> void:
	if not _opened:
		return
	_time_open += dt
	var t: float = minf(1.,_time_open*2.53)
	var twist: float = 1.-(1.-t)*(1.-t)
	_parts.grille.position = Vector3(1.795*twist,1.13-1.081*twist+.642*sin(t*PI),3.315-.193*twist)
	_parts.grille.rotation = Vector3(-PI*.5*twist,PI+.422*twist,0)
