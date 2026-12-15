extends MeshInstance3D
## Camera-local depth of field for the opaque 3D pass. Alpha lettering, film
## grain and captions are drawn later. The owner hides this on low and frees
## it with the shot. World-space focus marks are safe to seek backwards.
const Lens := preload("res://scripts/story/cinema/final_focus.gdshader")
var glass := ShaderMaterial.new()

func _init() -> void:
	name = "Lens"
	visible = false
	var quad := QuadMesh.new()
	quad.size = Vector2(2.,2.)
	mesh = quad
	glass.shader = Lens
	glass.render_priority = -96
	material_override = glass
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.

func focus(camera: Camera3D, at: Vector3, aperture := 1.) -> void:
	visible = aperture > .0
	if not visible:
		return
	var pose := camera.global_transform
	var distance := (pose.origin - at).dot(pose.basis.z)
	global_transform = Transform3D(pose.basis,pose.origin - pose.basis.z*.22)
	glass.set_shader_parameter("mark", maxf(camera.near,distance))
	glass.set_shader_parameter("aperture",clampf(aperture,.0,2.))
