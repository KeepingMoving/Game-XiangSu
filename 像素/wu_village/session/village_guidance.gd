extends RefCounted

const Run = preload("res://wu_village/session/village_run.gd")
const Errands = preload("res://wu_village/errands/village_errands.gd")
const Catalog = preload("res://wu_village/market/shop_catalog.gd")

const NAMES := {
	&"director": "村委服务点", &"shop": "小卖部", &"station": "末班车站",
	&"dog": "大黄狗窝", &"cargo_a": "甲号货箱", &"cargo_b": "乙号货箱",
	&"work_a": "甘蔗地登记点", &"work_b": "小卖部登记点", &"work_c": "老槐树登记点",
}
const ARROWS := ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]


static func destination(state: Run) -> StringName:
	if state.reason != &"" or state.heat >= 4:
		return &""
	if state.heat >= 2:
		return &"director"
	if state.ticket and state.elapsed < Run.STATION_CLOSE and state.debt == 0 and state.heat == 0:
		return &"station"
	if state.elapsed >= Run.STATION_CLOSE and state.resident_status() == &"resident_eligible":
		return &"director"
	if state.errands.cycle != Errands.Cycle.NONE:
		for id: StringName in Errands.WORK_POINTS:
			if state.errands.work_needed(id):
				return id
		return &"director"
	if state.debt > 0:
		return &"director"
	if state.errands.cargo == Errands.Cargo.ACTIVE:
		for id: StringName in Errands.CARGO_POINTS:
			if state.errands.cargo_needed(id):
				return id
		return &"shop"
	if state.paper == Run.Paper.IN_HAND:
		return &"shop"
	if state.has_sausage and not state.good_deeds.has(&"t03"):
		return &"dog"
	if state.good_deeds.size() == 3:
		return &"director" if state.heat == 0 else &""
	if state.ticket and state.elapsed < Run.STATION_CLOSE:
		return &""
	if state.elapsed >= Run.STATION_CLOSE:
		if state.paper == Run.Paper.AVAILABLE:
			return &"director"
		if not state.good_deeds.has(&"t02") or state.cash >= Catalog.price(&"buy_sausage"):
			return &"shop"
		return &"director"
	return &"director"


static func bearing(player: Vector3, heading: Vector3, anchor: Vector3, can_interact: bool) -> String:
	if can_interact:
		return "·"
	var offset := anchor - player
	var radial := Vector2(offset.x, offset.z)
	var forward := Vector2(heading.x, heading.z)
	var sector := roundi(forward.angle_to(radial) / (TAU / 8.0))
	return ARROWS[posmod(sector, ARROWS.size())]
