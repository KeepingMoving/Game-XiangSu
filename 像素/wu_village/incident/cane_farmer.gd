extends CharacterBody3D

const Person = preload("res://wu_village/world/villager_model.gd")
const ChaseRules = preload("res://wu_village/incident/chase_rules.gd")
const Tuning = preload("res://wu_village/session/village_tuning.gd")
const TargetFinder = preload("res://wu_village/player/target_finder.gd")
const FONT = preload("res://wu_village/ui/village_font.tres")

signal chase_started
signal player_captured

var rules: ChaseRules
var _tuning: Tuning
var _agent: NavigationAgent3D
var _model: Person
var _home := Vector3.ZERO
var _last_seen := Vector3.ZERO
var _refresh := 0.0
var _stalled := 0.0
var _unreachable := false
var _tag: Label3D


func build(home: Vector3, values: Tuning, visual: Script = null) -> void:
	_home = home
	_tuning = values
	rules = ChaseRules.new(values)
	position = home
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.25
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.64
	collider.position.y = 0.82
	collider.shape = capsule
	add_child(collider)
	_agent = NavigationAgent3D.new()
	_agent.path_desired_distance = 0.45
	_agent.target_desired_distance = 0.74
	add_child(_agent)
	_model = visual.new() as Person if visual else Person.new()
	assert(_model, "Farmer visual must extend villager_model.gd")
	add_child(_model)
	_model.build(&"farmer")
	_model.rotation.y = PI * 0.88
	_tag = Label3D.new()
	_tag.position.y = 2.02
	_tag.text = "吴大爷"
	_tag.font = FONT
	_tag.font_size = 40
	_tag.pixel_size = 0.0045
	_tag.modulate = Color("#ffdeb2")
	_tag.outline_modulate = Color("#412820")
	_tag.outline_size = 12
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_tag)
	_tag.hide()


func start_chase(player: Vector3) -> void:
	_last_seen = player
	_refresh = 0.0
	_stalled = 0.0
	_unreachable = false
	rules.start()
	_tag.show()
	chase_started.emit()


func stop_chase() -> void:
	rules.stop()
	velocity = Vector3.ZERO
	_tag.hide()


func continue_search() -> void:
	rules.resume_search()
	_tag.show()


func tick(delta: float, player: Vector3, heat := 2) -> StringName:
	var active := rules.phase != ChaseRules.Phase.IDLE
	var toward := player - global_position
	var visible := active and TargetFinder.clear_line(get_world_3d(),
		global_position + Vector3.UP * 1.29, player + Vector3.UP * 1.22)
	if visible:
		_last_seen = player
	var result := rules.advance(delta, visible, toward.length(), _unreachable)
	if result == &"captured":
		_tag.hide()
		player_captured.emit()
		return result
	if result == &"chasing":
		_stalled = 0.0
		_refresh = 0.0
	if rules.phase == ChaseRules.Phase.IDLE:
		_tag.hide()
		_unreachable = false
	var goal := _last_seen if rules.phase != ChaseRules.Phase.IDLE else _home
	var difference := goal - global_position
	difference.y = 0.0
	var direction := Vector3.ZERO
	if difference.length_squared() > 0.45:
		direction = _path_direction(delta, goal, visible and rules.phase == ChaseRules.Phase.CHASE)
	var speed := 2.1
	if rules.phase == ChaseRules.Phase.CHASE:
		speed = _tuning.high_chase_speed if heat >= 3 else _tuning.chase_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = -0.1 if is_on_floor() else maxf(velocity.y - _tuning.gravity * delta, -20.0)
	move_and_slide()
	var flat_speed := Vector2(get_real_velocity().x, get_real_velocity().z)
	if flat_speed.length_squared() > 0.1:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-flat_speed.x, -flat_speed.y), minf(delta * 10.0, 1.0))
	_model.animate(delta, flat_speed.length())
	if rules.phase == ChaseRules.Phase.CHASE and difference.length() > 2.0 and flat_speed.length() < 0.45:
		_stalled += delta
		if _stalled >= 1.5:
			_refresh = 0.0
		_unreachable = _stalled >= 3.0
	elif difference.length() <= 2.0 or flat_speed.length() > 0.45:
		_stalled = 0.0
		_unreachable = false
	return result


func _path_direction(delta: float, goal: Vector3, direct_fallback: bool) -> Vector3:
	_refresh -= delta
	var next := goal
	if NavigationServer3D.map_get_iteration_id(_agent.get_navigation_map()) > 0:
		if _refresh <= 0.0:
			_agent.target_position = goal
			_refresh = 0.23
		next = _agent.get_next_path_position()
		if _agent.is_navigation_finished() and direct_fallback:
			next = goal
	elif not direct_fallback:
		return Vector3.ZERO
	var direction := next - global_position
	direction.y = 0.0
	return direction.normalized()
