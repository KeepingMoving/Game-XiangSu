extends SceneTree
## Actual dialogue control. Exercise selection, wrapping, dismissal and settlement.
var panel = preload("../dialogue_panel.tscn").instantiate()
var sent: Array[Dictionary] = []
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, detail: String) -> void:
	if not condition:
		push_error(detail)
		failures += 1


func _layout() -> void:
	for i in 4:
		await process_frame


func _hover(row: Button) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = row.get_global_rect().get_center()
	motion.relative = Vector2(1, 3)
	root.push_input(motion, true)


func _run() -> void:
	create_timer(10).timeout.connect(func(): quit(1))
	root.add_child(panel)
	var size := root.get_visible_rect().size
	panel.position = Vector2(size.x * 0.5, size.y)
	panel.request.connect(func(cmd: Dictionary): sent.append(cmd))
	var view := {"mode":"choice", "node":"q01", "prompt":"帮我扶一下！慢点，底下还有个活的。",
		"choices":["您先松手，我来接！","我扶门。里头还几只？","您拿的这卷多重？","我先看看，怕给您添乱。"]}
	panel.present(view)
	await _layout()
	var sheet: Control = panel.get_child(0)
	_check(sheet.size.y <= 312 and sheet.position.y >= -340, "First dialogue obscures the cat")
	var found_prompt := false
	for line: Label in panel.find_children("*", "Label", true, false):
		if line.text == view.prompt:
			found_prompt = true
			_check(line.size.x >= 600 and line.get_line_count() == 1, "Prompt should fit on one line")
	_check(found_prompt, "Missing headline")
	var rows := panel.find_children("*", "Button", true, false)
	_check(rows.size() == 6, "Four choices and two shortcuts expected")
	if rows.size() == 6:
		_hover(rows[2])
		_check(root.gui_get_focus_owner() == rows[2], "Mouse must move the active answer")
		panel.key(KEY_UP)
		_check(root.gui_get_focus_owner() == rows[1], "Keyboard must continue from mouse choice")
		panel.key(KEY_ENTER)
		panel.key(KEY_ENTER)
		_check(sent == [{"type":"choose","index":1}], "Duplicate click or stale pointer")
	sent.clear()
	panel.present({"mode":"world"})
	var long_choice := "大爷，您数着，我给它们把门。".repeat(5)
	view.choices = ["第一句", "第二句", long_choice, "四", "五", "六", "七", long_choice]
	view.prompt = view.prompt.repeat(3)
	panel.present(view)
	await _layout()
	_check(panel.get_child(0).size.y <= 360, "Expanded ticket obscures the game")
	for i in view.choices.size():
		if i > 0:
			panel.key(KEY_DOWN)
		await _layout()
		var focus := root.gui_get_focus_owner() as Button
		_check(focus != null and focus.text == view.choices[i], "Row %d inaccessible" % i)
		var scroll := panel.find_child("Answers", true, false) as ScrollContainer
		_check(scroll != null, "Missing answer scroll container")
		if scroll and focus:
			_check(scroll.get_global_rect().encloses(focus.get_global_rect()), "Row %d outside scroll" % i)
		if i == 2 and focus:
			_check(focus.size.y >= 67, "Long answer truncated")
	panel.key(KEY_TAB)
	panel.present(view)
	await _layout()
	var answers := panel.find_child("Answers", true, false) as ScrollContainer
	if answers:
		_check(answers.get_global_rect().encloses(root.gui_get_focus_owner().get_global_rect()), "Tab hid the active row")
	panel.key(KEY_ENTER)
	_check(sent == [{"type":"alt"},{"type":"choose","index":7}], "Changed answer after switching wording")
	sent.clear()
	panel.present({"mode":"reply","selected":long_choice,"reply":long_choice.repeat(3)})
	await _layout()
	_check(panel.get_child(0).size.y <= 360, "Long reply occludes the game")
	panel.key(KEY_SPACE)
	_check(sent == [{"type":"next"}], "Long reply did not advance")
	sent.clear()
	panel.present({"mode":"preview","receipt":"口碑 +30"})
	panel.key(KEY_ENTER)
	panel.key(KEY_ENTER)
	_check(sent == [{"type":"confirm"}], "Duplicate settlement")
	sent.clear()
	panel.present({"mode":"receipt","receipt":"口碑 +30"})
	panel.key(KEY_ESCAPE)
	_check(sent == [{"type":"back"}], "Lost replay shortcut")
	panel.free()
	print("PASS dialogue ticket" if failures == 0 else "FAIL dialogue ticket")
	quit(int(failures > 0))
