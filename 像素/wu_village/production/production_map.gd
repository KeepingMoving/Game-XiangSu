extends "res://wu_village/production/rural_map.gd"

const CivicActor = preload("res://wu_village/production/civic_actor.gd")
const ELDER := preload("res://wu_village/production/models/char_ancestor.glb")

var _exploration_camera: Camera3D
var _afternoon_sky: Sky


func set_morning_sky(sky: Sky) -> void:
	set_south_gate_open(sky != null)
	$SouthernFields.visible = sky == null
	# The morning channel occupies the footprint of the classic northern backdrop.
	$NorthernHills.visible = sky == null
	$FarHouses/Roofline.visible = sky == null
	if sky:
		_afternoon_sky = _environment.sky
		_environment.sky = sky
	elif _afternoon_sky:
		_environment.sky = _afternoon_sky
		_afternoon_sky = null


func show_ancestor(value: bool) -> void:
	super.show_ancestor(value)
	var meeting_view: Camera3D = $AncestralHall/MeetingCamera
	if value and not is_instance_valid(_exploration_camera):
		_exploration_camera = get_viewport().get_camera_3d()
		meeting_view.make_current()
	elif not value and is_instance_valid(_exploration_camera):
		_exploration_camera.make_current()
		_exploration_camera = null


func _ancestral_site() -> void:
	var at: Vector3 = $AncestralHall.position
	var size := Vector2(6.1, 6.0)
	minimap_buildings.append(Rect2(Vector2(at.x, at.z) - size / 2.0, size))
	var floor_size := Vector3(6.1, 0.44, 5.90)
	_collision(at + Vector3.UP * floor_size.y * 0.5, floor_size)
	# Join the ramp's top edge to the hall floor so neither direction hits a lip.
	var threshold := Vector3(0, floor_size.y, floor_size.z * 0.5)
	var foot := Vector3(0, -0.02, 4.10)
	var pitch := atan2(threshold.y - foot.y, foot.z - threshold.z)
	var thickness := 0.08
	var ramp_center := (threshold + foot) * 0.5 - Vector3.UP.rotated(Vector3.RIGHT, pitch) * thickness * 0.5
	_collision(at + ramp_center, Vector3(3.76, thickness, threshold.distance_to(foot)), 0.0, pitch)
	_collision(at + Vector3(0, 1.68, -2.65), Vector3(5.85, 2.60, 0.20))
	_collision(at + Vector3(0, 0.77, -2.04), Vector3(2.43, 0.65, 0.59))
	for side: float in [-1.0, 1.0]:
		_collision(at + Vector3(side*2.85, 1.68, -0.42), Vector3(0.18, 2.60, 4.63))
		_collision(at + Vector3(side*1.92, 1.68, 1.81), Vector3(1.82, 2.60, 0.23))
		_collision(at + Vector3(side*1.04, 1.60, 1.25), Vector3(0.15, 2.30, 1.02))
		for column: float in [1.15, 2.71]:
			_collision(at + Vector3(side*column, 1.75, 2.66), Vector3(0.29, 2.66, 0.29))


func _build_event_sites() -> void:
	chicken_at = $SquareHens/BuffHen.global_position
	var hall: Node3D = $AncestralHall
	ancestor_scroll_at = hall.to_global(Vector3(-1.76, 0.0, 3.12))
	ancestor_at = hall.to_global(Vector3(0, 0.47, -1.10))
	ancestor_arrival = hall.to_global(Vector3(0, 0.50, 1.20))
	rope_arrival = Vector3(13.65, 0.08, -13.82)
	super._build_event_sites()


func _dress_event_sites() -> void:
	var bird: Node3D = $SquareHens/BuffHen
	_event_props.bind_authored_chicken(bird)
	_event_props.chicken_pose_changed.connect($SquareHens.set_warning_pose)
	_plate(chicken_at + Vector3(0.79, 0.68, -0.39),"村口鸡\n切磋请先备案",1.12,0.45,
		Color("#d2b68c"),Color("#604532"),true,-0.35)


func _walls_and_props() -> void:
	super._walls_and_props()
	var lane_pole: Vector3 = $LaneLandmarks.pole_at
	_collision(lane_pole + Vector3.UP * 2.35, Vector3(0.20, 4.70, 0.20))


func _bus() -> void:
	var at: Vector3 = $VillageStation.position
	_collision(at + Vector3.UP * 1.06, Vector3(2.68, 2.1, 4.3))
	_collision(at + Vector3(-3.48, 0.47, 2.73), Vector3(2.67, 0.94, 0.60))


func _dog_yard() -> void:
	super._dog_yard()
	var kennel: Node3D = $DogKennel
	_collision(kennel.position + Vector3.UP * 0.51, Vector3(1.36, 1.02, 1.31), kennel.rotation.y)
	var notice: Node3D = $BenchNotice
	_box(Vector3(notice.position.x, 0.39, notice.position.z - 0.035), Vector3(0.07, 0.78, 0.08), Color("#715643"))
	_box(notice.position - notice.basis.z * 0.035, Vector3(0.57, 0.27, 0.055), Color("#705541"), notice.basis)


func _person(role: StringName, at: Vector3, yaw: float) -> Node3D:
	if role == &"ancestor":
		var elder := ELDER.instantiate() as Node3D
		elder.position = at
		elder.rotation.y = yaw
		add_child(elder)
		return elder
	if role != &"director":
		return super._person(role, at, yaw)
	var director := CivicActor.new()
	director.name = "Director"
	director.position = director_at + Vector3(-0.12, 0, 0.42)
	director.rotation.y = yaw
	add_child(director)
	director.build(role)
	return director
