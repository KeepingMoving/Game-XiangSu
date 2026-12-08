extends Resource

@export_group("Movement")
@export var walk_speed := 4.5
@export var sprint_speed := 7.0
@export var drink_speed := 10.0
@export var acceleration := 18.0
@export var braking := 22.0
@export var jump_speed := 4.5
@export var gravity := 18.0
@export var camera_distance := 4.5
@export var camera_fov := 75.0
@export var interaction_distance := 2.5

@export_group("Sugarcane chase")
@export var chase_speed := 6.2
@export var high_chase_speed := 8.0
@export var catch_distance := 1.5
@export var catch_seconds := 0.5
@export var lost_distance := 12.0
@export var lost_seconds := 2.0
@export var search_seconds := 12.0
@export var warning_seconds := 10.0

@export_group("Rule events")
@export var gaze_distance := 4.0
@export var dog_radius := 3.75
@export var chicken_radius := 3.0
@export var event_windup := 0.8
@export var event_cooldown := 20.0
@export var ancestor_delay := 3.0

@export_group("World audio")
@export_range(-42.0, -9.0, 0.5) var world_ambience_db := -20.0
@export_range(0.0, 18.0, 0.5) var night_ambience_drop_db := 7.0
@export_range(0.0, 18.0, 0.5) var incident_ambience_drop_db := 8.0
