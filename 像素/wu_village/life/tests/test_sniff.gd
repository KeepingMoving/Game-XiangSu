extends "play_case.gd"
## 从大黄手里接过唯一空心蔗，托兜风依次去两站。途中读档、喊大黄、加入席面都不能复制。
var too_fast:=false
var off:=0
func follow(b,until: String) -> void:
	for i in 960:
		var old: Vector3=b.state.at
		b.tick(0.125)
		if old.distance_to(b.state.at)>0.8: too_fast=true
		if not game.paths.walkable(b.state.at): off+=1
		if b.state.job==until: return
	check(false,"没到目的地 "+until+" 当前 "+str(b.state.at))

func exercise() -> void:
	var slot:="user://scent_"+str(Time.get_ticks_usec())
	await start_life(slot)
	var t=game.sites.tour
	check(t.station.has("N03"),"兜风有嗅觉顺序")
	if not t.station.has("N03"):
		game.free()
		finished=true
		return
	var b=t.station.N03
	var dog=game.sites.pond.dog
	await go(dog.data.at+Vector3(-0.73,0,1.2),-0.39,0.31)
	await target("dog")
	check(game.item().get("uid")=="cane:1","接到大黄原物")
	await go(b.DESK+Vector3(-0.57,0,1.23),-0.29,0.38)
	await target("sniff0")
	await target("sniff1")
	check(b.state.order==[0,1] and b.state.job=="run" and t.busy("N03"),"按围裙、蔗叶先后出发")
	check(dog.data.owner=="pup" and game.item().is_empty(),"没有把蔗留给大黄")
	dog.restart()
	check(dog.data.owner=="pup","重复放蔗梢不能转走原物")
	await ticks(39)
	check(game.sites.pond.dock.cane.global_position.distance_to(t.actors.N03.position)<0.85,"蔗梢在兜风嘴边")
	var at: Vector3=b.state.at
	check(game.diary.save()==OK,"保存半路")
	game.free()
	await ticks(3)
	await start_life(slot)
	t=game.sites.tour
	b=t.station.N03
	dog=game.sites.pond.dog
	check(at.distance_to(b.state.at)<1.05 and dog.data.owner=="pup","续上第一段")
	follow(b,"wait")
	check(b.state.visits==[0,1] and b.state.at.distance_to(b.POSTS[1])<1.11,"先糖后泥")
	check(dog.data.owner=="pup" and not too_fast and off==0,"有路才走且不偷换")
	await go(b.state.at+Vector3.BACK*1.43,0,0.38)
	await target("sniff_take")
	check(game.item().get("uid")=="cane:1" and dog.data.owner=="hand","在最后一站亲手接回")
	tap(KEY_R)
	await ticks(3)
	check(dog.data.owner=="dock" and game.item().is_empty(),"收回塘边")
	follow(b,"home")
	await go(b.DESK+Vector3(-0.57,0,1.23),-0.29,0.38)
	await target("sniff1")
	await target("sniff0")
	follow(b,"wait")
	check(b.state.visits==[1,0] and b.state.at.distance_to(b.POSTS[0])<1.11,"反向先塘后糖")
	await go(b.state.at+Vector3.BACK*1.2)
	await target("sniff_back")
	follow(b,"home")
	check(b.state.at.distance_to(b.ORIGIN)<0.2 and game.diary.state.receipts.is_empty(),"回到蔗地")
	game.free()
	finished=true
