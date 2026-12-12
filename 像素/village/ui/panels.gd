extends RefCounted

var hud: Control
var data: Dictionary
var offered: Array[String] = []

func _init(view: Control, records: Dictionary) -> void:
	hud = view
	data = records

func talk() -> void:
	var labels := ["震惊","捧哏","问价"]
	var answers: Array[String] = []
	for i in 3:
		answers.append(labels[i] + "　" + data.quest.options[i].text)
	hud.show_page("talk","吴大爷   /   晨练出了点岔子",data.quest.npc_prompt,answers,"按 1 / 2 / 3 或点击回答　　Esc 先不接话")

func response(index: int) -> void:
	var option: Dictionary = data.quest.options[index-1]
	var note: String = "吴大爷好感  +%d" % option.affinity_delta
	if not option.bonus_item.is_empty():
		note += "　　　" + data.items[option.bonus_item].name + " ×1"
	hud.show_page("response","吴大爷",option.reply,["去树下抽异能　　空格"],note)

func pause() -> void:
	hud.show_page("pause","歇会儿","转动鼠标看四周，沿着标记走。靠近后对准目标，按提示操作。",["继续晨练　　Esc","从牌坊重来","退出游戏"],"本次试玩不存档，重来会清空本局进度。")

func award() -> void:
	var reward: Dictionary = data.quest.rewards
	hud.show_page("award","五好青年奖状   /   晨练有功",data.quest.turn_in_line,
		["继续逛广场，去绿桶边看看","结束本次试玩"],
		"口碑 +%d　　吴大爷好感 +%d　　可翻桶了，别让大爷看见！" % [reward.reputation,reward.affinity])

func gifts(state: Dictionary, initial: bool) -> void:
	offered.clear()
	var choices: Array[String] = []
	for id: String in state.items:
		if data.items[id].gift_affinity > 0:
			offered.append(id)
			choices.append("送给大爷　%s　好感 +%d" % [data.items[id].name,data.items[id].gift_affinity])
	choices.append("先留着，去看看绿桶" if initial else "回广场")
	var line: String = state.title + "，大爷去绿桶那边溜达溜达。那些铁皮可别往嘴里放！"
	if initial:
		line = "冰棍还没化。大爷也爱吃这个，你要送给他，还是留着按 G 吃掉回满体力？"
	hud.show_page("offer" if initial else "gift","吴大爷   /   送礼",line,choices,
		"当前好感 %d　　到 %d 点就算熟人了" % [state.affinity,data.npc.liked_at])

func journal(state: Dictionary) -> void:
	var items: Array[String] = []
	for id: String in state.items:
		items.append(data.items[id].name + " ×1")
	var label := "背包空空" if items.is_empty() else "背包　"+"　".join(items)
	var options := ["返回广场"]
	var goal: String = hud.STEPS[state.step][1]
	if state.step == "complete":
		options.append("结束本次试玩")
		goal = "晨练已完成　·　绿桶边的机会由你决定" if state.bin == "untouched" else "晨练和翻桶都完成了，可以收工了。"
	hud.show_page("journal","随身手册   /   "+data.quest.title,label+"\n"+goal,options,
		"口碑 %d　　 吴大爷好感 %d　 「%s」" % [state.reputation,state.affinity,state.title])

func hint(state: Dictionary, target: String, mat: bool) -> String:
	if state.step == "place":
		return "Q   放回钢卷" if mat else "背着钢卷走上晨练垫"
	match target:
		"elder":
			if state.step == "turn_in":
				return "E   向吴大爷交差"
			return "E   和吴大爷说话" if state.step != "complete" else "E   吴大爷 · 送礼"
		"machine":
			if state.step == "draw":
				return "E   免费首抽 · 保底蛇皮袋乾坤装"
			return "先找吴大爷" if state.step == "reply" else "异能已领取"
		"quest_prop_steel_coil":
			return "Q   三吨钢卷装进袋" if state.step == "pack" else "三吨钢卷"
		"bin":
			if state.step != "complete":
				return "交差后再来翻桶"
			if state.bin != "untouched":
				return "已经翻空 · Tab 可结束"
			return "长按 E %.1f 秒   被看见会掉好感和口碑" % data.tuning.hold_seconds
	return ""

func report(action: StringName, state: Dictionary, facts: Dictionary) -> void:
	match action:
		&"draw": hud.flash("首抽保底  ·  蛇皮袋乾坤装 + 破铁锹　　按 Q 装袋")
		&"pack": hud.flash("装下了！背去大爷脚边的晨练垫。")
		&"place": hud.flash("咚！三吨钢卷，物归原主。")
		&"eat": hud.flash("冰棍吃完了，体力回满。")
		&"gift": hud.flash("「%s，够意思！」　吴大爷好感 +%d" % [state.title,data.items[facts.item].gift_affinity])
		&"rummage":
			if state.bin == "caught":
				hud.show_page("caught","吴大爷   /   "+state.title,data.npc.caught_rummaging_lines[0],
					["收好钢块　　空格"],"仍然拿到钢块 ×1　　口碑 %d　　好感 %d　　收好后按 Tab 结束" % [data.bin.reputation_delta,data.bin.affinity_delta])
			else:
				hud.flash("没被发现！钢块 ×1　　可以送给大爷，或按 Tab 结束。",4.0)
