extends Resource
## Visit-specific geometry, encounter budget, and stage gates. The three resources use the same station mesh.

@export_range(1, 3) var visit := 1
@export var open_staff_stairs := false
@export var root_barricade := false
@export var close_east_shaft := false
@export var arcade_puppets := 3
@export var control_puppets := 1
@export var platform_puppets := 2
@export var arcade_dogs := 0
@export var control_dogs := 1
@export var platform_dogs := 2
@export var reinforcement_cap := 3
