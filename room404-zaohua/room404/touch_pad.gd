extends Control

var move_id := -1
var look_id := -1
var origin := Vector2.ZERO
var offset := Vector2.ZERO
const RADIUS := 116.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func reset() -> void:
	move_id = -1
	look_id = -1
	offset = Vector2.ZERO
	queue_redraw()

func accept(event: InputEvent, player: Variant) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < size.x * 0.5 and move_id < 0:
				move_id = event.index
				origin = event.position
				offset = Vector2.ZERO
			elif event.position.x >= size.x * 0.5 and look_id < 0:
				look_id = event.index
		else:
			if event.index == move_id:
				move_id = -1
				player.touch = Vector2.ZERO
			if event.index == look_id:
				look_id = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == move_id:
			offset = (event.position - origin).limit_length(RADIUS)
			player.touch = offset / RADIUS
			queue_redraw()
		elif event.index == look_id:
			player.touch_turn += event.relative

func _draw() -> void:
	if move_id >= 0:
		draw_circle(origin, RADIUS, Color("14232277"))
		draw_arc(origin, RADIUS, 0, TAU, 52, Color("f4e7bb99"), 5.0, true)
		draw_circle(origin + offset, 48, Color("f9eed4bc"))
		draw_circle(origin + offset, 41, Color("637b7099"))
