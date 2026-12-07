extends RefCounted

## Shared, flat-faced bronze and enamel surfaces for the walker and station constructs.
static var matte_materials: Dictionary = {}
static var emissive_materials: Dictionary = {}
static var unit_cube: BoxMesh


static func material(tint: Color, glow: bool = false) -> StandardMaterial3D:
	var collection := emissive_materials if glow else matte_materials
	if collection.has(tint):
		return collection[tint]
	var result := StandardMaterial3D.new()
	result.albedo_color = tint
	result.roughness = 0.78
	if glow:
		result.emission_enabled = true
		result.emission = tint
		result.emission_energy_multiplier = 1.5
	collection[tint] = result
	return result


static func box(parent: Node3D, at: Vector3, size: Vector3, tint: Color, glow: bool = false) -> MeshInstance3D:
	if unit_cube == null:
		unit_cube = BoxMesh.new()
	var node := MeshInstance3D.new()
	node.mesh = unit_cube
	node.material_override = material(tint, glow)
	node.position = at
	node.scale = size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func beam(parent: Node3D, a: Vector3, b: Vector3, width: float, tint: Color) -> MeshInstance3D:
	var path := b - a
	var length := maxf(path.length(), 0.02)
	var node := box(parent, parent.to_local((a + b) * 0.5), Vector3(width, width, length), tint, true)
	var up := Vector3.RIGHT if absf(path.normalized().y) > 0.97 else Vector3.UP
	node.look_at(b, up)
	return node


static func expire(node: Node, lifetime: float) -> void:
	var tween := node.create_tween()
	tween.tween_interval(lifetime)
	tween.tween_callback(node.queue_free)
