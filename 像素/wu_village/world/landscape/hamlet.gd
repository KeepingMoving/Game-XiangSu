extends RefCounted
## Ledger coordinates own the footprint and house number. Blender owns colour and form.

const Batch := preload("block_batch.gd")
const Bounds := preload("p1_bounds.gd")
const LEDGER := "res://wu_village/world/old_hamlet.json"
var letters_font: Font = load("res://wu_village/ui/village.ttf")
const CARDINAL := {"N": Vector3.FORWARD, "E": Vector3.RIGHT, "S": Vector3.BACK, "W": Vector3.LEFT}

var footprints: Array[Rect2] = []

func place(street: Node3D, b: Batch, model: PackedScene) -> void:
	var records: Variant = JSON.parse_string(FileAccess.get_file_as_string(LEDGER))
	if not records is Dictionary or records.get("buildings", []).size() != 56:
		push_error("Missing P1 ledger " + LEDGER)
		return
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = false
	paint.roughness = 0.95
	paint.metallic_specular = 0.1
	var houses := model.instantiate()
	houses.name = "Houses"
	street.add_child(houses)
	var addresses := Node3D.new()
	addresses.name = "Addresses"
	street.add_child(addresses)
	for row: Dictionary in records.buildings:
		var shell := houses.get_node_or_null(row.id) as MeshInstance3D
		if not shell:
			push_error("Missing building " + row.id)
			continue
		shell.material_override = paint
		var size := Vector2(row.w, row.d)
		footprints.append(Rect2(Vector2(row.x,row.z) - size * 0.5, size))
		var height: float = row.h * 2.8 + 0.4
		b.solid(Vector3(row.x, height * 0.5, row.z), Vector3(row.w, height, row.d))
		_plaque(addresses, row)

func _plaque(parent: Node3D, row: Dictionary) -> void:
	var forward: Vector3 = CARDINAL[row.face]
	var letters := Label3D.new()
	letters.name = row.id
	letters.text = row.id + " " + row.name
	letters.font = letters_font
	letters.font_size = 64
	letters.pixel_size = minf(0.0053, 2.26 / letters_font.get_string_size(letters.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	letters.modulate = Color("ffdf96")
	letters.outline_size = 0
	letters.double_sided = false
	letters.visibility_range_end = 32.0
	letters.position = Vector3(row.entry_x, 2.68, row.entry_z) + forward * 0.195
	letters.rotation.y = atan2(forward.x, forward.z)
	parent.add_child(letters)

func near_shell(point: Vector2, margin: float) -> bool:
	for ground in footprints:
		if ground.grow(margin).has_point(point):
			return true
	return false

func safe_spawn(point: Vector3) -> Vector3:
	if not Bounds.contains(point) or absf(point.y) > 0.2:
		return Vector3.ZERO
	# The old slice could save a traveller in what is now a solid house.
	if near_shell(Vector2(point.x, point.z), 0.34):
		return Vector3.ZERO
	return point
