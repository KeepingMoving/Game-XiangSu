extends RefCounted

const Rules = preload("res://wu_village/session/village_run.gd")
const RulePanels = preload("res://wu_village/ui/rule_panels.gd")
const LifePanels = preload("res://wu_village/ui/local_life_panels.gd")
const Style = preload("res://wu_village/ui/village_style.gd")

const FEATURED_INCIDENTS: Array[StringName] = [
	&"e10", &"e05", &"e06", &"e04", &"e09", &"e08", &"e03", &"e01", &"e02",
]

var id: StringName = &"end02"
var title: String
var seal := "留村待办"
var ink := Style.RED
var summary: String
var records: String


func _init(state: Rules) -> void:
	var verdict := "末班车已收工。请明日再来。"
	match state.reason:
		&"left":
			id = &"end01"
			seal = "核验离村"
			ink = Color("#4b644a")
			verdict = "经核验，您仍为普通人。"
		&"resident":
			id = &"end03"
			seal = "试用村民证"
			ink = Color("#735727")
			verdict = "恭喜成为新村民。明早六点浇地。"
		&"ancestor_refused":
			verdict = "切磋申请未通过。吴家老祖已办结此案。"
	title = RulePanels.ENDINGS[id]
	records = LifePanels.record_text(state)
	var elapsed := floori(state.elapsed)
	var count := state.records.size()
	summary = "%s\n\n剩余现金  ¥%d      剩余欠款  ¥%d\n游玩时间  %d 分 %02d 秒      善举 %d / 3      事故 %d 件" % [
		verdict, state.cash, state.debt, floori(elapsed / 60.0), elapsed % 60, state.good_deeds.size(), count,
	]
	if count > 0:
		var featured: StringName = state.records.back()
		for incident: StringName in FEATURED_INCIDENTS:
			if state.records.has(incident):
				featured = incident
				break
		summary += "\n\n本局摘录  " + LifePanels.record_entry(state, featured)
