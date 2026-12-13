extends SceneTree
## P1 的 stories 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false
var Gate
var Luggage

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, reason: String) -> void:
	if not valid:
		push_error(reason)
		failures += 1

func run() -> void:
	if not ResourceLoader.exists("res://wu_village/life/activities/stories/conditions.gd"):
		push_error("Missing activities/stories/conditions.gd")
		quit(1)
		return
	Gate = load("res://wu_village/life/activities/stories/conditions.gd")
	if not Gate or not Gate.can_instantiate():
		quit(1)
		return
	if not ResourceLoader.exists("res://wu_village/life/activities/stories/luggage.gd"):
		push_error("Missing activities/stories/luggage.gd")
		quit(1)
		return
	Luggage = load("res://wu_village/life/activities/stories/luggage.gd")
	if not Luggage or not Luggage.can_instantiate():
		quit(1)
		return
	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 stories failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var gate = Gate.new(240)
	check(not gate.feed(true,1.999) and gate.steps==239,"Need 240")
	check(not gate.feed(false,0.001) and gate.steps==0,"Broken continuity")
	check(not gate.feed(true,1.0) and not gate.feed(true,119.0/120) and gate.feed(true,1.0/120),"Exact 240")
	gate = Gate.new(120)
	check(not gate.feed(true,119.0/120) and gate.feed(true,1.0/120),"Exact 120")
	check(Gate.parking(Vector3.ZERO,Vector3(0.2,0,0),0.03,Vector3(2,0,0),true),"Parked near target")
	check(not Gate.parking(Vector3.ZERO,Vector3(0.2,0,0),0.03,Vector3(0.4,0,0),true),"Disk occupies nest")
	check(not Gate.parking(Vector3.ZERO,Vector3.ZERO,0.03,Vector3(2,0,0),false),"Cat away")
	check(Gate.coverage(0.2,1.0,1.0)>=0.79 and Gate.coverage(0.21,1.0,1.0)<0.80,"Edge occlusion")
	check(Gate.movie(0.80,1,true) and not Gate.movie(0.799,3,true) and not Gate.movie(1.0,0,true),"Viewer and shade")
	check(not Gate.paper(0.2001,true,0.0) and not Gate.paper(0.10,false,0.0) and Gate.paper(0.2,true,0.01),"Paper resting and dry")
	var spots := [Vector3(0,0,0),Vector3(2,0,0),Vector3(4,0,0)]
	check(Gate.linked(spots,1.1)==3,"Connected")
	spots[1].z = 1.5
	check(Gate.linked(spots,1.1)==1,"Missing segment")
	var line = Luggage.new({})
	check(not line.step(1199,true) and not line.step(1200,false),"No width or no passage")
	check(not line.hand("leaf","feather") and not line.hand("bogus","cloud"),"Owner only")
	check(line.hand("leaf","cloud") and not line.hand("leaf","cloud") and not line.done(),"First bag once")
	line.clock(179.999)
	check(not line.data.sent,"Do not send early")
	line.clock(0.001)
	check(line.data.sent and line.data.left=="cloud" and line.data.right=="shop","Transit keeps delivered")
	check(line.hand("comb","feather") and not line.done(),"Both but no soup")
	check(line.step(1200,true) and line.done(),"Exactly 1.20 and soup reached")
	var clean = Luggage.new({})
	clean.clock(180.0)
	check(not clean.done(),"Watching cannot award")
	var transfer = Luggage.new(clean.data)
	check(transfer.data.sent and transfer.data.left=="shop" and transfer.data.right=="shop","Saved delivery")
	finished = true
