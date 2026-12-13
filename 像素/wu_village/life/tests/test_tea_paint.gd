extends SceneTree

func _initialize() -> void:
	var room=load("res://wu_village/life/activities/porch/teahouse.glb").instantiate()
	var coat:=0
	var count:=0
	for mesh in room.find_children("*","MeshInstance3D",true,false):
		count+=1
		var mat=mesh.mesh.surface_get_material(0)
		if mat is BaseMaterial3D and mat.vertex_color_use_as_albedo and mat.vertex_color_is_srgb:
			var colors:PackedColorArray=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			if colors.size()>5 and colors[0].is_equal_approx(Color.WHITE)==false: coat+=1
	room.free()
	print("Tea set paint ",coat,"/",count)
	if coat!=11 or count!=11: push_error("茶桌或竹帘未使用 Blender 顶点色")
	quit(int(coat!=11 or count!=11))
