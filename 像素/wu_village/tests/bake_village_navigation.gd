extends SceneTree

const WorldMap = preload("res://wu_village/world/village_map.gd")
const OUTPUT := "res://wu_village/world/village_walkable.tres"


func _initialize() -> void:
	call_deferred("_bake")


func _bake() -> void:
	var world := WorldMap.new()
	root.add_child(world)
	world.build(false)
	var mesh := world.navigation.navigation_mesh
	if mesh.get_polygon_count() < 10:
		printerr("Wu Village navigation bake produced too few polygons")
		quit(1)
		return
	var result := ResourceSaver.save(mesh, OUTPUT)
	print("Wu Village navigation polygons: ", mesh.get_polygon_count(), ", save result: ", result)
	quit(result)
