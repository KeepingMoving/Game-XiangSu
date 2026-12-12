extends "paper.gd"

signal request(cmd: Dictionary)
var mode := "world"
var held := false
var count := 0
var _selected := 0


func present(view: Dictionary) -> void:
	if mode != "choice" or view.mode != "choice":
		_selected = 0
	wipe()
	mode = view.mode
	held = false
	visible = mode != "world"
	if not visible:
		return
	count = view.get("choices",[]).size()
	match mode:
		"choice": _choices(view)
		"reply": _reply(view)
		"preview","receipt": _receipt(view)


func _sheet(height: int) -> Panel:
	var paper := card(self,Vector2(-446,-height-24),Vector2(892,height),PAPER,BROWN,2,13)
	var frame := paint(Color.TRANSPARENT, Color("d8ae6a"),1,9)
	var line := Panel.new()
	line.add_theme_stylebox_override("panel",frame)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = Vector2(7,7)
	line.size = paper.size - Vector2(14,14)
	paper.add_child(line)
	return paper


func _portrait(paper: Panel) -> void:
	var portrait := card(paper,Vector2(25,-14),Vector2(88,88),Color("f7cb74"),BROWN,2,13)
	mark(portrait,"elder",Vector2(1,9),Vector2(86,76))
	var stamp := card(portrait,Vector2(-5,71),Vector2(98,32),RED,Color("ffe19e"),1,5)
	words(stamp,"吴大爷",Vector2.ZERO,stamp.size,18,PAPER,true)


func _choices(view: Dictionary) -> void:
	var paper := _sheet(148 + count*52)
	_portrait(paper)
	words(paper,view.prompt,Vector2(132,14),Vector2(733,68),22,INK)
	rule(paper,Vector2(132,81),Vector2(729,1))
	var options: Array[Button] = []
	for i: int in count:
		var opt := button(paper,view.choices[i],Vector2(26,98+i*52),Vector2(840,44),send.bind({"type":"choose","index":i}),false,19)
		opt.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state: String in ["normal","hover","pressed"]:
			opt.get_theme_stylebox(state).content_margin_left = 62
		var number := card(opt,Vector2(11,7),Vector2(32,30),INK,Color("c69854"),1,6)
		words(number,str(i+1),Vector2.ZERO,number.size,17,GOLD,true)
		opt.focus_entered.connect(_track.bind(i))
		options.append(opt)
	var y := paper.size.y - 55
	var guide := "按数字或点击回答     上下键选择，回车确认"
	if view.node == "job1":
		guide = "本次试玩仅开放手摇     按数字或点击回答"
	words(paper,guide,Vector2(28,y),Vector2(486,40),16,MUTED)
	button(paper,"Tab   换个说法",Vector2(547,y),Vector2(157,40),send.bind({"type":"alt"}),false,16)
	button(paper,"Esc   先走了",Vector2(716,y),Vector2(149,40),send.bind({"type":"back"}),false,16)
	if not options.is_empty():
		options[clampi(_selected,0,count-1)].grab_focus()


func _track(index: int) -> void:
	_selected = index


func _reply(view: Dictionary) -> void:
	var paper := _sheet(187)
	_portrait(paper)
	if view.selected != "":
		words(paper,"我说    "+view.selected,Vector2(134,12),Vector2(689,38),17,MUTED)
	var reply := words(paper,view.reply,Vector2(133,45),Vector2(727,70),22,INK)
	reply.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	rule(paper,Vector2(28,120),Vector2(834,1))
	mark(paper,"paw",Vector2(37,133),Vector2(29,35))
	words(paper,"老槐庄   ·   清晨",Vector2(77,132),Vector2(275,35),16,MUTED)
	button(paper,"空格   继续",Vector2(679,131),Vector2(185,41),send.bind({"type":"next"}),true,18).grab_focus()


func _receipt(view: Dictionary) -> void:
	var preview := mode == "preview"
	var paper := _sheet(266)
	var stamp := card(paper,Vector2(30,22),Vector2(100,41),INK if preview else RED,GOLD,1,6)
	words(stamp,"交  差" if preview else "收  讫",Vector2.ZERO,stamp.size,20,PAPER,true)
	words(paper,"吴大爷的晨练",Vector2(149,19),Vector2(348,46),25,INK)
	words(paper,"确认后记账" if preview else "已记入账",Vector2(710,19),Vector2(114,46),18,RED,true)
	rule(paper,Vector2(32,76),Vector2(825,1))
	words(paper,view.receipt,Vector2(36,82),Vector2(721,101),20,INK)
	mark(paper,"cat",Vector2(740,92),Vector2(90,78))
	rule(paper,Vector2(32,191),Vector2(825,1))
	if preview:
		button(paper,"Esc   再想想",Vector2(487,202),Vector2(162,44),send.bind({"type":"back"}),false,18)
		button(paper,"空格   交差",Vector2(665,202),Vector2(195,44),send.bind({"type":"confirm"}),true,18).grab_focus()
	else:
		button(paper,"Esc   另开一局",Vector2(32,202),Vector2(181,44),send.bind({"type":"back"}),false,18)
		button(paper,"空格   留下逛逛",Vector2(657,202),Vector2(203,44),send.bind({"type":"next"}),true,18).grab_focus()


func send(cmd: Dictionary) -> void:
	if held:
		return
	held = cmd.type != "alt"
	request.emit(cmd)


func key(code: int) -> void:
	if mode == "choice" and code >= KEY_1 and code < KEY_1+count:
		send({"type":"choose","index":code-KEY_1})
	elif mode == "choice" and code == KEY_TAB:
		send({"type":"alt"})
	elif code == KEY_ESCAPE and mode != "reply":
		send({"type":"back"})
	elif code == KEY_SPACE:
		if mode == "preview":
			send({"type":"confirm"})
		elif mode in ["reply","receipt"]:
			send({"type":"next"})
	else:
		navigate(code)
