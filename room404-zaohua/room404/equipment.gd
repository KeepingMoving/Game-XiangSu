extends SubViewportContainer
## Isolated foreground pass prevents the hand from intersecting the furniture.

const Held:=preload("res://scripts/apartment/held_items.gd")
var held:=Held.new()
var _progress:=0.
var pivot := Node3D.new()
const FINISH := preload("res://room404/enamel_3d.gdshader")
var _skin: ShaderMaterial
var _paint: ShaderMaterial
var _strip: ShaderMaterial
var _mats := {}
var _kick := 0.0
var _time := 0.0
var _touch := false
var _down := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.size = Vector2i(690, 520)
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vp.gui_disable_input = true
	add_child(vp)
	vp.add_child(pivot)
	vp.add_child(held)
	held.visible=false
	var camera := Camera3D.new()
	camera.fov = 41
	vp.add_child(camera)
	_paint = _mat("264c66", 0.36)
	_strip = _mat("79ecff", 0.1, 2.3)
	_skin = _mat("df9976")
	_build()
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	var screen := get_viewport_rect().size
	scale = Vector2.ONE * (screen.y / 1080.0) * (0.69 if _touch else 1.0)
	position = screen - Vector2(690, 520) * scale
	position.x -= screen.x * (0.215 if _touch else 0.055)

func configure(mobile: bool, powered: bool, overdrive: bool) -> void:
	_touch = mobile
	_fit()
	_paint.set_shader_parameter("paint",Color("f3ab32" if overdrive else "264c66"))
	for mat: ShaderMaterial in _mats.values():
		mat.set_shader_parameter("ambient",1.0 if powered or overdrive else 0.42)
		mat.set_shader_parameter("light_strip",Color("fff1af" if overdrive else "5eeaff"))

func equip(item:String,count:int,powered:bool,progress:float)->void:
	_progress=progress
	pivot.visible=item=="tool"
	held.visible=not pivot.visible
	if held.visible: held.equip(item,count,powered)

func fire() -> void:
	_kick = 1.0

func animate(dt: float, walk: bool, reading: bool) -> void:
	_time += dt
	_kick *= exp(-15 * dt)
	_down = lerpf(_down, 0.10 if reading else 0.0, minf(1, dt * 10))
	var wave := sin(_time * (10 if walk else 2.2)) * (0.017 if walk else 0.006)
	pivot.position = Vector3(0.085 + wave, -0.068 + wave - _down, -1.04 + _kick * 0.07)
	pivot.rotation = Vector3(0.18 + _kick * 0.14, 0.52, -0.065 + wave)
	if held.visible: held.update(dt,walk,_progress)
	_paint.set_shader_parameter("pulse",_kick+0.13*sin(_time*4))

func _mat(hex: String, metal := 0.02, emission := 0.0) -> ShaderMaterial:
	if _mats.has(hex):
		return _mats[hex]
	var mat := ShaderMaterial.new()
	mat.shader = FINISH
	mat.set_shader_parameter("paint",Color(hex))
	mat.set_shader_parameter("metal",metal)
	mat.set_shader_parameter("self_light",1.0 if emission > 0 else 0.0)
	_mats[hex] = mat
	return mat

func _piece(x: float, y: float, z: float, w: float, h: float, d: float, mat: Material, angle := 0.0) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w,h,d)
	box.material = mat
	part.mesh = box
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(part)
	part.position = Vector3(x,y,z)
	part.rotation.x = angle

func _build() -> void:
	var edge := _mat("5787a1", 0.45)
	var black := _mat("152130", 0.25)
	var brass := _mat("efa839", 0.35)
	var silver := _mat("99b0bc", 0.46)
	var rubber := _mat("302937")
	# An oversized municipal appliance with a glowing stack of removable cells.
	_piece(0,0,-0.18,0.24,0.225,0.61,black)
	_piece(0,0,-0.045,0.274,0.20,0.38,_paint)
	_piece(0,0.11,-0.07,0.22,0.052,0.35,edge)
	_piece(0,0.14,-0.09,0.105,0.027,0.32,black)
	_piece(0,0.16,-0.12,0.044,0.014,0.23,silver)
	_piece(0,0,0.147,0.22,0.16,0.042,edge)
	_piece(0,0,0.177,0.196,0.139,0.03,black)
	_piece(0,0,0.196,0.16,0.096,0.02,_paint)
	for i in 4:
		_piece(-0.054+i*0.036,0,0.209,0.019,0.04,0.009,_strip if i<3 else brass)
	for side in [-1,1]:
		_piece(0.143*side,0,-0.058,0.024,0.105,0.26,black)
		for i in 4:
			_piece(0.157*side,0.002,-0.153+i*0.06,0.008,0.081,0.03,brass,-0.42)
		_piece(0.12*side,0.113,0.066,0.046,0.07,0.05,_paint)
	_piece(0,0,-0.396,0.227,0.226,0.31,_strip)
	for i in 4:
		_piece(0,0,-0.27-0.075*i,0.247,0.225,0.022,edge)
		_piece(0,0,-0.278-0.075*i,0.206,0.258,0.017,_paint)
	_piece(0,0,-0.576,0.29,0.24,0.11,_paint)
	_piece(0,0,-0.576,0.222,0.293,0.11,edge)
	_piece(0,0,-0.63,0.242,0.226,0.05,black)
	_piece(0,0.162,-0.57,0.05,0.051,0.037,brass)
	_piece(0,0.19,-0.57,0.031,0.026,0.027,_strip)
	_piece(-0.137,0,-0.42,0.03,0.039,0.30,brass)
	_piece(0,-0.186,0.008,0.14,0.28,0.143,rubber,-0.16)
	_piece(0.061,-0.274,0.101,0.166,0.23,0.17,_skin)
	_piece(0.09,-0.426,0.22,0.186,0.32,0.17,_skin,-0.49)
	_piece(0.109,-0.509,0.261,0.22,0.18,0.217,_paint,-0.49)
	_piece(0.109,-0.442,0.221,0.23,0.052,0.23,edge,-0.49)
	for digit in 3:
		_piece(-0.045,-0.22-digit*0.052,0.044,0.095,0.048,0.141,_skin,-0.08)
	_piece(-0.022,-0.186,0.133,0.15,0.064,0.072,_mat("f2b388"),0.18)
