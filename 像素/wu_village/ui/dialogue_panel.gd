extends "paper.gd"
## A single ticket. All dialogue and receipt text comes from the current session.

signal request(cmd: Dictionary)
const WIDTH := 900
const STUB := 148
const LEFT := STUB + 20
const BODY := WIDTH - LEFT - 24
const MAX_HEIGHT := 352
const FOOTER := 58
const ANSWER_INSET := 62
var mode := "world"
var held := false
var count := 0
var _selected := 0
var _answers: Array[Button] = []


func present(view: Dictionary) -> void:
	if mode != "choice" or view.mode != "choice":
		_selected = 0
	_answers.clear()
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
	var sheet := ticket(self,Vector2(-WIDTH/2,-height-24),Vector2(WIDTH,height),STUB)
	var closing := mode in ["receipt", "preview"]
	var stamp := "吴大爷"
	if closing:
		stamp = "收  讫" if mode == "receipt" else "交  差"
	var top := 28 if height >= 228 else floori((height-132)*0.5)
	var field := card(sheet,Vector2(28,top),Vector2(96,96),Color(GOLD,0.6),MUTED,1)
	mark(field,"cat" if closing else "elder",Vector2(2,4),Vector2(92,90))
	var nameplate := card(sheet,Vector2(28,top+96),Vector2(96,34),RED,RED,0)
	words(nameplate,stamp,Vector2.ZERO,nameplate.size,19,LIGHT,true)
	if height >= 228:
		mark(sheet,"fields",Vector2(26,height-76),Vector2(100,52))
	rule(sheet,Vector2(LEFT,height-FOOTER),Vector2(BODY,1))
	return sheet


func _text_height(line: String, pixels: int, width: int) -> int:
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND
	return ceili(FONT.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,width,pixels,-1,flags).y)


func _scroll(sheet: Panel, y: int, h: int) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(LEFT,y)
	scroll.size = Vector2(BODY,h)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	sheet.add_child(scroll)
	return scroll


func _paragraph(parent: Node, line: String, pixels: int, tint: Color) -> Label:
	var label := words(parent,line,Vector2.ZERO,Vector2(BODY,0),pixels,tint)
	label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return label


func _double_rule(sheet: Panel, y: int) -> void:
	rule(sheet,Vector2(LEFT,y),Vector2(BODY,2),INK)
	rule(sheet,Vector2(LEFT,y+4),Vector2(BODY,1),INK)


func _choices(view: Dictionary) -> void:
	# Keep enough room for a scrollbar before measuring wrapped text.
	var header := clampi(_text_height(view.prompt,23,BODY-24)+32,64,124)
	var heights: Array[int] = []
	var total := 0
	for line: String in view.choices:
		var h := maxi(44,_text_height(line,19,BODY-ANSWER_INSET-32)+14)
		heights.append(h)
		total += h
	var height := clampi(header+total+FOOTER,184,MAX_HEIGHT)
	var sheet := _sheet(height)
	_paragraph(_scroll(sheet,15,header-26),view.prompt,23,INK)
	_double_rule(sheet,header-8)
	var scroll := _scroll(sheet,header,height-FOOTER-header)
	scroll.name = "Answers"
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",0)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for i: int in count:
		_answer(rows,i,view.choices[i],heights[i])
	var y := height-FOOTER+4
	var guide := "按数字或点击回答    上下键选择    回车确认"
	if view.node == "job1":
		guide = "本次试玩仅开放手摇    按数字或点击回答"
	words(sheet,guide,Vector2(LEFT,y),Vector2(400,40),16,BROWN)
	_shortcut(sheet,"Tab","换个说法",WIDTH-300,y,"alt")
	_shortcut(sheet,"Esc","先走了",WIDTH-150,y,"back")
	if not _answers.is_empty():
		_selected = clampi(_selected,0,count-1)
		_answers[_selected].grab_focus()
		scroll.ensure_control_visible.call_deferred(_answers[_selected])


func _answer(rows: VBoxContainer, i: int, line: String, height: int) -> void:
	var b := button(rows,line,Vector2.ZERO,Vector2(BODY,height),send.bind({"type":"choose","index":i}),false,19)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	b.custom_minimum_size.y = height
	for state in ["normal","hover","pressed","focus"]:
		var box := paint(GOLD if state in ["pressed","focus"] else Color.TRANSPARENT,Color.TRANSPARENT)
		box.content_margin_left = ANSWER_INSET
		box.content_margin_right = 8
		b.add_theme_stylebox_override(state,box)
	var number := words(b,str(i+1),Vector2(23,0),Vector2(32,height),19,INK,true)
	if i > 0:
		rule(b,Vector2.ZERO,Vector2(BODY,1),Color(MUTED,0.65))
	b.focus_entered.connect(_focus_row.bind(i,true,number))
	b.focus_exited.connect(_focus_row.bind(i,false,number))
	_answers.append(b)


func _focus_row(index: int, active: bool, number: Label) -> void:
	if active:
		_selected = index
	var ink := RED if active else INK
	number.add_theme_color_override("font_color",ink)
	var row := number.get_parent() as Button
	row.add_theme_color_override("font_color",ink)
	row.add_theme_color_override("font_hover_color",ink)


func _shortcut(sheet: Panel, cap: String, copy: String, x: int, y: int, intent: String) -> void:
	# Shortcuts stay clickable without moving the keyboard's active answer.
	var b := button(sheet,copy,Vector2(x,y),Vector2(126,40),send.bind({"type":intent}),false,16)
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal","hover","pressed"]:
		var box := paint(Color.TRANSPARENT if state == "normal" else Color(GOLD,0.65),INK,0)
		box.content_margin_left = 47
		b.add_theme_stylebox_override(state,box)
	var keycap := card(b,Vector2(6,7),Vector2(42,26),LIGHT,INK,1)
	words(keycap,cap,Vector2.ZERO,keycap.size,15,INK,true)


func _reply(view: Dictionary) -> void:
	var quote: String = ("我说    "+view.selected) if view.selected != "" else ""
	var h := _text_height(view.reply,22,BODY-24)
	if quote != "":
		h += _text_height(quote,17,BODY-24)+10
	var height := clampi(h+FOOTER+44,182,MAX_HEIGHT)
	var sheet := _sheet(height)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation",10)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll(sheet,20,height-FOOTER-34).add_child(text)
	if quote != "":
		_paragraph(text,quote,17,BROWN)
	_paragraph(text,view.reply,22,INK)
	var y := height-FOOTER+4
	words(sheet,"老槐庄   ·   清晨",Vector2(LEFT,y),Vector2(275,40),16,BROWN)
	button(sheet,"空格   继续",Vector2(WIDTH-190,y),Vector2(166,40),send.bind({"type":"next"}),true,17).grab_focus()


func _receipt(view: Dictionary) -> void:
	var preview := mode == "preview"
	var height := clampi(_text_height(view.receipt,20,BODY-24)+158,244,MAX_HEIGHT)
	var sheet := _sheet(height)
	words(sheet,"吴大爷的晨练",Vector2(LEFT,14),Vector2(420,46),25,INK)
	words(sheet,"确认后记账" if preview else "已记入账",Vector2(WIDTH-148,14),Vector2(124,46),18,RED,true)
	_double_rule(sheet,62)
	_paragraph(_scroll(sheet,76,height-FOOTER-86),view.receipt,20,INK)
	var y := height-FOOTER+4
	button(sheet,"Esc   再想想" if preview else "Esc   另开一局",Vector2(LEFT,y),Vector2(180,40),send.bind({"type":"back"}),false,17)
	var intent := "confirm" if preview else "next"
	button(sheet,"空格   交差" if preview else "空格   留下逛逛",Vector2(WIDTH-220,y),Vector2(196,40),send.bind({"type":intent}),true,17).grab_focus()


func send(cmd: Dictionary) -> void:
	if held:
		return
	held = cmd.type != "alt"
	request.emit(cmd)


func key(code: int) -> void:
	if mode == "choice" and count and code in [KEY_UP,KEY_DOWN]:
		_answers[wrapi(_selected + (1 if code == KEY_DOWN else -1),0,count)].grab_focus()
	elif mode == "choice" and code >= KEY_1 and code <= KEY_9 and code < KEY_1+count:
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
