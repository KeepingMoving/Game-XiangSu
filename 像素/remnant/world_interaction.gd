extends RefCounted

# World marker IDs describe fixtures; BR codes follow the collection catalogue.
const Items := preload("res://remnant/rules/field_items.gd")
const LABELS := {"supply":"先遣维修箱","curio":"蒙尘铜簪","toy":"陶鸟","bell":"刻痕铜铃","pack":"黑鸦遗物夹层",
	"chest":"金库旧物","cache":"悬车藏品","sun":"神树残枝","evidence":"查看铭片","jade":"裂玉红绳",
	"compass":"乱转的金属盘","battery1":"稳定电池 B-01","battery2":"稳定电池 B-02","monitor":"站务监控",
	"key":"金库钥匙","lock":"金库插销","gate":"检票闸机","shaft":"维修竖井 X1","shaft2":"员工坡道 X2",
	"root1":"根须节点 Ⅰ","root2":"根须节点 Ⅱ","fuse":"备援保险丝","backup":"恢复备用供电",
	"station_key":"青铜站长令","blast":"站长令门","pillar":"解除镇魂柱","lift":"紧急电梯 X3",
	"corpse":"上次失落的行囊","boss_supply":"封印补给柜","ammo_b2":"站务补给柜","ammo_c1":"站台补给柜",
	"smg":"黑鸦改装冲锋枪","shrine":"祭坛补充灵韵"}
const ZONES := {"A":"安检大厅","B1":"地下商业街","B2":"站务控制室","B3":"失物金库","C":"主站台",
	"C1":"闸机站台","C2":"黑鸦车厢","C3":"悬空车厢","C4":"员工坡道","C5":"东维修井","D":"祭坛","D1":"神树祭坛","D2":"紧急电梯"}
const MINIMAP_IDS := ["battery1","battery2","shaft","shaft2","blast","lift","corpse","backup","fuse","station_key"]
const REFLECTORS := ["supply","battery1","battery2","curio","toy","bell","pack","evidence","key","station_key",
	"jade","compass","fuse","cache","sun","chest","smg","boss_supply","ammo_b2","ammo_c1","corpse"]

static func rule_id(id: String) -> String:
	return Items.canonical(id)

static func target(field, max_range := 3.35, filter_ids: Array = []) -> String:
	var viewer = field.walker
	var start: Vector3 = viewer.global_position + Vector3.UP*1.02
	var mouse: Vector2 = viewer.get_viewport().get_mouse_position()
	var best := INF
	var picked := ""
	for key: String in field.landmarks:
		if (not filter_ids.is_empty() and key not in filter_ids) or not field.available(key): continue
		var point: Vector3 = field.landmarks[key]
		var dist := start.distance_to(point)
		if dist > max_range: continue
		var ray := PhysicsRayQueryParameters3D.create(start,point,1)
		var block: Dictionary = viewer.get_world_3d().direct_space_state.intersect_ray(ray)
		if not block.is_empty() and point.distance_to(block.position)>0.95: continue
		var pixel := mouse.distance_to(viewer.camera.unproject_position(point))
		var score := dist + minf(pixel/64.0,5.0)
		if score < best:
			best=score
			picked=key
	return picked
