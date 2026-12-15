extends Node3D
## One cinematic set, no collisions or input. Local metres, Y up, cameras look
## into -Z unless indicated. All movement is a function of the film clock.
const M := preload("res://room404/world/model.gd")
const Actor := preload("res://scripts/story/cinema/final_actor.gd")
const Fonts := preload("res://room404/assets/archive_semibold.otf")
const Song := preload("res://room404/assets/song.ttf")
const Finish := preload("res://scripts/story/cinema/final_finish.gdshader")
const Maps := preload("res://scripts/apartment/finishes.gd")
const DawnSky := preload("res://scripts/story/cinema/final_dawn.gdshader")
const Air := preload("res://scripts/story/cinema/final_air.gdshader")
const Focus := preload("res://scripts/story/cinema/final_focus.gd")
const BRASS := "d0a265"
const INK := "192c31"
const PAPER := "e9d9b9"
const BLUE := "224979"
const RED := "ac352b"
const SIDES := [-1., 1.]
var environment := Environment.new()
var finish := ShaderMaterial.new()
var fade := GradientTexture2D.new()
var low := false
var _atmosphere: Array[ShaderMaterial] = []
var _dust: Array[Node3D] = []
var _camera: Camera3D
var _lens: Focus
var time := 0.

func prepare(reduced: bool) -> void:
	low = reduced
	finish.shader = Finish
	finish.set_shader_parameter("reduced", low)
	Maps.apply(finish)
	var blend := Gradient.new()
	blend.offsets = PackedFloat32Array([0.,.12,.35,.62,1.])
	blend.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.83), Color(1,1,1,.38),
		Color(1,1,1,.08),Color(1,1,1,0)])
	fade.width = 128
	fade.height = 128
	fade.gradient = blend
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(.5,.5)
	fade.fill_to = Vector2(.5,1.)
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("1a2128")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.04
	environment.tonemap_white = 2.79
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.04
	environment.adjustment_saturation = .98
	if not low:
		_lens = Focus.new()
		add_child(_lens)
	build()

func build() -> void:
	pass

func sample(camera: Camera3D, seconds: float) -> void:
	time = seconds
	_camera = camera
	camera.environment = environment
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.near = .012
	camera.far = 54.
	for fog in _atmosphere:
		fog.set_shader_parameter("seconds",time)
	for i: int in _dust.size():
		var patch := _dust[i]
		patch.position = Vector3(.13*sin(time*.5+i),.116*sin(time*.66+i*2.2),.071*cos(time*.43+i))
		patch.rotation.y = .14*sin(time*.26+i)
	direct()

func direct() -> void:
	pass

func beat(start: float, end: float) -> float:
	return smoothstep(start,end,time)

func glide(start: float, end: float) -> float:
	# A dolly carries some velocity into the cut.
	var p := clampf((time-start)/(end-start),0.,1.)
	return p*.56+smoothstep(.0,1.,p)*.44

func voice(start: float, length: float) -> float:
	var t := time - start
	return smoothstep(.0,.08,t)*(1.-smoothstep(length-.085,length,t))*(.21+.61*absf(sin(14.11*t+.53*sin(t*9.8)))+.18*sin(t*23.7))

func shoot(eye: Vector3, at: Vector3, angle: float, bank := .0, aperture := 1.) -> void:
	var lens := Transform3D(Basis.IDENTITY,eye).looking_at(at,Vector3.UP)
	lens.basis *= Basis(Vector3.BACK,bank)
	_camera.global_transform = global_transform * lens
	var aspect := _camera.get_viewport().get_visible_rect().size.aspect()
	_camera.fov = rad_to_deg(2.*atan(tan(deg_to_rad(angle)*.5)*maxf(1.,(16./9.)/maxf(1.,aspect))))
	if _lens:
		_lens.focus(_camera, to_global(at), aperture)

func model(label: String, p := Vector3.ZERO, yaw := .0, parent: Node3D = self) -> M:
	var part := M.new(parent,label,finish,Fonts,p,yaw)
	part.root.set_meta("fade",fade)
	return part

func write(m: M, words: String, at: Vector3, height: float, tint: String, slant := .0) -> Label3D:
	var caption := m.label(words,at.x,at.y,at.z,height,tint)
	caption.rotation = Vector3(-PI*.5,slant,0)
	caption.font = Song
	return caption

func light(tone: String, strength: float, rim: String) -> void:
	environment.ambient_light_color = Color(tone)
	environment.ambient_light_energy = strength*.73
	finish.set_shader_parameter("rim",Color(rim))

func lamp(at: Vector3, color: String, energy: float, radius: float) -> OmniLight3D:
	var glow := OmniLight3D.new()
	glow.position = at
	glow.light_color = Color(color)
	glow.light_energy = energy*.49
	glow.omni_range = radius
	glow.omni_attenuation = .76
	glow.light_specular = .61
	add_child(glow)
	return glow

func spot(eye: Vector3, target: Vector3, color: String, energy: float, radius: float, angle: float) -> SpotLight3D:
	var source := SpotLight3D.new()
	source.transform = Transform3D(Basis.IDENTITY,eye).looking_at(target)
	source.spot_range = radius
	source.spot_angle = angle
	source.spot_angle_attenuation = .57
	source.spot_attenuation = .67
	source.light_color = Color(color)
	source.light_energy = energy*.55
	source.shadow_enabled = not low
	source.shadow_bias = .032
	source.shadow_normal_bias = .54
	add_child(source)
	return source

func mist(p: Vector3, size: Vector2, color: String, alpha: float, slant := .0, steam := false) -> Node3D:
	var plane := QuadMesh.new()
	plane.size = size
	var haze := ShaderMaterial.new()
	haze.shader = Air
	haze.set_shader_parameter("wash_map",Maps.MAPS.wash_map)
	haze.set_shader_parameter("tint",Color(color))
	haze.set_shader_parameter("steam",steam)
	haze.set_shader_parameter("density",alpha)
	_atmosphere.append(haze)
	var air := MeshInstance3D.new()
	air.mesh = plane
	air.material_override = haze
	air.position = p
	air.rotation.z = slant
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)
	return air

func dust(at: Vector3, extent: Vector3) -> void:
	if low:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 21888031
	var group := model("浮尘",at)
	for j in 3:
		var flocks := model("尘",Vector3.ZERO,0,group.root)
		for k in 38:
			var p := extent*Vector3(rng.randf()-.5,rng.randf()-.5,rng.randf()-.5)
			var d := rng.randf_range(.0009,.0041)
			flocks.b(p.x,p.y,p.z,d,d,d,["e5cca3","8f9377","c6b088"][j],M.CRT)
		flocks.flush(false)
		_dust.append(flocks.root)

func dawn(sun: Vector2, horizon := "f3b07b", north := "376982") -> void:
	var plane := QuadMesh.new()
	plane.size = Vector2(192.,96.)
	var sky := ShaderMaterial.new()
	sky.shader = DawnSky
	sky.set_shader_parameter("horizon",Color(horizon))
	sky.set_shader_parameter("north",Color(north))
	sky.set_shader_parameter("wash_map",Maps.MAPS.wash_map)
	sky.set_shader_parameter("sun",sun)
	_atmosphere.append(sky)
	var air := MeshInstance3D.new()
	air.mesh = plane
	air.material_override = sky
	air.position = Vector3(0,4,-31)
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)
	var city := model("远楼")
	for layer in 2:
		var paint := "bb9581" if layer == 0 else "766974"
		for i: int in range(-10,11):
			var x := 2.4*i+.67*layer
			var z := -24.+layer*7.+sin(i*2.3)
			var h := .21+1.41*sin(i*4.14+layer)+.75*cos(i*20.)-layer*1.42
			city.b(x,h-3.,z,2.33,6.,1.9,paint,M.CRT)
			city.b(x,h+.07,z,2.43,.14,2.04,paint,M.CRT)
			city.b(x-.17,h+.31,z,.86,.53,1.01,paint,M.CRT)
			city.b(x+.53,h+.51,z,.027,1.04,.03,paint,M.CRT)
			city.b(x+.48,h+.92,z,.45,.024,.014,paint,M.CRT)
			for j in 4:
				for k in 4:
					var pane := "ffbf6c" if (19*j+3*k+7*i)%13==1 else ("9d837a" if layer==0 else "4c5064")
					city.b(x-.81+.54*k,h-.46-j*.71,z+.965,.285,.369,.043,pane,M.CRT)
	city.flush(false)

func frame_window(m: M, center: Vector3, w: float, h: float, paint: String, open := false) -> void:
	var x := center.x
	var y := center.y
	var z := center.z
	for side: float in SIDES:
		m.b(x+side*w*.5,y,z,.063,h+.09,.127,paint,M.WOOD)
		m.b(x,y+side*h*.5,z,w+.11,.084,.142,paint,M.WOOD)
		m.b(x+side*w*.5,y,z+.077,.098,h+.16,.035,paint,M.WOOD)
		m.b(x,y+side*h*.5,z+.079,w+.183,.04,.019,BRASS,M.BRASS)
	if not open:
		m.b(x,y,z,.041,h,.097,paint,M.WOOD)
		m.b(x,y+.114*h,z,w,.034,.102,paint,M.WOOD)
		m.b(x,y,z-.039,w-.016,h-.018,.017,"fac689",M.BULB)
	m.b(x,y-h*.5-.043,z+.031,w+.218,.091,.274,"beaa86",M.PAINT)
