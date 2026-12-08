extends "res://wu_village/production/rural_map.gd"

const CivicActor = preload("res://wu_village/production/civic_actor.gd")


func _ancestral_site() -> void:
	var at: Vector3 = $AncestralHall.position
	var size := Vector2(6.1, 6.0)
	minimap_buildings.append(Rect2(Vector2(at.x, at.z) - size / 2.0, size))
	_collision(at + Vector3.UP * 1.7, Vector3(size.x, 3.4, size.y))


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


func _person(role: StringName, at: Vector3, yaw: float) -> void:
	if role != &"director":
		super._person(role, at, yaw)
		return
	var director := CivicActor.new()
	director.name = "Director"
	director.position = director_at + Vector3(-0.12, 0, 0.42)
	director.rotation.y = yaw
	add_child(director)
	director.build(role)
