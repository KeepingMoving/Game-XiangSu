extends Node3D
## Room 404 · view and collision owner. Game rules and input never depend on an animation.
const M = preload("res://room404/world/model.gd")
const A = preload("res://room404/world/architecture.gd")
const F = preload("res://room404/world/furnishings.gd")
const Decor = preload("res://room404/world/dressing.gd")
const Actors = preload("res://room404/world/cast.gd")
const Incidents = preload("res://room404/world/incidents.gd")
const Motion = preload("res://room404/world/room_motion.gd")
const Finish = preload("res://room404/world/surface.gdshader")
const FONT = preload("res://room404/assets/sans.ttf")
const TABLE := Vector3(0,0,-.2)
const TV := Vector3(.2,0,-3.55)
const SHRINE := Vector3(3.3,0,-3.4)
const BED := Vector3(-3.2,0,-.4)
const MIRROR := Vector3(3.88,0,-.4)
const SWITCH := Vector3(3.9,1.45,2.3)
const RED := Vector3(-2.5,0,-3.945)
const GREEN := Vector3(0,0,3.945)
const HOLE := Vector3(-.8,3.6,-1.2)
const BOSS := Vector3(0,0,3.245)
const SEAT := Vector3(.859,0,.311)
const CLOCK_POSITION := Vector3(1.688,2.537,-3.872)
const TARGETS := {
	"green": Vector3(0,1.42,3.795), "red": Vector3(-2.5,1.38,-3.793),
	"tv": Vector3(.142,1.218,-3.168), "altar": Vector3(3.064,1.247,-3.164),
	"bed": Vector3(-2.522,.581,-.4), "wardrobe": Vector3(-2.748,1.147,2.7),
	"mirror": Vector3(3.757,1.212,-.4), "breaker": Vector3(3.676,1.465,2.228),
	"table": Vector3(-.094,1.001,-.381), "stool": Vector3(-.944,.36,-.055),
	"stool2": Vector3(.859,.36,.311),
}
@export_group("照明")
@export_range(.0,6.) var bulb_energy := 1.21
@export_range(.0,1.) var ambient_energy := .33
@export_range(.0,2.) var crt_energy := .41
@export_range(.0,2.) var incense_energy := .27
@export_range(.0,2.) var exit_energy := .34
@export_group("画面")
@export var showroom := false

var targets: Dictionary = TARGETS.duplicate()
var _parts := {}
var _lights := {}
var _state := {}
var _destroyed := {}
var _cutaway := false
var _env: Environment
var _surface: ShaderMaterial
var _fade: GradientTexture2D
var _date: Label3D
var _elapsed := .0
var _stage := .0
var _price_alarm := false
var _powered := true
var _base_brightness := 1.
var _hue := Color.WHITE
var _ending := false
var _motion: Motion
var _mouths: Dictionary[String,Node3D] = {}
var _speaker: Node3D


func _ready() -> void:
	_prepare_material()
	_shell()
	_objects()
	_decorate()
	_characters()
	_anomalies()
	_lighting()
	_motion = Motion.new(_parts,_lights)
	_cutaway = showroom
	sync({"night":1,"events":[1],"resolved":[],"power":true,"panel":"menu" if showroom else "play"})


func surface_material() -> ShaderMaterial:
	return _surface


func _prepare_material() -> void:
	_surface = ShaderMaterial.new()
	_surface.shader = Finish
	var rand := RandomNumberGenerator.new()
	rand.seed = 404
	var pixels := PackedByteArray()
	pixels.resize(256*256)
	for i in pixels.size():
		pixels[i] = rand.randi() % 256
	var img := Image.create_from_data(256,256,false,Image.FORMAT_L8,pixels)
	_surface.set_shader_parameter("grain",ImageTexture.create_from_image(img))
	var blend := Gradient.new()
	blend.offsets = PackedFloat32Array([.0,.13,.35,.61,1.])
	blend.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.91),Color(1,1,1,.58),
			Color(1,1,1,.18),Color(1,1,1,0)])
	_fade = GradientTexture2D.new()
	_fade.width = 128
	_fade.height = 128
	_fade.gradient = blend
	_fade.fill = GradientTexture2D.FILL_RADIAL
	_fade.fill_from = Vector2(.5,.5)
	_fade.fill_to = Vector2(.5,1.)


func _model(key: String, at := Vector3.ZERO, angle := .0, parent := "") -> M:
	var mount: Node3D = self if parent.is_empty() else _parts[parent]
	var m := M.new(mount,key.to_pascal_case(),_surface,FONT,at,angle)
	m.root.set_meta("fade",_fade)
	_parts[key] = m.root
	return m


func _shell() -> void:
	A.base(_model("floor"))
	A.lower_floor(_model("lower"))
	A.wall(_model("north",Vector3(0,0,-4)),"north")
	A.wall(_model("west",Vector3(-4,0,0),90),"west")
	A.wall(_model("south",Vector3(0,0,4),180),"south")
	A.wall(_model("east",Vector3(4,0,0),-90),"east")
	A.window(_model("window",Vector3(-4,0,-.4),90))
	A.door(_model("red",RED),false)
	A.door(_model("green",GREEN,180),true)
	A.landing(_model("balcony",RED+Vector3(0,0,-.344)),false)
	A.landing(_model("landing",GREEN+Vector3(0,0,.344),180),true)
	var roof := _model("roof")
	roof.b(0,3.708,0,8.4,.216,8.4,"DECFB6",M.PAINT)
	roof.collider("roof",0,3.7,0,8.5,.2,8.5)
	roof.flush()
	A.lamp(_model("bulb",TABLE))
	var aura := _model("halo",TABLE)
	aura.pool(Vector3(0,2.831,0),Vector2(1.57,1.57),"FFBC46",.29,true)
	aura.pool(Vector3(0,2.831,0),Vector2(.669,.669),"FFCA59",.58,true)
	var shade := _model("base_shadow")
	shade.pool(Vector3(0,-.5,0),Vector2(16,16),"0C0809",.9)


func _objects() -> void:
	F.television(_model("tv",TV))
	F.shrine(_model("altar",SHRINE,-45))
	F.bed(_model("bed",BED))
	F.wardrobe(_model("wardrobe",Vector3(-3.3,0,2.7),90))
	F.mirror(_model("mirror",MIRROR,-90))
	F.breaker(_model("breaker",SWITCH,-90))
	F.handle(_model("handle",Vector3(.074,0,.188),0,"breaker"))
	_date = F.table(_model("table",TABLE))
	F.stool(_model("stool",Vector3(-.944,0,-.055),-14),"stool")
	F.stool(_model("stool2",SEAT,18),"stool2")
	Actors.general(_model("general",SHRINE,-45))
	Actors.pixel_general(_model("mosaic",SHRINE,-45))


func _use_legacy_flask()->bool: return true

func _decorate() -> void:
	Decor.entry_mat(_model("mat",Vector3(0,0,3.302)))
	Decor.shoes(_model("shoes",Vector3(1.007,0,3.499),12))
	Decor.cases(_model("cases",Vector3(-3.553,0,-3.65),17))
	Decor.plant(_model("fern",Vector3(2.17,0,-3.571)))
	Decor.stool_fan(_model("fan",Vector3(3.571,0,3.579),-126))
	Decor.clock_face(_model("clock",CLOCK_POSITION))
	if _use_legacy_flask():
		Decor.cylinder(_model("thermos",Vector3(-3.15,.0,1.047)))
	Decor.dust(_model("dust",Vector3(0,2.639,-.2)))


func _characters() -> void:
	Actors.tv_resident(_model("visitor",TV))
	Actors.vip(_model("vip",TV))
	Actors.vip(_model("premium",TV),true)
	Actors.noodle_worker(_model("worker",MIRROR,-90),false)
	var head := _model("worker_head",Vector3(0,1.482,.104),0,"worker")
	head.root.scale = Vector3(.93,.92,.68)
	Actors.face(head,"ECC19F","27232A","worker")
	head.flush()
	Actors.noodle_worker(_model("demon",MIRROR,-90),true)
	Actors.hand(_model("smoke",BED),false)
	Actors.hand(_model("bill",BED),true)
	Actors.forearm(_model("withdraw",BED))
	Actors.elder_hole(_model("ceiling",HOLE))
	var elder := _model("elder",HOLE+Vector3(0,-.302,0))
	elder.root.rotation.x = 1.16
	Actors.face(elder,"D9AC85","C9BDA7","elder")
	elder.flush()
	Actors.walnut(_model("walnut",Vector3(-.888,.297,-1.283)))
	Actors.landlord(_model("boss",BOSS,180))
	var aunt := _model("aunt",Vector3(0,2.349,.026),0,"boss")
	aunt.root.scale = Vector3.ONE*1.34
	Actors.face(aunt,"EEB28B","49293D","landlord")
	aunt.flush()
	_mouths["landlady"] = aunt.root.get_node("Mouth")
	_mouths["tv"] = _parts.visitor.get_node("Torso/Head/Mouth")
	_mouths["mirror"] = head.root.get_node("Mouth")
	_mouths["elder"] = elder.root.get_node("Mouth")
	Actors.winner(_model("tenant",SEAT,24))
	Actors.elder_body(_model("elder_body",Vector3(-2.54,0,1.283),56))
	Actors.wave(_model("wave",Vector3(.402,1.184,.035),0,"elder_body"))
	Actors.all_good(_model("okay",BED))
	Actors.thumbs_up(_model("praise",Vector3.ZERO,0,"general"))
	var winner := _model("tenant_head",Vector3(0,1.277,.036),0,"tenant")
	winner.root.scale = Vector3.ONE*.84
	Actors.face(winner,"EAB78E","2D2626","worker")
	Actors.articulate(winner.root.get_node("Mouth"),.46)
	winner.flush()
	Incidents.report(_model("report",TV+Vector3(0,.69,.876)))
	Incidents.report(_model("report2",BED+Vector3(1.475,.662,0),90))
	Incidents.doorway(_model("frame",GREEN,180))
	Incidents.ejected_grille(_model("grille",GREEN,180))
	Incidents.divine_burst(_model("gold",Vector3(3.228,1.65,-3.301),-45))
	Incidents.notice(_model("plug",TV+Vector3(.0,1.97,.193)))


func _anomalies() -> void:
	Incidents.missing_table(_model("missing",TABLE))
	Incidents.ads(_model("flyer",Vector3(0,0,3.183),180),false)
	Incidents.ads(_model("pink",Vector3(0,0,3.183),180),true)
	Incidents.contract(_model("contract",Vector3(0,1.605,2.24),180))
	_parts.contract_page = _parts.contract.get_node("Page")
	for i in 12:
		Incidents.cracks(_model("crack"+str(i),Vector3.ZERO,0,"contract_page"),i)
	Incidents.platform(_model("platform",Vector3(0,2.82,-.2)),"table",.774)
	Incidents.platform(_model("platform2",Vector3(-1.52,2.55,-2.09)),"stool",.613)
	var guide := _model("guide",Vector3(-2.5,1.55,-3.565))
	guide.b(0,0,0,1.292,.462,.046,"551B12")
	guide.label("304 装修中",0,.101,.037,.146,"FFCAA3",true)
	guide.label("先跳上浮台",0,-.097,.037,.132,"FFE999",true)
	guide.root.rotation.z=PI
	guide.flush(false)
	for i in 4:
		var yaw := float(i)*90.
		var wall_pos := Vector3(0,2.752,-3.622).rotated(Vector3.UP,deg_to_rad(yaw))
		Incidents.warning(_model("warning"+str(i),wall_pos,yaw))
	var board := _model("reminder",Vector3(3.58,2.65,-.4),-90)
	board.b(0,0,0,1.494,.391,.042,"FBE8BA")
	board.label("快！拉电闸！",0,0,.043,.196,"8A201D",true)
	board.flush()


func _light(key: String, at: Vector3, hex: String, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.name = "Light"+key.to_pascal_case()
	light.light_color = Color(hex)
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.09
	add_child(light)
	light.position = at
	_lights[key] = light


func _lighting() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("272021")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = .96
	_env.tonemap_white = 2.79
	_env.adjustment_enabled = true
	_env.adjustment_saturation = .91
	_env.ambient_light_color = Color("EAC8A5")
	_env.ambient_light_energy = ambient_energy
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = _env
	add_child(atmosphere)
	_light("bulb",Vector3(.0,2.78,-.2),"FFD27D",bulb_energy,9.5)
	_light("tv",Vector3(.2,1.206,-2.877),"72B5E8",crt_energy,4.5)
	_light("altar",Vector3(2.861,1.395,-2.917),"FF4522",incense_energy,3.2)
	_light("green",Vector3(0,2.599,3.538),"26E070",exit_energy,3.25)
	_light("red",Vector3(-2.5,2.599,-3.538),"FF3B30",exit_energy,3.25)
	_light("flash",Vector3(-.618,1.728,2.151),"FF3021",0.,5.7)
	_light("below",Vector3(0,-.31,0),"73DCB7",0.,5.)
	_light("landing",Vector3(0,2.,5.32),"A9F6CD",0.,2.53)
	var main: OmniLight3D = _lights.bulb
	main.shadow_enabled = true
	main.shadow_bias = .075
	main.shadow_normal_bias = .75
	main.distance_fade_enabled = false
	main.shadow_opacity = .80


func _show(key: String, enabled: bool) -> void:
	var part: Node3D = _parts[key]
	if part.visible == enabled:
		return
	part.visible = enabled
	for item in part.get_children():
		if item is StaticBody3D:
			item.collision_layer = 1 if enabled else 0
			item.collision_mask = 1 if enabled else 0


func _on(id: int) -> bool:
	return id in _state.get("events",[])


func _pending(id: int) -> bool:
	return _on(id) and id not in _state.get("resolved",[])


func _intact(key: String) -> bool:
	return not _destroyed.has(key)


func sync(state: Dictionary) -> void:
	var panel: String = state.get("panel","play")
	var reset: bool = state.get("night",1) != _state.get("night",0) or state.get("events",[]) != _state.get("events",[]) \
			or panel in ["menu","tour"] or _state.get("panel","") in ["menu","fail","betrayal","win","tour"]
	if reset:
		_destroyed.clear()
		_parts.boss.position = BOSS
		_parts.boss.rotation = Vector3(0,PI,0)
		_parts.elder.rotation = Vector3(1.16,0,0)
		_parts.gold.rotation = Vector3(0,-PI*.25,0)
	if reset or state.get("boss",0) != _state.get("boss",0):
		_stage = .0
	if reset or panel != _state.get("panel",""):
		set_speech("",0.)
	_state = state.duplicate(true)
	_refresh()
	_motion.sync(_state,reset)


## Sample the current syllable directly. This also works when processing is
## suspended. Empty or off-screen voices release the previous speaker.
func set_speech(actor: String, openness: float) -> void:
	var next: Node3D = _mouths.get(actor) if is_finite(openness) and openness>0. else null
	if _speaker!=next:
		if _speaker:
			Actors.articulate(_speaker,0.)
		_speaker = next
	if _speaker:
		Actors.articulate(_speaker,minf(1.,openness))


func tour_pose(shot: String, t: float) -> void:
	if _state.get("panel","")=="tour":
		_motion.tour_pose(shot,t)


func end_tour() -> void:
	if _state.get("panel","")=="tour":
		_motion.end_tour()
		sync({"panel":"play","night":1,"events":[1],"power":true,"low":_state.get("low",false)})


func open_exit(tag: String, progress: float) -> void:
	_motion.open_exit(tag,progress)


func acknowledge(tag: String) -> void:
	_motion.acknowledge(tag)


func set_diorama(enabled: bool) -> void:
	if _cutaway == enabled:
		return
	_cutaway = enabled
	if is_node_ready():
		_refresh()


func destroy(tag: String) -> void:
	_destroyed[tag] = true
	_refresh()


func _refresh() -> void:
	var panel: String = _state.get("panel","play")
	var menu := panel == "menu"
	_ending = panel == "win"
	var betrayal := panel == "betrayal"
	var boss: int = 0 if menu or _ending else int(_state.get("boss",0))
	var guests := _ending or betrayal or boss>0
	var inverted := _on(15)
	var fault := _on(11)
	var show_west := _intact("bed")
	var mirror_ok := _intact("mirror") and not (_on(9) and not _pending(9))
	var bill_up := _pending(8) and _intact("bed")
	var smoke_up := (_pending(6) or boss==2 or betrayal) and show_west
	var fake_tv := (_on(3) or guests or menu) and _intact("tv")
	var altar_ok := _intact("altar")
	_date.text = str(14+int(_state.get("night",1))-1)
	_show("floor",not inverted)
	_show("lower",inverted)
	_show("base_shadow",_cutaway)
	_show("balcony",not _cutaway)
	_show("landing",not _cutaway)
	_show("dust",panel!="tour" and not _cutaway and not inverted and _state.get("power",true) and not _state.get("low",false))
	_show("mat",not _pending(10) and not _pending(14))
	_arrange_snapshot()
	for key in ["south","east","roof"]:
		_show(key,not _cutaway)
	_show("bulb",not _cutaway and not inverted)
	_show("green",not _cutaway and _intact("green") and boss == 0 and not betrayal)
	_show("red",_intact("red"))
	_show("breaker",not _cutaway and _intact("breaker"))
	_show("bed",show_west)
	_show("smoke",smoke_up)
	_show("bill",bill_up)
	_show("wardrobe",_intact("wardrobe"))
	_show("mirror",mirror_ok and (not _cutaway or _ending))
	_show("demon",mirror_ok and _pending(9))
	_show("worker",mirror_ok and (_on(5) or guests))
	_show("tv",_intact("tv"))
	_show("visitor",fake_tv)
	_show("vip",fake_tv and _on(3) and not guests)
	_show("premium",_ending)
	_show("altar",altar_ok)
	_show("mosaic",_pending(4) and altar_ok)
	_show("general",not _pending(4) and altar_ok)
	_show("ceiling",_pending(7))
	_show("elder",_pending(7) or _ending or betrayal or boss==3)
	_show("walnut",_pending(7) or boss==3)
	_show("table",not inverted and not fault and _intact("table"))
	_show("stool",not inverted and _intact("stool"))
	_show("stool2",_intact("stool2"))
	_show("missing",_pending(11) and _intact("table"))
	_show("flyer",_pending(10) and _intact("flyer"))
	_show("pink",_pending(14) and _intact("flyer"))
	_show("boss",boss>0 or betrayal)
	_show("frame",boss>0 or betrayal)
	_show("grille",boss>0 or betrayal)
	_show("plug",boss==1)
	_show("gold",boss==3 or (_on(4) and not _pending(4)))
	_show("contract",boss==3 and _intact("contract"))
	_show("report",betrayal)
	_show("report2",betrayal)
	_show("tenant",_ending)
	_show("elder_body",_ending)
	_show("okay",_ending)
	_show("praise",_ending)
	_show("reminder",boss==1)
	for i in 12:
		_show("crack"+str(i),i<int(_state.get("hits",0)))
	for key in ["platform","platform2","guide"]:
		_show(key,inverted)
	for i in 4:
		_show("warning"+str(i),_pending(13))
	targets.assign(TARGETS)
	if _pending(7):
		targets.ceiling = HOLE+Vector3(0,-.235,0)
	if _pending(10) or _pending(14):
		targets.flyer = Vector3(0,.176,3.183)
	if bill_up or smoke_up:
		targets.bed = BED+Vector3(1.37,.534 if bill_up else .29,.014)
	if boss==3:
		targets.contract = Vector3(0,1.61,2.163)
	if boss>0:
		targets.boss = BOSS+Vector3(0,2.218,-.28)
	if inverted:
		targets.table = Vector3(0,2.84,-.2)
		targets.stool = Vector3(-1.52,2.56,-2.09)
	if fault:
		targets.table = Vector3(0,.743,-.2)
	if not mirror_ok:
		targets.erase("mirror")
	if not _pending(11) and fault:
		targets.erase("table")
	for tag in _destroyed:
		targets.erase(tag)
	_set_mood(boss,menu)


func _arrange_snapshot() -> void:
	# The cutaway is viewed from the southeast. Turn the figures towards the camera.
	for key in ["altar","general","mosaic"]:
		_parts[key].rotation_degrees.y = 16. if _cutaway else -45.
		_parts[key].position = Vector3(3.198,0,-3.214) if _cutaway else SHRINE
	for key in ["mirror","worker"]:
		_parts[key].rotation_degrees.y = 24. if _ending else -90.
		_parts[key].position = Vector3(2.991,0,-.51) if _ending else MIRROR
	for key in ["tv","visitor","premium"]:
		_parts[key].rotation_degrees.y = 12. if _cutaway else 0.
		_parts[key].position = Vector3(.2,0,-3.307) if _cutaway else TV
	_parts.fan.rotation_degrees.y = 29. if _cutaway else -126.
	_parts.elder.rotation.x = -.285 if _ending else 1.16
	_parts.tenant_head.rotation.x = -.246
	_parts.worker_head.rotation.x = -.235 if _ending else .0
	_parts.elder.position = Vector3(-2.54,1.323,1.283) if _ending else HOLE+Vector3(0,-.302,0)


func _set_mood(boss: int, menu: bool) -> void:
	_powered = _state.get("power",true) or menu or _ending or boss==3
	_price_alarm = _pending(13) and _powered
	var eerie := _pending(12) or _pending(14) or _pending(9) or _on(15) or _pending(2)
	_surface.set_shader_parameter("powered",1. if _powered else 0.)
	_surface.set_shader_parameter("morning",1. if _ending else 0.)
	_surface.set_shader_parameter("cozy",1. if _powered and not eerie else 0.)
	_show("halo",_powered and not _cutaway and not _on(15))
	_lights.bulb.shadow_enabled = not _state.get("low",false)
	_base_brightness = .0 if not _powered else (.75 if eerie else bulb_energy)
	_hue = Color("9ADBCF") if eerie else Color("FFCB7D")
	if _ending:
		_base_brightness = bulb_energy*1.33
		_hue = Color("FFE6B1")
	_env.ambient_light_color = Color("AECBCF") if eerie else Color("C7D0EC")
	_env.ambient_light_energy = (ambient_energy if _powered else .12) + (.092 if _cutaway else .0)
	_lights.bulb.position = Vector3(.159,1.78,-.65) if _on(15) else Vector3(0,2.78,-.2)
	_lights.bulb.light_energy = _base_brightness
	_lights.bulb.light_color = _hue
	_lights.tv.light_energy = (1.2 if eerie else crt_energy*1.52) if _powered and _intact("tv") else .0
	_lights.altar.light_energy = incense_energy if _powered and _intact("altar") else .0
	_lights.green.light_energy = .0 if _cutaway else exit_energy
	_lights.red.light_energy = exit_energy*1.7 if not _powered else exit_energy
	_lights.below.light_energy = 1.27 if _on(15) else .0
	_lights.flash.light_energy = 1.18 if boss==1 or boss==2 else 0.
	_lights.altar.position = Vector3(3.36,1.57,-2.58) if _cutaway else Vector3(2.861,1.395,-2.917)
	_lights.tv.position = Vector3(.469,1.372,-2.65) if _cutaway else Vector3(.2,1.206,-2.877)
	if _state.get("incense",0)>0 or boss==2:
		_lights.altar.light_energy = .63+int(_state.get("incense",0))*.25
		_lights.altar.light_color = Color("FFAB39")
	else:
		_lights.altar.light_color = Color("FF4522")


func _process(delta: float) -> void:
	_elapsed += delta
	_stage += delta
	var t := _elapsed
	if _parts.dust.visible:
		_parts.dust.rotation.y = t*.128
		_parts.dust.position.y = 2.585+.112*sin(.91*t)
	if _state.get("panel","")=="tour":
		return
	_motion.advance(delta)
	if _parts.missing.visible:
		_parts.missing.position.x = .027*sin(t*31.37)
	if _parts.boss.visible:
		_choreograph_visit()
	if _parts.gold.visible:
		_parts.gold.rotate_object_local(Vector3.BACK,.714*delta)
		_parts.gold.scale = Vector3.ONE*(1.03+.074*sin(t*4.8))
	if _parts.elder.visible and not _parts.ceiling.visible:
		_parts.elder.rotation.y = 1. if _ending else .195*sin(2.21*t)
		_parts.elder.position.y = 1.323 if _ending else 3.299+.054*sin(2.23*t)
	if _price_alarm:
		_lights.bulb.light_energy = .86+.64*sin(t*8.3)
		_lights.bulb.light_color = _hue.lerp(Color("FF7043"),.58+.31*sin(6.12*t))
		for i in 4:
			var crawl := Vector3(2.29*sin(t*.693+i),2.75+.17*sin(t*2.23+i),-3.622)
			_parts["warning"+str(i)].position = crawl.rotated(Vector3.UP,i*PI*.5)


func _choreograph_visit() -> void:
	var round_number: int = _state.get("boss",0)
	var entry := minf(1.,_stage*2.53) if round_number<=1 else 1.
	if round_number == 1 or round_number == 2:
		_lights.flash.position.x = -.56+sin(_elapsed*2.83)*.504
		_lights.flash.light_energy = 1.21+.55*sin(_elapsed*3.21)
	var spin := 1.-(1.-entry)*(1.-entry)
	_parts.grille.position = Vector3(2.158*spin,1.13-1.081*spin+.642*sin(entry*PI),2.631+.117*spin)
	_parts.grille.rotation = Vector3(-PI*.5*spin,PI+.422*spin,0)
	_parts.boss.position.z = 3.245+(1.-entry)*.737
	if round_number == 3:
		_parts.boss.rotation.z = -.265*clampf((_stage-.18)*6.,0.,1.)
	else:
		_parts.boss.rotation.z = 0.
