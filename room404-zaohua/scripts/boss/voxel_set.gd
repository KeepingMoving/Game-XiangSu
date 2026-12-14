extends RefCounted
## Shared batches and materials for the stairwell, set dressing and moving parts.
const Model = preload("res://scripts/apartment/palette_model.gd")
const Finish = preload("res://scripts/apartment/apartment.gdshader")
const FONT = preload("res://room404/assets/sans.ttf")
const LIME := "E6DEC8"
const GREEN := "6E8C7A"
const TILE := "9E9589"
const TRIM := "4A433E"
const WOOD := "7C482B"
const BOARD := "B87D4B"
const RED := "C92A2A"
const STEEL := "2E5873"
const GOLD := "D4A750"
const BLACK := "232126"
const PAPER := "D9D2C5"
const LEAF := "4F6D41"
const WARM := "FFD27D"
const SAFE := "26E070"
const ALERT := "FF3B30"
const PINK := "FF55CC"

var material := ShaderMaterial.new()
var fade := GradientTexture2D.new()


func _init() -> void:
	var pixels := PackedByteArray()
	pixels.resize(256*256)
	var rng := RandomNumberGenerator.new()
	rng.seed = 504
	for i in pixels.size():
		pixels[i] = rng.randi() % 256
	var sheet := Image.create_from_data(256,256,false,Image.FORMAT_L8,pixels)
	material.shader = Finish
	preload("res://scripts/apartment/finishes.gd").apply(material)
	material.set_shader_parameter("indoor",false)
	material.set_shader_parameter("grain", ImageTexture.create_from_image(sheet))
	material.set_shader_parameter("cozy",.24)
	material.set_shader_parameter("dusk",.67)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.,.22,.55,1.])
	ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.65),Color(1,1,1,.2),Color(1,1,1,0)])
	fade.gradient = ramp
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(.5,.5)
	fade.fill_to = Vector2(.5,1.)


func batch(parent: Node3D, title: String, pos := Vector3.ZERO, yaw := 0.) -> Model:
	var model := Model.new(parent,title,material,FONT,pos,yaw)
	model.root.set_meta("fade",fade)
	return model


static func target(parent: Node3D, key: String, pos: Vector3, size: Vector3, layer := 8) -> Area3D:
	var trigger := Area3D.new()
	trigger.name = key.to_pascal_case()
	trigger.collision_layer = layer
	trigger.collision_mask = 0
	trigger.monitoring = false
	trigger.set_meta("tag",key)
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	trigger.add_child(hit)
	parent.add_child(trigger)
	trigger.position = pos
	return trigger


static func glow(parent: Node3D, pos: Vector3, color: String, energy: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = Color(color)
	light.light_energy = energy
	light.omni_range = radius
	light.omni_attenuation = .63
	parent.add_child(light)
	light.position = pos
	return light
