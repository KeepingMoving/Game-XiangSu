extends PanelContainer

signal aired

const Style = preload("res://wu_village/ui/village_style.gd")
const DURATION := 4.8
const LINES := {
	&"last_call": [1, "末班车将在 18:00 停办，请持票游客尽快到站。"],
	&"station_stopped": [2, "车站已经停办上车。入村或补救请到村委会。"],
	&"sky_changed": [1, "户籍系统日期字段溢出。登记照常办理。"],
	&"ancestor_pending": [3, "村级事务已升级，请等待吴家老祖会面。"],
}

var notice: StringName = &""
var remaining := 0.0
var _priority := 0
var _show_world := false
var _line: Label
var _deferred_clock: StringName = &""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Style.frame(Color("#382a22ee"), Style.INK, Color("#bc9565"), 8))
	_line = Style.text("", 16, Style.PAPER)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_line)
	hide()


func announce(id: StringName) -> void:
	var entry: Array = LINES.get(id, [])
	if entry.is_empty() or id == notice or id == _deferred_clock:
		return
	if id == &"station_stopped":
		_deferred_clock = &""
	var clock_notice := id in [&"last_call", &"station_stopped"]
	if int(entry[0]) < _priority or (clock_notice and not _show_world):
		if clock_notice:
			_deferred_clock = id
		return
	_show_notice(id, entry)


func _show_notice(id: StringName, entry: Array) -> void:
	_priority = entry[0]
	notice = id
	remaining = DURATION
	_line.text = "村广播  ·  " + str(entry[1])
	visible = _show_world
	aired.emit()


func set_world_visible(value: bool) -> void:
	_show_world = value
	_show_pending_clock()
	visible = value and remaining > 0.0


func tick(delta: float) -> void:
	if remaining <= 0.0:
		return
	remaining = maxf(0.0, remaining - delta)
	if is_zero_approx(remaining):
		dismiss_current()
		_show_pending_clock()


func _show_pending_clock() -> void:
	if not _show_world or remaining > 0.0 or _deferred_clock == &"":
		return
	var id := _deferred_clock
	_deferred_clock = &""
	_show_notice(id, LINES[id])


func clear() -> void:
	_deferred_clock = &""
	dismiss_current()


func dismiss_current() -> void:
	_priority = 0
	notice = &""
	remaining = 0.0
	hide()
