@tool
extends EditorScenePostImport
## For our rigid Blender meshes, COLOR_0 is linear in the GLB. Convert it once to
## the same sRGB stream as actors/voxel_part.gd. Preserve authored materials,
## indices, generated LODs and shadow geometry for the Compatibility renderer.

func _post_import(scene: Node) -> Object:
	var parts := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		parts.append(scene)
	var painted := {}
	for part: MeshInstance3D in parts:
		if not painted.has(part.mesh):
			painted[part.mesh] = _convert(part.mesh)
		if not painted[part.mesh]:
			push_error("Invalid rigid vertex colours in %s / %s" % [get_source_file(), part.name])
			return null
		part.mesh = painted[part.mesh]
	return scene


static func _convert(mesh: ArrayMesh) -> ArrayMesh:
	if mesh.get_blend_shape_count() != 0:
		return null
	var source := ImporterMesh.from_mesh(mesh)
	var result := ArrayMesh.new()
	result.resource_name = mesh.resource_name
	for i in source.get_surface_count():
		var material := source.get_surface_material(i) as BaseMaterial3D
		var arrays := source.get_surface_arrays(i)
		if not material or arrays[Mesh.ARRAY_COLOR] == null:
			return null
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for j in colours.size():
			colours[j] = colours[j].linear_to_srgb()
		arrays[Mesh.ARRAY_COLOR] = colours
		var lods := {}
		for lod in source.get_surface_lod_count(i):
			lods[source.get_surface_lod_size(i, lod)] = source.get_surface_lod_indices(i, lod)
		result.add_surface_from_arrays(source.get_surface_primitive_type(i), arrays, [], lods,
			source.get_surface_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.albedo_color = Color("e1deda")
		result.surface_set_material(i, material)
		result.surface_set_name(i, source.get_surface_name(i))
	result.shadow_mesh = mesh.shadow_mesh
	return result
