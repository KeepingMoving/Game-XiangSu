extends Node3D
## One unit = one metre. All artwork is generated once at scene entry.

const Brush := preload("res://village/world/art/voxel_brush.gd")
const Landscape := preload("res://village/world/art/landscape.gd")
const Architecture := preload("res://village/world/art/architecture.gd")
const Square := preload("res://village/world/art/square.gd")

@export var landscape_seed: int = 1876


static func to_world(p: Vector3) -> Vector3:
	return Vector3(p.x, p.y, -p.z)


static func to_map(p: Vector3) -> Vector3:
	return Vector3(p.x, p.y, -p.z)


func _ready() -> void:
	var brush := Brush.new($VisualRoot, $Land, landscape_seed)
	Landscape.new().build(brush)
	Architecture.new().build(brush)
	Square.new().build(brush)
	brush.bake()
