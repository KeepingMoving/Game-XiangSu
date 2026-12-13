extends "../ui/paper.gd"
## 发出玩家意图，所有工分、餐桌与手法都从本锅读取。
const Route := preload("route.gd")
signal intent(id: String)
const TABLES := ["吴婶家","屋檐席","云鲸"]
var page := ""
var layer := Control.new()
var top: Panel
var score: Label
var count: Label
var tip: Label
var toast: Label
var notice_time := 0.0
var actions := HBoxContainer.new()
var toolbar := HBoxContainer.new()
var _buttons := {}
var _game
var _slow := false
var _saved := false

func _ready() -> void:
	super._ready()
	top = ticket(self,Vector2(20,18),Vector2(240,60),65,false)
	var seal := card(top,Vector2(12,9),Vector2(40,42),RED,RED,0)
	words(seal,"吴",Vector2.ZERO,seal.size,23,LIGHT,true)
	words(top,"天上那桌",Vector2(81,2),Vector2(150,33),22,INK)
	count = words(top,"",Vector2(82,31),Vector2(155,24),15,BROWN)
	_bar(toolbar)
	score = words(toolbar,"",Vector2.ZERO,Vector2.ZERO,18,LIGHT,true)
	score.custom_minimum_size = Vector2(152,44)
	score.add_theme_stylebox_override("normal",paint(INK,INK))
	_button(toolbar,"route","M  路单",96)
	_button(toolbar,"view","C  全院",94)
	_button(toolbar,"book","B  工分账",114)
	_button(toolbar,"help","H  玩法",98)
	_button(toolbar,"pause","暂停",74)
	_bar(actions)
	_button(actions,"talk","E  搭话",95)
	_button(actions,"leaf","Q  挪荷叶",112)
	_button(actions,"cat","空格  接住",125)
	_button(actions,"recall","R  收回",96)
	_button(actions,"next","再开一锅",115)
	tip = words(self,"",Vector2.ZERO,Vector2(528,46),17,INK,true)
	tip.add_theme_stylebox_override("normal",paint(PAPER,INK,2))
	toast = words(self,"",Vector2.ZERO,Vector2(530,40),18,LIGHT,true)
	toast.add_theme_stylebox_override("normal",paint(DARK,INK,1))
	toast.hide()
	add_child(layer)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.hide()
	resized.connect(_layout)
	_layout()

func _bar(bar: HBoxContainer) -> void:
	add_child(bar)
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation",6)
	bar.alignment = BoxContainer.ALIGNMENT_END

func _button(bar: HBoxContainer, id: String, title: String, width: int) -> void:
	var b := button(bar,title,Vector2.ZERO,Vector2(width,44),_emit.bind(id),false,16)
	b.custom_minimum_size = Vector2(width,44)
	b.focus_mode = FOCUS_NONE
	var upper := bar == toolbar
	b.add_theme_stylebox_override("normal",paint(PAPER if upper else DARK,INK,1))
	b.add_theme_stylebox_override("hover",paint(GOLD,INK,1))
	b.add_theme_color_override("font_color",INK if upper else LIGHT)
	_buttons[id] = b

func _emit(id: String) -> void:
	intent.emit(id)

func _layout() -> void:
	toolbar.size = Vector2(675,44)
	toolbar.position = Vector2(size.x-695,24)
	actions.size = Vector2(580,44)
	actions.position = Vector2(size.x-600,size.y-66)
	tip.position = Vector2(20,size.y-68)
	toast.position = Vector2((size.x-toast.size.x)/2,size.y-129)
	layer.position = size*0.5

func flash(text: String, duration := 2.4) -> void:
	toast.text = text
	toast.size.x = ceilf(FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)+40
	notice_time = duration
	toast.show()
	_layout()

func refresh(s, slow: bool, reserved: bool, copy: String, placing: bool) -> void:
	_game = s
	_slow = slow
	_saved = reserved
	count.text = "第 %d 锅    ·    出手 %d 次" % [s.pot,s.throws]
	score.text = "已上 %d/3    %d 工分" % [s.served.count(true),s.points]
	tip.text = copy
	_buttons.next.visible = s.complete
	_buttons.cat.visible = not s.complete
	_buttons.leaf.visible = not s.complete
	_buttons.recall.visible = not s.complete
	_buttons.cat.text = "已接一次" if s.cat_used else "空格  接住"
	_buttons.leaf.text = "Q  取消" if placing else "Q  挪荷叶"
	_buttons.view.text = "C  跟随" if get_parent().get_parent().camera.overview else "C  全院"

func _process(delta: float) -> void:
	if notice_time > 0 and page == "":
		notice_time -= delta
		if notice_time <= 0: toast.hide()

func close() -> void:
	page = ""
	layer.hide()
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()
	toolbar.show()
	actions.show()
	tip.show()
	top.show()

func open(id: String) -> void:
	close()
	page = id
	layer.show()
	toolbar.hide()
	actions.hide()
	tip.hide()
	top.hide()
	toast.hide()
	var shade := ColorRect.new()
	shade.color = Color("10291f9e")
	shade.position = -Vector2(5000,5000)
	shade.size = Vector2(10000,10000)
	layer.add_child(shade)
	var panel := ticket(layer,Vector2(-344,-245),Vector2(688,490))
	var title: String = {"route":"老槐庄 · 送餐路单","help":"上菜的门道","pause":"歇一会儿","book":"送餐工分账","done":"开席了！"}[id]
	words(panel,title,Vector2(42,19),Vector2(470,56),30,INK)
	mark(panel,"fields",Vector2(540,22),Vector2(100,50))
	rule(panel,Vector2(42,82),Vector2(604,2),INK)
	if id == "route":
		for i in Route.STOPS.size():
			var stop: Dictionary = Route.STOPS[i]
			var label := "%d      %s     /     %s" % [i+1,stop.name,stop.host]
			if i < 3 and _game.served[i]: label += "     已上"
			var b := _choice(panel,"stop_"+str(i),label,42,94+i*58,604)
			if i==0: b.grab_focus()
		_choice(panel,"resume","返回村里",42,403,604)
	elif id == "help":
		_lines(panel,[
			"按住左键瞄，松手抛。绿线能进碗，白线还差点。",
			"WASD 走，右键拖动转身或点地走，滚轮调远近。",
			"飞行时按空格或再点一下。阿柚含住后，重新瞄准。",
			"按 Q 点地铺荷叶，瞄叶面上方，让金线弹向屋檐。",
			"走到吴大爷边上，停稳按 E 借力。走动就下来。",
			"M 查路单，T 赶路，C 看全院，R 收回，V 看上一手。"])
		_choice(panel,"slow","慢动作    "+("开" if _slow else "关"),42,403,264)
		_choice(panel,"resume","返回村里",376,403,264).grab_focus()
	elif id == "pause":
		_lines(panel,["这一锅和工分会保留到离开村里。","回首页将清空本场工分、已上的菜与竹圈。","《第七只猫》的两份进度独立保留。"])
		_choice(panel,"help","操作指南",42,299,604)
		_choice(panel,"home","离开村里",42,403,264)
		_choice(panel,"resume","继续上菜",376,403,264).grab_focus()
	else:
		_bill(panel,id=="done")

func _lines(panel: Control, copies: Array) -> void:
	for i in copies.size():
		words(panel,copies[i],Vector2(44,95+i*47),Vector2(604,45),18,INK)
		rule(panel,Vector2(44,140+i*47),Vector2(600,1),Color(MUTED,0.46))

func _choice(panel: Control, id: String, copy: String, x: int, y: int, width: int) -> Button:
	return button(panel,copy,Vector2(x,y),Vector2(width,50),_emit.bind(id),false,18)

func _bill(panel: Panel, done: bool) -> void:
	var s = _game
	for i in 3:
		var y := 94+i*45
		words(panel,TABLES[i],Vector2(44,y),Vector2(138,42),19,INK)
		words(panel,s.methods[i] if s.served[i] else "等着上菜",Vector2(187,y),Vector2(348,42),17,BROWN)
		words(panel,"+%d" % (i+2) if s.served[i] else "—",Vector2(556,y),Vector2(74,42),19,RED,true)
		rule(panel,Vector2(44,y+42),Vector2(598,1),MUTED)
	var extra: PackedStringArray = []
	for bonus in s.bonuses: extra.append("%s +%d" % [bonus,s.bonuses[bonus]])
	words(panel,"     ".join(extra) if extra.size() else "每桌只记一次。三桌手法不同，另加 2 分。",Vector2(44,233),Vector2(598,38),16,BROWN)
	words(panel,"第 %d 锅    出手 %d 次    本锅 +%d    余额 %d 工分" % [s.pot,s.throws,s.earned,s.points],Vector2(44,272),Vector2(598,41),20,INK)
	if done:
		var comment := "阿柚把小板凳拖到了你旁边。它说，这回不接，等着吃。" if _saved else "吴婶说，桌上还空着一个座。坐下吧，今天你也算一桌。"
		words(panel,comment,Vector2(44,331),Vector2(601,44),18,RED)
		_choice(panel,"resume","留在村里",42,403,188)
		_choice(panel,"book","翻工分账",248,403,188)
		_choice(panel,"next","再开一锅",454,403,188).grab_focus()
	else:
		_choice(panel,"ring","竹圈已套上" if s.wide else "宽口竹圈   2 工分",42,325,287)
		_choice(panel,"hold","请云鲸停留   免费",354,325,287)
		_choice(panel,"resume","收好账本",42,403,600).grab_focus()

func key(code: int) -> void:
	if page=="route" and code>=KEY_1 and code<=KEY_5:
		intent.emit("stop_"+str(code-KEY_1))
	elif (code==KEY_M and page=="route") or code == KEY_ESCAPE or (code == KEY_B and page=="book") or (code == KEY_H and page=="help"):
		intent.emit("resume")
	else:
		navigate(code)
