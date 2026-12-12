extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var paper = load("res://wu_village/ui/paper.gd").new()
	root.add_child(paper)
	if not paper.has_method("ticket"):
		push_error("Missing shared notched stock")
		quit(1)
		return
	var slip: Panel = paper.ticket(paper, Vector2(12,12), Vector2(320,68), 220)
	paper.mark(slip, "fields", Vector2(228,10), Vector2(82,46))
	var a: Button = paper.button(paper, "确认", Vector2(0,100), Vector2(160,48), func(): pass)
	var b: Button = paper.button(paper, "取消", Vector2(200,100), Vector2(160,48), func(): pass)
	await process_frame
	a.grab_focus()
	b.mouse_entered.emit()
	if not a.has_focus():
		push_error("Layout moved focus under stationary mouse")
		quit(1)
		return
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(1,0)
	b.gui_input.emit(motion)
	if not b.has_focus() or a.has_focus() or slip.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		push_error("Missing unique ticket focus")
		quit(1)
		return
	paper.free()
	print("PASS print stock and shared pointer")
	quit()
