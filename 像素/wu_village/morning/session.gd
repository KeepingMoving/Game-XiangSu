extends RefCounted
## 同一入口只装配一个会话。命令拒绝或存储失败时原快照仍可继续。

signal committed(event: Dictionary)

const Content := preload("res://wu_village/morning/morning_content.gd")
const Quest := preload("res://wu_village/morning/quest.gd")
const Store := preload("res://wu_village/morning/progress_store.gd")

var state: Dictionary = {}
var slot := -1
var message := ""
var _quest: Quest
var _store: Store
var _busy := false


func _init(path: String = Store.ROOT) -> void:
	var content := Content.new()
	if content.load_checked() != OK:
		message = content.message
		return
	_quest = Quest.new(content.data)
	_store = Store.new(path, _quest.begin("", 0))


func list_slots() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if _store == null:
		return rows
	for index in 2:
		var result := _store.restore(index)
		var s: Dictionary = result.get("state", {})
		rows.append({
			"exists": result.error != ERR_FILE_NOT_FOUND, "valid": result.error == OK,
			"phase": s.get("phase", ""), "starter": s.get("starter", ""),
			"backup": result.get("backup", false)
		})
	return rows


func start(index: int, fresh: bool) -> Error:
	if _store == null:
		return ERR_INVALID_DATA
	if _busy:
		return ERR_BUSY
	message = ""
	var result := _store.restore(index)
	if fresh:
		if result.error not in [OK, ERR_FILE_NOT_FOUND]:
			message = "旧档无法读取，已保留原件。请换另一个位置开始。"
			return result.error
		var run_id := Crypto.new().generate_random_bytes(16).hex_encode()
		var initial := _quest.begin(run_id, run_id.left(15).hex_to_int())
		var error := _store.commit(index, initial)
		if error != OK:
			message = "新进度无法写入。请检查存储空间和写入权限。"
			return error
		state = initial
	else:
		if result.error != OK:
			message = "无法读取进度，已保留原件。可以另开一局。"
			if result.error == ERR_FILE_UNRECOGNIZED:
				message = "这个版本的进度无法读取，原件已保留。"
			return result.error
		state = result.state
		if result.get("backup", false):
			message = "最新存档损坏，已恢复上一次备份，请确认刚才的操作。"
	slot = index
	return OK


func submit(intent: Dictionary) -> Error:
	if state.is_empty():
		return ERR_UNCONFIGURED
	if _busy:
		return ERR_BUSY
	var proposal := _quest.propose(state, intent)
	if not proposal.ok:
		message = proposal.message
		return ERR_INVALID_PARAMETER
	message = ""
	if proposal.event.is_empty():
		# 换说法只是选择页上的临时展示，不改账本或随机流。
		state = proposal.state
		return OK
	_busy = true
	var error := _store.commit(slot, proposal.state)
	if error == OK:
		state = proposal.state
		committed.emit(proposal.event)
	else:
		message = "进度没有保存，这一步未生效。请检查可用空间与写入权限后重试。"
	_busy = false
	return error


func view() -> Dictionary:
	return {} if state.is_empty() else _quest.view(state)
