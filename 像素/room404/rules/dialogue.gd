extends RefCounted

## Scripts share the preloaded [actor, words] table, including in exported packs.
const TABLE := preload("res://room404/rules/dialogue.json")


static func actor(key: String) -> String:
	return _field(key, 0)


static func words(key: String) -> String:
	return _field(key, 1)


static func _field(key: String, index: int) -> String:
	var row: Variant = TABLE.data.get(key) if TABLE.data is Dictionary else null
	if row is Array and row.size() == 2 and row[index] is String and not row[index].is_empty():
		return row[index]
	push_error("404 台词缺失或无效 %s，字段 %d" % [key, index])
	return ""
