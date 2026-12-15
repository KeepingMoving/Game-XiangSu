extends RefCounted
## Only text is sent to the three buttons. Dispatch the consequence on release.
const ELDER_REPLIES:=[
	{"title":"当机立断","text":"猛地扣死防盗门链，向后退开","action":"reject"},
	{"title":"强装镇定","text":"“大爷，门锁卡死了，您明天再来。”","action":"excuse"},
	{"title":"直戳破绽","text":"“五〇四去年就烧空了，您到底是谁？”","is_taboo":true,"ending":"ending_taboo_504"}
]
const REPLIES:=[
	{"title":"当机立断","text":"扣紧防盗门链，向后退开","action":"reject"},
	{"title":"隔门商量","text":"隔着门问清来意，再作打算","action":"questioning"},
	{"title":"开门相迎","text":"解开门链，让来客进门","action":"unlatch"}
]

static func vigilance(state:Dictionary)->int:
	# No actor, truth, variant or hidden event participates in this meter.
	var seconds:=12. if state.get("mobile",false) else 10.
	var urgency:=1.-clampf(float(state.visit_time)/seconds,0.,1.)
	return clampi(roundi(24.+76.*urgency)-2*state.get("asked_ids",[]).size(),1,99)

static func responses(id:int)->Array:
	return ELDER_REPLIES if id==2 else REPLIES
