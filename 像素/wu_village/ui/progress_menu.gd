extends "paper.gd"

signal request(command: Dictionary)
var quick := {}
var changing := -1
var _rows: Array
var _active: int

func show_slots(rows: Array, active: int) -> void:
	visible = true
	wipe()
	_rows = rows
	_active = active
	changing = -1
	quick = {}
	var menu := card(self,Vector2(-295,-235),Vector2(590,470),PAPER,Color("613c28"),2,6)
	words(menu,"欢迎来到吴家村",Vector2(28,15),Vector2(490,62),34,INK)
	words(menu,"老槐庄    /    吴大爷的晨练",Vector2(30,75),Vector2(500,28),18,RED)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var text: String = ["一","二"][i] + "    "
		if row.valid:
			text += {"available":"还没接活","active":"正在帮忙","ready":"可以交差","completed":"已交差"}.get(row.phase,"晨练")
			if row.starter != "": text += "  ·  "+row.starter
			if row.backup: text += "  备份"
		else:
			text += "进度损坏，已保留" if row.exists else "空位置"
		var panel := card(menu,Vector2(27,120+i*79),Vector2(536,70),DARK,Color("7c5634"))
		words(panel,text,Vector2(17,0),Vector2(280,70),17,PAPER)
		if row.valid:
			var cmd := {"type":"open","slot":i,"fresh":false}
			button(panel,"继续",Vector2(312,14),Vector2(91,42),request.emit.bind(cmd),false,17)
			if quick.is_empty(): quick = cmd
		if not row.exists or row.valid:
			button(panel,"另开一局" if row.exists else "新游戏",Vector2(414,14),Vector2(109,42),new_run.bind(i),true,17)
	words(menu,"WASD  走动     鼠标  看四周     Shift  跑     空格  跳",Vector2(30,286),Vector2(538,28),17,INK)
	words(menu,"E  互动     G  搭手     滚轮  切目标     Tab  换说法",Vector2(30,320),Vector2(538,28),17,INK)
	words(menu,"V  看向目标       试玩仅开放手摇。进度自动保存。",Vector2(30,357),Vector2(538,26),16,RED)
	button(menu,"退出游戏",Vector2(28,402),Vector2(140,44),request.emit.bind({"type":"quit"}),false,18)
	if active >= 0:
		quick = {"type":"resume"}
	if not quick.is_empty():
		button(menu,"Esc   返回街口" if active >= 0 else "回车   继续",Vector2(356,402),Vector2(206,44),request.emit.bind(quick),true,18)

func new_run(slot: int) -> void:
	var cmd := {"type":"open","slot":slot,"fresh":true}
	if not _rows[slot].exists:
		request.emit(cmd)
		return
	changing = slot
	wipe()
	var menu := card(self,Vector2(-236,-97),Vector2(472,194),PAPER)
	words(menu,"覆盖进度"+["一","二"][slot]+"？",Vector2(24,12),Vector2(420,45),24,INK)
	words(menu,"这个位置会从下车时重新开始，另一份保留。",Vector2(24,62),Vector2(420,38),18,INK)
	button(menu,"取消",Vector2(24,123),Vector2(194,44),show_slots.bind(_rows,_active))
	button(menu,"确认重新开始",Vector2(240,123),Vector2(207,44),request.emit.bind(cmd),true)

func key(code: int) -> void:
	if changing >= 0:
		if code == KEY_ESCAPE: show_slots(_rows,_active)
	elif code == KEY_ESCAPE and _active >= 0:
		request.emit({"type":"resume"})
	elif code == KEY_ENTER and not quick.is_empty():
		request.emit(quick)
