extends Node3D
## Diegetic lights are anchored to their voxels. Dust shafts use a depth-tested
## camera-facing cross section for the fixed-pitch WebGL view.

const Shaft := preload("res://remnant/world/shaft_dust.gdshader")
var _fires: Array[OmniLight3D] = []
var _electric: Array[MeshInstance3D] = []
var _blackout := false
var _phase := 0.0

func _ready() -> void:
	for p in [Vector3(-5.88,0,35.55),Vector3(-12.6,-4.2,-70.7)]:
		var scale_m := 1.0 if p.y==0. else 1.28
		for side in [-1.,1.]:
			var pos: Vector3 = p+Vector3(side*2.19,1.26,1.04)*scale_m
			var fire := OmniLight3D.new()
			fire.position = pos
			fire.light_color = Color("ffab62")
			fire.light_energy = 4.1
			fire.light_specular = 0.20
			fire.omni_range = 6.4*scale_m
			fire.omni_attenuation = 1.24
			add_child(fire)
			_fires.append(fire)
			_shaft(pos+Vector3(-.24,2.25,-.17),Vector3(.24,-2.22,.17),Color("d79a65"),.56,.063,false)
	_shaft(Vector3(8.5,4.8,29.8),Vector3(-2.9,-4.7,2.5),Color("8bbfc2"),1.4,.096,true)
	_shaft(Vector3(19.8,4.3,8.8),Vector3(-2.3,-4.2,1.6),Color("8fbab0"),1.35,.094,true)
	_shaft(Vector3(-12.1,.7,-28.),Vector3(-2.3,-4.62,2.4),Color("7eabbb"),1.28,.09,true)
	_shaft(Vector3(35.4,.9,-15.8),Vector3(-2.6,-4.9,2.0),Color("c4ac82"),1.25,.08,true)
	set_blackout(_blackout)

func _shaft(at: Vector3, direction: Vector3, tint: Color, radius: float, alpha: float, electric: bool) -> void:
	var plume := MeshInstance3D.new()
	var shader := ShaderMaterial.new()
	shader.shader = Shaft
	shader.set_shader_parameter("target",direction)
	shader.set_shader_parameter("dye",tint)
	shader.set_shader_parameter("spread",radius)
	shader.set_shader_parameter("density",alpha)
	var mesh := QuadMesh.new()
	mesh.material = shader
	plume.mesh = mesh
	plume.position = at
	plume.extra_cull_margin = 9.0
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plume)
	if electric: _electric.append(plume)

func set_blackout(value: bool) -> void:
	_blackout=value
	for plume in _electric:
		plume.visible=not value

func _process(delta: float) -> void:
	_phase+=delta
	for i in _fires.size():
		var t := _phase+i*.82
		_fires[i].light_energy = 4.08+sin(t*5.3)*.14+sin(t*8.61)*.09
