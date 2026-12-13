extends RefCounted

# 规则实例仅保留当晚的进度。场景监听外层状态，自行清理模型与音画。
enum Effect { NONE, PEEK, INCENSE, COMFORT, RECEIVE, KNOCK, CUT_POWER, HIDE }

var id: int
var anchor: String
var roommate_key: String
var default_door: String
var failure: int
var base_timer: float
var count: int = 0
var is_resolved := false
var violated_immediately := false
var feedback := ""


func _init(data: Dictionary) -> void:
	id = int(data.id.trim_prefix("ANM_"))
	anchor = data.anchor
	roommate_key = data.roommate_key
	default_door = data.default_door.to_lower()
	failure = int(data.fail_ending_id.trim_prefix("#"))
	base_timer = data.base_timer
	setup()


func setup() -> void:
	pass


func prompt(_tag: String, _power: bool) -> String:
	return ""


func on_anchor_interacted(_tag: String) -> Effect:
	return Effect.NONE


func on_voxel_shot(tag: String) -> bool:
	violated_immediately = tag == anchor
	return violated_immediately


func clear_target(tag: String, message: String) -> bool:
	if tag != anchor:
		return false
	feedback = message
	is_resolved = true
	return true


func hiding_prompt(tag: String, power: bool) -> String:
	if power and tag == "breaker":
		return "拉闸断电"
	if not power and tag == "wardrobe":
		return "躲进衣柜"
	return ""


func landed() -> void:
	pass


func cleanup() -> void:
	# 子类按需释放当晚独有资源。
	pass
