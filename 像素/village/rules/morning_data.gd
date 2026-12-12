class_name MorningData
extends Resource
## Data source for one morning. The directory and selected records are editable in the Inspector.

const TABLES := ["npcs", "items", "quests", "abilities", "trash_bins"]
const POSITIVE := [
	"interact_range", "pack_range", "mat_radius", "hold_seconds", "witness_range", "witness_near",
	"walk_speed", "sprint_speed", "sprint_seconds", "stamina_rest", "acceleration", "jump_speed",
	"gravity", "patrol_pause", "patrol_turn",
]

@export_dir var directory: String
@export var quest_id: String
@export var bin_id: String


func load_checked() -> Dictionary:
	var tables: Dictionary = {}
	for key: String in TABLES + ["morning"]:
		var path: String = directory.path_join(key + ".json")
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		if file == null:
			return {"ok": false, "reason": path + " — " + error_string(FileAccess.get_open_error())}
		var parsed := JSON.new()
		var err: Error = parsed.parse(file.get_as_text())
		if err != OK:
			return {"ok": false, "reason": "%s:%d %s" % [path, parsed.get_error_line(), parsed.get_error_message()]}
		tables[key] = parsed.data
	return check_tables(tables)


func check_tables(tables: Dictionary) -> Dictionary:
	var tuning: Variant = tables.get("morning")
	if tuning is not Dictionary:
		return _invalid("morning", "root")
	for key: String in POSITIVE:
		if not _number(tuning.get(key)) or tuning[key] <= 0:
			return _invalid("morning", key)
	if tuning.patrol_pause < tuning.hold_seconds:
		return _invalid("morning", "patrol_pause")
	if tuning.witness_near > tuning.witness_range:
		return _invalid("morning", "witness_near")
	if not _number(tuning.get("witness_dot")) or absf(tuning.witness_dot) > 1.0:
		return _invalid("morning", "witness_dot")

	var by_id: Dictionary = {}
	for key: String in TABLES:
		if tables.get(key) is not Array:
			return _invalid(key, "root")
		by_id[key] = {}
		for row: Variant in tables[key]:
			if row is not Dictionary or not _text(row.get("id")):
				return _invalid(key, "id")
			if by_id[key].has(row.id):
				return _invalid(key, row.id + ".id (重复)")
			by_id[key][row.id] = row

	for item: Dictionary in by_id.items.values():
		if not _text(item.get("name")):
			return _invalid("items", item.id + ".name")
		if not _whole(item.get("gift_affinity"), 0, 100):
			return _invalid("items", item.id + ".gift_affinity")
		if item.get("refill_stamina") is not bool:
			return _invalid("items", item.id + ".refill_stamina")

	if not by_id.quests.has(quest_id):
		return _invalid("quests", "id=" + quest_id)
	var quest: Dictionary = by_id.quests[quest_id]
	for field: String in ["title", "npc_prompt", "turn_in_line"]:
		if not _text(quest.get(field)):
			return _invalid("quests", quest_id + "." + field)
	if not by_id.npcs.has(quest.get("giver_npc_id")):
		return _invalid("quests", quest_id + ".giver_npc_id")
	if not by_id.abilities.has(quest.get("starter_ability")):
		return _invalid("quests", quest_id + ".starter_ability")
	if not by_id.items.has(quest.get("starter_item")):
		return _invalid("quests", quest_id + ".starter_item")
	var bad_field: String = _check_dialogue(quest, by_id.items)
	if not bad_field.is_empty():
		return _invalid("quests", quest_id + "." + bad_field)

	var npc: Dictionary = by_id.npcs[quest.giver_npc_id]
	for field: String in ["name", "polite_title", "liked_title"]:
		if not _text(npc.get(field)):
			return _invalid("npcs", npc.id + "." + field)
	for field: String in ["initial_affinity", "liked_at"]:
		if not _whole(npc.get(field), -100, 100):
			return _invalid("npcs", npc.id + "." + field)
	if not _lines(npc.get("caught_rummaging_lines")):
		return _invalid("npcs", npc.id + ".caught_rummaging_lines")
	var ability: Dictionary = by_id.abilities[quest.starter_ability]
	if not _text(ability.get("name")):
		return _invalid("abilities", ability.id + ".name")
	if not _text(ability.get("target")) or ability.target != "quest_prop_steel_coil":
		return _invalid("abilities", ability.id + ".target")

	if not by_id.trash_bins.has(bin_id):
		return _invalid("trash_bins", "id=" + bin_id)
	var bin: Dictionary = by_id.trash_bins[bin_id]
	if not by_id.items.has(bin.get("loot")):
		return _invalid("trash_bins", bin_id + ".loot")
	for field: String in ["affinity_delta", "reputation_delta"]:
		if not _whole(bin.get(field), -100, 0):
			return _invalid("trash_bins", bin_id + "." + field)
	return {
		"ok": true, "reason": "", "tuning": tuning, "quest": quest,
		"npc": npc, "ability": ability, "items": by_id.items, "bin": bin,
	}


func _check_dialogue(quest: Dictionary, items: Dictionary) -> String:
	if quest.get("options") is not Array or quest.options.size() != 3:
		return "options"
	var styles: Array[String] = []
	var responses: Array[String] = []
	for i: int in range(3):
		var option: Variant = quest.options[i]
		var field: String = "options[%d]." % i
		if option is not Dictionary:
			return "options[%d]" % i
		for key: String in ["text", "style", "reply"]:
			if not _text(option.get(key)):
				return field + key
		if option.style in styles:
			return field + "style"
		styles.append(option.style)
		if option.text in responses:
			return field + "text"
		responses.append(option.text)
		if not _whole(option.get("affinity_delta"), -100, 100):
			return field + "affinity_delta"
		if option.get("bonus_item") is not String:
			return field + "bonus_item"
		if not option.bonus_item.is_empty() and not items.has(option.bonus_item):
			return field + "bonus_item"
	if quest.get("rewards") is not Dictionary:
		return "rewards"
	if not _whole(quest.rewards.get("reputation"), 0, 10000):
		return "rewards.reputation"
	if not _whole(quest.rewards.get("affinity"), -100, 100):
		return "rewards.affinity"
	if not _lines(quest.rewards.get("unlock_flags")):
		return "rewards.unlock_flags"
	for flag: String in ["trash_rummaging", "side_quests"]:
		if flag not in quest.rewards.unlock_flags:
			return "rewards.unlock_flags." + flag
	return ""


func _invalid(table: String, field: String) -> Dictionary:
	return {"ok": false, "reason": "%s.json · %s 数据无效" % [table, field]}


func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)


func _whole(value: Variant, minimum: int, maximum: int) -> bool:
	return _number(value) and value >= minimum and value <= maximum and int(value) == value


func _text(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()


func _lines(value: Variant) -> bool:
	return value is Array and not value.is_empty() and value.all(_text)
