extends SceneTree
## HUD 输入边界和最小逻辑画布。通过音画层公开接口检查，不写进度。
var hud = preload("../hud.tscn").instantiate()
var sent: Array[Dictionary] = []
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		errors += 1


func _click(label: String) -> void:
	for node: Button in hud.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and label in node.text:
			var event := InputEventMouseButton.new()
			event.position = node.get_global_rect().get_center()
			event.button_index = MOUSE_BUTTON_LEFT
			for down: bool in [true, false]:
				event.pressed = down
				root.push_input(event, true)
			return
	_check(false, "Missing clickable " + label)


func _fits() -> void:
	var canvas := root.get_visible_rect()
	for node: Control in hud.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree():
			continue
		if node is Button:
			_check(node.size.y >= 40 and canvas.encloses(node.get_global_rect()), node.text + " hit area")
		if node is Label and node.text != "":
			_check(canvas.encloses(node.get_global_rect()), node.text + " outside canvas")


func _run() -> void:
	create_timer(20).timeout.connect(func(): quit(1))
	root.add_child(hud)
	hud.action.connect(func(cmd: Dictionary): sent.append(cmd))
	var first := {"mode":"choice","node":"q01","prompt":"帮我扶一下！慢点，底下还有个活的。",
		"choices":["您先松手，我来接！","我扶门。里头还几只？","您拿的这卷多重？","我先看看，怕给您添乱。"]}
	hud.present(first)
	await process_frame
	_fits()
	hud.key(KEY_DOWN)
	hud.key(KEY_ENTER)
	_check(sent == [{"type":"choose","index":1}], "Down and Enter must choose second answer once")
	sent.clear()
	hud.present(first)
	await process_frame
	_click("换个说法")
	_click("先走了")
	_check(sent == [{"type":"alt"},{"type":"back"}], "mouse alternate and leave")
	sent.clear()
	hud.present({"mode":"world"})
	hud.present(first)
	hud.key(KEY_DOWN)
	hud.key(KEY_TAB)
	var alternate := first.duplicate(true)
	alternate.choices[1] = "大爷，您数着，我给它们把门。"
	hud.present(alternate)
	hud.key(KEY_ENTER)
	_check(sent == [{"type":"alt"},{"type":"choose","index":1}], "Tab must not shift the answer")
	sent.clear()
	hud.present({"mode":"preview","receipt":"口碑 +30　吴大爷好感 +20\n已记人情　口碑 +2　好感 +5　冰棍 ×1\n不扣物品，签和锹留着。"})
	await process_frame
	_fits()
	hud.key(KEY_LEFT)
	hud.key(KEY_ENTER)
	_check(sent == [{"type":"back"}], "preview cannot be cancelled with arrows")
	sent.clear()
	var rows := [{"valid":true,"exists":true,"phase":"active","starter":"五秒缩地术","backup":true},
		{"valid":false,"exists":false}]
	hud.slots(rows, 0)
	await process_frame
	_fits()
	_click("另开一局")
	await process_frame
	_check(hud.menu.changing == 0 and sent.is_empty(), "opening overwrite modified the save")
	hud.key(KEY_ENTER)
	_check(hud.menu.changing == -1 and sent.is_empty(), "Enter must default to cancellation")
	hud.key(KEY_ENTER)
	_check(sent == [{"type":"resume"}], "default resume")
	sent.clear()
	hud.slots(rows, -1)
	hud.key(KEY_ENTER)
	_check(sent == [{"type":"open","slot":0,"fresh":false}], "default continue")
	hud.present({"mode":"world","starter":"五秒缩地术","note":"去老槐树下摸签，顺带领锹"})
	hud.prompt("E     和吴大爷说话", "靠近沟里的钢卷，按 G 请大爷扶正    ·    滚轮切换")
	hud.inform("摸到了「五秒缩地术」和破铁锹。本次试玩用手摇轮搬卷。")
	hud.accepted()
	await process_frame
	_fits()
	_check(not hud.hand.get_global_rect().intersects(hud.hint.get_global_rect()), "hand hides hint")
	_check(not hud.banner.get_global_rect().intersects(hud.message.get_global_rect()), "message hides note")
	_check(hud.toast.mouse_filter == Control.MOUSE_FILTER_IGNORE, "red slip stole input")
	hud.free()
	print("PASS paper UI" if not errors else "UI failures %d" % errors)
	quit(int(errors > 0))
