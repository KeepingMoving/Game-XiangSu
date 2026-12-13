extends SceneTree

func _initialize() -> void:
	var errors:=0
	var files:=0
	var total:=0
	for path in ["res://wu_village/life/residents/rounds.glb"] + _visitors():
		var scene: Node3D = load(path).instantiate()
		var parts:=scene.find_children("*","MeshInstance3D",true,false)
		files+=1
		if parts.is_empty() or (path.ends_with("rounds.glb") and parts.size()!=7):
			push_error("Missing artwork "+path)
			errors+=1
		for mesh: MeshInstance3D in parts:
			total+=1
			var material:=mesh.mesh.surface_get_material(0) as BaseMaterial3D
			var colors: PackedColorArray=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			if not material or not material.vertex_color_use_as_albedo or not material.vertex_color_is_srgb or not colors or colors[0]==Color.WHITE:
				push_error("未按村庄调色板导入 "+path+"/"+mesh.name)
				errors+=1
		scene.free()
	print("Work and visitors ",files," models ",total," meshes ",errors," paint errors")
	quit(int(errors!=0 or files!=11))

func _visitors() -> Array:
	var result: Array=[]
	for scene in preload("../classmates/company.gd").MODELS.values():
		result.append(scene.resource_path)
	return result
