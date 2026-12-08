extends SceneTree

const Apron := preload("res://wu_village/art_review/street_apron.gd")
const OUTPUT := "res://wu_village/production/courtyard_soil.res"


func _initialize() -> void:
	var generator := Apron.new()
	var start := Time.get_ticks_usec()
	var soil := generator.build_soil_mesh()
	var build_us := Time.get_ticks_usec() - start
	generator.free()
	if not OS.get_cmdline_user_args().has("--check"):
		var status := ResourceSaver.save(soil, OUTPUT, ResourceSaver.FLAG_COMPRESS)
		if status != OK:
			quit(status)
			return
	start = Time.get_ticks_usec()
	var baked := ResourceLoader.load(OUTPUT, "ArrayMesh", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
	var load_us := Time.get_ticks_usec() - start
	if not baked or baked.get_surface_count() != 1:
		quit(1)
		return
	var source := soil.surface_get_arrays(0)
	var copy := baked.surface_get_arrays(0)
	for channel in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_INDEX, Mesh.ARRAY_COLOR, Mesh.ARRAY_NORMAL]:
		if source[channel] != copy[channel]:
			printerr("Outdated courtyard mesh, channel ", channel)
			quit(1)
			return
	print("COURTYARD BAKE: ", source[Mesh.ARRAY_INDEX].size() / 3,
			" triangles, geometry identical; generation ", build_us, " us; load ", load_us, " us")
	quit()
