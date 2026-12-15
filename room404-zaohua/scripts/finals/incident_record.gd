extends RefCounted
## Adapt the two older ledgers to the same unframed screen without
## substituting a different death, time, achievement or ending number.
const Database:=preload("res://autoload/EndingDatabase.gd")
const Receipt:=preload("res://scripts/ui/receipt_modal.gd")
const Film:=preload("res://scripts/ui/resolution.gd")

static func describe(s:Dictionary)->Dictionary:
	if s.get("ending_id",""):
		var data:Dictionary=Database.ENDINGS[s.ending_id].duplicate()
		if not s.ending_first:data.record_label="已解锁成就"
		# The story tags are canonical. For encounters that occurred on an
		# earlier/later randomized night show the actual lease day.
		if s.night>=1 and s.night<=7 and not data.is_good_ending:
			data.night_tag="第"+"一二三四五六七"[s.night-1]+"夜 · "+str(data.night_tag).get_slice(" · ",1)
		return data
	if s.panel=="win" and s.end_no in [1,2,3,4,6]:
		var film:Array=Film.INFO[s.end_no]
		var rule:=" ".join(str(film[3]).replace("\n","　·　").split(" ",false))
		return {"cam_prefix":"退租监控","night_tag":"第七夜 · "+film[0],"title":film[1],
			"seal_text":s.finales[s.end_no-1].mark,"is_good_ending":false,
			"breach_rule":rule,
			"epitaph":film[2],"record_label":"退租记录","achievement_name":film[4]}
	if s.panel=="fail":
		var gold:bool=s.get("betrayal",false)
		var slip:=Receipt.case_text(s,int(s.receipt),true,gold)
		var boss:bool=s.night==7 and not gold
		return {"cam_prefix":"入户监控","night_tag":"第%d夜 · 违约档案  %s"%[s.night,slip.number],
			"title":slip.title,"seal_text":"联名" if gold else "违约","is_good_ending":false,
			"breach_rule":slip.hint,"epitaph":slip.reason,"record_label":"扣款记录",
			"achievement_name":"押金充公　¥300","retry_text":"再闯第七晚" if boss else "重新入驻"}
	return {}
