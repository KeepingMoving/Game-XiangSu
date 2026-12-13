extends Node3D
## P1-only dressings. Call setup after Street has built its original map and
## before registering protected ground with the resident pathfinder.
const CANOPY := preload("cutaway.gdshader")
const BOWERS := ["Crown", "Forks", "AerialRoots", "Sash", "Bark", "AshLeaves", "YoungAsh",
	"Willow", "WillowLeaves", "VineBower", "Garlands"]
const MODELS := [
	preload("scholar.glb"),
	preload("square.glb"),
	preload("stall.glb"),
	preload("shop.glb"),
	preload("kitchen.glb"),
	preload("yard.glb"),
	preload("pond.glb"),
	preload("keeper.glb"),
	preload("school.glb"),
	preload("tower.glb"),
	preload("cane.glb"),
	preload("potatoes.glb"),
]
const FONT := preload("../../../ui/village.ttf")
const SIGNS := {
	"Plate_School": ["好好学习　天天向上", 5.38],
	"Plate_Tower": ["老槐庄", 1.62],
	"Plate_Soda": ["汽水", 0.20],
	"Plate_Stall": ["吴家冰棍摊", 2.25],
	"Plate_Shop": ["冰棍　汽水　凉茶", 3.33],
}
var anchors: Dictionary[String, Vector3] = {}
var _shapes: Array[CollisionShape3D] = []
var _original: Node3D
var _was_visible := false

func setup(street: Node3D) -> void:
	if _original:
		return
	var ground: StaticBody3D = street.get_node("ProtectedTerrain")
	_original = street.get_node("ScholarTree")
	_was_visible = _original.visible
	_original.hide()
	var canopy := ShaderMaterial.new()
	canopy.shader = CANOPY
	var rungs := ShaderMaterial.new()
	rungs.shader = CANOPY
	rungs.set_shader_parameter("reach", 1.95)
	rungs.set_shader_parameter("surface_roughness", 0.65)
	for asset in MODELS:
		var model: Node3D = asset.instantiate()
		add_child(model)
		for pin: Node3D in model.find_children("Pin_*", "Node3D", true, false):
			anchors[pin.name.trim_prefix("Pin_")] = pin.global_position
		for board: Node3D in model.find_children("Plate_*", "Node3D", true, false):
			_letters(board)
		for marker: Node3D in model.find_children("Solid_*", "Node3D", true, false):
			_protect(ground, marker)
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			part.visibility_range_end = 75.0
			if part.name in BOWERS:
				part.material_override = canopy
			if part.name == "TowerSteps":
				part.material_override = rungs
			if part.name == "FallenLeaves":
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				part.visibility_range_end = 28.0

func _letters(board: Node3D) -> void:
	var style: Array = SIGNS[board.name]
	var letters := Label3D.new()
	letters.font = FONT
	letters.font_size = 80
	letters.outline_size = 0
	letters.double_sided = false
	letters.text = style[0]
	letters.modulate = Color("922c1f")
	letters.pixel_size = style[1] / FONT.get_string_size(letters.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 80).x
	letters.visibility_range_end = 33.0
	board.add_child(letters)

func _protect(ground: StaticBody3D, marker: Node3D) -> void:
	# Unit-cube scale in Blender encodes dimensions, not physics-body scale.
	var local := ground.global_transform.affine_inverse() * marker.global_transform
	var collider := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = local.basis.get_scale()
	collider.shape = bounds
	collider.transform = local.orthonormalized()
	ground.add_child(collider)
	_shapes.append(collider)

func _exit_tree() -> void:
	if is_instance_valid(_original):
		_original.visible = _was_visible
	for collider in _shapes:
		if is_instance_valid(collider) and collider.is_inside_tree():
			collider.free()
	_shapes.clear()
