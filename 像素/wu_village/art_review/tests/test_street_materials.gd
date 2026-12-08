extends SceneTree

const STREET := "res://wu_village/art_review/models/"
const PRODUCTION := "res://wu_village/production/models/"

var surfaces := 0
var failures := 0


func _initialize() -> void:
	_inspect_models(STREET)
	if OS.get_cmdline_user_args().has("--production"):
		_inspect_models(PRODUCTION)
	print("STREET MATERIALS: ", surfaces, " surfaces, ", failures, " failures")
	quit(1 if failures else 0)


func _inspect_models(directory: String) -> void:
	var previous_count := surfaces
	for filename in ResourceLoader.list_directory(directory):
		if filename.get_extension() != "glb":
			continue
		var model: PackedScene = load(directory + filename)
		var instance := model.instantiate()
		var roughness: Array[float] = []
		for node: MeshInstance3D in instance.find_children("*", "MeshInstance3D", true, false):
			for surface in node.mesh.get_surface_count():
				surfaces += 1
				var material := node.get_active_material(surface) as BaseMaterial3D
				var colors: PackedColorArray = node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
				if colors.is_empty() or not material or not material.vertex_color_use_as_albedo:
					printerr("Missing vertex palette on ", filename, "/", node.name)
					failures += 1
				elif filename == "env_shop.glb":
					roughness.append(material.roughness)
					if material.albedo_texture == null or not material.uv1_triplanar:
						printerr("Missing weathered shop surface: ", material.resource_name)
						failures += 1
		if filename == "env_shop.glb" and (roughness.size() < 2 or roughness.max() - roughness.min() < 0.30):
			printerr("Storefront tin and masonry must retain distinct PBR finishes")
			failures += 1
		instance.free()
	if surfaces == previous_count:
		printerr("No model surfaces in ", directory)
		failures += 1
