extends SpotLight3D
## Real spot lighting and a low-cost illuminated dust ribbon share the hand-held lens.
## Each slice ends at the first obstacle in its direction.
const HAZE := preload("res://remnant/actors/dust_beam.gdshader")
const REACH := 12.0
const HALF_ANGLE := 22.0
const SECTORS := 15
var _spans := PackedFloat32Array()
var _directions := PackedVector3Array()
var _surface := ShaderMaterial.new()
var _haze := MeshInstance3D.new()
var _query := PhysicsRayQueryParameters3D.new()
var _age := 1.0
var _previous := Transform3D.IDENTITY

func _ready() -> void:
	light_color = Color("#ffe1a5")
	light_energy = 6.8
	spot_range = REACH
	spot_attenuation = 0.85
	spot_angle = HALF_ANGLE
	spot_angle_attenuation = 1.18
	shadow_enabled = true
	shadow_bias = 0.025
	shadow_normal_bias = 0.35
	_query.collision_mask = 1 | 4
	_query.hit_from_inside = true
	_spans.resize(SECTORS)
	_spans.fill(REACH)
	for i in SECTORS:
		var u := float(i)/float(SECTORS-1)
		_directions.append(Vector3((u*2.0-1.0)*0.30, 0,-1))
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(SECTORS-1):
		var left := float(i)/float(SECTORS-1)
		var right := float(i+1)/float(SECTORS-1)
		# Subdivide along the cone so the angular density interpolates smoothly near the lens.
		for j in 10:
			var near_edge := float(j*j)/100.0
			var far_edge := float((j+1)*(j+1))/100.0
			for uv: Vector2 in [Vector2(left,near_edge),Vector2(left,far_edge),Vector2(right,far_edge),Vector2(right,far_edge),Vector2(right,near_edge),Vector2(left,near_edge)]:
				sheet.set_uv(uv)
				sheet.add_vertex(Vector3((uv.x*2-1)*0.3*REACH,0,-uv.y*REACH))
	_surface.shader = HAZE
	_surface.set_shader_parameter("spans",_spans)
	_haze.mesh = sheet.commit()
	_haze.material_override = _surface
	_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haze.custom_aabb = AABB(Vector3(-4.8,-0.3,-REACH-0.1), Vector3(9.6,1.0,REACH+0.2))
	add_child(_haze)

func _physics_process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_age += dt
	var pose := global_transform
	if _age < 0.045 and pose.origin.distance_squared_to(_previous.origin)<0.12 and pose.basis.z.dot(_previous.basis.z)>0.992: return
	_age = 0
	_previous = pose
	_query.from = pose.origin
	var space := get_world_3d().direct_space_state
	for i in SECTORS:
		_query.to = pose * (_directions[i]*REACH)
		var hit := space.intersect_ray(_query)
		_spans[i] = REACH if hit.is_empty() else clampf(-to_local(hit.position).z,0.02,REACH)
	_surface.set_shader_parameter("spans",_spans)

func reaches(point: Vector3) -> bool:
	if not is_visible_in_tree(): return false
	var offset := point-global_position
	if offset.length_squared() < 0.0001: return true
	if offset.length_squared() > REACH*REACH or (-global_basis.z).dot(offset.normalized()) < cos(deg_to_rad(HALF_ANGLE)): return false
	# World marker positions can lie directly on a solid surface.
	var test := PhysicsRayQueryParameters3D.create(global_position,point,1)
	test.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(test)
	return hit.is_empty() or point.distance_squared_to(hit.position)<0.12*0.12
