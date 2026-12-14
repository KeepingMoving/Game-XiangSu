extends RefCounted

const FRIENDS := [3, 4, 5, 6, 7]
const HAZARDS := [8, 9, 10, 11, 12, 13, 14]
const PAIRS := [[13, 2], [10, 13], [9, 2], [8, 2], [11, 2], [8, 10], [9, 11]]
const COMPANIONS := [8, 9, 10, 11, 2]

var rng := RandomNumberGenerator.new()
var _data: Array
var _notices: Array
var _seen := {}
var _cycle := {}


func _init(data: Array, notices: Array) -> void:
	_data = data
	_notices = notices


func draw(night: int, friends: Dictionary) -> Array:
	if night == 1 or night == 2:
		_seen.clear()
	# 第 4 晚至少有两位朋友，第 6 晚至少三位。不会因抽签必败。
	var cards: Array = []
	match night:
		1: cards = [1]
		2: cards = [_pick(FRIENDS)]
		3: cards = [_pick(HAZARDS + [15])]
		4:
			if friends.size() < 2 or rng.randf() < 0.6:
				cards = [_new_friend(friends)]
			else:
				cards = [_pick([2] + HAZARDS)]
		5:
			if 15 not in _seen and rng.randf() < 0.55:
				cards = [15]
			else:
				cards = [_pick([2] + HAZARDS + FRIENDS)]
		6:
			if friends.size() < 3 or rng.randf() < 0.55:
				var companion := _new_friend(friends)
				var options := COMPANIONS.duplicate()
				for id: int in COMPANIONS:
					if _data[id - 1].anchor == _data[companion - 1].anchor:
						options.erase(id)
				cards = [companion, _pick(options)]
			else:
				cards = PAIRS[rng.randi_range(0, PAIRS.size() - 1)].duplicate()
	for id: int in cards:
		_seen[id] = true
		_cycle[id] = true
	if _cycle.size() == _data.size():
		_cycle.clear()
	return cards


func _new_friend(friends: Dictionary) -> int:
	var pool: Array = []
	for id: int in FRIENDS:
		if not friends.has(_data[id - 1].roommate_key):
			pool.append(id)
	return _pick(pool if not pool.is_empty() else FRIENDS)


func _pick(pool: Array) -> int:
	# 连续续租优先展示尚未见过的异常。
	var fresh: Array[int] = []
	var unused: Array[int] = []
	for id: int in pool:
		if not _seen.has(id):
			unused.append(id)
			if not _cycle.has(id):
				fresh.append(id)
	var valid: Array = fresh if not fresh.is_empty() else unused
	if valid.is_empty():
		valid = pool
	return valid[rng.randi_range(0, valid.size() - 1)]


func draw_notice(night: int, events: Array, ordinary_door: String) -> Dictionary:
	if night < 4 or night > 6:
		return {}
	# 真章始终改变本晚的出口，假章尽量与现场对应。
	var index: int
	if night > 4 and rng.randf() < 0.5:
		index = 2 if ordinary_door == "red" else 3
	elif 12 in events or 8 in events:
		index = 0 if 12 in events else 1
	else:
		index = rng.randi_range(0, 1)
	return _notices[index].duplicate()
