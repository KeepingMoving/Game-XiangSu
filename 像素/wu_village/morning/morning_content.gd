extends RefCounted
## 只接受晨练用到的指令和引用。未通过检查的表不能成为运行时数据。

const PATH := "res://wu_village/morning/data/q01.json"
const TARGETS := {
	"q01": ["door", "weight", "@end"],
	"door": ["job1"],
	"weight": ["job1"],
	"job1": ["@accept:q01", "@end"],
	"q01_end": ["@settle:q01"],
}
var data: Dictionary = {}
var message := ""
var _source := PATH


func load_checked(path: String = PATH) -> Error:
	_source = path
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		message = path + " 无法读取晨练对白"
		return FileAccess.get_open_error()
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return _invalid("%d %s" % [parser.get_error_line(), parser.get_error_message()])
	if not parser.data is Dictionary:
		return _invalid("root")
	if validate(parser.data) != OK:
		return ERR_INVALID_DATA
	data = parser.data
	return OK


func _invalid(key: String) -> Error:
	message = "%s · %s 无效" % [_source, key]
	return ERR_INVALID_DATA


func _text(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()


func _amount(value: Variant) -> bool:
	return (value is float or value is int) and value >= 0 and value <= 1000 and int(value) == value


func validate(table: Dictionary) -> Error:
	message = ""
	if table.get("quest_id") != "q01_grandpa_coil":
		return _invalid("quest_id")
	if not table.get("starters") is Array or table.starters.size() != 3:
		return _invalid("starters")
	var names := {}
	for item in table.starters:
		if not item is Dictionary or not _text(item.get("name")) or names.has(item.name):
			return _invalid("starters[%d].name" % names.size())
		if not _amount(item.get("weight")) or item.weight != 1:
			return _invalid("starters[%d].weight" % names.size())
		names[item.name] = true
	if not table.get("reward") is Dictionary or not table.get("tones") is Dictionary:
		return _invalid("reward / tones")
	for key in ["reputation", "affinity", "negative_bonus"]:
		if not _amount(table.reward.get(key)):
			return _invalid("reward." + key)
	if not table.tones.has("plain"):
		return _invalid("tones.plain")
	for name in table.tones:
		for key in ["reputation", "affinity", "ice_pop"]:
			if not table.tones[name] is Dictionary or not _amount(table.tones[name].get(key)):
				return _invalid("tones.%s.%s" % [name, key])
	if not table.get("nodes") is Dictionary or table.nodes.size() != TARGETS.size():
		return _invalid("nodes")
	var known := {}
	for id in TARGETS:
		if not table.nodes.get(id) is Dictionary:
			return _invalid("nodes." + id)
		var node: Dictionary = table.nodes[id]
		if not _text(node.get("prompt")) or not node.get("recall") is Array:
			return _invalid("nodes.%s.prompt / recall" % id)
		if not node.get("choices") is Array or node.choices.size() != (4 if id == "q01" else 3):
			return _invalid("nodes.%s.choices" % id)
		var destinations := {}
		for i in node.choices.size():
			var path := "nodes.%s.choices[%d]" % [id, i]
			var choice: Variant = node.choices[i]
			if not choice is Dictionary:
				return _invalid(path)
			for key in ["id", "say", "alt", "reply", "next"]:
				if not _text(choice.get(key)):
					return _invalid(path + "." + key)
			if known.has(choice.id):
				return _invalid(path + ".id")
			known[choice.id] = true
			if choice.next not in TARGETS[id]:
				return _invalid(path + ".next")
			destinations[choice.next] = true
			if not choice.get("tone") is String or (choice.tone != "" and not table.tones.has(choice.tone)):
				return _invalid(path + ".tone")
		if destinations.size() != TARGETS[id].size():
			return _invalid("nodes.%s.choices.next" % id)
	for id in TARGETS:
		for record in table.nodes[id].recall:
			if not record is Dictionary or not _text(record.get("prompt")) or not known.has(record.get("flag")):
				return _invalid("nodes.%s.recall" % id)
	return OK
