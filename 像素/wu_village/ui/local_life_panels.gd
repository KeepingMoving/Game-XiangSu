extends RefCounted

const Rules = preload("res://wu_village/session/village_run.gd")
const Errands = preload("res://wu_village/errands/village_errands.gd")
const Catalog = preload("res://wu_village/market/shop_catalog.gd")

const VILLAGE := "吴家村村委会"
const SHOP := "吴家村小卖部"
const DEBT_LABELS := {&"e01": "甘蔗", &"e02": "矿泉水"}
const INCIDENTS := {
	&"e01": "01  战略甘蔗", &"e02": "02  拿水记账", &"e03": "03  大黄三秒凝视",
	&"e04": "04  红绳传送", &"e05": "05  户籍日期溢出", &"e06": "06  村口鸡切磋",
	&"e08": "08  大黄出勤", &"e09": "09  夜路折返", &"e10": "10  吴家老祖会面",
}
const RECORD_RESULTS := {
	&"pulse_cancelled": "会面优先，警示取消", &"pulse_capture": "已被带回，警示取消",
	&"pulse_deadline": "时限结束，警示中止", &"pulse_hit": "受到冲击", &"pulse_dodged": "及时躲开",
	&"ancestor_apologize": "认错并继续", &"ancestor_refuse": "不服，滞留",
}
const PRODUCT_PAGES := {&"view_water": &"buy_water", &"view_sausage": &"buy_sausage", &"view_drink": &"buy_drink"}
const REPLIES := {
	&"water_bought": ["已饮用矿泉水  −¥1", "经检验，本品确实普通。"],
	&"sausage_bought": ["火腿肠  × 1   −¥5", "带到狗窝给大黄加餐。"],
	&"drink_bought": ["村民运动饮料  −¥15", "加速开始，持续 15 秒。"],
	&"already_has_sausage": ["手里已经有一份", "吴姨：带一份够了，大黄吃得下。"],
	&"water_taken": ["事故 02  ·  拿水记账", "吴姨：回来结账。广播已通知，欠款 +¥1。"],
	&"water_already_taken": ["本局这瓶水已经记过", "吴姨的账本只有一笔。"],
	&"search_again": ["吴大爷还在搜索", "关注降至两星。继续避开视线。"],
	&"surrendered": ["投案已登记", "追捕结束。请在服务点开单或清偿现有账目。"],
	&"cargo_accepted": ["小卖部搬货  0 / 2", "登记棚边和路边两件货箱，再找吴姨交货。"],
	&"cargo_incomplete": ["货箱还没登记完", "去找小卖部周围亮起的货箱标记。"],
	&"cargo_delivered": ["搬货完成  +¥40", "吴姨已签收。增加一件善举。"],
	&"no_sausage": ["大黄看了看你", "火腿肠在蓝棚小卖部。"],
	&"dog_fed": ["大黄今天加餐了", "它摇摇尾巴。村委会记下一件善举。"],
	&"dog_already_fed": ["大黄已经吃过了", "它在狗窝边看着你。"],
	&"work_accepted": ["村务零工  0 / 3", "甘蔗地、小卖部旁和老槐树，各有一个登记点。"],
	&"duty_accepted": ["义务劳动  0 / 3", "本次待清账目已锁定。跑完三个村务点再来交单。"],
	&"work_incomplete": ["村务尚未办完", "登记三处标记后再找吴主任交单。"],
	&"work_paid": ["村务零工完成  +¥20", "吴主任：还想干，下轮可再来接。"],
	&"work_cancelled": ["村务委托已取消", "登记已清空，本轮没有报酬或减免。"],
	&"work_has_debt": ["暂不能领零工", "先清偿欠款，或接义务劳动。"],
	&"cycle_in_progress": ["还有村务在办", "完成或取消现有委托后再接下一份。"],
}


static func provides_target(id: StringName) -> bool:
	return id in [&"director", &"shop", &"water_shelf", &"farmer", &"dog"]


static func provides_page(id: StringName) -> bool:
	return id in [&"menu_shop", &"menu_work", &"menu_bills", &"confirm_cancel", &"ask_unpaid"] or PRODUCT_PAGES.has(id)


static func describe(id: StringName, state: Rules) -> Array:
	match id:
		&"director": return _director(state)
		&"shop": return _shop(state)
		&"water_shelf":
			var options := [["离开", &"back"]]
			if not state.records.has(&"e02"):
				options.push_front(["拿了就走", &"ask_unpaid"])
			var line := "价签：普通矿泉水 ¥1。购买请到吴姨柜台。"
			if state.records.has(&"e02"):
				line = "这瓶水已记账。" if state.has_debt(&"e02") else "这笔水账已结清。"
			return [SHOP, "指定矿泉水货架", line, options]
		&"ask_unpaid":
			return [SHOP, "确认拿了就走？", "直接拿水会欠 1 元，并引来村民追责。",
				[["确认拿水并记账", &"take_water", true], ["算了", &"submenu_back"]], false, true]
		&"menu_shop": return _market(state)
		&"menu_work": return _village_work(state)
		&"menu_bills": return _bills(state)
		&"confirm_cancel":
			return [VILLAGE, "取消当前村务？", "已登记的点位会清空。这轮无报酬，也不会减免欠款。",
				[["取消这份委托", &"cancel_work", true], ["继续做", &"menu_work"]], false, true]
		&"dog": return _dog(state)
		&"farmer":
			return ["甘蔗地", "吴大爷", "吴大爷：还回来，说一声对不住，这根我就销账。",
				[["归还甘蔗并道歉", &"return_cane", true], ["离开", &"back"]]]
	if PRODUCT_PAGES.has(id):
		return _product(PRODUCT_PAGES[id], state)
	return []


static func _director(state: Rules) -> Array:
	var options := []
	if state.carrying_cane:
		options.append(["归还甘蔗并道歉", &"return_cane", true])
	if state.heat >= 2:
		options.append(["投案登记", &"surrender", true])
		options.append(["离开", &"back"])
		return [VILLAGE, "吴主任", "吴主任：先说清楚。案子记着，剩下照流程办。", options]
	if state.paper == Rules.Paper.AVAILABLE:
		options.append(["帮忙送报纸  +¥30", &"accept_papers", options.is_empty()])
	options.append(["购买离村车票  ¥50", &"buy_ticket"])
	options.append(["办理村务", &"menu_work"])
	if state.debt > 0:
		options.append(["查看及清偿欠款", &"menu_bills"])
	if state.good_deeds.size() >= 3:
		options.append(["申请成为新村民", &"resident_application"])
	options.append(["离开", &"back"])
	return [VILLAGE, "吴主任", "车票五十，十八点停办。想赚车费，也可接村务零工。", options]


static func _shop(state: Rules) -> Array:
	var options := []
	var line := "吴姨：先看价签。价钱写着，拿了要付。"
	if state.paper == Rules.Paper.IN_HAND:
		options.append(["交付报纸  +¥30", &"deliver", true])
		line = "报纸来了？放柜台这儿。广播上那条消息就当没听见。"
	options.append(["购买商品", &"menu_shop", options.is_empty()])
	match state.errands.cargo:
		Errands.Cargo.AVAILABLE:
			options.append(["帮忙登记货箱  +¥40", &"accept_cargo"])
		Errands.Cargo.ACTIVE:
			var cargo_action := &"deliver_cargo" if state.errands.cargo_ready() else &"cargo_status"
			options.append(["交货  ·  %d / 2" % state.errands.cargo_count(), cargo_action])
	if state.has_debt(&"e02"):
		options.append(["结清矿泉水  ¥1", &"pay_water"])
	options.append(["离开", &"back"])
	return [SHOP, "吴姨", line, options]


static func _market(state: Rules) -> Array:
	var options := []
	for page: StringName in PRODUCT_PAGES:
		var good: Dictionary = Catalog.GOODS[PRODUCT_PAGES[page]]
		options.append(["%s   ¥%d" % [good["title"], good["price"]], page])
	options.append(["回柜台", &"submenu_back"])
	return [SHOP, "今日货架", "现金 ¥%d。点开商品查看用途，再确认购买。" % state.cash, options, true]


static func _product(action: StringName, state: Rules) -> Array:
	var good: Dictionary = Catalog.GOODS[action]
	var detail := "%s\n\n价格 ¥%d    当前现金 ¥%d" % [good["description"], good["price"], state.cash]
	var options := [["回商品列表", &"menu_shop"]]
	if state.cash < Catalog.price(action):
		detail += "\n现金不足。"
	elif action == &"buy_sausage" and (state.has_sausage or state.good_deeds.has(&"t03")):
		detail += "\n" + ("大黄今天已加餐。" if state.good_deeds.has(&"t03") else "手里已有一份。")
	else:
		options.push_front(["确认购买  ¥%d" % good["price"], action, true])
	return [SHOP, good["title"], detail, options, true, true]


static func _village_work(state: Rules) -> Array:
	var options := []
	var line := "登记甘蔗地、小卖部旁和老槐树三处村务点，再回来交单。"
	if state.errands.cycle == Errands.Cycle.NONE:
		if state.debt == 0:
			options.append(["接村务零工  +¥20", &"accept_work", true])
		else:
			line += "\n义务劳动处理接单时登记的欠款。当前欠款 ¥%d。" % state.debt
			options.append(["接义务劳动", &"accept_duty", true])
	else:
		var task_name := "义务劳动" if state.errands.cycle == Errands.Cycle.DUTY else "村务零工"
		line = "%s   %d / 3\n" % [task_name, state.errands.work_count()] + line
		options.append(["交付村务", &"finish_work", state.errands.work_ready()])
		options.append(["取消当前委托", &"confirm_cancel"])
	options.append(["回服务点", &"submenu_back"])
	return [VILLAGE, "村务登记", line, options]


static func _bills(state: Rules) -> Array:
	var options := []
	if state.has_debt(&"e01"):
		options.append(["现金结清甘蔗  ¥200", &"pay_cane"])
	if state.has_debt(&"e02"):
		options.append(["现金结清矿泉水  ¥1", &"pay_water"])
	options.append(["回服务点", &"submenu_back"])
	return [VILLAGE, "欠款明细", "现有欠款 ¥%d，现金 ¥%d。也可以接义务劳动。" % [state.debt, state.cash], options]


static func _dog(state: Rules) -> Array:
	var options := [["离开", &"back"]]
	var line := "大黄蹲在搪瓷碗边。听说蓝棚小卖部有它喜欢的火腿肠。"
	if state.good_deeds.has(&"t03"):
		line = "大黄舔了舔鼻子。村务册已经记下这份心意。"
	elif state.has_sausage:
		line = "大黄朝你摇尾巴。你手里有一份火腿肠。"
		options.push_front(["把火腿肠喂给大黄", &"feed_dog", true])
	return ["老槐树下  /  狗窝", "大黄", line, options]


static func feedback(result: StringName, state: Rules, action: StringName) -> Array:
	match result:
		&"cargo_marked":
			return ["货箱已登记", "搬货进度 %d / 2。" % state.errands.cargo_count()]
		&"work_marked":
			return ["村务点已登记", "村务进度 %d / 3。" % state.errands.work_count()]
		&"duty_completed", &"cane_returned", &"cane_paid", &"water_paid":
			var entries := PackedStringArray()
			for id: StringName in state.last_settlement:
				entries.append("%s ¥%d" % [DEBT_LABELS[id], state.last_settlement[id]])
			var item_text := "快照账目均已处理" if entries.is_empty() else "已结清 " + "、".join(entries)
			return ["村务办结", "%s。剩余欠款 ¥%d。" % [item_text, state.debt]]
		&"has_debt":
			var bills := PackedStringArray()
			for id: StringName in DEBT_LABELS:
				if state.has_debt(id):
					bills.append(DEBT_LABELS[id])
			return ["暂不能上车", "%s账目未结清。可去村委清偿或接义务劳动。" % "、".join(bills)]
		&"delivered":
			var next := "车费够了。回去找吴主任买票。"
			if state.ticket:
				next = "你已有车票，可以去站牌办理离村。"
			elif state.cash < Rules.TICKET_PRICE:
				next = "当前现金 ¥%d。还能去村委做零工，或帮吴姨搬货。" % state.cash
			return ["委托完成  +¥30", next]
		&"no_money":
			if action == &"buy_ticket":
				var source := "可在服务点接村务零工。"
				match state.paper:
					Rules.Paper.AVAILABLE:
						source = "可找吴主任接送报，也可做零工。"
					Rules.Paper.IN_HAND:
						source = "把报纸送到柜台，或先接零工。"
				if state.debt > 0:
					source = "先去村委补救欠款，再接零工。"
				return ["还差一点车费", "车票 ¥50，当前现金 ¥%d。%s" % [state.cash, source]]
			return ["现金不足", "当前现金 ¥%d。可在服务点接村务零工或办理补救。" % state.cash]
		&"captured":
			return ["已被吴大爷带回服务点", "当前欠款 ¥%d。现金、车票和委托都还在。" % state.debt]
	return REPLIES.get(result, [])


static func record_text(state: Rules) -> String:
	var lines := PackedStringArray()
	for id: StringName in state.records:
		lines.append(record_entry(state, id))
	return "暂无事故。" if lines.is_empty() else "\n".join(lines)


static func record_entry(state: Rules, id: StringName) -> String:
	var label := "事故 " + str(INCIDENTS.get(id, id))
	if DEBT_LABELS.has(id):
		label += " · " + ("待清偿" if state.has_debt(id) else "已清偿")
	elif state.incident_results.has(id):
		label += " · " + str(RECORD_RESULTS[state.incident_results[id]])
	return label
