extends "res://scripts/story/cinema/final_papers.gd"
## 续租 · 复写联翻开，视点落地，门外的人第一次听见鞋里的声音。
const PORCH := Vector3(8.,0.,0.)
var sixth: Node3D
var newcomer: Actor
var door: Node3D
var glimmer: SpotLight3D
var breeze: Node3D
var curtain: Node3D

func build() -> void:
	counter(false)
	receipt(6)
	var hall := model("玄关",PORCH)
	hall.b(0,-.069,0,8.,.138,6.,"66716f",M.FLOOR_TILE)
	hall.b(0,1.6,-2.54,7.,3.2,.117,"2a3339",M.PAINT)
	for s: float in SIDES:
		hall.b(-.513+2.048*s,1.6,-.926,2.962,3.2,.17,"a29074",M.PAINT)
		hall.b(-.513+2.048*s,.612,-.826,2.959,1.224,.054,"4c6659",M.PAINT)
		hall.b(-.513+2.048*s,1.223,-.795,2.974,.044,.062,"322c25",M.WOOD)
		hall.b(-.513+2.048*s,.074,-.793,2.968,.148,.086,"3a332e",M.WOOD)
		hall.b(-.513+.576*s,1.156,-.838,.108,2.311,.192,"39261f",M.WOOD)
		hall.b(-.513+.62*s,1.156,-.725,.049,2.311,.073,"654732",M.WOOD)
	hall.b(-.513,2.79,-.948,1.268,1.026,.183,"75553e",M.PAINT)
	hall.b(-.513,2.296,-.921,1.324,.098,.224,"473124",M.WOOD)
	hall.b(-.513,.016,-.846,1.16,.029,.186,"ad8147",M.BRASS)
	frame_window(hall,Vector3(-.41,1.422,-2.42),1.68,1.84,"3b4240",true)
	hall.b(-.41,1.422,-2.484,1.71,1.903,.043,"7baabd",M.NEON)
	for i in 7:
		hall.b(-1.067+i*.226,1.417,-2.316,.023,1.854,.031,"39474a",M.STEEL)
	for i in 3:
		hall.b(.603+.031*i,1.617,-.745+.007*i,.429,.52,.012,PAPER,M.PLAID,4.*i)
	hall.label("四栋　招租",.648,1.727,-.708,.066,"7f3422")
	hall.label("月租三百",.648,1.634,-.707,.049,"413129")
	for i in 5:
		hall.b(.641,1.568-.021*i,-.708,.231+.052*sin(i),.006,.003,"80785d")
	hall.flush()
	var panel := model("开门",PORCH+Vector3(-1.051,0,-.851))
	door = panel.root
	panel.b(.549,1.106,0,1.085,2.198,.089,"4f352a",M.WOOD)
	for i in 7:
		panel.b(.098+i*.154,1.173,.054,.14,2.01,.054,"704732",M.WOOD)
	for y: float in [.211,1.34,2.011]:
		panel.b(.536,y,.093,1.09,.113,.062,"392922",M.WOOD)
	panel.b(.939,1.197,.106,.121,.189,.041,BRASS,M.BRASS)
	panel.b(.939,1.206,.148,.07,.072,.076,"bf7748",M.BRASS)
	panel.b(.519,1.731,.111,.484,.26,.067,"4b674b",M.ENAMEL)
	panel.label("404",.519,1.737,.149,.166,"ffc47d")
	panel.flush()
	var rug := model("地垫",PORCH+Vector3(-.613,0,-.499))
	rug.b(.0,.014,.0,.814,.027,.442,"6f3929",M.PLAID)
	rug.b(.0,.028,.0,.781,.007,.416,"956041",M.PLAID)
	write(rug,"出入平安",Vector3(0,.033,0),.084,"dca568")
	rug.flush()
	for i in 6:
		var shoe := model("旧鞋",PORCH+Vector3(-.056+i*.322,.0,.104-.026*i), 4.*sin(i*.44) if i > 0 else 180.)
		if i == 0:
			sixth = shoe.root
		_pair(shoe,i)
	newcomer = Actor.new(self,Actor.NEWCOMER,PORCH+Vector3(-.527,0,-1.391),22.,.938)
	light("466177",.41,"7fbbd2")
	glimmer = spot(PORCH+Vector3(-.802,1.822,-1.747),PORCH+Vector3(.281,0,.129),"c7ecff",4.85,5.2,38.)
	lamp(PORCH+Vector3(-.501,1.95,-1.762),"6092c4",1.81,3.1)
	spot(PORCH+Vector3(1.347,1.613,.855),PORCH+Vector3(.367,.227,.073),"ffb45c",2.53,3.36,37.)
	lamp(PORCH+Vector3(-.941,.379,.697),"b66a3d",.89,2.51)
	breeze = mist(PORCH+Vector3(-.398,.997,-.446),Vector2(1.99,2.48),"a2ecff",.17,.50)
	var veil := model("帘",PORCH+Vector3(1.272,1.812,-.697))
	curtain = veil.root
	for i in 18:
		veil.b(.041*i,-.77+.027*sin(i),.049*sin(2.21*i),.047,1.557,.061,"673125" if i%3 else "903e31",M.PLAID)
	veil.flush()
	dust(PORCH+Vector3(.02,.711,-.37),Vector3(1.08,1.41,1.22))

func _pair(shoe: M, index: int) -> void:
	var paint: String = ["204844","80321e","264054","90613d","63714a","884950"][index]
	for side: float in SIDES:
		var x := side*.071
		var z := side*.014
		shoe.b(x,.016,z,.126,.032,.279,"382821",M.PLAID)
		shoe.b(x,.036,z,.128,.017,.281,"cead87")
		shoe.b(x,.052,z+.022,.129,.022,.248,"72584a",M.PLAID)
		shoe.b(x,.061,z+.141,.106,.047,.033,"8f6954",M.PLAID)
		shoe.b(x,.087,z+.072,.129,.067,.124,paint,M.PLAID)
		shoe.b(x,.106,z+.047,.122,.067,.079,paint,M.PLAID)
		shoe.b(x,.081,z-.126,.129,.055,.023,paint,M.PLAID)
		shoe.b(x,.057,z-.052,.087,.015,.108,"2c2123",M.PLAID)
		for j: float in SIDES:
			shoe.b(x+j*.053,.086,z-.056,.019,.048,.136,paint,M.PLAID)
		for k in 3:
			shoe.b(x,.14,z+.022*k,.078,.006,.007,"dfbd8e")
		if index == 0:
			shoe.disk(x,.147,z+.051,.016,.007,"f4deb8",0,9)
			shoe.b(x,.151,z+.051,.017,.004,.003,"935c35")
		shoe.pool(Vector3(x,.002,z),Vector2(.252,.458),"0a0b0d",.93)
	shoe.flush()

func direct() -> void:
	pen.visible = false
	crossed.visible = false
	var turn := beat(2.31,3.18)
	slip.rotation.x = -2.29*turn
	carbon.position.x = -.417*beat(2.52,3.56)
	var settle := beat(5.63,6.31)
	sixth.rotation.y = PI - .443*(1.-settle)
	sixth.position.y = .036*sin(PI*settle)
	sixth.position.x = PORCH.x-.056-.123*(1.-settle)
	var open := beat(7.38,8.79)
	door.rotation.y = -1.654*open
	glimmer.visible = time > 7.56
	breeze.visible = time > 7.81
	curtain.rotation.x = -.019+.16*open*sin((time-7.661)*1.62)
	var enter := beat(8.31,9.612)
	var lean := beat(9.59,11.58)
	newcomer.root.position.z = PORCH.z-1.391+.871*enter
	newcomer.pose(time,.24-.17*lean,.146-.36*lean,0,.063+.642*lean,.348*lean)
	if enter > 0. and enter < 1.:
		for j in 2:
			var shift := smoothstep(.28*j,.72+.28*j,enter)
			newcomer.step(j==1,Vector3(.106*(2.*j-1.),.111*sin(shift*PI),.811*(shift-enter)))
	newcomer.reach(true,Vector3(.217,.744-.303*lean,.197+.386*lean),Vector3(.42,.1,.077))
	newcomer.reach(false,Vector3(-.236,.776-.232*lean,.074+.314*lean),Vector3(1.13,.08,.03))
	if time < 2.29:
		var q := glide(0,2.29)
		shoot(Vector3(.268-.151*q,1.16,.269),Vector3(.053,.821,.058),23.-2.*q,.062)
	elif time < 4.99:
		var q := glide(2.29,4.99)
		shoot(Vector3(-.236+.173*q,1.312-.115*q,.239),Vector3(.071,.824,.088),28.-5.*q,-.038)
	elif time < 7.45:
		var q := glide(4.99,7.45)
		shoot(PORCH+Vector3(1.503-2.001*q,.301-.119*q,1.371-.76*q),PORCH+Vector3(.86-.918*q,.107,.075),34.-8.*q)
	else:
		var q := glide(7.45,14.)
		var lift := beat(8.31,10.4)
		shoot(PORCH+Vector3(.319-.278*q,.103+.162*q,1.075+.11*q),PORCH+Vector3(-.031-.369*open,.141+.844*lift-.314*lean,-.11),42.+11.*lift-12.*lean)
