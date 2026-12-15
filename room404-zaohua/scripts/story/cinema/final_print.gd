extends "res://scripts/story/cinema/final_stage.gd"
## 街口 · The sign tilts back into line, and Lu calls across the pavement.
const Market := preload("res://scripts/story/cinema/final_market.gd")
var workshop: Node3D
var notice: Node3D
var lu: Actor
var aunt: Actor
var pot: Market
var flags: Array[Node3D] = []
var wheel: Node3D

func build() -> void:
	light("758895",.651,"ffca7e")
	var street := model("两个月后")
	street.b(0,-.102,0,18.,.207,9.,"837865",M.FLOOR_TILE)
	street.b(0,-.124,3.19,20.,.165,2.833,"383c3e",M.PAINT)
	street.b(.0,.003,1.859,13.5,.092,.189,"988973",M.PAINT)
	street.b(0,2.043,-1.371,15.,4.81,.231,"b59875",M.PAINT)
	for i in 6:
		var x := -5.474+2.177*i
		street.b(x,2.403,-1.178,.154,4.811,.183,"926341",M.WOOD)
		frame_window(street,Vector3(x+1.115,3.674,-1.136),1.62,1.634,"4e553c")
		street.b(x+1.071,2.873,-.774,1.983,.197,.881,"785744",M.WOOD)
		for j in 8:
			street.b(x+.206+.247*j,3.095,-.414,.027,.498,.03,"57483a",M.STEEL)
		street.b(x+1.097,3.327,-.395,1.983,.052,.061,"664034",M.STEEL)
	street.b(-1.104,1.133,-1.177,2.984,2.311,.189,"354744",M.WOOD)
	street.b(-1.043,1.139,-1.069,2.719,2.151,.034,"1b3138",M.ENAMEL)
	for j in 3:
		var x := -2.556+j*1.392
		street.b(x,1.073,-.98,.103,2.173,.092,"81462f",M.WOOD)
		street.b(x,.378,-.881,.158,.712,.26,"a9794e",M.WOOD)
	for i in 10:
		var y := 1.353+.066*i
		street.b(-1.866,y,-1.033,1.248,.044,.083,"ac7343",M.WOOD)
		street.b(-1.894,y,-.981,1.047-.037*sin(i),.028,.069,["bf8d72","d9a859","83a099"][i%3],M.PLAID)
	street.b(-1.882,.523,-.64,.98,.736,.687,"48474a",M.STEEL)
	street.b(-1.894,.81,-.611,1.126,.222,.782,"bcb39a",M.ENAMEL)
	street.b(-1.984,.931,-.609,.895,.137,.586,"373d3c",M.ENAMEL)
	street.b(-1.836,1.058,-.679,.903,.073,.557,"c4b694",M.STEEL,0,0,-9.)
	street.b(-1.761,.856,-.214,.541,.056,.037,"374542",M.STEEL)
	for i in 5:
		street.b(-1.907,.507-.027*i,-.284,.671,.012,.014,"1c2324")
	for i in 3:
		street.b(-1.973,.849-.022*i,-.174,.521,.018,.125,"efdbb4",M.PLAID,0,0,3.)
	for side in SIDES:
		street.b(-1.083+1.285*side,2.43,-.533,.044,.865,.052,"443023",M.STEEL)
		street.b(-1.083+1.285*side,2.814,-.796,.043,.064,.827,"52332b",M.STEEL)
		street.b(-1.083+1.285*side,1.269,-.293,.218,1.762,.041,"ac2e26",M.PLAID)
	street.label("白\n纸\n黑\n字",.194,1.185,-.251,.171,"f2b354")
	street.label("一\n字\n不\n差",-2.37,1.201,-.244,.171,"f2b354")
	for i in 5:
		var x := .589+.598*i
		street.b(x,1.378,-1.073,.596,2.539,.111,"345c59",M.ENAMEL)
		for k in 6:
			street.b(x-.251+.099*k,1.423,-1.003,.012,2.483,.022,"70927f",M.STEEL)
	street.b(1.392,2.467,-1.036,1.996,.358,.17,"7f2b22",M.PAINT)
	street.label("现 包 水 饺",1.397,2.481,-.923,.222,"efbb73")
	street.flush()
	_lettering()
	_flags()
	lu = Actor.new(self,Actor.LU,Vector3(-.788,.029,.047),18.,.944)
	aunt = Actor.new(self,Actor.WANG,Vector3(1.46,0,-.171),-38.,.948)
	var apron := model("白围裙",Vector3(.0,.181,.149),0.,aunt.hip)
	apron.b(0,0,0,.382,.489,.016,"e6d6b9",M.PLAID)
	apron.b(.0,.063,.011,.392,.032,.011,"6b4932",M.PLAID)
	apron.label("王姨",0,.142,.019,.068,"794334")
	apron.flush()
	pot = Market.new(self,Vector3(1.337,0,.491),true)
	spot(Vector3(-2.731,3.651,1.557),Vector3(-.693,1.371,-.121),"ffdb98",6.21,7.181,40.)
	lamp(Vector3(-1.443,1.622,-.856),"ff984a",2.451,2.877)
	lamp(Vector3(.264,2.139,1.478),"ffdaae",2.238,3.237)
	lamp(Vector3(1.926,1.741,.317),"e68e43",.87,2.432)
	mist(Vector3(-1.356,1.651,-.198),Vector2(3.173,3.191),"ffbc65",.196,.64)
	dust(Vector3(-.444,1.421,.051),Vector3(3.021,1.679,.932))

func _lettering() -> void:
	var sign := model("陆师傅快印",Vector3(-1.082,2.209,-.135))
	workshop = sign.root
	sign.b(0,0,0,2.81,.636,.141,"502f23",M.WOOD)
	sign.b(0,0,.079,2.749,.57,.034,"caa268",M.BRASS)
	sign.b(0,0,.104,2.714,.542,.044,"2f5551",M.ENAMEL)
	for i in 9:
		sign.b(0,-.223+.057*i,.126,2.633,.002,.003,"41625a")
	for s in SIDES:
		sign.b(1.254*s,.0,.137,.074,.074,.021, "e0b664",M.BRASS,45.)
	var relief := sign.label("陆师傅快印",0,-.024,.134,.432,"123533")
	relief.font = Song
	relief = sign.label("陆师傅快印",0,.0,.163,.432,"ffd593",true)
	relief.font = Song
	sign.flush()
	var small := model("收徒",Vector3(-.756,-.31,.137),0.,workshop)
	notice = small.root
	for side in SIDES:
		small.b(.265*side,-.112,0,.012,.244,.016,"ae824d",M.BRASS)
	small.b(0,-.313,0,.886,.281,.051,"573b27",M.WOOD)
	small.b(0,-.314,.032,.838,.232,.031,"efc17b",M.PAINT)
	small.label("招学徒一名",0,-.312,.058,.141,"732819")
	small.flush()

func _flags() -> void:
	var wire := model("巷口")
	wire.post(Vector3(-4,.0,.116),Vector3(-4,4.64,.116),.156,"4b372d",M.WOOD)
	for j in 3:
		wire.post(Vector3(-3.997,3.317+j*.256,.112),Vector3(5.415,3.048+.212*j,.682),.018,"392e27")
	wire.flush()
	for i in 8:
		var m := model("三角旗",Vector3(-3.799+1.041*i,3.31-.032*i,.12+.066*i))
		flags.append(m.root)
		for j in 10:
			m.b(0,-.041*j,0,.428-.04*j,.044,.016,["b74629","f6c977","47847e"][i%3],M.PLAID)
		m.flush(false)
	var bike := model("自行车",Vector3(-2.886,.323,.178),-16.)
	wheel = bike.root
	for s: float in SIDES:
		for k in 36:
			var a := TAU*k/36.
			bike.b(.524*s+.323*cos(a),.323*sin(a),0,.06,.041,.044,"28252a",0,90.+10.*k)
			if k%3 == 0:
				bike.post(Vector3(.524*s,.0,.0),Vector3(.524*s+.302*cos(a),.302*sin(a),.0),.006,"b6a892",M.STEEL)
		bike.post(Vector3(.524*s,0,0),Vector3(.239*s,.507,0),.034,"285368",M.STEEL)
		bike.post(Vector3(.239*s,.507,0),Vector3.ZERO,.033,"285368",M.STEEL)
	bike.b(.0,.489,.0,.471,.036,.048,"35687c",M.STEEL)
	bike.b(.272,.571,.0,.241,.059,.131,"5c3627",M.WOOD)
	bike.flush(false)

func direct() -> void:
	var right := beat(.253,1.211)
	var look := beat(4.591,5.687)
	var shout := voice(5.85,1.225)
	workshop.rotation.z = -.103*(1.-right)+.023*sin(12.*(time-1.204))*right*(1.-beat(1.236,2.177))
	notice.rotation.z = .181*sin(time*6.784)*(1.-beat(2.39,4.279))-.025
	for i in flags.size():
		flags[i].rotation.x = .398*sin(3.349*time+.913*i)
	lu.root.rotation.y = .411+.517*look
	lu.pose(time,-.246+.312*beat(1.625,3.199),.057+.241*look,shout,.055*shout)
	var up := 1.-beat(1.282,2.333)
	var hail := beat(4.96,5.8)-beat(6.889,7.593)
	lu.reach(true,Vector3(.372,1.034+.916*up+.551*hail,.087+.153*hail),Vector3(.72-2.13*up-2.217*hail,.031,.083))
	lu.reach(false,Vector3(-.282,1.122+.836*up,.129),Vector3(.304-1.582*up,.119,.122))
	aunt.pose(time,.296-.321*look,-.263*look,.27*beat(7.04,7.429),.131-.071*look)
	aunt.reach(false,Vector3(-.224,1.124+.38*beat(6.935,7.61),.277),Vector3(-.23-1.121*look,0,0))
	pot.lift(1.)
	if time < 1.963:
		var q := glide(0.,1.963)
		shoot(Vector3(-2.058+.982*q,1.633+.16*q,2.631+.133*q),Vector3(-1.126,2.091,-.073),35.-q)
	elif time < 3.736:
		var q := glide(1.963,3.736)
		shoot(Vector3(-2.216+.663*q,1.372+.302*q,1.144+.331*q),Vector3(-1.841,1.636,.049),26.-q)
	elif time < 4.923:
		var q := glide(3.736,4.923)
		shoot(Vector3(.696+.479*q,1.692,1.676),Vector3(1.303,1.149,.583),34.-q)
	elif time < 7.178:
		var q := glide(4.923,7.178)
		shoot(Vector3(.31-.406*q,1.427+.082*q,1.023+.132*q),Vector3(-.698,1.454,.148),30.-2.*q)
	else:
		var q := glide(7.178,10.)
		shoot(Vector3(-.638+.859*q,1.433+.326*q,3.469+1.561*q),Vector3(-.127,1.486,.124),44.-q,.0,.419)
