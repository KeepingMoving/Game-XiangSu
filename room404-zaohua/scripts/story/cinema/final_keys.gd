extends "res://scripts/story/cinema/final_papers.gd"
## 接任 · 同一行蓝纸，同一个动作，换成了零四的左手。
var hero: Actor
var keys: Array[Node3D] = []
var ring: Node3D
var flyer: Node3D
var finger: Node3D

func build() -> void:
	counter(false)
	receipt(4)
	hero = Actor.new(self,Actor.HERO,Vector3(.014,.0,-.713),-6.)
	var loop := model("钥匙圈",Vector3(-.01,-.019,.091),0.,hero.hand(false))
	ring = loop.root
	for i in 28:
		var a := TAU*i/28.
		loop.b(.039*sin(a),-.038+.039*cos(a),0,.011,.005,.006,BRASS,M.BRASS,-rad_to_deg(a))
	loop.flush()
	for i in 7:
		var key := model("钥匙",Vector3(.018*sin(i),-.071,-.023+.0075*i),0.,ring)
		keys.append(key.root)
		var tint := "efbd66" if i%2 else "afb5b5"
		var h := .051+.007*sin(i*3.)
		key.b(0,-.016,0,.026,.024,.005,tint,M.BRASS,45.)
		key.b(0,-.011,.003,.009,.009,.002,"463d33",M.STEEL,45.)
		key.b(0,-.027-h*.5,0,.011,h,.005,tint,M.BRASS)
		key.b(-.002,-.027-h*.5,.003,.002,h,.002,"785435",M.STEEL)
		for k in 4:
			key.b(.005,-.026-h+.006*k,0,.011+.004*sin(i*k),.005,.005,tint,M.BRASS)
		key.flush()
	var tag := model("楼号牌",Vector3(.03,-.112,.038),-14.,ring)
	tag.b(.0,.0,.0,.076,.103,.009,"ab372a",M.ENAMEL,-8.)
	tag.b(.0,.0,.005,.066,.092,.004,"dc9348",M.BRASS,-8.)
	tag.b(.0,.0,.008,.06,.088,.003,"953224",M.ENAMEL,-8.)
	tag.label("404",0,-.006,.013,.031,"ffd38b",true).rotation.z = -.139
	tag.b(.002,.041,.01,.013,.013,.005,BRASS,M.BRASS,45.)
	tag.flush()
	var offer := model("招租")
	flyer = offer.root
	offer.b(0,0,.0,.249,.306,.003,"edcd89")
	for s in SIDES:
		offer.b(s*.111,0,.002,.002,.28,.001,"9c3423")
		offer.b(0,s*.139,.002,.222,.002,.001,"9c3423")
	offer.label("招　租",0,.091,.004,.049,"a82f25")
	offer.label("月租 300 元",0,.026,.004,.036,"6b3029")
	offer.label("四栋  404",0,-.039,.004,.025,"704431")
	for i in 8:
		offer.b(.027*(i-3.5),-.104,.002,.013,.042,.002,"966044")
	offer.flush()
	var point := model("手指")
	finger = point.root
	point.b(0,0,.012,.026,.025,.102,"dfa884",M.SKIN)
	point.b(0,.009,-.03,.016,.009,.017,"f2c4a4")
	point.b(.007,-.016,.093,.094,.062,.093,"cb865f",M.SKIN)
	point.b(.015,-.005,.206,.126,.127,.2,"ad723d",M.PLAID)
	point.flush()

func direct() -> void:
	pen.visible = false
	crossed.visible = false
	var drop := beat(.61,1.11)
	var take := beat(1.9,2.26)
	var hand_down := beat(2.46,3.36)
	var steal := beat(6.54,7.57)
	var glance := beat(7.46,8.73)
	# Bring the shoulder over the desk. The fingertips still track the
	# front edge of the copy while both arm segments stay within reach.
	var pull := beat(5.35,6.33)-beat(7.61,8.28)
	hero.pose(time,.193-.346*pull-.201*glance,-.243+.49*pull+.36*glance,voice(8.1,2.53),.063+.77*pull)
	hero.reach(false,Vector3(-.124,1.331-.106*drop+.043*take-.251*hand_down,.435-.267*hand_down), Vector3(.08+.213*hand_down,.11,.16))
	ring.visible = time < 3.1
	ring.rotation = Vector3(.12*sin(7.*time),.159*sin(4.3*time),-.15+.058*sin(time*4.3))
	for i in keys.size():
		var sway := sin((9.+i*.72)*time+i)*(.057+.47*(drop-beat(1.15,2.07))+.21*(take-hand_down))
		keys[i].rotation = Vector3(.063*i-.19,.163*i,-.71+.25*i+sway)
	var arm := Vector3(.263,.877,.201).lerp(Vector3(.269,.87,.784+.036*steal),pull)
	hero.reach(true,arm,Vector3(.17,-.517,-.09))
	carbon.position.z = .054+.036*steal
	flyer.visible = time >= 3.1 and time < 5.91
	finger.visible = flyer.visible
	flyer.position = Vector3(-.188,1.111+.085*beat(3.05,3.91),.101)
	flyer.rotation = Vector3(-.18,.16,.094+.022*sin(time*4.41))
	finger.position = flyer.position + Vector3(.158-.077*beat(3.82,4.54),-.026,.032+.094*(1.-beat(3.84,4.52)))
	finger.rotation = Vector3(.64,.99,-.04)
	if time < 3.1:
		var q := glide(.0,3.1)
		var mark := to_local(ring.global_position)+Vector3(.01,-.096,.02)
		shoot(Vector3(-.469+.47*q,1.234,.506-.157*q),mark,24.-2.*q,.049)
	elif time < 5.91:
		var q := glide(3.1,5.91)
		shoot(Vector3(.147-.256*q,1.36,.914-.149*q),Vector3(-.166,1.246,.067),31.-3.*q)
	elif time < 7.96:
		var q := glide(5.91,7.96)
		shoot(Vector3(.241-.158*q,1.224,.429),Vector3(.101,.82,.112),32.-q,-.062)
	else:
		var q := glide(7.96,14.)
		shoot(Vector3(-.497+.47*q,1.431+.143*q,.522-.383*q),Vector3(-.051+.083*q,1.529+.034*q,-.633),26.-5.*q)
