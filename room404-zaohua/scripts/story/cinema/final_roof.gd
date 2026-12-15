extends "res://scripts/story/cinema/final_stage.gd"
## 受理 · The ruler below the tank becomes a low horizon as the sash opens.
var surveyor: Actor
var chen: Actor
var sash: Node3D
var tape: Node3D
var reel: Node3D
var divisions: Array[Node3D] = []
var hook: Node3D
var pennants: Array[Node3D] = []
var birds: Array[Node3D] = []

func build() -> void:
	light("aec8d8",.64,"ffcd7e")
	dawn(Vector2(.485,.203))
	environment.background_color = Color("bfa387")
	var roof := model("天台")
	roof.b(0,-.149,0,18.,.298,16.,"716d64",M.PAINT)
	roof.b(0,.306,-4.69,16.,.613,.339,"a5927a",M.PAINT)
	roof.b(0,.641,-4.69,16.,.072,.412,"655245",M.WOOD)
	for i in 4:
		roof.b(-3.1+i*1.94,.783,-4.713,.073,.393,.068,"564b43",M.STEEL)
	for i in 3:
		roof.b(-2.603+.171*i,.091,0,.092,.127,8.84,"604639",M.STEEL)
		roof.b(-2.603+.171*i,.726,.293,.096,1.411,.099,"86684b",M.STEEL)
		for h: float in [.231,.869,1.173]:
			roof.b(-2.603+.171*i,h,.293,.144,.065,.144,"c49968",M.BRASS)
	roof.flush()
	_tower()
	_window()
	_line()
	surveyor = Actor.new(self,Actor.SURVEYOR,Vector3(-.805,.001,.618),0.,.954)
	var wheel := model("卷尺盒")
	reel = wheel.root
	wheel.b(.0,.0,0,.162,.138,.074,"313b42",M.ENAMEL)
	wheel.b(.0,.008,.034,.146,.122,.023,"d98a2b",M.ENAMEL)
	wheel.b(.0,.008,.049,.086,.086,.013,"61381e",M.BRASS,45.)
	wheel.b(.0,.008,.061,.065,.065,.014,"f0ca73",M.BRASS,45.)
	wheel.label("5 m",0,.009,.071,.026,"67351e")
	wheel.b(.04,.081,0,.04,.021,.06,"373030",M.STEEL)
	wheel.flush()
	var ribbon := model("量带")
	tape = ribbon.root
	ribbon.b(.5,0,0,1.,.041,.003,"f4c248",M.ENAMEL)
	ribbon.flush()
	for i in 8:
		var part := model("刻度")
		divisions.append(part.root)
		for k in 10:
			part.b(.01*k,.012,.003,.001,.013 if k==0 else .006,.001,"382724")
		if i > 0:
			part.label(str(i*10),.0,-.006,.004,.018,"81251c")
		part.flush()
	var tip := model("尺钩")
	hook = tip.root
	tip.b(.0,.0,0,.011,.051,.022,"322827",M.STEEL)
	tip.flush()
	chen = Actor.new(self,Actor.CHEN,Vector3(.563,.071,-.864),-18.,.943)
	spot(Vector3(3.351,4.864,2.006),Vector3(0,1.,0),"ffe9bc",6.44,10.,44.)
	lamp(Vector3(.6,2.06,-1.792),"ffae58",2.39,2.9)
	lamp(Vector3(-1.838,2.89,1.687),"87c9df",3.35,5.)
	lamp(Vector3(-.917,3.755,-1.325),"ffab56",3.54,6.)
	mist(Vector3(1.641,2.28,-.248),Vector2(4.,4.76),"ffbe67",.194,-.73)
	dust(Vector3(0,1.668,.117),Vector3(3.56,2.34,1.34))

func _tower() -> void:
	var tank := model("公用水箱",Vector3(-1.63,0,-1.817))
	for i in 38:
		var a := TAU*i/38.
		var tint: String = ["476971","3c626d","456775","56737a","4b6669"][i%5]
		tank.b(1.208*sin(a),1.81,1.208*cos(a),.21,2.511,.087,tint,M.STEEL,0,rad_to_deg(a))
		for y: float in [.534,.668,1.753,2.852,3.06]:
			tank.b(1.246*sin(a),y,1.246*cos(a),.221,.077,.079,"554641",M.STEEL,0,rad_to_deg(a))
			tank.b(1.286*sin(a),y,1.286*cos(a),.025,.025,.021,BRASS,M.BRASS,27.,rad_to_deg(a))
		if i%4 == 0:
			tank.b(1.006*sin(a),.283,1.006*cos(a),.107,.592,.12,"413e37",M.STEEL,0,rad_to_deg(a))
	tank.disk(0,3.114,0,1.27,.065,"394746",M.STEEL,31)
	tank.disk(0,3.219,0,.62,.202,"374440",M.STEEL,24)
	tank.disk(0,3.472,0,.091,.423,"62574a",M.STEEL)
	tank.b(0,3.699,0,.286,.046,.289,"67482f",M.STEEL)
	tank.b(.231,2.223,1.219,.989,.392,.103,"debe85",M.PAINT,0,9.)
	tank.label("公用水箱",.243,2.223,1.283,.162,"853629",false,9.)
	for side: float in SIDES:
		tank.b(-.579+.207*side,1.73,1.287,.038,3.412,.041,"784b33",M.STEEL)
	for i in 11:
		tank.b(-.579,.23+i*.293,1.291,.448,.031,.04,"966648",M.STEEL)
	tank.flush()

func _window() -> void:
	var cabin := model("屋顶的家")
	cabin.b(.727,.477,-.461,2.294,1.144,.042,"605144",M.WOOD)
	cabin.b(-.54,1.244,-1.665,.211,2.429,2.521,"654838",M.WOOD)
	for i in 28:
		var x := -.324+i*.083
		var tint := "807565" if i%3 else "897e70"
		if x > 1.16 or x < .017:
			cabin.b(x,1.123,-.393,.084,2.247,.106,tint,M.STEEL)
		else:
			cabin.b(x,.536,-.393,.084,1.066,.106,tint,M.STEEL)
			cabin.b(x,2.087,-.393,.084,.351,.106,tint,M.STEEL)
		cabin.b(x,2.33,-1.311,.089,.099,2.547,"594435" if i%2 else "423831",M.STEEL,0,0,-4.)
	cabin.b(1.917,1.113,-1.728,.183,2.231,2.764,"81563f",M.WOOD)
	cabin.b(.819,1.113,-2.938,2.207,2.251,.114,"5b452e",M.PAINT)
	cabin.b(.782,1.151,-2.864,.478,1.741,.04,"714433",M.WOOD)
	for i in 6:
		cabin.b(.222,1.242+.118*i,-2.761,.449,.046,.054,"714433",M.WOOD)
	frame_window(cabin,Vector3(.583,1.493,-.331),1.147,.914,"6a422e",true)
	cabin.b(1.502,1.473,-.307,.429,.346,.055,"155e63",M.ENAMEL)
	cabin.label("504",1.502,1.497,-.271,.147,"f2d392",true)
	cabin.label("陈福来",1.502,1.365,-.271,.063,"ffde9a",true)
	for i in 4:
		cabin.b(1.684,.978-i*.19,-.206,.039,.158,.043,"85523d",M.STEEL)
	cabin.b(.753,2.227,-.22,2.672,.121,.114,"643e2b",M.WOOD)
	for j in 5:
		cabin.b(.017+j*.253,.379,-.331,.091,.753,.019,"5e5647",M.STEEL)
	cabin.flush()
	var glass := model("推窗")
	sash = glass.root
	glass.b(0,0,0,1.064,.822,.039,"3e6875",M.ENAMEL)
	for s: float in SIDES:
		glass.b(s*.514,0,.018,.056,.821,.057,"624d38",M.WOOD)
		glass.b(.0,s*.396,.019,1.076,.056,.051,"745038",M.WOOD)
	glass.b(0,0,.024,.032,.809,.031,"896849",M.WOOD)
	glass.b(0,.021,.021,1.037,.032,.043,"896849",M.WOOD)
	glass.b(-.469,-.011,.041,.021,.109,.023,BRASS,M.BRASS)
	glass.flush()

func _line() -> void:
	var wire := model("晾晒绳")
	wire.b(2.614,1.511,-1.416,.051,3.029,.053,"3c4041",M.STEEL)
	wire.b(2.614,2.796,-1.416,.909,.033,.039,"443e3c",M.STEEL)
	wire.post(Vector3(2.61,2.499,-1.4),Vector3(6.92,1.892,-2.04),.018,"383831")
	wire.flush()
	for j in 6:
		var cloth := model("床单",Vector3(2.906+j*.624,2.451-.092*j,-1.446-.093*j))
		pennants.append(cloth.root)
		var color: String = ["aa4441","e7d4a8","66857b","e2c086","d5caba","364967"][j]
		for k in 10:
			cloth.b(.053*k,-.391,.026*sin(k*1.8),.056,.792-.008*sin(k),.051,color,M.PLAID,-3.1)
		cloth.b(.057,.009,0,.031,.083,.061,"9e653d",M.WOOD)
		cloth.b(.44,.031,0,.031,.092,.054,"865836",M.WOOD)
		cloth.flush(false)
	for i in 5:
		var bird := model("麻雀")
		birds.append(bird.root)
		bird.b(0,0,0,.214,.061,.076,"383435")
		for s: float in SIDES:
			var wing := model("翅",Vector3(0,0,.029*s),0.,bird.root)
			wing.b(-.015,0,.123*s,.09,.016,.256,"413637",0,0,-s*16.)
			wing.b(-.049,0,.234*s,.041,.011,.186,"352a29",0,-s*22.,-s*17.)
			wing.flush(false)
		bird.flush(false)

func direct() -> void:
	var extend := beat(1.28,3.21)
	var face := beat(3.41,4.23)
	var react := beat(6.39,7.533)
	var lean := beat(7.142,8.154)
	var reply := voice(8.25,2.68)
	surveyor.pose(time,.301-.458*face-.104*react,-.291+.664*face+.61*react,voice(4.1,1.68))
	var right := Vector3(-.17-.23*extend,1.123+.083*extend-.208*react,.386)
	var left := Vector3(.023+.433*extend,1.116+.093*extend-.208*react,.375)
	surveyor.reach(false,right,Vector3(.033,.29,-.163))
	surveyor.reach(true,left,Vector3(.012,-.19,.216))
	reel.position = surveyor.root.transform*right+Vector3(.015,.027,.107)
	tape.position = reel.position+Vector3(.073,-.014,.027)
	tape.scale.x = left.x*.954+surveyor.root.position.x-tape.position.x
	for i in divisions.size():
		var remaining := tape.scale.x-.1*i
		divisions[i].visible = remaining > .009
		divisions[i].position = tape.position+Vector3.RIGHT*.1*i
		divisions[i].scale.x = clampf(10.*remaining,.001,1.)
	hook.position = tape.position+Vector3.RIGHT*tape.scale.x
	chen.pose(time,.125+.066*sin(time*4.)*reply,-.123+.21*reply,reply,.314*lean,.024*lean)
	chen.root.position.z = -.862+.164*lean
	for s: float in SIDES:
		chen.reach(s>0,Vector3(.295*s,1.083+.046*reply,.339+.147*lean),Vector3(.231,-s*.114,0))
	sash.position = Vector3(.583+1.119*beat(6.43,7.29),1.489,-.282)
	for i in pennants.size():
		pennants[i].rotation.x = -.26+.194*sin(2.73*time+.68*i)
	for i in birds.size():
		var b := birds[i]
		b.position = Vector3(4.17-(time-10.56)*2.594+.6*i,2.82+.278*i+.291*sin(2.1*time+i),-4.053-.426*i)
		for j in 2:
			b.get_child(j).rotation.x = (1.-2.*j)*.843*sin(14.62*time+i)
	if time < 1.18:
		var q := glide(0,1.18)
		shoot(Vector3(-.791+.409*q,1.009+.17*q,3.641),Vector3(-.564,1.681,-.163),45.-3.*q,.0,.27)
	elif time < 3.67:
		var q := glide(1.18,3.67)
		shoot(Vector3(-1.184+.694*q,1.164+.189*q,1.935),Vector3(-.921+.087*q,1.132,1.064),25.+4.*q)
	elif time < 6.36:
		var q := glide(3.67,6.36)
		shoot(Vector3(.103-.223*q,1.311+.227*q,1.928+.166*q),Vector3(-.789,1.511,.659),28.-3.*q)
	elif time < 11.33:
		var q := glide(6.36,11.33)
		shoot(Vector3(-.209+.626*q,1.212+.272*q,1.706-.571*q),Vector3(.665-.14*lean,1.523,-.242),31.-7.*q)
	else:
		var q := glide(11.33,15.)
		shoot(Vector3(-.736-1.312*q,1.121+.613*q,3.651+2.612*q),Vector3(.068,1.544,-.415),43.+2.*q,.009,.5)
