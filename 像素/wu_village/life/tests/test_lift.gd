extends "play_case.gd"
var home
var m
func pack(id:String) -> void:
	var w:Dictionary=home.seats.walkers.all[id]
	w.path=PackedVector3Array()
	w.left=50.0
	w.p=game.paths.near(m.data.vehicle+Vector3(2,0,-1.1))
	game.diary.meet(id,"在村里碰见过")
	await ticks(6)
	await target("boot")
	var i:=0
	for b in game.ui.buttons:
		if b.text.contains("搭车") and b.text.contains(home.seats.title(id)):
			tap(KEY_1+i)
			break
		i+=1
	if game.ui.opened(): game.ui.dismiss()
	await ticks(97)
	check(m.boot.aboard(id) and not game.people.passing.has(id),"登车以后只有一位 "+id)

func exercise() -> void:
	var slot:="user://lift_"+str(Time.get_ticks_usec())
	await start_life(slot)
	home=game.sites.home
	m=game.sites.market
	await go(m.GARAGE+Vector3.BACK*1.58,0,0.3)
	if not game.focus.spots.has("boot"):
		check(false,"找不到能载客的车斗")
		game.free()
		finished=true
		return
	await pack("G22")
	await pack("G17")
	var g:Node3D=home.seats.guest.G22
	var other:Node3D=home.seats.guest.G17
	check(m.boot.contents.seats.size()==2 and m.boot.fits(2,0),"实际搭上两位")
	check(g.position.distance_to(other.position)>0.48,"两个落座位置")
	check(g.position.y>0.52 and g.position.y<0.73,"车斗高度")
	m.take("parcel","一篮夹子","parcel:pins",{"task":"pins"})
	await target("trike")
	check(not game.controls.driving and m.holds("parcel"),"两人满座，司机不能手拿第三件偷运")
	tap(KEY_R)
	await ticks(3)
	await target("trike")
	check(game.controls.driving,"能借车")
	key(KEY_W,true)
	await ticks(26)
	var relative:Vector3=m.bike.to_local(g.position)
	check(absf(relative.x)<0.59 and relative.z>0.1 and relative.z<1.12,"车动人动")
	key(KEY_W,false)
	await ticks(10)
	tap(KEY_E)
	await ticks(6)
	game.change_focus(false)
	game.free()
	await ticks(3)
	await start_life(slot)
	home=game.sites.home
	m=game.sites.market
	check(m.boot.aboard("G22") and m.boot.aboard("G17"),"搭车跨重进")
	for id in ["G22","G17"]:
		await go(m.data.vehicle+Vector3.BACK*1.55,0,0.32)
		await target("boot")
		tap(KEY_1)
		await ticks(12)
		var p:Vector3=home.seats.guest[id].global_position
		check(not m.boot.aboard(id) and game.people.passing.has(id) and game.paths.walkable(p) and p.distance_to(game.feet)>0.86 and p.distance_to(m.data.vehicle)>1.1,"停在路边再下车 "+id)
		check(p.distance_to(m.data.vehicle)<4.2,"不能跳回上车站 "+id)
	check(game.diary.state.total==0,"搭车不算开席")
	game.free()
	finished=true
