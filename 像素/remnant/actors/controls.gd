extends RefCounted
## Per-player keyboard and camera preferences. The scene root shares one instance with the walker.
const LABELS := {
	"up":"向前","down":"向后","left":"向左","right":"向右","roll":"翻滚","sprint":"冲刺",
	"crouch":"蹲伏","melee":"撬棍推击","primary":"主武器","secondary":"副武器","relic1":"奇物一",
	"relic2":"奇物二","reload":"装填","interact":"互动","torch":"手电","bag":"行囊",
	"journal":"无字账册","map":"路线图","bandage":"绷带","incense":"线香","pause":"暂停"
}
const DEFAULTS := {
	"up":KEY_W,"down":KEY_S,"left":KEY_A,"right":KEY_D,"roll":KEY_SPACE,"sprint":KEY_SHIFT,
	"crouch":KEY_CTRL,"melee":KEY_V,"primary":KEY_1,"secondary":KEY_2,"relic1":KEY_Q,
	"relic2":KEY_E,"reload":KEY_R,"interact":KEY_F,"torch":KEY_T,"bag":KEY_TAB,
	"journal":KEY_J,"map":KEY_M,"bandage":KEY_4,"incense":KEY_5,"pause":KEY_ESCAPE
}
const ARROWS := {KEY_UP:"up", KEY_DOWN:"down", KEY_LEFT:"left", KEY_RIGHT:"right"}
const DEFAULT_TILT := 40.0
const MIN_TILT := 36.0
const MAX_TILT := 60.0
var bindings: Dictionary = DEFAULTS.duplicate()
var angle := DEFAULT_TILT
var lookahead := 0.20
var _path := ""
var _held_keys: Dictionary = {}

func load_settings(path := "user://civilization_controls_v11.cfg") -> void:
	_path = path
	_defaults()
	var stored := ConfigFile.new()
	if path.is_empty() or stored.load(path) != OK:
		return
	var incoming := {}
	var assigned := {}
	for id: String in DEFAULTS:
		var code: Variant = stored.get_value("keys", id, DEFAULTS[id])
		if typeof(code) != TYPE_INT or code <= 0 or code >= KEY_UNKNOWN or assigned.has(code):
			return
		incoming[id] = code
		assigned[code] = true
	bindings = incoming
	angle = _read_camera(stored, "angle", angle, MIN_TILT, MAX_TILT)
	lookahead = _read_camera(stored, "lookahead", lookahead, 0, 0.25)

func _read_camera(stored: ConfigFile, id: String, fallback: float, low: float, high: float) -> float:
	var value: Variant = stored.get_value("camera", id, fallback)
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)):
		return fallback
	return clampf(float(value), low, high)

func resolve(event: InputEventKey) -> String:
	var code := event_code(event)
	var action: Variant = bindings.find_key(code)
	return str(action) if action != null else str(ARROWS.get(code, ""))

static func event_code(event: InputEventKey) -> Key:
	# Embedded browsers can deliver a logical key with an unidentified physical key.
	if event.physical_keycode > KEY_NONE and event.physical_keycode < KEY_UNKNOWN:
		return event.physical_keycode
	return event.keycode

func observe_key(event: InputEventKey) -> void:
	var code := event_code(event)
	if code == KEY_NONE: return
	if event.pressed: _held_keys[code] = true
	else: _held_keys.erase(code)

func release_all() -> void:
	_held_keys.clear()

func pressed(id: String) -> bool:
	if _held_keys.has(bindings.get(id, KEY_NONE)): return true
	var arrow: Variant = ARROWS.find_key(id)
	return arrow != null and _held_keys.has(arrow) and bindings.find_key(arrow) == null

func key_name(id: String) -> String:
	var code: Key = bindings.get(id, KEY_NONE) as Key
	return OS.get_keycode_string(code) if code != KEY_NONE else ""

func bind(id: String, code: Key) -> String:
	if not bindings.has(id) or code <= KEY_NONE or code >= KEY_UNKNOWN:
		return "未识别的按键"
	var current: Variant = bindings.find_key(int(code))
	if current != null and current != id:
		return "%s 已用于%s" % [OS.get_keycode_string(code), LABELS[current]]
	var old_code: int = bindings[id]
	bindings[id] = int(code)
	if not _save():
		bindings[id] = old_code
		return "保存按键失败"
	return "%s   %s" % [LABELS[id], key_name(id)]

func set_camera(degrees: float, ahead: float) -> String:
	var previous := Vector2(angle, lookahead)
	angle = clampf(degrees, MIN_TILT, MAX_TILT)
	lookahead = clampf(ahead, 0, 0.25)
	if not _save():
		angle = previous.x
		lookahead = previous.y
		return "保存镜头设置失败"
	return "镜头 %.0f°   鼠标前瞻 %.0f%%" % [angle, lookahead * 100.0]

func reset_defaults() -> String:
	var previous := bindings.duplicate()
	var framing := Vector2(angle, lookahead)
	_defaults()
	if not _save():
		bindings = previous
		angle = framing.x
		lookahead = framing.y
		return "恢复默认设置失败"
	return "已恢复默认键位与镜头"

func _defaults() -> void:
	bindings = DEFAULTS.duplicate()
	angle = DEFAULT_TILT
	lookahead = 0.2

func _save() -> bool:
	if _path.is_empty():
		return true
	var config := ConfigFile.new()
	for id: String in bindings:
		config.set_value("keys", id, bindings[id])
	config.set_value("camera", "angle", angle)
	config.set_value("camera", "lookahead", lookahead)
	var temporary := _path + ".writing"
	if config.save(temporary) != OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(_path)) == OK
