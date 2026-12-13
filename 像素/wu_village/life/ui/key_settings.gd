extends RefCounted
## 只接收设置页输入，在覆盖另一个动作前显示将发生的交换。
const Bindings = preload("../controls/bindings.gd")
var game
var bindings: Bindings
var waiting := 0
var _page := 0
var _list := []

func _init(host,layout: Bindings) -> void:
	game = host
	bindings = layout
	for k in bindings.KEYS:
		if _list.size()%8==7: _list.append(0)
		_list.append(k)
	_list.append(0)

func show_page(message:="") -> void:
	waiting = 0
	var options := []
	for k in _list:
		if k==0:
			options.append(["恢复默认按键",reset_page])
		else:
			options.append([bindings.KEYS[k][1]+"     "+bindings.name_of(k),capture.bind(k)])
	var help := "按数字或点击动作，再按你想用的键。\n跳跃会优先接住飞行物，也可单独指定一个接力键。"
	if message!="": help=message
	game.menu("keys","按键设置",help,options,"方括号翻页    ·    退出本页前自动保存",game.guide.settings)
	game.ui.open_at(_page)

func capture(k: int,warning:="") -> void:
	waiting = k
	_page = _list.find(k)
	var text: String = bindings.KEYS[k][1]+"    现在用 "+bindings.name_of(k)+"\n"
	text += warning+"\n" if warning!="" else "按一次要使用的新键。\n"
	text += "支持字母、空格、Shift、Ctrl 和 Tab。"
	game.menu("capture","等待新按键",text,[["取消",show_page]],"方向键、数字、回车和 Esc 留给菜单。",show_page)

func receive(event: InputEventKey) -> void:
	var k: int = event.keycode if event.keycode!=0 else event.physical_keycode
	if k==KEY_ESCAPE:
		show_page()
		return
	if not bindings.allowed(k):
		capture(waiting,"请换一个键，菜单要用这一个。")
		return
	if bindings.source.has(k):
		var other: int = bindings.source[k]
		if other==waiting:
			show_page()
			return
		var copy := bindings.label(k)+" 已经用来"+str(bindings.KEYS[other][1])+"。\n"
		copy += "%s   换到  %s\n%s   换到  %s"%[bindings.KEYS[waiting][1],bindings.label(k),bindings.KEYS[other][1],bindings.name_of(waiting)]
		game.menu("exchange","交换两个按键",copy,[["确认交换",assign.bind(waiting,k)],["保留原样",show_page]],"两项同时生效。",show_page)
	else:
		assign(waiting,k)

func reset_page() -> void:
	game.menu("reset_keys","恢复最初的键位","所有操作都会恢复到进村时的默认键位。",[["恢复默认",assign.bind(0,0)],["取消",show_page]],"",show_page)

func assign(k: int,value: int) -> void:
	var previous := bindings.button.duplicate()
	if k: bindings.apply_change(k,value)
	else:
		bindings.defaults()
		_page = 0
	var prefs: Dictionary = game.diary.state.prefs
	prefs["keys"] = bindings.mapping()
	if game.diary.save()!=OK:
		bindings.install(previous)
		prefs["keys"]=bindings.mapping()
		show_page("保存失败，按键仍是改动前的设置。")
		return
	show_page("按键已保存。\n"+bindings.KEYS[k][1]+"    "+bindings.name_of(k) if k else "已恢复所有默认按键。")
