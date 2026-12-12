class_name MorningRun
extends RefCounted
## One session. Inputs are observations, never rewards supplied by a view.

const STEPS := [&"reply", &"draw", &"pack", &"place", &"turn_in"]
var _data: Dictionary
var _step: String = "reply"
var _choice: int = 0
var _affinity: int
var _reputation: int = 0
var _items: Dictionary = {}
var _ability: String = ""
var _unlocks: Array[String] = []
var _gifts: Array[String] = []
var _ate: bool = false
var _bin: String = "untouched"


func _init(data: Dictionary) -> void:
	_data = data.duplicate(true)
	_affinity = int(_data.npc.initial_affinity)


func snapshot() -> Dictionary:
	var npc: Dictionary = _data.npc
	return {
		"step": _step, "choice": _choice, "ability": _ability,
		"affinity": _affinity, "reputation": _reputation,
		"title": npc.liked_title if _affinity >= npc.liked_at else npc.polite_title,
		"items": _items.duplicate(), "unlocks": _unlocks.duplicate(),
		"gifts": _gifts.duplicate(), "ate": _ate, "bin": _bin,
	}


func submit(action: StringName, facts: Dictionary = {}) -> Dictionary:
	var reason: String = _rejection(action, facts)
	if not reason.is_empty():
		return {"ok": false, "reason": reason, "events": [], "state": snapshot()}

	var events: Array[String] = [String(action)]
	var quest: Dictionary = _data.quest
	var affinity_before: int = _affinity
	var reputation_before: int = _reputation
	match action:
		&"reply":
			_choice = facts.choice
			var option: Dictionary = quest.options[_choice - 1]
			_affinity += int(option.affinity_delta)
			if not option.bonus_item.is_empty():
				_grant(option.bonus_item, events)
			_step = "draw"
		&"draw":
			_ability = quest.starter_ability
			_grant(quest.starter_item, events)
			_step = "pack"
		&"pack":
			_step = "place"
		&"place":
			_step = "turn_in"
		&"turn_in":
			_affinity += int(quest.rewards.affinity)
			_reputation += int(quest.rewards.reputation)
			_unlocks.assign(quest.rewards.unlock_flags)
			_step = "complete"
		&"eat", &"gift":
			var id: String = facts.item
			_items[id] -= 1
			if _items[id] == 0:
				_items.erase(id)
			events.append("item_consumed")
			if action == &"eat":
				_ate = true
				events.append("stamina_refilled")
			else:
				_gifts.append(id)
				_affinity += int(_data.items[id].gift_affinity)
		&"rummage":
			_bin = "caught" if facts.witnessed else "safe"
			_grant(_data.bin.loot, events)
			if facts.witnessed:
				_affinity += int(_data.bin.affinity_delta)
				_reputation += int(_data.bin.reputation_delta)
	_affinity = clampi(_affinity, -100, 100)
	if _affinity != affinity_before:
		events.append("affinity_changed")
	if _reputation != reputation_before:
		events.append("reputation_changed")
	return {"ok": true, "reason": "", "events": events, "state": snapshot()}


func _grant(id: String, events: Array[String]) -> void:
	_items[id] = _items.get(id, 0) + 1
	events.append("item_acquired")


func _rejection(action: StringName, facts: Dictionary) -> String:
	if action in STEPS and action != _step:
		return "请先完成当前这一步。"
	match action:
		&"reply":
			if facts.get("choice") is not int or facts.choice < 1 or facts.choice > 3:
				return "请选择一句话。"
		&"pack":
			var target: Variant = facts.get("target")
			if not (target is String or target is StringName) or target != _data.ability.target:
				return "对准沟里的钢卷。"
			if facts.get("clear") is not bool or not facts.clear:
				return "对准沟里的钢卷。"
			var distance: Variant = facts.get("distance")
			if not (distance is float or distance is int) or not is_finite(distance):
				return "找不到钢卷。"
			if distance < 0.0 or distance > _data.tuning.pack_range:
				return "再靠近钢卷一点。"
		&"place":
			if facts.get("on_mat") is not bool or not facts.on_mat:
				return "走到吴大爷脚边的晨练垫再放下。"
		&"gift", &"eat":
			if not _items.has(facts.get("item")):
				return "背包里没有这件东西。"
			var item: Dictionary = _data.items[facts.item]
			if action == &"gift" and (_step != "complete" or item.gift_affinity <= 0):
				return "现在还不能送这件礼物。"
			if action == &"eat" and not item.refill_stamina:
				return "这可吃不得。"
		&"rummage":
			if "trash_rummaging" not in _unlocks:
				return "先帮吴大爷把钢卷送回去。"
			if _bin != "untouched":
				return "这只桶已经翻过了。"
			if facts.get("witnessed") is not bool:
				return "先看看吴大爷在哪。"
		&"draw", &"turn_in":
			pass
		_:
			return "没有这个动作。"
	return ""
