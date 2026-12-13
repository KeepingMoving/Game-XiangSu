extends SceneTree
## v7 第 12、22、88 页。手算临界值，防止层数、身份或重置条件回退。
const Diary = preload("../domain/diary.gd")
const Flight = preload("../activities/delivery/flight.gd")
const ROOT := "res://wu_village/life/activities/crater/"
var failures := 0

func _initialize() -> void:
	for file in ["soil.gd","relay.gd"]:
		if not ResourceLoader.exists(ROOT+file):
			check(false,"缺少地形或原件判定 "+file)
			continue
		var script = load(ROOT+file)
		var ok: bool = terrain(script) if file=="soil.gd" else courier(script)
		check(ok,"Incomplete "+file)
	print("P1 crater failures ",failures)
	quit(int(failures!=0))

func check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		failures += 1

func terrain(soil) -> bool:
	var book := Diary.new("")
	var mine = soil.new(book)
	var row := Vector2i(38,35)
	var shoal := Vector2i(-43,51)
	var loose := Vector2i(58,54)
	check(mine.zone(row)=="slope" and mine.zone(shoal)=="shoal" and mine.zone(loose)=="crater","三处样区")
	for address in [Vector2i(55,58),Vector2i(53,61),Vector2i(34,32),Vector2i(74,42),Vector2i(-48,36),Vector2i(20,23),Vector2i(-46,49)]:
		check(mine.zone(address)=="","保护路口、栈道、房基、门槛、样区之外 "+str(address))
	check(mine.depth(row)==0 and mine.depth(loose)==5 and mine.depth(shoal)==0,"初始露面")
	check(mine.dig(Vector2i(34,35),"T07").is_empty(),"不能从保护格隔空打边")
	for pair in [[1,49,"巨型红薯"],[4,50,"发光蚯蚓"],[4,85,"老坛酸菜"],[5,34,"钢块"],[5,35,"猫薄荷"],[10,60,"旧磁带"],[10,80,"零件"],[11,34,"普通旧电池"],[11,35,"迷你陶俑"],[15,65,"星砂"]]:
		check(mine.loot(pair[0],pair[1])==pair[2],"分层权重 "+str(pair))
	var batch: Dictionary = mine.dig(Vector2i(35,32),"T07")
	check(batch.count==8 and batch.deep==2 and batch.amount==1,"九宫角落裁四格，两层一份")
	check(mine.depth(Vector2i(34,31))==0,"越界层未采")
	for i in 2: mine.dig(row,"T07")
	check(book.state.bag.get("任务薯",0)==3,"前三次额外保底")
	batch = mine.dig(row,"猫爪铲")
	check(batch.deep==5 and batch.count==9 and batch.loot in ["钢块","猫薄荷","旧磁带","零件"] and batch.amount in [1,2],"只抽本次最深层")
	check(book.state.bag.get("任务薯",0)==3,"无第四份保底")
	for i in 2: mine.dig(row,"T06")
	batch = mine.dig(row,"T06")
	check(batch.amount==0 and batch.count==9,"第七次仍整地")
	mine.dig(row,"T07")
	check(mine.depth(row)==10 and mine.dig(row,"破铁锹").is_empty(),"坡底封闭")
	batch = mine.dig(Vector2i(39,33),"A06")
	check(batch.deep==3 and batch.amount==0,"钢卷三层逐格裁剪")
	batch = mine.dig(shoal,"A06")
	check(batch.amount==0 and batch.count==18,"钢卷无采集收益")
	var other := Vector2i(-45,52)
	batch = mine.dig(other,"T07")
	check(batch.amount==1 and mine.depth(other)==2 and mine.dig(other,"破铁锹").is_empty(),"浅滩独立限额，挖至二层")
	for i in 5: batch=mine.dig(loose,"T07")
	check(mine.depth(loose)==15 and batch.loot in ["普通旧电池","迷你陶俑","星砂"],"坑底十五米，普通电池不是原件")
	check(not mine.fill(row,Vector3(38.5,-10,35.5),[]),"不许埋人")
	check(not mine.fill(row,Vector3.ZERO,[Vector3(38.6,-10,35.6)]),"不许填埋乡亲")
	check(mine.fill(row,Vector3.ZERO,[]) and mine.depth(row)==9,"支撑垫高一格")
	batch = mine.dig(row,"破铁锹")
	check(batch.amount==0 and mine.depth(row)==10,"垫回不出货")
	book.state.day=2
	mine.refresh(Vector3(38.4,-10,35.3))
	check(mine.depth(row)==10 and mine.depth(shoal)==0,"人还在坡里缓恢复")
	mine.refresh(Vector3.ZERO)
	check(mine.depth(row)==0 and mine.depth(loose)==5,"离区后逐区恢复")
	batch = mine.dig(row,"破铁锹")
	check(batch.amount==1 and book.state.bag.get("任务薯",0)==3,"次日恢复掉落，不重发任务薯")
	check(mine.fill(row,Vector3.ZERO,[]) and mine.dig(row,"破铁锹").amount==0,"仍有掉落名额时回填也无奖励")
	for x in range(35,41):
		for z in range(32,36): mine.dig(Vector2i(x,z),"破铁锹")
	for i in 20:
		check(mine.fill(Vector2i(35+i/4,32+i%4),Vector3.ZERO,[]),"放置垫块 "+str(i))
	check(mine.fill(Vector2i(40,32),Vector3(35.5,0,32.5),[]),"回收最老非承重块")
	check(mine.depth(Vector2i(35,32))==0 and mine.depth(Vector2i(35,33))==1,"跳过承重块")
	var bodies := []
	for x in range(35,41):
		for z in range(32,36): bodies.append(Vector3(x+0.5,0,z+0.5))
	check(not mine.fill(Vector2i(40,33),Vector3.ZERO,bodies),"全占用拒绝")
	var pad = soil.new(Diary.new(""))
	var outside := Vector2i(36,32)
	check(pad.fill(outside,Vector3.ZERO,[]) and pad.depth(outside)==-1,"平土上可垫一格攀爬")
	check(not pad.fill(outside,Vector3(36.5,1,32.5),[]),"脚底承重不能埋人")
	if pad.depth(outside)==-1:
		check(pad.dig(outside,"破铁锹").amount==0 and pad.depth(outside)==0,"取回地上垫块不发货")
	var quota = soil.new(Diary.new(""))
	var loads := []
	for i in 20:
		var pos := Vector2i(35+i/4,32+i%4)
		quota.dig(pos,"破铁锹")
		quota.fill(pos,Vector3.ZERO,[])
		loads.append(Vector3(pos.x+0.5,0,pos.y+0.5))
	quota.dig(Vector2i(40,32),"破铁锹")
	check(not quota.fill(Vector2i(40,32),Vector3.ZERO,loads),"可放位置空闲，但二十块尽承重仍应拒绝")
	return true

func courier(relay) -> bool:
	var parcel = relay.new()
	var d: Dictionary = parcel.initial("E15:83")
	var goods := {"source":"crater","id":"E15","uid":"E15:83"}
	var fake := {"source":"crater","id":"E15","uid":"E15:99","cool":true}
	check(not parcel.pick(d,fake) and parcel.pick(d,goods) and not parcel.pick(d,goods),"只领一件原件")
	check(not parcel.receive(d,fake,3,"carry"),"冒名件拒接")
	check(not parcel.receive(d,goods,3,"carry") and d.safe==3 and d.at=="rack","热件留架")
	parcel.cool(d)
	check(parcel.pick(d,goods) and parcel.receive(d,goods,3,"carry"),"补湿巾才可投筐")
	check(not parcel.receive(d,goods,3,"carry"),"同一交接不能提交两次")
	d=parcel.initial("E15:83")
	parcel.cool(d)
	check(parcel.pick(d,goods),"先引水有效")
	check(not parcel.receive(d,goods,1,"vine") and d.safe==1,"藤梯一层不发奖")
	check(parcel.pick(d,goods),"网兜换手")
	parcel.recall(d)
	check(d.safe==1 and d.at=="net" and d.uid=="E15:83","失手不掉层不重发")
	check(parcel.pick(d,goods) and not parcel.receive(d,goods,2,"leaf"),"中层即使是冷件也拒绝")
	check(d.safe==2 and d.high==2 and not d.done,"留住已过高度")
	check(parcel.pick(d,goods) and parcel.receive(d,goods,3,"lift") and d.done,"三路混用后到顶")
	check(d.route==["vine","leaf","lift"],"三段事实")
	var flight := Flight.new()
	var p: Vector3 = relay.ball(0,10.0,0.83)
	check(absf(p.y-(-15+1.0+5.5112))<0.001 and absf(p.x-56.712)<0.001,"13.28 起跳，保留 64%，初速上限")
	check(relay.ball(0,35.0,0.83).is_equal_approx(p),"横速截断")
	check(flight.cross(Vector3(0,2,0),Vector3(0,0,0),Vector3(0.87,1,0),Vector3(0.87,1,0),0.87)>=0,"兜口边缘")
	check(flight.cross(Vector3(0,2,0),Vector3(0,0,0),Vector3(0.871,1,0),Vector3(0.871,1,0),0.87)<0,"兜口外拒接")
	check(flight.cross(Vector3.ZERO,Vector3(0,2,0),Vector3.UP,Vector3.UP,0.87)<0,"上穿不算落入")
	return true
