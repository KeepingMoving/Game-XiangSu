extends Resource

@export_group("程潜")
@export var walking_speed := 4.2
@export var sprint_speed := 6.0
@export var crouch_speed := 2.2
@export var roll_cost := 25.0

@export_group("标准武器")
@export var revolver_damage := 45
@export var submachine_damage := 18
@export var crowbar_damage := 30

@export_group("首关标准敌人")
@export var puppet_hp := 100
@export var puppet_mask_hp := 30
@export var dog_hp := 40
@export var guard_hp := 300
@export var puppet_damage := 60
@export var dog_damage := 25
@export var guard_damage := 45

@export_group("三次探索")
@export var normal_hp := Vector3(1.0, 1.15, 1.30)
@export var normal_damage := Vector3(1.0, 1.10, 1.20)
@export var boss_hp := Vector3i(1200, 1380, 1560)
@export var boss_mask_hp := Vector3i(60, 65, 75)
@export var root_damage := Vector3i(30, 33, 36)
