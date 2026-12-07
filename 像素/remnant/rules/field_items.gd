extends RefCounted

# Values are instantiated once on pickup. The shop reveals that instance's value.
const FINDS := {
	"curio": {"dust": "蒙尘的小铜铃", "name": "三音青铜铃", "slots": 1, "weight": 1.2, "base": 76, "range": 35, "protectable": true},
	"chest": {"dust": "裹布中的重器", "name": "鸟首铜尊", "slots": 3, "weight": 4.4, "base": 200, "range": 80, "protectable": false},
	"pack": {"dust": "泥封的铜片", "name": "黑鸦巡线铭牌", "slots": 1, "weight": 0.7, "base": 48, "range": 25, "protectable": true},
	"sun": {"dust": "嵌玉的大型圆轮", "name": "青铜太阳轮", "slots": 3, "weight": 4.8, "base": 390, "range": 110, "protectable": false},
}


static func find_item(marker: String, run_id: int) -> Dictionary:
	var def: Dictionary = FINDS[marker]
	var variation := ("%s:%s" % [run_id, marker]).hash() % (int(def.range) + 1)
	return {"id": "%s:%s" % [run_id, marker], "kind": marker, "label": def.dust,
		"slots": def.slots, "weight": def.weight, "safe": false, "known": false,
		"protectable": def.protectable, "value": int(def.base) + variation}


static func battery(marker: String, run_id: int) -> Dictionary:
	return {"id": "%s:%s" % [run_id, marker], "kind": marker, "label": "应急空间稳定电池",
		"slots": 1, "weight": 1.5, "safe": false, "known": true, "protectable": false,
		"value": 0}


static func appraise(item: Dictionary) -> void:
	item.label = FINDS[item.kind].name
	item.known = true
