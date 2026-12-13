extends "play_case.gd"
## 在原图旁观五个完整村日，门口拥堵、工作姿态、晚安和再见。
var seen := {}
var bad := []
var post := 0
var least := 100.0
var evenings := 0
var visits := 0
var letters := []

func exercise() -> void:
	await start_life()
	var people = game.people
	var d = game.diary
	var near := Vector3(5.34,0,6.12)
	for n in people.all: seen[n] = {}
	for i in 21600:
		d.advance(0.5)
		people.step(0.50,near)
		if i%2: continue
		for n in people.all:
			var r = people.all[n]
			if r.act=="walk": visits+=1
			if r.act=="read" and n==1: post+=1
			if r.act=="repair" and r.site==11 and n==8: seen[n]["vehicle"] = true
			if r.act=="rest" and r.homeward and r.path.is_empty(): seen[n][d.state.day]=true
			if not game.paths.walkable(r.p):
				var lane = people.lodgings.exit_path(n,r.p)
				if lane.is_empty() and bad.size()<8: bad.append([n,r.p,r.site,d.time_text()])
			for m in range(1,n): least = minf(least,r.p.distance_to(people.all[m].p))
		if d.state.elapsed>2159.0:
			var count:=0
			letters.append(people.chores.data.sent)
			for r in people.all.values():
				if r.act=="rest" and r.homeward: count+=1
			if count<21: print("Late ",d.state.day," ",count)
			else: evenings+=1
	print("5 full cycles ",evenings," nights, min separation ",least,", walks ",visits,", paper ",post,", outside ",bad)
	for n in seen: check(seen[n].has(1) and seen[n].has(2) and seen[n].has(3) and seen[n].has(4) and seen[n].has(5),"每天都回屋 "+str(n)+str(seen[n]))
	check(letters==[1,2,3,4,5],"每天都送来一封晨报 "+str(letters))
	check(evenings==5 and bad.is_empty() and least>0.86 and visits>10000 and post>340,"完整昼夜不叠人，不穿屋，晨报一直有")
	check(seen[8].has("vehicle"),"吴六哥下午兼修三轮")
	check(d.state.day==6 and d.state.balance==0 and game.people.all.size()==21,"五天归档不发保底")
	game.free()
	finished=true
