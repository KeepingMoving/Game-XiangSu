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
	var menu := card(self,Vector2(-343,-267),Vector2(686,534),PAPER,BROWN,2,14)
	var header := card(menu,Vector2(8,8),Vector2(670,112),DARK,GOLD,1,10)
	words(header,"晨练手记",Vector2(28,10),Vector2(360,54),32)
	words(header,"老槐庄    /    吴大爷的晨练",Vector2(30,63),Vector2(375,32),17,GOLD)
	mark(header,"roofs",Vector2(433,10),Vector2(221,101)).clip_contents = true
	var initial: Button
	for i: int in rows.size():
		var row: Dictionary = rows[i]
		var panel := card(menu,Vector2(25,137+i*90),Vector2(636,79),Color("fffae9"),Color("ceb084"),1,8)
		var pin := card(panel,Vector2(12,12),Vector2(54,55),RED if i == active else INK,GOLD,1,7)
		words(pin,["一","二"][i],Vector2.ZERO,pin.size,24,PAPER,true)
		if row.valid:
			var phase: String = {"available":"还没接活","active":"正在帮忙","ready":"可以交差","completed":"已交差"}.get(row.phase,"晨练")
			var detail: String = row.starter if row.starter != "" else "尚未摸签"
			if row.backup: detail += "   ·   使用备份"
			words(panel,phase+("   ·   当前" if i == active else ""),Vector2(82,6),Vector2(284,35),19,INK)
			words(panel,detail,Vector2(82,39),Vector2(280,32),16,MUTED)
			var cmd := {"type":"open","slot":i,"fresh":false}
			var go := button(panel,"继续",Vector2(392,17),Vector2(105,45),request.emit.bind(cmd),true,18)
			if quick.is_empty():
				quick = cmd
				initial = go
		else:
			var title := "进度损坏，已保留" if row.exists else "空位置"
			words(panel,title,Vector2(82,0),Vector2(283,79),18,RED if row.exists else MUTED)
		if not row.exists or row.valid:
			var fresh := button(panel,"另开一局" if row.exists else "新游戏",Vector2(510,17),Vector2(113,45),new_run.bind(i),not row.exists,17)
			if not initial: initial = fresh
	rule(menu,Vector2(29,324),Vector2(627,1))
	words(menu,"WASD   走动     Shift   跑     空格   跳     鼠标   看四周     V   看向目标",Vector2(30,333),Vector2(630,29),17,INK)
	words(menu,"E   互动     G   搭手     滚轮   切目标     Tab   背包 / 换说法",Vector2(30,367),Vector2(625,29),17,INK)
	words(menu,"方向键选择，回车确认。进度自动保存，试玩仅开放手摇。",Vector2(30,408),Vector2(626,28),16,RED)
	var leave := button(menu,"退出游戏",Vector2(28,458),Vector2(140,48),request.emit.bind({"type":"quit"}),false,18)
	if active >= 0:
		quick = {"type":"resume"}
		initial = button(menu,"Esc   返回街口",Vector2(458,458),Vector2(199,48),request.emit.bind(quick),true,18)
	if initial:
		initial.grab_focus()
	else:
		leave.grab_focus()


func new_run(slot: int) -> void:
	var cmd := {"type":"open","slot":slot,"fresh":true}
	if not _rows[slot].exists:
		request.emit(cmd)
		return
	changing = slot
	wipe()
	var menu := card(self,Vector2(-263,-109),Vector2(526,218),PAPER,BROWN,2,11)
	words(menu,"覆盖进度"+["一","二"][slot]+"？",Vector2(28,18),Vector2(448,45),26,RED)
	words(menu,"这个位置会从下车时重新开始，另一份保留。",Vector2(28,68),Vector2(469,41),19,INK)
	rule(menu,Vector2(28,124),Vector2(467,1))
	button(menu,"取消",Vector2(28,143),Vector2(217,48),show_slots.bind(_rows,_active)).grab_focus()
	button(menu,"确认重新开始",Vector2(262,143),Vector2(235,48),request.emit.bind(cmd),true)


func key(code: int) -> void:
	if code == KEY_ESCAPE:
		if changing >= 0:
			show_slots(_rows,_active)
		elif _active >= 0:
			request.emit({"type":"resume"})
	else:
		navigate(code)
