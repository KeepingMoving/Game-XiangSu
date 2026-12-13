@tool
extends EditorScenePostImport
## Share the existing Compatibility paint conversion. Keep the guest glass and
## solid base factors, and preserve the separately authored emissive surfaces.

const PAINT := preload("res://wu_village/life/people/import_paint.gd")


func _post_import(scene: Node) -> Object:
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var painted := part.mesh as ArrayMesh
		var material := painted.surface_get_material(0) as BaseMaterial3D
		if material.emission_enabled:
			continue
		var base := material.albedo_color
		var converted := PAINT._convert(painted)
		if converted == null:
			push_error("Missing visitor paint in %s / %s" % [get_source_file(), part.name])
			return null
		material.albedo_color = base
		if base.a < 1.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.mesh = converted
	return scene
