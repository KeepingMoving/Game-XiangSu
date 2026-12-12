extends "paper.gd"

signal request(cmd: Dictionary)
var mode := "world"
var held := false
var count := 0

func present(view: Dictionary) -> void:
	wipe()
	mode = view.mode
	held = false
	visible = mode != "world"
	if not visible:
		return
	var count_rows: int = view.get("choices",[]).size()
	count = count_rows
	var height := 136 + count*46 if mode == "choice" else (230 if mode == "preview" or mode == "receipt" else 178)
	var paper := card(self,Vector2(-413,-height-27), Vector2(826,height),PAPER,Color("784a2d"),2,7)
	var stamp := card(paper,Vector2(23,-19),Vector2(116,40),RED,Color("ffc980"),1,3)
	var nameplate := "吴大爷"
	if mode == "preview": nameplate = "交 差"
	elif mode == "receipt": nameplate = "收 讫"
	words(stamp,nameplate,Vector2.ZERO,stamp.size,21,PAPER,true)
	var tag := "老槐庄   /   清晨"
	if mode == "choice":
		tag = "Tab  换个说法       Esc  先走了"
		if view.node == "job1":
			tag = "本次试玩仅开放手摇      " + tag
	var tip := words(paper,tag,Vector2(158,8),Vector2(642,28),15,Color("806648"))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	match mode:
		"choice":
			words(paper,view.prompt,Vector2(26,31),Vector2(779,51),22,INK)
			for i in count:
				var opt := button(paper,"    %d     %s" % [i+1,view.choices[i]],Vector2(25,86+i*46),Vector2(776,41),send.bind({"type":"choose","index":i}))
				opt.alignment = HORIZONTAL_ALIGNMENT_LEFT
			words(paper,"按数字或点击回答",Vector2(26,87+count*46),Vector2(775,31),15,Color("856949"))
		"reply":
			var text: String = view.selected
			words(paper,"我    "+text if text != "" else "",Vector2(26,30),Vector2(773,31),17,Color("89704f"))
			var reply := words(paper,view.reply,Vector2(26,57),Vector2(774,62),21,INK)
			reply.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			button(paper,"空格   继续",Vector2(645,124),Vector2(156,40),send.bind({"type":"next"}),true,17)
		"preview","receipt":
			words(paper,"吴大爷的晨练"+("    ·    已记入账" if mode == "receipt" else "    ·    确认后记账"),Vector2(26,30),Vector2(760,40),24,INK)
			words(paper,view.receipt,Vector2(26,71),Vector2(765,92),19,INK)
			if mode == "preview":
				button(paper,"Esc   再想想",Vector2(455,173),Vector2(157,42),send.bind({"type":"back"}),false,17)
				button(paper,"空格   交差",Vector2(624,173),Vector2(176,42),send.bind({"type":"confirm"}),true,17)
			else:
				words(paper,"按 Esc 可另开一局",Vector2(26,174),Vector2(420,42),16,Color("856949"))
				button(paper,"空格   留下逛逛",Vector2(605,173),Vector2(195,42),send.bind({"type":"next"}),true,17)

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
	elif code == KEY_SPACE or code == KEY_ENTER:
		if mode == "preview":
			send({"type":"confirm"})
		elif mode == "reply" or mode == "receipt":
			send({"type":"next"})
