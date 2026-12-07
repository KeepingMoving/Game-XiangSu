extends Control
## A pointer can drive the pad independently of browser keyboard focus.
signal axis_changed(axis: Vector2)

const KEYS := [Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT]
const CENTERS := [Vector2(32,10),Vector2(10,32),Vector2(32,32),Vector2(54,32)]
var axis := Vector2.ZERO
var _pointer := -2

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	tooltip_text="按住方向键移动，也可以用 WASD 或键盘方向键"

func _direction(at: Vector2) -> Vector2:
	for i in CENTERS.size():
		if Rect2(CENTERS[i]-Vector2(11,11),Vector2(22,22)).has_point(at):
			return KEYS[i]
	return Vector2.ZERO

func _set_axis(next: Vector2) -> void:
	if next != axis:
		axis=next
		axis_changed.emit(axis)
		queue_redraw()

func _finish() -> void:
	_pointer=-2
	_set_axis(Vector2.ZERO)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed and _pointer == -2:
			_pointer=-1
			_set_axis(_direction(event.position))
		elif not event.pressed and _pointer == -1: _finish()
		accept_event()
	elif event is InputEventMouseMotion and _pointer == -1:
		_set_axis(_direction(event.position))
		accept_event()
	elif event is InputEventScreenTouch:
		if event.pressed and _pointer == -2:
			_pointer=event.index
			_set_axis(_direction(event.position))
		elif not event.pressed and _pointer==event.index: _finish()
		accept_event()
	elif event is InputEventScreenDrag and _pointer==event.index:
		_set_axis(_direction(event.position))
		accept_event()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_EXIT_TREE: _finish()

func _draw() -> void:
	for i in CENTERS.size():
		var at: Vector2=CENTERS[i]
		var dir: Vector2=KEYS[i]
		var selected := dir==axis
		var tile := Rect2(at-Vector2(9,9),Vector2(18,18))
		draw_rect(tile,Color("#9b7847") if selected else Color("#151917eb"))
		draw_rect(tile,Color("#e2bb73") if selected else Color("#756547"),false,1)
		var n := Vector2(-dir.y,dir.x)
		draw_colored_polygon(PackedVector2Array([at+dir*4,at-dir*3+n*4,at-dir*3-n*4]),Color("#f3e8ce"))
