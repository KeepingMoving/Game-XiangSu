extends "res://scripts/story/cinema/final_stage.gd"
## One camera, five physical marks around the same building. The first two
## shots carry the old recording. The city is still there after the splice.
const Block:=preload("res://scripts/story/cinema/opening_block.gd")
const Detail:=preload("res://scripts/story/cinema/opening_evidence.gd")
const SkyMap:=preload("res://scripts/story/cinema/storm_sky.gdshader")
const Pavement:=preload("res://scripts/story/cinema/storm_ground.gdshader")
const Shower:=preload("res://scripts/story/cinema/storm_rain.gdshader")
var glass:M
var window:M
var moon:DirectionalLight3D
var eye_light:OmniLight3D
var phone_glow:OmniLight3D
var drapes:Node3D
var climate:Array[ShaderMaterial]=[]
var flicker:MeshInstance3D

func build()->void:
	light("8cb8be",.29,"376e7a")
	environment.background_color=Color("091c23")
	environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	environment.tonemap_exposure=.97
	environment.adjustment_contrast=1.04
	environment.fog_enabled=true
	environment.fog_light_color=Color("1f444d")
	environment.fog_light_energy=.81
	environment.fog_density=.016
	finish.set_shader_parameter("edge_light",.114)
	var sky:=MeshInstance3D.new()
	add_child(sky)
	var orb:=SphereMesh.new()
	orb.radius=42.
	orb.height=84.
	sky.mesh=orb
	sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.material_override=_weather(SkyMap)
	var tarmac:=MeshInstance3D.new()
	add_child(tarmac)
	var surface:=PlaneMesh.new()
	surface.size=Vector2(36.,41.)
	tarmac.mesh=surface
	var road:=_weather(Pavement)
	road.set_shader_parameter("chip_map",Maps.MAPS.chip_map)
	road.set_shader_parameter("estate",global_position)
	tarmac.material_override=road
	moon=DirectionalLight3D.new()
	add_child(moon)
	moon.light_color=Color("9bcddb")
	moon.rotation_degrees=Vector3(-47.,-29.,.0)
	moon.shadow_enabled=not low
	moon.directional_shadow_max_distance=36.
	moon.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.shadow_bias=.075
	moon.light_energy=.293
	Block.build(self)
	Detail.leaflet(self)
	Detail.horn(self)
	glass=Detail.handset(self)
	phone_glow=lamp(Vector3.ZERO,"efc793",.37,.29)
	phone_glow.omni_attenuation=.47
	eye_light=lamp(Vector3(-2.12,10.22,1.03),"76daed",2.5,3.1)
	_last_window()
	_rain()
	_court()

func _weather(source:Shader)->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=source
	if source!=Shower:material.set_shader_parameter("wash_map",Maps.MAPS.wash_map)
	climate.append(material)
	return material

func _rain()->void:
	var showers:=MultiMeshInstance3D.new()
	var particles:=MultiMesh.new()
	particles.transform_format=MultiMesh.TRANSFORM_3D
	particles.use_custom_data=true
	particles.mesh=QuadMesh.new()
	particles.instance_count=2600 if low else 8700
	particles.custom_aabb=AABB(Vector3(-17,-1,-3),Vector3(38,31,25))
	var rng:=RandomNumberGenerator.new()
	rng.seed=417
	for i:int in particles.instance_count:
		particles.set_instance_transform(i,Transform3D.IDENTITY)
		particles.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	showers.name="暴雨"
	showers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	showers.material_override=_weather(Shower)
	showers.multimesh=particles
	add_child(showers)

func _last_window()->void:
	window=model("四楼灯光",Vector3(-2.14,10.72,.313))
	window.b(.0,-.108,.0,1.826,1.308,.014,"548fa0",M.NEON)
	window.b(-.414,-.314,.009,.688,.467,.021,"203e4a",M.STEEL)
	window.b(-.414,-.311,.024,.541,.364,.012,"90d7de",M.BULB)
	window.b(.605,-.474,.028,.433,.44,.026,"1d2830")
	window.b(.451,-.163,.026,.213,.423,.028,"111b20")
	for i:int in 5:
		window.b(.49+.057*i,.106-absf(.1-i*.048),.038,.122,.29,.021,"0c1319")
		window.b(.441+.084*i,-.074,.037,.045,.316+.26*sin(i*2.),.027,"0f1b22")
	window.flush(false)
	var fabric:=model("半幅窗帘",Vector3(-2.14,10.72,.44))
	drapes=fabric.root
	for i:int in 13:
		fabric.b(.061*i,.0,sin(i*PI*.5)*.033,.074,1.61+.037*cos(i*3.),.068,"344d4c" if i%3 else "435556",M.PLAID,1.5*cos(i*4.))
	fabric.flush(false)
	flicker=fabric.pool(Vector3(-.6,.0,.105),Vector2(3.8,3.45),"498a9b",.46,true)

func _court()->void:
	var r:=model("雨棚下")
	for x:float in [-6.22,-2.02,2.2,6.81]:
		r.disk(x,.27,2.77,.128,.542,"313834",M.STEEL,8)
		r.disk(x,.413,2.77,.133,.087,"bd9142",M.PAINT,8)
		r.disk(x,.565,2.77,.146,.061,"444843",M.STEEL,8)
	# A rusting bicycle chained to the post beneath the sodium street lamp.
	var bike:=model("二八车",Vector3(-3.91,.0,3.69),-13.)
	for side:float in SIDES:
		for k:int in 27:
			var a:=TAU*k/27.
			bike.b(.568*side+.339*cos(a),.383+.339*sin(a),.0,.05,.09,.051,"101816",0,rad_to_deg(a))
			bike.b(.568*side+.306*cos(a),.383+.306*sin(a),.0,.018,.089,.027,"998862",M.STEEL,rad_to_deg(a))
			if k%2==0:bike.post(Vector3(.568*side,.383,.0),Vector3(.568*side+.326*cos(a),.383+.326*sin(a),.0),.006,"958261",M.STEEL)
		bike.post(Vector3(.568*side,.383,.0),Vector3(.394*side,.92,.0),.032,"295149",M.STEEL)
	bike.post(Vector3(-.567,.393,.0),Vector3(-.135,.362,.0),.032,"475941",M.STEEL)
	bike.post(Vector3(-.135,.362,.0),Vector3(.354,.854,.0),.041,"365646",M.STEEL)
	bike.post(Vector3(-.135,.362,.0),Vector3(-.307,.935,.0),.046,"294039",M.STEEL)
	bike.b(.017,.852,.0,.773,.034,.034,"425c46",M.STEEL)
	bike.b(-.32,.957,.0,.231,.069,.167,"332c22",M.ENAMEL,-6.)
	bike.b(.358,.947,.0,.067,.183,.037,"a69978",M.STEEL)
	bike.b(.359,1.003,.0,.052,.052,.489,"928966",M.STEEL)
	bike.flush()
	r.flush()

func direct()->void:
	var lightning:=exp(-absf(time-.39)*23.)*.62+exp(-absf(time-.62)*13.)*.45
	lightning+=exp(-absf(time-5.555)*17.)*.54+exp(-absf(time-13.42)*24.)*.31
	_camera.far=79.
	for material:ShaderMaterial in climate:
		material.set_shader_parameter("seconds",time)
		material.set_shader_parameter("lightning",lightning)
	moon.light_energy=.26+lightning*1.52
	var dead:bool=time>=15.52
	eye_light.light_energy=.0 if dead else 1.02+.19*sin(time*43.)+.21*sin(time*89.)
	flicker.visible=not dead
	window.root.visible=not dead
	drapes.position.x=-2.008-.836*beat(14.33,15.41)
	drapes.rotation.z=.062*sin(time*2.11)+.19*sin(beat(14.33,15.41)*PI)
	glass.root.visible=time>=6. and time<10.7
	phone_glow.visible=glass.root.visible
	if time<3.14:
		var p:=glide(.0,3.14)
		var rise:=beat(.11,2.89)
		var eye:=Vector3(-1.55+3.01*p,.19+1.78*p,15.4-3.26*p)
		var aim:=Vector3(.74-.82*p,-.67+8.24*rise,1.93-2.23*rise)
		shoot(eye,aim,54.3+.72*p,.018*(1.-p),.18)
	elif time<6.:
		var p:=glide(3.14,6.)
		shoot(Vector3(-3.82+.403*p,6.69+.255*p,7.65-.30*p),
			Vector3(-4.226+.243*p,6.819+.038*p,5.45),35.6-3.*p,-.049+.031*p,.72)
	elif time<10.7:
		var p:=glide(6.,10.7)
		var rise:=beat(6.09,6.89)-beat(10.11,10.67)
		var eye:=Vector3(-.669+1.66*p,1.65+.018*sin(time*6.),8.93-1.24*p)
		shoot(eye,Vector3(-.74+2.31*p,2.24-.86*rise,.9),42.-2.6*p,.024*sin(time*1.558),0.)
		var pose:=_camera.global_transform
		var mark:=Vector3(-.014+.015*p+.0015*sin(time*2.68),-.224+.221*rise+.0012*cos(time*3.2),-.32+.027*rise)
		var tilt:=Vector3(-.064+.48*(1.-rise),.147-.044*p,.068+.021*sin(time*4.))
		glass.root.global_transform=pose*Transform3D(Basis.from_euler(tilt),mark)
		phone_glow.global_position=pose*(mark+Vector3(.014,.019,.119))
		if _lens:_lens.focus(_camera,pose*mark,.98*rise)
	elif time<13.33:
		var p:=glide(10.7,13.33)
		shoot(Vector3(4.631+.737*p,1.471+.563*p,8.263-.291*p),Vector3(5.21,1.658+.109*p,5.843),40.6-2.73*p,-.052+.057*p,.73)
	else:
		var p:=glide(13.33,16.)
		shoot(Vector3(-3.39+.96*p,9.18+1.68*p,6.739-3.12*p),
			Vector3(-1.97,10.91-.264*p,.23),34.3-5.01*p,.031*(1.-p),.62)
