extends "res://wu_village/session/village_game.gd"

@export var street_world: PackedScene
@export var title_view := Vector4(10.35, 0.04, -4.05, -0.50)
@export_range(8, 15, 0.5) var resting_camera_tilt := 8.0
@export_node_path("Node3D") var ancestral_hall: NodePath


func _make_map() -> Map:
	return street_world.instantiate() as Map


func _spawn_people() -> void:
	super._spawn_people()
	player.set_resting_tilt(resting_camera_tilt)


func _title() -> void:
	player.relocate(Vector3(title_view.x, title_view.y, title_view.z), title_view.w)
	super._title()


func _build_hud() -> void:
	hud.build(_mobile, true)
	var tree := world.get_node("OldLocust") as Node3D
	var places := {
		&"director": world.director_at, &"shop": world.shop_at, &"station": world.station_at,
		&"cane": world.cane_at, &"dog": world.dog_at, &"tree": tree.position,
	}
	if not ancestral_hall.is_empty():
		var hall := world.get_node(ancestral_hall) as Node3D
		places[&"hall"] = hall.position
	hud.configure_street_map(Map.MAX_BOUNDS, world.minimap_roads, world.minimap_buildings, places)


func _refresh_hud() -> void:
	super._refresh_hud()
	hud.update_street_position(player.global_position, player.body_facing())
