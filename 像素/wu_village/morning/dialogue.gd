extends RefCounted
## 选择 ID 不随措辞、已完成的家务或界面语言改变。

var _nodes: Dictionary


func _init(nodes: Dictionary) -> void:
	_nodes = nodes


func prompt(state: Dictionary) -> String:
	if not _nodes.has(state.node):
		return ""
	if state.node == "job1" and state.parked:
		return "钢卷稳了。这趟晨练给你记三十分，成不？"
	var node: Dictionary = _nodes[state.node]
	for record in node.recall:
		if state.flags.has(record.flag):
			return record.prompt
	return node.prompt


func choices(node_id: StringName, alternate: bool) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for source in _nodes.get(node_id, {}).get("choices", []):
		var row: Dictionary = source.duplicate()
		if alternate:
			row.say = row.alt
		rows.append(row)
	return rows


func options(state: Dictionary) -> Array[Dictionary]:
	var rows := choices(state.node, state.alt)
	if state.node == "job1":
		if state.parked:
			rows[0].say = "那我跟您报个到。" if state.alt else "成，这趟算我的。"
			rows[1].say = "左把手还挺好使。" if state.alt else "手摇轮真顶用，记上吧。"
			rows[0].reply = "好，门边的猫都给你作证。"
			rows[1].reply = "可不是，这下鸡舍也不用再浇水了。"
			if state.starter == "":
				rows[0].reply += "再去槐树下领签和锹。"
				rows[1].reply += "再去槐树下领签和锹。"
			rows[2].reply = "好，楔子稳着呢，我等你。"
		elif state.starter != "":
			rows[0].say = "锹和签都拿了，咱开工。" if state.alt else "红袋我领过了。这活我接。"
			rows[0].reply = "好，还是老摇轮靠谱。来，我帮你扶正。"
			rows[1].reply = "左转是拽，右转是给鸡舍打水。等我给你扶正。"
	return rows


func open(state: Dictionary, node_id: String) -> void:
	state.node = node_id
	state.alt = false
	state.mode = "choice" if node_id != "" else "world"
	state.selected = ""
	state.reply = ""
	state.next = ""
	state.choice_id = ""


func select(state: Dictionary, index: int) -> bool:
	var rows := options(state)
	if index < 0 or index >= rows.size():
		return false
	var row: Dictionary = rows[index]
	state.selected = row.say
	state.choice_id = row.id
	state.next = row.next
	if row.next == "@settle:q01":
		state.mode = "preview"
		return true
	state.mode = "reply"
	state.reply = row.reply
	state.flags[row.id] = true
	if state.tone == "":
		state.tone = row.tone
	return true


func confirm(state: Dictionary) -> bool:
	for row in options(state):
		if row.id == state.choice_id and row.next == "@settle:q01":
			state.flags[row.id] = true
			state.mode = "reply"
			state.reply = row.reply
			return true
	return false
