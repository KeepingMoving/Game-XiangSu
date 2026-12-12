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
	var menu := ticket(self, Vector2(-343, -267), Vector2(686, 534))
	words(menu, "晨练手记", Vector2(40, 22), Vector2(360, 54), 32, INK)
	words(menu, "老槐庄    /    吴大爷的晨练", Vector2(42, 75), Vector2(375, 32), 17, RED)
	mark(menu, "fields", Vector2(494, 27), Vector2(148, 74))
	rule(menu, Vector2(38, 116), Vector2(610, 2), INK)
	rule(menu, Vector2(38, 121), Vector2(610, 1), INK)
	var initial: Button
	for i: int in rows.size():
		var row: Dictionary = rows[i]
		var y := 132 + i * 90
		var pin := card(menu, Vector2(44, y + 16), Vector2(46, 46), RED if i == active else INK, INK, 0)
		card(pin, Vector2(3, 3), Vector2(40, 40), Color.TRANSPARENT, PAPER, 1)
		words(pin, ["一", "二"][i], Vector2.ZERO, pin.size, 24, LIGHT, true)
		if i > 0:
			rule(menu, Vector2(38, y - 5), Vector2(610, 1), MUTED)
		if row.valid:
			var phase: String = {"available":"还没接活", "active":"正在帮忙", "ready":"可以交差", "completed":"已交差"}.get(row.phase, "晨练")
			var detail: String = row.starter if row.starter != "" else "尚未摸签"
			if row.backup: detail += "   ·   使用备份"
			words(menu, phase + ("   ·   当前" if i == active else ""), Vector2(112, y + 6), Vector2(284, 35), 20, INK)
			words(menu, detail, Vector2(112, y + 39), Vector2(280, 32), 16, BROWN)
			var cmd := {"type":"open", "slot":i, "fresh":false}
			var go := button(menu, "继续", Vector2(414, y + 16), Vector2(105, 48), request.emit.bind(cmd), true, 18)
			if quick.is_empty():
				quick = cmd
				initial = go
		else:
			var title := "进度损坏，已保留" if row.exists else "空位置"
			words(menu, title, Vector2(112, y), Vector2(283, 79), 18, RED if row.exists else BROWN)
		if not row.exists or row.valid:
			var fresh := button(menu, "另开一局" if row.exists else "新游戏", Vector2(531, y + 16), Vector2(116, 48), new_run.bind(i), not row.exists, 17)
			if not initial: initial = fresh
	rule(menu, Vector2(38, 312), Vector2(610, 1), INK)
	words(menu, "WASD   走动     Shift   跑     空格   跳     鼠标   看四周     V   看向目标", Vector2(42, 326), Vector2(612, 29), 17, INK)
	words(menu, "E   互动     G   搭手     滚轮   切目标     Tab   背包 / 换说法", Vector2(42, 362), Vector2(612, 29), 17, INK)
	words(menu, "方向键选择，回车确认。进度自动保存，试玩仅开放手摇。", Vector2(42, 398), Vector2(612, 28), 16, RED)
	rule(menu, Vector2(38, 441), Vector2(610, 1), MUTED)
	var leave := button(menu, "退出游戏", Vector2(38, 458), Vector2(140, 45), request.emit.bind({"type":"quit"}), false, 18)
	if active >= 0:
		quick = {"type":"resume"}
		initial = button(menu, "Esc   返回街口", Vector2(452, 458), Vector2(196, 45), request.emit.bind(quick), true, 18)
	if initial:
		initial.grab_focus()
	else:
		leave.grab_focus()


func new_run(slot: int) -> void:
	var cmd := {"type":"open", "slot":slot, "fresh":true}
	if not _rows[slot].exists:
		request.emit(cmd)
		return
	changing = slot
	wipe()
	var menu := ticket(self, Vector2(-263, -109), Vector2(526, 218))
	words(menu, "覆盖进度" + ["一", "二"][slot] + "？", Vector2(32, 20), Vector2(448, 45), 26, RED)
	words(menu, "这个位置会从下车时重新开始，另一份保留。", Vector2(32, 70), Vector2(469, 41), 19, INK)
	rule(menu, Vector2(32, 122), Vector2(462, 1), INK)
	button(menu, "取消", Vector2(32, 142), Vector2(218, 46), show_slots.bind(_rows, _active)).grab_focus()
	button(menu, "确认重新开始", Vector2(262, 142), Vector2(232, 46), request.emit.bind(cmd), true)


func key(code: int) -> void:
	if code == KEY_ESCAPE:
		if changing >= 0:
			show_slots(_rows, _active)
		elif _active >= 0:
			request.emit({"type":"resume"})
	else:
		navigate(code)
