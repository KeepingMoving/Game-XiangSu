extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if not ResourceLoader.exists("res://wu_village/ui/hud.tscn"):
		print("FAIL no usable dialogue controls")
		quit(1)
		return
	var hud = load("res://wu_village/ui/hud.tscn").instantiate()
	root.add_child(hud)
	var log: Array = []
	hud.action.connect(func(command): log.append(command))
	var view := {"mode":"choice","node":"q01","choices":["甲","乙","丙","丁"],"prompt":"帮我扶一下！","alt":false}
	hud.present(view)
	hud.key(KEY_TAB)
	hud.key(KEY_2)
	hud.key(KEY_1)
	var ok: bool = log.size() == 2 and log[0].type == "alt" and log[1].index == 1
	hud.present({"mode":"reply","selected":"等等","reply":"行","node":"door"})
	hud.key(KEY_3)
	hud.key(KEY_SPACE)
	ok = ok and log.size() == 3 and log.back().type == "next"
	print("dialogue mode isolation ",ok)
	hud.free()
	quit(0 if ok else 1)
