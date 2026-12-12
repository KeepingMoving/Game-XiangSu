extends RefCounted
## 晨练是固定的一次委托。所有运动完成事件由场景核实后提交。
const Dialogue := preload("res://wu_village/morning/dialogue.gd")

const LOCATIONS := {"claim": "tree", "align": "ditch", "roll": "wheel", "wedge": "coil_end"}

var _data: Dictionary
var _dialogue: Dialogue


func _init(data: Dictionary) -> void:
	_data = data
	_dialogue = Dialogue.new(data.nodes)


func begin(run_id: String, draw_seed: int) -> Dictionary:
	return {
		"run_id": run_id, "quest_id": _data.quest_id, "serial": 0, "processed": {},
		"phase": "available", "mode": "world", "node": "", "flags": {},
		"starter": "", "draw_seed": draw_seed, "shovel": 0, "tone": "",
		"reputation": 0, "affinity": 0, "ice_pop": 0,
		"fallen": false, "aligned": false, "notch": 0, "parked": false,
		"alt": false, "next": "", "choice_id": "", "selected": "", "reply": "",
		"position": [0.0, 0.0, 0.0], "receipt": "", "transactions": {}
	}


func view(state: Dictionary) -> Dictionary:
	var result := state.duplicate(true)
	var lines: Array[String] = []
	if state.mode == "choice":
		for row in _dialogue.options(state):
			lines.append(row.say)
	result.choices = lines
	result.prompt = _dialogue.prompt(state)
	result.note = _note(state)
	if state.mode == "preview":
		result.receipt = _receipt(state)
	return result


func _note(s: Dictionary) -> String:
	match s.phase:
		"ready": return "回纱门找吴大爷交差"
		"active":
			if s.starter == "":
				return "去老槐树下摸签，顺带领锹"
			if s.notch == 3:
				return "等钢卷停稳，去白圈插楔"
			if not s.aligned:
				return "到沟边请吴大爷扶正钢卷"
			return "把晨练卷摇回白圈　%d / 3" % s.notch
	return ""


func propose(state: Dictionary, intent: Dictionary) -> Dictionary:
	if intent.get("run_id", state.run_id) != state.run_id:
		return _reject("这不是当前的晨练进度。")
	var action := str(intent.get("type", ""))
	var target: String = LOCATIONS.get(action, state.quest_id)
	if LOCATIONS.has(action) and intent.get("target_id", target) != target:
		return _reject("这个物件用不上。")
	var event_id := str(intent.get("event_id", ""))
	# 当前档的自增编号由规则层保留，外部事件用另外的 ID 去重。
	if event_id.begins_with(state.run_id + "/") or state.processed.has(event_id):
		return _reject("这个动作已经记过了。")
	var s := state.duplicate(true)
	if not _apply(s, action, intent):
		return _reject("眼下还不能这么做。")
	if s.phase == "active" and s.parked and s.starter != "":
		s.phase = "ready"
	if intent.has("position"):
		var p: Variant = intent.position
		if not p is Array or p.size() != 3:
			return _reject("落脚点格式不正确。")
		for coordinate in p:
			if not (coordinate is float or coordinate is int) or not is_finite(coordinate):
				return _reject("落脚点坐标不正确。")
		s.position = p.duplicate()
	if action == "alt":
		return {"ok": true, "state": s, "event": {}}
	s.serial += 1
	if event_id != "":
		s.processed[event_id] = true
	else:
		event_id = "%s/%d" % [s.run_id, s.serial]
	var event := {
		"event_id": event_id, "run_id": s.run_id, "actor_id": "player",
		"target_id": intent.get("target_id", target), "game_tick": intent.get("game_tick", s.serial),
		"payload": {"action": action, "choice_id": s.choice_id, "phase": s.phase, "notch": s.notch}
	}
	return {"ok": true, "state": s, "event": event}


func _reject(reason: String) -> Dictionary:
	return {"ok": false, "message": reason}


func _apply(s: Dictionary, action: String, intent: Dictionary) -> bool:
	if action == "checkpoint":
		return true
	match s.mode:
		"world":
			return _world(s, action, intent)
		"choice":
			match action:
				"alt":
					s.alt = not s.alt
				"back":
					_dialogue.open(s, "")
				"choose":
					if not intent.get("index") is int or not _dialogue.select(s, intent.index):
						return false
					if s.next == "job1":
						s.fallen = true
					if s.next == "@accept:q01":
						return _accept(s)
				_: return false
		"preview":
			if action == "back":
				_dialogue.open(s, "q01_end")
			elif action == "confirm":
				return _settle(s)
			else:
				return false
		"reply":
			if action != "next":
				return false
			if s.next == "@settle:q01":
				s.mode = "receipt"
			else:
				_dialogue.open(s, "" if s.next.begins_with("@") else s.next)
		"receipt":
			if action != "next" and action != "back":
				return false
			_dialogue.open(s, "")
		_: return false
	return true


func _world(s: Dictionary, action: String, intent: Dictionary) -> bool:
	match action:
		"talk":
			match s.phase:
				"available": _dialogue.open(s, "job1" if s.fallen else "q01")
				"active":
					s.mode = "reply"
					s.reply = _note(s) + "。"
					s.next = "@end"
				"ready": _dialogue.open(s, "q01_end")
				"completed": s.mode = "receipt"
		"door", "reach":
			if s.fallen:
				return false
			_dialogue.open(s, "q01")
			return _dialogue.select(s, 1 if action == "door" else 0)
		"fall":
			if s.fallen:
				return false
			s.fallen = true
		"claim":
			if s.starter != "" or not _record(s, "claim"):
				return false
			var rng := RandomNumberGenerator.new()
			rng.seed = s.draw_seed
			s.starter = _data.starters[rng.randi_range(0, _data.starters.size() - 1)].name
			s.shovel = 1
			s.flags.starter_claimed = true
		"align":
			if not s.fallen or s.aligned:
				return false
			s.aligned = true
		"roll":
			if not s.aligned or s.notch >= 3 or intent.get("notch") != s.notch + 1:
				return false
			s.notch += 1
		"wedge":
			var seconds: Variant = intent.get("still_seconds", 0.0)
			if not (seconds is float or seconds is int) or not is_finite(seconds) or seconds < 1.0:
				return false
			if s.parked or s.notch != 3 or intent.get("inside") != true:
				return false
			s.parked = true
			s.flags.coil_parked = true
		_: return false
	return true


func _record(s: Dictionary, action: String) -> bool:
	var key := "%s/%s/%s" % [s.run_id, s.quest_id, action]
	if s.transactions.has(key):
		return false
	s.transactions[key] = true
	return true


func _accept(s: Dictionary) -> bool:
	if s.phase != "available" or not _record(s, "accept"):
		return false
	s.phase = "active"
	var tone: Dictionary = _data.tones.get(s.tone, _data.tones.plain)
	s.reputation += int(tone.reputation)
	s.affinity = clampi(s.affinity + int(tone.affinity), -100, 100)
	s.ice_pop += int(tone.ice_pop)
	return true


func _receipt(s: Dictionary) -> String:
	var reward: Dictionary = _data.reward
	var tone: Dictionary = _data.tones.get(s.tone, _data.tones.plain)
	var result := "口碑 +%d　吴大爷好感 +%d" % [reward.reputation, reward.affinity]
	if s.affinity < 0:
		result += "　和好 +%d" % reward.negative_bonus
	if tone.affinity > 0:
		result += "\n已记人情　口碑 +%d　好感 +%d" % [tone.reputation, tone.affinity]
		if tone.ice_pop > 0:
			result += "　冰棍 ×%d" % tone.ice_pop
	return result + "\n不扣物品，签和锹留着。"


func _settle(s: Dictionary) -> bool:
	if s.phase != "ready" or not s.parked or s.starter == "":
		return false
	if not _record(s, "settle") or not _dialogue.confirm(s):
		return false
	s.receipt = _receipt(s)
	var reward: Dictionary = _data.reward
	var bonus := int(reward.negative_bonus) if s.affinity < 0 else 0
	s.reputation += int(reward.reputation)
	s.affinity = clampi(s.affinity + int(reward.affinity) + bonus, -100, 100)
	s.flags.first_side_quests = true
	s.flags.rummaging = true
	s.phase = "completed"
	return true
