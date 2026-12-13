extends SceneTree
## P1 的 population 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false
var Diary
var Roster
var Paths
var Population

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, reason: String) -> void:
	if not valid:
		push_error(reason)
		failures += 1

func run() -> void:
	if not ResourceLoader.exists("res://wu_village/life/domain/diary.gd"):
		push_error("Missing domain/diary.gd")
		quit(1)
		return
	Diary = load("res://wu_village/life/domain/diary.gd")
	if not Diary or not Diary.can_instantiate():
		quit(1)
		return
	if not ResourceLoader.exists("res://wu_village/life/residents/roster.gd"):
		push_error("Missing residents/roster.gd")
		quit(1)
		return
	Roster = load("res://wu_village/life/residents/roster.gd")
	if not Roster or not Roster.can_instantiate():
		quit(1)
		return
	if not ResourceLoader.exists("res://wu_village/life/residents/paths.gd"):
		push_error("Missing residents/paths.gd")
		quit(1)
		return
	Paths = load("res://wu_village/life/residents/paths.gd")
	if not Paths or not Paths.can_instantiate():
		quit(1)
		return
	if not ResourceLoader.exists("res://wu_village/life/residents/population.gd"):
		push_error("Missing residents/population.gd")
		quit(1)
		return
	Population = load("res://wu_village/life/residents/population.gd")
	if not Population or not Population.can_instantiate():
		quit(1)
		return
	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 population failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var village = load("res://wu_village/world/street.tscn").instantiate()
	root.add_child(village)
	var slot_dir := "user://pop_v7_"+str(Time.get_ticks_usec())
	var diary = Diary.new(slot_dir)
	check(diary.load_slot(0)==OK,"Create population archive")
	var detail = load("res://wu_village/life/scenery/set/details.gd").new()
	village.add_child(detail)
	detail.setup(village)
	var paths = Paths.new(village)
	check(not paths.walkable(Vector3(38,0,35)) and not paths.walkable(Vector3(-43,0,51)),"Excavations are off the village path")
	check(paths.walkable(Vector3(34,0,32)),"Slope station remains open")
	var crowd = Population.new()
	crowd.setup(diary,paths)
	check(paths.address.size()==56 and not paths.walkable(Vector3(30,0,15)),"All 56 houses block")
	check(not paths.walkable(Vector3(55,0,58)),"Crater excluded")
	check(not paths.route(Vector3(6,0,4), Vector3(40,0,68)).is_empty(),"Cross-village path")
	var cached: PackedVector3Array = paths.route(Vector3(6,0,4),Vector3(7.25,0,6))
	cached.append(Vector3(7.25,0,6))
	check(paths.route(Vector3(6,0,4),Vector3(7.4,0,6))[-1]==Vector3(7,0,6),"No shared cached exact endpoint")
	var waiting = Population.new()
	waiting.setup(Diary.new(""),paths)
	var soup := Vector3(18.0,0,-10.0)
	check(waiting.assign(4,"turn",soup,"端汤","serve"),"Reserve exact destination")
	for k in 160: waiting.step(0.25,soup)
	check(waiting.all[4].p.distance_to(soup)>=0.9 and not waiting.arrived(4,"turn"),"Do not overlap occupied spot")
	for k in 80: waiting.step(0.25,Vector3.ZERO)
	check(waiting.arrived(4,"turn"),"Resume after spot clears")
	var names := "吴有福 吴建国 吴桂兰 吴秀梅 吴春秤 吴慢慢 吴小满 吴传声 吴大川 吴双喜 吴兰舟 吴藕花 吴石头 吴青枝 吴向上 吴小灯 吴望月 吴有余 吴晴 吴响 吴长顺".split(" ")
	var seen := {}
	var jobs := {}
	var meetings := 0
	var close_pairs := 0
	var worst := 99.0
	check(crowd.all.size()==21,"21 identities")
	for n in range(1,22):
		var r = crowd.all[n]
		check(crowd.title(n)==names[n-1] and Roster.TALK[n].size()==12,"Identity and three replies %d"%n)
		check(paths.walkable(r.p) and r.p.distance_to(crowd.all[1].p)>2.9 if n!=1 else r.p==Vector3(6,0,4),"Distinct start %d"%n)
		for m in range(1,n): check(r.p.distance_to(crowd.all[m].p)>2.8,"Separated %d %d"%[n,m])
		seen[n] = {}
		jobs[n] = {}
	var traveller := Vector3(5.65,0,6.12)
	var resume: Vector3
	var visits := 0
	var stuck := {}
	for step in 21600:
		diary.advance(0.5)
		crowd.step(0.5,traveller)
		if step==34:
			resume = crowd.all[8].p
			crowd.react(8,"替你带信",4.0)
		if step==39: check(resume.distance_to(crowd.all[8].p)<0.02,"Interrupted in place")
		if step==91: check(resume.distance_to(crowd.all[8].p)>0.3,"Resumes")
		if step==15: check(crowd.all[1].act=="read","Opening not interrupted")
		if step in [320,605]:
			check(diary.save()==OK,"Serialize route")
			diary = Diary.new(slot_dir)
			check(diary.load_slot(0)==OK,"New process")
			var restored = Population.new()
			restored.setup(diary,paths)
			for n in crowd.all:
				check(restored.all[n].p==crowd.all[n].p,"Same position after restore")
				for field in ["index","path","job","owner","task","pause","goal"]:
					check(restored.all[n][field]==crowd.all[n][field],"Restore %d %s"%[n,field])
			crowd = restored
		if step==600: check(crowd.assign(4,"soup",Vector3(18,0,-10),"端汤","serve"),"Reserve aunt")
		if step==760:
			check(crowd.arrived(4,"soup"),"Aunt travelled")
			crowd.release(4,"soup")
		if step%2: continue
		for n in crowd.all:
			var r = crowd.all[n]
			if not paths.walkable(r.p):
				check(false,"Left route %s %s"%[n,r.p])
				return
			if r.path.is_empty(): stuck.erase(n)
			elif not stuck.has(n) or r.p.distance_to(stuck[n][0])>3: stuck[n]=[r.p,step]
			elif step-stuck[n][1]==240: check(false,"Stuck 120s %d %s -> %s"%[n,r.p,r.goal])
			if r.act=="talk": meetings += 1
			if r.act!="walk":
				jobs[n][r.act]=true
				seen[n][Vector2i(roundi(r.p.x),roundi(r.p.z))]=true
			if n==1 and r.act=="read": visits += 1
			for m in range(1,n):
				var sep: float = r.p.distance_to(crowd.all[m].p)
				if sep<0.74: close_pairs+=1
				worst = minf(worst,sep)
	print("five days: worst ",worst," overlap ",close_pairs," conversations ",meetings," read ",visits)
	check(meetings>200 and visits>=300 and close_pairs==0,"Social but separated")
	for n in seen:
		check(seen[n].size()>=6 and jobs[n].size()>=3,"Varied jobs %d: %d, %s"%[n,seen[n].size(),jobs[n]])
	check(diary.state.day==6 and diary.state.balance==0,"No bystander rewards")
	village.free()
	finished = true
