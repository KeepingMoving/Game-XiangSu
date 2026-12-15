extends Node3D
## One active set per cut. The camera belongs to StoryStage. Never modify
## its cull mask, projection layers, player's view or the room's environment.
const Stage := preload("res://scripts/story/cinema/final_stage.gd")
const SETS := [
	preload("res://scripts/story/cinema/final_handover.gd"),
	preload("res://scripts/story/cinema/final_stairs.gd"),
	preload("res://scripts/story/cinema/final_roof.gd"),
	preload("res://scripts/story/cinema/final_keys.gd"),
	preload("res://scripts/story/cinema/final_buns.gd"),
	preload("res://scripts/story/cinema/final_sixth.gd"),
	preload("res://scripts/story/cinema/final_hospital.gd"),
	preload("res://scripts/story/cinema/final_radio.gd"),
	preload("res://scripts/story/cinema/final_print.gd"),
]
const NAMES := ["交接","结清","受理","接任","充公","续租","仁爱医院","四栋广播室","街口"]
var _set_piece: Stage
var _index := -1
var _lens: Camera3D
var _original: Environment

func frame(camera: Camera3D, number: int, ep: int, seconds: float, duration: float, low: bool) -> void:
	var idx := 5 + ep if ep > 0 else number - 1
	if idx < 0 or idx >= SETS.size() or not is_instance_valid(camera):
		return
	if _lens != camera:
		_restore()
		_lens = camera
		_original = camera.environment
	if _index != idx or _set_piece.low != low:
		if is_instance_valid(_set_piece):
			_set_piece.free()
		_index = idx
		_set_piece = SETS[idx].new()
		_set_piece.position.x = 84.
		_set_piece.name = NAMES[idx]
		add_child(_set_piece)
		_set_piece.prepare(low)
	if not camera.current:
		camera.make_current()
	_set_piece.sample(camera,clampf(seconds,0.,maxf(duration,0.)))

func _restore() -> void:
	if is_instance_valid(_lens) and is_instance_valid(_set_piece) and _lens.environment == _set_piece.environment:
		_lens.environment = _original
	_lens = null
	_original = null

func _exit_tree() -> void:
	_restore()
