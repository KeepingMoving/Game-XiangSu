extends SceneTree

const Document = preload("res://wu_village/ui/document_panel.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var canvas := Control.new()
	canvas.size = Vector2(1280, 720)
	root.add_child(canvas)
	var panel := Document.new()
	canvas.add_child(panel)
	panel.build("吴家祠堂", "老祖会面", "选择如何回应。",
		[["认错", &"ancestor_apologize", true], ["我不服", &"ancestor_refuse"]],
		false, false, true, "", Color.WHITE)
	var card := panel.find_child("DocumentCard", true, false) as Control
	for padding: Vector4 in [Vector4(0, 12, 96, 32), Vector4(168, 20, 64, 48)]:
		panel.set_safe_padding(padding)
		await process_frame
		await process_frame
		var safe_rect := Rect2(padding.x, padding.y, canvas.size.x - padding.x - padding.z,
			canvas.size.y - padding.y - padding.w)
		_check(safe_rect.encloses(card.get_global_rect()), "Paper fits the safe area " + str(safe_rect))
		for button: Button in panel.buttons:
			_check(safe_rect.encloses(button.get_global_rect()), "Action clears cutout: " + button.text)
		if safe_rect.size.x < 1100:
			_check(card.get_global_rect().get_center().distance_to(safe_rect.get_center()) < 2,
				"Narrow usable area recenters the document after rotation")
		else:
			_check(card.get_global_rect().position.x > safe_rect.get_center().x,
				"Wide usable area keeps the visitor's view clear on the left")
	canvas.free()
	print("DOCUMENT SAFE AREA: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", message)
