@tool
extends EditorScenePostImport

const Finish := preload("res://wu_village/art_review/materials/street_finish.gd")

## These Blender meshes encode their linear albedo in glTF COLOR_0.
func _post_import(scene: Node) -> Object:
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		meshes.append(scene)
	for node: MeshInstance3D in meshes:
		for index in node.mesh.get_surface_count():
			var material := node.mesh.surface_get_material(index) as BaseMaterial3D
			if material and node.mesh.surface_get_format(index) & Mesh.ARRAY_FORMAT_COLOR:
				material.vertex_color_use_as_albedo = true
				material.vertex_color_is_srgb = false
				if get_source_file().get_file().begins_with("env_"):
					Finish.weather(material, 0.38)
	return scene
