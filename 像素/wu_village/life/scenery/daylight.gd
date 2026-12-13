extends Node3D
## 三段村日共用时钟。所有微粒从有效时间取样，拍照、对话和失焦均不更新。
const Model = preload("shapes.gd")
const DAY := [0.0,370.0,770.0,1240.0,1440.0,1690.0,1920.0,2160.0]
const SUN := ["ffdfb9","ffecd2","fff3de","ffd59a","ffb563","ec7c55","909cd6","819ce5"]
const AMBIENT := ["c4d1df","cdd9e3","d4e5f2","cacdd8","c8b9c1","9392b1","828eb8","7581ae"]
const ENERGY := [0.80,0.99,1.01,0.83,0.65,0.36,0.29,0.23]
const HEIGHT := [27.0,43.0,64.0,42.0,24.0,12.0,31.0,42.0]
const YAW := [-56.0,-45.0,-18.0,29.0,58.0,76.0,94.0,122.0]
const SKY := ["67a7d4","6cb7e6","5baade","739fcd","7b8eb7","49466e","1c2e54","0c173e"]
const HORIZON := ["ffe6b7","ffeac4","d2e4ec","ffdc9a","ffaa6c","f8956b","76516b","485373"]
const POND := ["4caa9d","43a597","349595","459789","327976","206569","134856","143950"]
const LIGHTS := ["tree_lamp","stall_lamp","shop_lamp","kitchen_lamp","yard_lamp","pond_lamp"]
var lamps := {}
var lighting := {}
var leaves := []
var steam := []
var coals: OmniLight3D
var fireflies := []
var stars: MultiMeshInstance3D
var pond: MeshInstance3D
var _mat := ShaderMaterial.new()
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _env: Environment
var _sky: ProceduralSkyMaterial
var _clock := 0.0
var _steam_pin: Vector3
var _last_light := -100.0
var _evening := 0.0
var _anchors: Dictionary
var _sky_ink: StandardMaterial3D
var _local: OmniLight3D

@export_range(0.5,1.5) var sunlight := 1.0
@export_range(0.2,2.0) var lanterns := 1.0

func setup(street: Node3D,anchors: Dictionary) -> void:
	_anchors = anchors
	_sun = street.get_node("MorningLight")
	_sun.directional_shadow_max_distance = 46
	_sun.shadow_bias = 0.085
	_sun.shadow_normal_bias = 0.58
	_sun.shadow_opacity = 0.90
	_fill = street.get_node("SkyBounce")
	_fill.rotation_degrees = Vector3(-24,104,0)
	_env = street.get_node("MorningSky").environment
	_sky = _env.sky.sky_material
	_sky.sky_curve = 0.30
	_env.fog_density = 0.0046
	_env.fog_sky_affect = 0.032
	_steam_pin = anchors.steam
	_place_lamps(street)
	_place_grain()
	_stars()
	var plane := PlaneMesh.new()
	plane.size = Vector2(46,39)
	pond = MeshInstance3D.new()
	pond.mesh = plane
	add_child(pond)
	pond.position = Vector3(-31,0.028,54)
	_mat.shader = preload("pond.gdshader")
	_mat.set_shader_parameter("terrain",street.terrain)
	pond.material_override = _mat
	pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _lamp(p: Vector3,color: String,reach: float) -> OmniLight3D:
	var bulb := OmniLight3D.new()
	add_child(bulb)
	bulb.position = p
	bulb.light_color = Color(color)
	bulb.omni_range = reach
	bulb.omni_attenuation = 1.25
	bulb.light_energy = 0.0
	return bulb

func _place_lamps(street: Node3D) -> void:
	coals = _lamp(_anchors.fire+Vector3.BACK*0.18,"ff8529",2.14)
	for pin in LIGHTS:
		var at: Vector3 = _anchors[pin]
		lamps[pin] = _lamp(at-Vector3.UP*0.18,"ffb955",7.85)
		if pin in ["tree_lamp","pond_lamp"]:
			lighting[pin] = Model.dish(self,at+Vector3(0,0.09,-0.06),0.193,0.193,0.22,"d94321",0.65)
		else: lighting[pin] = Model.dish(self,at,0.092,0.087,0.11,"ffe498",0.93)
	_local = _lamp(Vector3.ZERO,"ffd890",7.6)
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://wu_village/world/old_hamlet.json")).buildings
	var directions := {"N":Vector3.FORWARD,"S":Vector3.BACK,"E":Vector3.RIGHT,"W":Vector3.LEFT}
	for row in rows:
		var p: Vector3 = Vector3(row.entry_x,2.31,row.entry_z)+directions[row.face]*0.41
		var light_key: String = row.id
		var bulb := _lamp(p+directions[row.face]*0.26,"ffb75c",5.85)
		lamps[light_key]=bulb
		var paper := Model.root(self,p,"NightLight")
		Model.dish(paper,Vector3.ZERO,0.141,0.135,0.28,"fb782d",0.48)
		Model.dish(paper,Vector3.ZERO,0.146,0.142,0.125,"ffbf52",0.77)
		Model.cube(paper,Vector3.DOWN*0.19,Vector3(0.055,0.18,0.056),"ad341d",0.2)
		lighting[light_key] = paper

func _place_grain() -> void:
	for i in 32:
		var leaf := Model.cube(self,Vector3.ZERO,Vector3(0.057+0.007*(i%6),0.018,0.045),["d19836","fedb65","d8b046","afbe38"][i%4],0.11)
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leaves.append(leaf)
	for i in 16:
		var wisp := Model.cube(self,Vector3.ZERO,Vector3.ONE,"fff1ca",0.15,0.34)
		steam.append(wisp)
	for i in 38:
		var light := Model.cube(self,Vector3.ZERO,Vector3(0.036,0.043,0.036),"f8de7b",1.06)
		fireflies.append(light)

func _stars() -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	var cube := BoxMesh.new()
	_sky_ink = Model.material("f1f1d2",0.6)
	cube.material = _sky_ink
	batch.mesh = cube
	batch.instance_count = 314
	var rand := RandomNumberGenerator.new()
	rand.seed = 7125
	for i in batch.instance_count:
		var pos := Vector3(rand.randf_range(-1,1),rand.randf_range(0.13,1.0),rand.randf_range(-1,1)).normalized()*129.0
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*rand.randf_range(0.098,0.44)),pos))
	stars = MultiMeshInstance3D.new()
	stars.multimesh = batch
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stars)

func _lerp(colors: Array,i: int,f: float) -> Color:
	return Color(colors[i]).lerp(Color(colors[i+1]),f)

func _light(elapsed: float) -> void:
	var i := 0
	while i<DAY.size()-2 and elapsed>=DAY[i+1]: i+=1
	var f := smoothstep(DAY[i],DAY[i+1],elapsed)
	_sun.rotation_degrees = Vector3(-lerpf(HEIGHT[i],HEIGHT[i+1],f),lerpf(YAW[i],YAW[i+1],f),0)
	_sun.light_energy = lerpf(ENERGY[i],ENERGY[i+1],f)*sunlight
	_sun.light_color = _lerp(SUN,i,f)
	_sky.sky_top_color = _lerp(SKY,i,f)
	_sky.sky_horizon_color = _lerp(HORIZON,i,f)
	_sky.ground_horizon_color = _sky.sky_horizon_color
	_sky.sun_angle_max = 16.0
	_env.ambient_light_color = _lerp(AMBIENT,i,f)
	_evening = smoothstep(1395,1770,elapsed)
	_env.ambient_light_energy = lerpf(0.57,0.54,_evening)
	_env.fog_light_color = _sky.sky_horizon_color
	_env.fog_density = lerpf(0.0046,0.0068,_evening)
	_fill.light_energy = lerpf(0.19,0.12,_evening)
	_fill.light_color = Color("cbe4fb")
	_mat.set_shader_parameter("reflection",_sky.sky_horizon_color)
	_mat.set_shader_parameter("shade",_lerp(POND,i,f))
	stars.visible = elapsed>1640
	_last_light = elapsed

func tick(elapsed: float,feet: Vector3,dt: float) -> void:
	_clock += dt
	if absf(_last_light-elapsed)>0.45: _light(elapsed)
	_local.position = feet+Vector3(0.84,2.82,1.4)
	_local.visible = _evening>0.05
	_local.light_energy = _evening*1.17
	var t := _clock
	stars.position = feet
	for k in lamps:
		var light: OmniLight3D = lamps[k]
		var d := light.position.distance_squared_to(feet)
		var indoor: bool = not k.begins_with("B")
		light.visible = d<568 and (indoor or _evening>0.01)
		lighting[k].visible = d<2100 and (indoor or _evening>0.12)
		if light.visible:
			var low := 0.59 if k in ["shop_lamp","stall_lamp"] else 0.26
			light.light_energy = (lerpf(low if indoor else 0.0,2.0 if indoor else 1.63,_evening)+0.055*sin(2.2*t+light.position.x))*lanterns
	var kitchen := feet.distance_squared_to(_steam_pin)<840.0
	coals.visible = kitchen
	if kitchen: coals.light_energy = 1.75+0.24*sin(t*19.2)+0.11*cos(t*28)
	for i in steam.size():
		var bit: Node3D = steam[i]
		bit.visible = kitchen
		if not kitchen: continue
		var a := fmod(t*0.55+i*0.196,1.0)
		var r := 0.061+(1-a)*0.12
		bit.position = _steam_pin+Vector3(sin(i*31+t*2)*0.18+a*a*0.24,0.12+1.69*a,cos(i*27+t)*0.17)
		bit.scale = Vector3(r,r*1.4,r)*maxf(0.03,sin(a*PI))
		bit.rotation.y = t*1.48+i*0.9
	var green := feet.distance_squared_to(Vector3(4,0,2))<1230.0
	for i in leaves.size():
		var node: Node3D = leaves[i]
		node.visible = green
		if not green: continue
		var f := fmod(i*0.739+t*(0.113+i%4*0.012),1.0)
		node.position = Vector3(3.86+i%7*1.36+cos(4*f+i*26.1)*1.46,5.7*(1-f),-3.89+sin(i*122.7)*4.36+f*4.5)
		node.rotation = Vector3(PI*2*f+i,t*1.6+i,t*1.9+i)
	for i in fireflies.size():
		var mote: Node3D = fireflies[i]
		mote.visible = _evening>0.03
		if not mote.visible: continue
		var path := Vector3(sin(i*33.171+t*0.16)*13,1.24+sin(i+t)*0.55,cos(i*191.34+t*0.25)*12)
		mote.position = Vector3(snappedf(feet.x-path.x,24.0),0,snappedf(feet.z-path.z,24.0))+path
		mote.scale = Vector3.ONE*(0.68+0.36*sin(i*47.1+t*3.5))
	pond.visible = feet.distance_to(pond.position)<56
	_mat.set_shader_parameter("clock",t)
