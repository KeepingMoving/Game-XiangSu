extends Camera3D
## 机位跟随脚下，游戏和投影使用原村庄的米制世界坐标。
@export_range(3.2,9.0) var distance := 7.45
@export_range(0.001,0.015) var sensitivity := 0.006
@export var canopy_shader: Shader
var yaw := 0.0
var tilt := 0.38
var overview := false
var _probe := PhysicsShapeQueryParameters3D.new()
var _eye := SphereShape3D.new()
var _arm := 1.0
var _host: Node3D
var _canopy := ShaderMaterial.new()

func prepare_canopy(street: Node3D) -> void:
	_canopy.shader = canopy_shader
	for batch in street.get_children():
		if batch is MultiMeshInstance3D and (batch.name in ["ShadeTrees","ScholarTree"] or batch.name.begins_with("Meadow_")):
			batch.material_override = _canopy

func _ready() -> void:
	_host = get_parent()
	_eye.radius = 0.24
	_probe.shape = _eye
	_probe.collision_mask = 1
	far = 340
	near = 0.065
	fov = 64.0

func orbit(delta: Vector2) -> void:
	yaw = wrapf(yaw-delta.x*sensitivity,-PI,PI)
	tilt = clampf(tilt+delta.y*sensitivity,-0.115,1.1)

func frame(feet: Vector3, height: float, dt: float) -> void:
	_follow(feet,height,dt)
	_canopy.set_shader_parameter("eye",global_position)
	_canopy.set_shader_parameter("focus",_host.to_global(feet+Vector3.UP*(height+1.45)))

func _follow(feet: Vector3, height: float, dt: float) -> void:
	var area := get_viewport().get_visible_rect().size
	var target := feet+Vector3(0,1.7,-1.5)
	if overview:
		projection = PROJECTION_ORTHOGONAL
		position = target+Vector3(0,sin(deg_to_rad(37)),cos(deg_to_rad(37)))*40
		look_at(_host.to_global(target))
		return
	projection = PROJECTION_PERSPECTIVE
	var pivot := feet+Vector3.UP*(1.6+height)
	var radius := distance*clampf(1.78*area.y/area.x,1.0,1.24)
	var wanted := pivot + Vector3(0.8,sin(tilt)*radius,cos(tilt)*radius).rotated(Vector3.UP,yaw)
	_probe.transform = Transform3D(Basis.IDENTITY,_host.to_global(pivot))
	_probe.motion = _host.global_basis*(wanted-pivot)
	var available := get_world_3d().direct_space_state.cast_motion(_probe)[0]
	_arm = available if dt == 0 else minf(available, _arm + dt*2)
	position = pivot.lerp(wanted,maxf(_arm-0.012,0.025))
	var forward := Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var focus := pivot + forward * 3.5 + Vector3.UP * (0.65 if _arm>0.52 else 0.2)
	look_at(_host.to_global(focus))

func floor_hit(pixel: Vector2, y: float) -> Vector3:
	var ray := _host.global_basis.inverse()*project_ray_normal(pixel)
	var origin := _host.to_local(project_ray_origin(pixel))
	var d := (y-origin.y)/ray.y if absf(ray.y)>0.0001 else -1.0
	if d<0.0 or d>85.0:
		# 指向天空时保持朝前抛，不能把射线反向延伸到身后。
		d = 45.0
	var point := origin + ray*d
	point.y = y
	return point

func screen(at: Vector3) -> Vector2:
	return unproject_position(_host.to_global(at))

func visible_at(at: Vector3) -> bool:
	return not is_position_behind(_host.to_global(at)) and get_viewport().get_visible_rect().has_point(screen(at))

func aim_near(pixel: Vector2, bowl: Vector3, _radius: float) -> Vector3:
	var y := bowl.y
	var chosen := floor_hit(pixel,y)
	if overview: return chosen
	# 平视时水平面几乎是条线，用碗所在的垂直深度截面保留上下微调。
	var basis_view := _host.global_basis.inverse()*global_basis
	var distance_to_rim := position.distance_to(bowl)
	if absf(position.y-y) < 0.29*distance_to_rim:
		var px := (pixel-screen(bowl))*(2.0*tan(deg_to_rad(fov*0.5))*distance_to_rim/get_viewport().get_visible_rect().size.y)
		var fwd := -basis_view.z
		fwd.y = 0.0
		chosen = bowl + basis_view.x * px.x - fwd.normalized()*px.y*1.42
		chosen.y = y
	return chosen
