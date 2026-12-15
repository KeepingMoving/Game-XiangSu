extends "res://scripts/story/cinema/final_papers.gd"
## 充公 · The crossed-out nine hundred becomes six coins, then three buns.
const Stall := preload("res://scripts/story/cinema/final_market.gd")
const STREET := Vector3(8.,0.,0.)
var shop: Stall
var palm: Node3D
var coins: Array[Node3D] = []
var landlord: Actor
var ad: Node3D

func build() -> void:
	counter(false)
	receipt(5)
	var front := model("楼下",STREET)
	front.b(.0,-.033,.0,8.87,.066,4.22,"605f55",M.FLOOR_TILE)
	front.b(.0,1.67,-.891,8.76,3.37,.23,"846743",M.PAINT)
	front.b(.0,.662,-.714,8.76,1.324,.15,"426360",M.PAINT)
	front.b(.0,1.341,-.651,8.76,.064,.105,"374640",M.WOOD)
	frame_window(front,Vector3(.637,1.874,-.644),2.211,1.451,"543c33")
	for j in 8:
		front.b(-.344+.276*j,1.849,-.511,.019,1.452,.027,"374e45",M.STEEL)
	for i in 2:
		front.b(-.716+i*.119,1.56,-.494,.088,3.121,.084,"552e1f",M.STEEL)
		for k in 4:
			front.b(-.716+i*.119,.266+.72*k,-.494,.119,.062,.113,"986744",M.STEEL)
	front.b(-1.691,1.446,-.519,1.677,1.356,.122,"5e3e2c",M.WOOD)
	front.b(-1.691,1.446,-.442,1.601,1.282,.041,"2c4440",M.PAINT)
	for i in 8:
		var x := -2.306+.201*i
		var y := 1.212+.219*sin(i*2.051)
		front.b(x,y,-.402+.007*i,.323,.464,.006,"aa8d6f" if i%3 else "a56341",M.PLAID,8.*sin(i))
		for k in 4:
			front.b(x,y+.08-.036*k,-.397+.007*i,.194+.034*sin(2.243*k),.009,.003,"5d4833")
	front.label("幸 福 小 区　／　告 示", -1.691,1.95,-.391,.096,"e8c994")
	front.flush()
	ad = _ad()
	landlord = Actor.new(self,Actor.WANG,STREET+Vector3(-1.933,.0,.177),145.,.932)
	shop = Stall.new(self,STREET+Vector3(.526,0,.057),false)
	var grip := model("掀盖",Vector3(0,.109,.0),0.,shop.cover)
	grip.b(.0,.0,-.016,.112,.057,.103,"dd9f72",M.SKIN)
	for i in 4:
		grip.b(-.045+.03*i,-.02,.037,.028,.061,.041,"d9976a",M.SKIN,-2.+i*2.)
		grip.b(-.045+.03*i,-.029,.059,.018,.018,.005,"edba8b",M.SKIN)
	grip.b(-.061,-.022,-.031,.038,.057,.069,"d99a72",M.SKIN,21.)
	grip.post(Vector3(.0,.017,-.069),Vector3(-.524,.221,-.448),.122,"527268",M.PLAID)
	grip.b(-.067,.035,-.107,.114,.132,.102,"34464a",M.PLAID,-12.,53.)
	grip.flush()
	_pocket()
	spot(STREET+Vector3(-.204,2.272,1.621),STREET+Vector3(-1.612,1.141,-.194),"f3bd81",3.52,4.29,39.)
	lamp(STREET+Vector3(-2.19,1.291,.77),"789fc4",1.42,2.8)
	spot(STREET+Vector3(1.609,2.475,1.247),STREET+Vector3(.468,1.133,.132),"ffdcaa",2.69,3.871,32.)
	lamp(STREET+Vector3(.831,1.239,1.577),"92b5c9",1.33,2.923)
	light("506273",.48,"d59964")
	dust(STREET+Vector3(-.613,1.51,-.049),Vector3(3.46,1.213,.596))

func _ad() -> Node3D:
	var flyer := model("招租启事",STREET+Vector3(-1.344,1.622,-.295))
	flyer.b(0,0,0,.434,.599,.006,"d79b67",M.PLAID)
	for s in SIDES:
		flyer.b(.202*s,0,.004,.002,.573,.003,"792318")
		flyer.b(0,.283*s,.004,.41,.003,.003,"792318")
	flyer.label("招　租",.0,.194,.007,.111,"941908")
	flyer.label("月租  300 元",.0,.065,.007,.054,"6e2818")
	flyer.label("四栋  404",.0,-.044,.007,.049,"5b321e")
	for i in 8:
		flyer.b(-.164+.048*i,-.205,.006,.02,.113,.003,"74432b")
	flyer.flush()
	return flyer.root

func _pocket() -> void:
	var hand := model("零钱")
	palm = hand.root
	hand.b(.0,.0,.0,.169,.063,.159,"cd8c67",M.SKIN)
	hand.b(.003,.03,.0,.158,.018,.134,"df9e78",M.SKIN)
	hand.b(-.101,.029,.016,.054,.058,.124,"df926c",M.SKIN,0,21.)
	hand.b(-.126,.056,-.027,.039,.049,.074,"eaae86",M.SKIN,0,19.,31.)
	hand.b(-.143,.072,-.041,.011,.024,.029,"ebb892",M.SKIN)
	for i in 4:
		var x := -.059+.041*i
		var z := -.111-.021*sin(i)
		hand.b(x,.016,z,.039,.051,.112,"dda27b",M.SKIN,0,0,19.)
		hand.b(x,.051,z-.056,.038,.039,.048,"e7a880",M.SKIN,0,0,39.)
		hand.b(x,.033,z-.029,.031,.007,.006,"b87557",0,0,0,19.)
	hand.b(.0,-.007,.107,.145,.094,.053,"d9c6a4",M.PLAID)
	hand.b(.0,-.021,.164,.177,.146,.074,"21404a",M.PLAID)
	hand.b(.0,-.035,.376,.181,.158,.384,"264a4f",M.PLAID)
	hand.flush()
	for i in 6:
		var coin := model("硬币",Vector3.ZERO,0.,palm)
		coins.append(coin.root)
		var r := .031 if i<2 else .018
		coin.disk(0,0,0,r,.005,"918779" if i<2 else "967044",M.STEEL,19)
		coin.disk(0,.003,0,.881*r,.002,"c0b9a2" if i<2 else "d9a256",M.BRASS,19)
		for j in 18:
			var a := TAU*j/18.
			coin.b(.884*r*sin(a),.004,.884*r*cos(a),.002,.002,.002,"d3bd83",M.BRASS)
		write(coin,"1元" if i<2 else "1角",Vector3(0,.0046,.0),.711*r,"6d4227" if i>1 else "4c4d46")
		coin.flush()

func direct() -> void:
	strike(.9,Vector3(.009,.828,-.002),.151)
	var slap := beat(3.291,4.097)
	ad.position.z = -.016-.298*slap
	ad.position.y = 1.473+.149*slap
	ad.rotation = Vector3(.471*(1.-slap),0,.038+.092*(1.-slap))
	landlord.pose(time,.056,-.23,.0,.119*slap)
	var point := landlord.root.transform.affine_inverse()*(ad.position+Vector3(-.124,.146,.083))
	landlord.reach(false,point+Vector3(0,-.303,.0)*beat(4.21,5.41),Vector3(-1.367,.06,.13))
	var tilt := beat(5.741,6.682)
	palm.visible = time >= 5.719 and time < 9.301
	palm.position = STREET+Vector3(-.287,.914+.113*tilt,1.078)
	palm.rotation = Vector3(.427-.084*tilt,.38,.314-.37*tilt+.031*sin(time*3.03))
	for i in coins.size():
		var q := beat(6.098+.061*i,6.709+.061*i)
		var offset: Vector2 = [Vector2(-.041,-.014),Vector2(.029,-.036),Vector2(-.052,.043),Vector2(-.008,.038),Vector2(.039,.023),Vector2(.043,.061)][i]
		coins[i].position = Vector3(offset.x+.038*(1.-q),.042+.004*(1.-q),offset.y-.037*(1.-q))
		coins[i].rotation.y = .386*sin(i*4.11)+.662*(1.-q)
	shop.lift(beat(9.794,10.982))
	if time < 2.302:
		var q := glide(0.,2.302)
		shoot(Vector3(.292-.144*q,1.18-.044*q,.186+.049*q),Vector3(.049,.826,.004),23.-q,-.097)
	elif time < 5.719:
		var q := glide(2.302,5.719)
		shoot(STREET+Vector3(-.681-.241*q,1.738,.984-.289*q),STREET+Vector3(-1.492,1.657,-.286),35.-3.*q)
	elif time < 9.301:
		var q := glide(5.719,9.301)
		shoot(STREET+Vector3(-.144-.124*q,1.463+.041*q,1.469-.058*q),palm.position+Vector3(0,.046,-.018),26.-3.*q,.029)
	else:
		var q := glide(9.301,15.)
		shoot(STREET+Vector3(-.153+.784*q,1.296+.343*q,1.34-.309*q),STREET+Vector3(.617,1.157,.137),31.-4.*q,-.024,.734)
