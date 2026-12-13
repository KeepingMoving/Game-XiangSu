extends "play_case.gd"
func exercise() -> void:
	var path:="res://wu_village/life/domain/trail.gd"
	if not ResourceLoader.exists(path):
		check(false,"缺少同一 UID、上一步和动作的追溯")
		finished=true
		return
	var t=load(path)
	var a: Dictionary=t.start("E13/p1","rice:1","拿在手里",1)
	check(not t.link(a,"拿在手里","甩手",1,{"own":true}),"空动作不计入")
	t.link(a,"往屋檐飞","抛出",1,{"act":"投掷"})
	t.link(a,"弹起","荷叶",1,{"own":true,"act":"挪叶","partner":"G02","reaction":"弹力"})
	t.link(a,"改向","猫接",1,{"reaction":"接力","partner":"G01","saved":true})
	check(t.stamps([a]).is_empty(),"未交物不领印章")
	check(not t.seal(a,"rice:2","鲸碗",1),"拒绝换过 UID 的结尾")
	check(t.seal(a,"rice:1","鲸碗",1),"原物交付")
	check(not t.seal(a,"rice:1","低碗",1) and not t.link(a,"再抛","甩手",1),"不可改写已收")
	check(t.stamps([a]).size()==5,"同一颗荷叶到猫再到鲸碗，五个条件都有证据")
	for field in ["uid","prev","day","after","actor"]:
		var bad:=a.duplicate(true)
		bad.steps[1].erase(field)
		check(t.stamps([bad]).is_empty(),"残缺链拒绝 "+field)
	var fake:=a.duplicate(true)
	fake.steps[1].uid="out"
	check(t.stamps([fake]).is_empty(),"伪造的因果链不领")
	var c: Dictionary=t.start("x","one","准备",1)
	t.link(c,"a","只用叶",1,{"act":"传菜","reaction":"弹力","partner":"G02"})
	t.seal(c,"one","屋檐",1)
	var b: Dictionary=t.start("y","two","准备",1)
	t.link(b,"a","只用猫",1,{"act":"传菜","reaction":"传递","partner":"G01"})
	t.seal(b,"two","低碗",1)
	check(t.stamps([b,c]).is_empty(),"两个不同物件各自一位伙伴不能拼章")
	check(t.priority(false,true,true,false)==5 and t.priority(true,false,false,true)==5,"落空救回加变化和首次有人看同分")
	finished=true
