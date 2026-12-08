extends "res://wu_village/session/village_game.gd"

@export var street_world: PackedScene
@export var title_view := Vector4(9.85, 0.04, -5.38, -0.41)


func _make_map() -> Map:
	return street_world.instantiate() as Map


func _title() -> void:
	player.relocate(Vector3(title_view.x, title_view.y, title_view.z), title_view.w)
	super._title()


func _build_hud() -> void:
	hud.build(_mobile, true)
	var tree := world.get_node("OldLocust") as Node3D
	hud.configure_street_map(Map.MAX_BOUNDS, world.minimap_roads, world.minimap_buildings, {
		&"director": world.director_at, &"shop": world.shop_at, &"station": world.station_at,
		&"cane": world.cane_at, &"dog": world.dog_at, &"tree": tree.position,
	})


func _refresh_hud() -> void:
	super._refresh_hud()
	hud.update_street_position(player.global_position, player.body_facing())
