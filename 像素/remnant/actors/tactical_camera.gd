extends Camera3D
## Screen-relative movement and lookahead share one fixed oblique ground basis.

const Controls := preload("res://remnant/actors/controls.gd")
@export_range(36.0, 60.0) var tilt_degrees := Controls.DEFAULT_TILT
@export_range(10.0, 24.0) var view_height := 12.0
@export_range(0.0, 45.0) var bearing_degrees := 32.0
var followed: Node3D
var cursor := Vector2.ZERO
var focus := false
var lead_fraction := 0.2
var _look_offset := Vector3.ZERO
var _follow_center := Vector3.ZERO
var _cursor_known := false

func _ready() -> void:
	top_level = true
	projection = Camera3D.PROJECTION_ORTHOGONAL
	size = view_height
	near = 0.15
	far = 110.0
	current = true
	sync_position(0.0)

func set_cursor(point: Vector2) -> void:
	cursor = point
	_cursor_known = true

func screen_target() -> Vector2:
	if _cursor_known:
		return cursor
	return get_viewport().get_visible_rect().size * Vector2(0.5, 0.34)

func ground_direction(axis: Vector2) -> Vector3:
	return Vector3(axis.x, 0.0, axis.y).rotated(Vector3.UP, deg_to_rad(bearing_degrees))

func _process(delta: float) -> void:
	sync_position(delta)

func sync_position(dt: float) -> void:
	if not is_instance_valid(followed):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var offset := Vector3.ZERO
	if _cursor_known and viewport_size.y > 0.0:
		var normalized := (cursor / viewport_size - Vector2(0.5, 0.5)) * 2.0
		normalized = normalized.limit_length(1.0)
		var weight := minf(0.4, lead_fraction * 2.0) if focus else lead_fraction
		offset = ground_direction(Vector2(normalized.x * viewport_size.aspect(), normalized.y)) * view_height * 0.5 * weight
	_look_offset = _look_offset.lerp(offset, 1.0 if dt <= 0.0 else 1.0 - exp(-6.0 * dt))
	var target := followed.global_position + Vector3.UP * 0.7 + Vector3.FORWARD * 1.4
	if dt <= 0.0 or _follow_center.distance_squared_to(target) > 100.0:
		_follow_center = target
	else:
		_follow_center = _follow_center.lerp(target, 1.0 - exp(-12.0 * dt))
	var center := _follow_center + _look_offset
	var angle := deg_to_rad(tilt_degrees)
	global_position = center + (Vector3.UP * sin(angle) + ground_direction(Vector2.DOWN) * cos(angle)) * 23.0
	look_at(center, Vector3.UP)

func pointer_world(height: float, actor_rid: RID) -> Vector3:
	var point := screen_target()
	var start := project_ray_origin(point)
	var direction := project_ray_normal(point)
	# The cursor can pick the actual surface of an enemy. Cover is checked independently at muzzle height.
	var query := PhysicsRayQueryParameters3D.create(start, start + direction * far, 4, [actor_rid])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		if hit.collider.has_method("pointer_target"):
			return hit.collider.pointer_target(self, point, hit.position)
		return hit.position
	return start + direction * ((height - start.y) / direction.y)
