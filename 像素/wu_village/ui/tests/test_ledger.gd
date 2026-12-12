extends SceneTree
## UI-only ledger, backed exclusively by the current quest view.
const Ledger := preload("../ledger.gd")
const Icon := preload("../item_icon.gd")
var errors := 0
var close_count := 0
var book := Ledger.new()

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1

func _has(text: String) -> bool:
	for node: Label in book.find_children("*", "Label", true, false):
		if node.is_visible_in_tree() and node.text == text:
			return true
	return false

func _click(name: String) -> void:
	for control: Button in book.find_children("*","Button",true,false):
		if control.is_visible_in_tree() and control.name == name:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = control.get_global_rect().get_center()
			for down in [true,false]:
				click.pressed = down
				root.push_input(click,true)
			return
	_check(false, "Missing target " + name)

func _fits() -> void:
	for control: Control in book.find_children("*","Control",true,false):
		if control.is_visible_in_tree():
			_check(root.get_visible_rect().encloses(control.get_global_rect()), str(control.name) + " out of bounds")
			if control is Button:
				_check(control.size.y >= 40, str(control.name) + " too small")

func _focus_is_unique(kind: String) -> bool:
	var active: Array = []
	for icon: Control in book.find_children("*","Control",true,false):
		if icon is Icon and icon.is_visible_in_tree() and icon.selected:
			active.append(icon.kind)
	return active == [kind]


func _run() -> void:
	root.add_child(book)
	book.position = root.get_visible_rect().size * 0.5
	book.closed.connect(func(): close_count += 1)
	_check(not book.visible, "Initial state")
	var empty := {"starter":"","shovel":0,"ice_pop":0,"affinity":0,"reputation":0}
	var full := {"starter":"五秒缩地术","shovel":1,"ice_pop":1,"affinity":25,"reputation":32}
	var prior := full.duplicate(true)
	_check(Ledger.items(empty).is_empty(), "Unowned items in new run")
	var rows := Ledger.items(full)
	_check(rows.size() == 3 and rows[0].kind == "starter" and rows[2].count == full.ice_pop, "Display rows")
	book.open(empty)
	await process_frame
	_fits()
	_check(_has("挎包还是空的"), "Missing empty state")
	book.key(KEY_RIGHT)
	book.key(KEY_ESCAPE)
	book.key(KEY_ESCAPE)
	_check(not book.visible and close_count == 1, "Escape must close only once")
	book.open(full)
	await process_frame
	_fits()
	_check(_has(full.starter) and _has("32") and _has("25"), "Missing current totals")
	book.key(KEY_RIGHT)
	_check(_has("破铁锹") and not _has(full.starter), "Selection left stale details")
	_click("Slot2")
	_check(_has("冰棍") and not _has("破铁锹"), "Mouse selection")
	_click("Category1")
	_check(not _has("冰棍"), "Category kept stale details")
	book.key(KEY_UP)
	_check(_has("冰棍") and _focus_is_unique("ice_pop"), "Returning to All lost its selection")
	for i in 24:
		book.key(KEY_RIGHT)
	_check(_focus_is_unique("ice_pop"), "Rapid key presses produced multiple selections")
	book.key(KEY_TAB)
	_check(not book.visible and close_count == 2, "Tab must close")
	book.open(empty)
	await process_frame
	_check(_has("挎包还是空的") and not _has(full.starter) and not _has("32"), "Slot switch retained items")
	_click("Close")
	_check(not book.visible and close_count == 3, "Clickable close")
	_check(prior == full, "Ledger changed the session")
	book.free()
	print("PASS ledger" if not errors else "ledger errors %d" % errors)
	quit(int(errors > 0))
