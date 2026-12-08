extends RefCounted

const Run = preload("res://wu_village/session/village_run.gd")
const Errands = preload("res://wu_village/errands/village_errands.gd")
const Life = preload("res://wu_village/ui/local_life_panels.gd")

const RULE_IDS: Array[StringName] = [&"r01", &"r02", &"r03", &"r04", &"r05", &"r06", &"r07"]
const RULES := [
	"01  甘蔗属于集体生产物资。偷一根罚款二百元。",
	"02  大黄不喜欢眼神交流。喂食不在此限。",
	"03  小卖部拿货先付钱。",
	"04  祠堂登记簿只登记访客。",
	"05  禁止把红绳当作交通工具。",
	"06  切磋请先提交申请，留意场地警示。",
	"07  十八点停止上车，夜间勿步行离村。",
]
const INCIDENTS := Life.INCIDENTS
const ENDINGS := {
	&"end01": "活着离开吴家村", &"end02": "吴家村不养闲人", &"end03": "吴家村新村民",
}
const FEEDBACK := {
	&"gaze_warning": ["大黄竖起耳朵", "移开视线，即可取消凝视。"],
	&"dog_warning": ["大黄发出威压", "快离开地面的警示圈。"],
	&"dog_dodged": ["事故 03  ·  大黄三秒凝视", "你避开了大黄的威压。村民关注 +1。"],
	&"dog_hit": ["事故 03  ·  大黄三秒凝视", "你被威压逼退。村民关注 +1。"],
	&"rope_moved": ["事故 04  ·  红绳传送", "违规使用村级传送设施。村民关注 +1。"],
	&"event_done": ["这项事务已经登记", "本局只受理一次。"],
	&"sky_changed": ["事故 05  ·  日期字段溢出", "村广播：户籍年份超出范围。村民关注 +1。"],
	&"chicken_warning": ["切磋申请已备案", "鸡已蓄势。注意地面的警示圈。"],
	&"chicken_hit": ["事故 06  ·  鸡方胜诉", "你被鸡逼退。村民关注 +1。"],
	&"chicken_dodged": ["事故 06  ·  成功躲避", "你及时离开了切磋范围。村民关注 +1。"],
	&"event_cooldown": ["暂不受理切磋", "等警示和休息结束后再申请。"],
	&"duty_warning": ["事故 08  ·  大黄出勤", "犬类威压即将释放。普通追捕继续。"],
	&"duty_hit": ["大黄出勤  ·  命中", "避开大黄，继续摆脱追捕。"],
	&"duty_dodged": ["大黄出勤  ·  躲开", "你避开了大黄的威压。"],
	&"road_folded": ["事故 09  ·  夜路折返", "前方道路因空间原因暂停通行。"],
	&"ancestor_pending": ["村级事务已升级", "吴家老祖将与你会面。追捕已暂停。"],
	&"ancestor_apologized": ["老祖受理道歉", "关注归零。尚存的欠款仍需清偿。"],
	&"resident_needs_deeds": ["入村暂未受理", "先完成送报、登记货箱和给大黄加餐。"],
}


static func tasks(state: Run) -> String:
	var progress := PackedStringArray([
		"送报  ·  积善与报酬 ¥30  ·  " + ["找吴主任领报", "交给吴姨", "完成"][state.paper],
		"搬货  ·  积善与报酬 ¥40  ·  " + ("完成" if state.good_deeds.has(&"t02") else "小卖部货箱 %d / 2" % state.errands.cargo_count()),
		"大黄加餐  ·  积善  ·  " + ("完成" if state.good_deeds.has(&"t03") else "买火腿肠，送到狗窝"),
	])
	if state.errands.cycle != Errands.Cycle.NONE:
		progress.append("村务登记  %d / 3  ·  甘蔗地、小卖部、老槐树" % state.errands.work_count())
	return "\n".join(progress)


static func collection(incidents: Array[StringName], endings: Array[StringName]) -> String:
	var found := PackedStringArray()
	for id: StringName in INCIDENTS:
		if incidents.has(id):
			found.append(INCIDENTS[id])
	var completed := PackedStringArray()
	for id: StringName in ENDINGS:
		if endings.has(id):
			completed.append(ENDINGS[id])
	return "已发现事故  %d / %d\n%s\n\n结局  %d / %d\n%s" % [
		found.size(), INCIDENTS.size(), "、".join(found) if not found.is_empty() else "未记录",
		completed.size(), ENDINGS.size(), "、".join(completed) if not completed.is_empty() else "未记录"]
