extends Node3D
## 托盘、汤圆、投手与接触反馈。只消费已确认的出手和落点。
const Part := preload("../actors/voxel_part.gd")
var traveler := preload("../actors/traveler.gd").new()
var ball := Node3D.new()
var tray := Node3D.new()
var _bits: Array[MeshInstance3D] = []
var _hit := Vector3.ZERO
var _age := 1.0
var _yaw := 0.0
var _clock := 0.0

func _ready() -> void:
	add_child(traveler)
	add_child(ball)
	add_child(tray)
	var dish := Part.new(tray,"RedTray")
	dish.box(0,0,0,82,7,60,"822520")
	dish.box(0,4,0,76,4,54,"e05c37")
	dish.box(0,7,0,70,4,48,"ffc66a")
	dish.box(0,9,0,64,2,42,"ab381c")
	Part.finish(tray)
	var skin := Part.new(ball,"RiceDumpling")
	skin.box(0,0,0,40,38,40,"f3ce83")
	skin.box(0,4,0,48,28,34,"fff4db")
	skin.box(0,4,0,34,28,48,"fff7db")
	skin.box(0,19,0,32,10,32,"fffdeb")
	skin.box(-6,24,3,9,2,5,"b7692c")
	skin.box(5,24,-4,6,3,6,"c27731")
	Part.finish(ball)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	for i in 17:
		var bit := MeshInstance3D.new()
		bit.mesh = mesh
		bit.hide()
		add_child(bit)
		_bits.append(bit)

func impact(event: Dictionary) -> void:
	_hit = event.where
	_age = 0
	var mat := _bits[0].mesh.material as StandardMaterial3D
	match event.type:
		"serve": mat.albedo_color = Color("fff4a0")
		"pond": mat.albedo_color = Color("bcfafa")
		"bounce": mat.albedo_color = Color("ffcc47")
		_: mat.albedo_color = Color("ead1a4")

func face(direction: Vector3) -> void:
	if direction.length_squared() > 0.001:
		_yaw = atan2(-direction.x,-direction.z)

func sync(s, feet: Vector3, height: float, velocity: Vector3, delta: float) -> void:
	_clock += delta
	traveler.position = feet + Vector3.UP*height
	traveler.set_motion(velocity.length())
	traveler.rotation.y = lerp_angle(traveler.rotation.y,_yaw,1.0-exp(-17.0*delta))
	tray.visible = s.mode == "ready" and not s.complete
	tray.position = traveler.position + Vector3.UP*(1.84 + 0.018*sin(_clock*4))
	tray.rotation.y = traveler.rotation.y
	ball.visible = not s.complete
	ball.position = s.ball if s.mode != "ready" else tray.position + Vector3.UP*0.30
	ball.rotation.z = _clock * 5.0 if s.mode == "flying" else 0.0
	if _age > 0.62: return
	_age += delta
	for i in _bits.size():
		var t := _age * (1.0+0.12*(i%4))
		var bit := _bits[i]
		bit.visible = t < 0.60
		if not bit.visible: continue
		var a := i*2.4
		bit.position = _hit + Vector3(cos(a)*2,4.8-8*t,sin(a)*2)*t
		bit.rotation = Vector3(t*3,a,t*4)
		bit.scale = Vector3.ONE*(1-t/0.6)
