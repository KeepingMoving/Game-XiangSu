extends "res://scripts/story/cinema/final_stage.gd"
## 四栋广播室 · Two reels coast to a stop after the last name has been read.
var nurse: Actor
var spools: Array[Node3D] = []
var needles: Array[Node3D] = []
var closed: Node3D
var on_air: Node3D
var button: Node3D
var red_light: OmniLight3D
var paper: Node3D

func build() -> void:
	light("576f85",.439,"d79861")
	var room := model("广播室")
	room.b(0,.833,.0,3.531,.106,1.23,"724638",M.WOOD)
	room.b(0,.737,.0,3.531,.113,1.17,"392726",M.WOOD)
	room.b(0,1.348,-1.568,6.7,3.42,.15,"352727",M.WOOD)
	for i in 31:
		for j in 3:
			var z := -1.479+.018*((i+j)%3)
			room.b(-1.914+.125*i,.767+.649*j,z,.112,.633,.106,"734932" if j%2 else "5a392f",M.WOOD)
	for i in 4:
		room.b(0,.442+.655*i,-1.391,4.081,.044,.033,"211e22",M.STEEL)
	frame_window(room,Vector3(1.183,1.614,-1.237),1.233,.931,"38251c",true)
	room.b(1.183,1.614,-1.31,1.26,.914,.022,"456471",M.CRT)
	for i in 10:
		room.b(1.171,2.027-i*.094,-1.213,1.193,.033,.055,"41342d",M.WOOD,0,0,19.)
	room.b(-.903,1.731,-1.286,1.113,.338,.129,"262121",M.ENAMEL)
	room.b(-.903,1.731,-1.21,1.027,.277,.027,"521e1d",M.ENAMEL)
	room.b(.009,1.819,-1.312,.533,.611,.109,"3f312d",M.WOOD)
	room.label("四栋",.009,1.957,-1.251,.131,"c7b178")
	room.label("广播室",.009,1.765,-1.251,.127,"e9cca2")
	room.flush()
	var sign_on := model("广播中")
	on_air = sign_on.root
	sign_on.b(-.903,1.731,-1.182,1.019,.269,.031,"dc311d",M.NEON)
	sign_on.label("播　音　中",-.903,1.731,-1.149,.184,"fff8dd",true)
	sign_on.pool(Vector3(-.903,1.731,-1.099),Vector2(1.78,.86),"ec2415",.23,true)
	sign_on.flush(false)
	var sign_off := model("熄灭")
	closed = sign_off.root
	sign_off.label("播　音　中",-.903,1.731,-1.149,.184,"794b36")
	nurse = Actor.new(self,Actor.NURSE,Vector3(.126,-.098,-.623),-8.,.927)
	_microphone()
	_desk()
	_recorder()
	red_light = lamp(Vector3(-.598,1.624,-.882),"f03c2a",1.98,1.967)
	spot(Vector3(-1.459,2.511,1.137),Vector3(.032,1.073,-.331),"ffd59e",3.26,4.6,38.)
	lamp(Vector3(.957,1.714,-.887),"619dc4",2.11,2.96)
	lamp(Vector3(.411,1.357,.744),"ffbd76",1.109,2.15)
	mist(Vector3(.618,1.533,-.832),Vector2(1.412,1.836),"82beda",.102,-.371)
	dust(Vector3(-.29,1.558,-.518),Vector3(1.446,.849,.716))

func _microphone() -> void:
	var mic := model("话筒",Vector3(-.102,.887,-.164),-22.)
	mic.disk(0,.022,0,.111,.042,"282321",M.ENAMEL)
	mic.disk(0,.052,0,.081,.019,"bda67f",M.BRASS)
	mic.disk(0,.12,0,.017,.139,"53504b",M.STEEL)
	mic.b(0,.188,0,.179,.023,.031,BRASS,M.BRASS)
	for s: float in SIDES:
		mic.b(.083*s,.263,.0,.016,.147,.029,BRASS,M.BRASS)
		mic.b(.079*s,.307,.0,.054,.045,.048,"98704b",M.BRASS)
	mic.b(0,.306,0,.125,.172,.093,"302e2b",M.ENAMEL)
	for i in 12:
		var width := .141-.0026*pow(maxf(.0,absf(i-5.5)-3.),2.)
		mic.b(0,.226+i*.015,0,width,.008,.112,"b4a583",M.BRASS)
	mic.b(0,.316,.061,.017,.177,.016,"dfc599",M.BRASS)
	mic.b(0,.306,.074,.071,.042,.021,"363434",M.ENAMEL)
	mic.label("98.8",.0,.306,.087,.022,"dca45a",true)
	mic.b(0,.402,0,.113,.019,.093,"c4a672",M.BRASS)
	mic.pool(Vector3(.0,.001,0),Vector2(.418,.351),"141219",.786)
	mic.flush()
	var cable := model("话筒线")
	var last := Vector3(-.122,.895,-.164)
	for i in 24:
		var q := (i+1)/24.
		var p := Vector3(-.122-.511*q,.895,-.164+.461*sin(q*2.484))
		cable.post(last,p,.013,"282326")
		last = p
	cable.flush(false)

func _desk() -> void:
	var mix := model("推子",Vector3(-.521,.886,-.064),11.)
	mix.b(0,.083,0,.508,.164,.454,"452c22",M.WOOD)
	mix.b(0,.128,.0,.451,.091,.451,"253132",M.ENAMEL)
	for i in 5:
		var x := -.166+.053*i
		mix.b(x,.178,-.013,.014,.011,.261,"17181a")
		mix.b(x,.19,.079*sin(i*2.25),.048,.018,.042,"bc6a3a" if i==3 else "bcb59e",M.ENAMEL)
		mix.b(x,.197,.079*sin(i*2.25),.032,.007,.008,"34261e")
		for k in 13:
			mix.b(x-.016,.176,-.126+.018*k,.008,.004,.003,"b9a476")
	mix.b(.141,.183,-.112,.101,.019,.111,"201b1c",M.ENAMEL)
	write(mix,"播音",Vector3(.143,.179,.006),.038,"ddc298")
	mix.flush()
	var switch := model("开关",Vector3(.141,.202,-.112),0.,mix.root)
	button = switch.root
	switch.b(0,0,0,.087,.034,.094,"ab281e",M.ENAMEL)
	switch.b(0,.018,0,.054,.004,.012,"efb46a",M.LED)
	switch.flush()
	var list := model("值守名单",Vector3(.285,.916,.092),-11.)
	list.b(0,.0,.0,.328,.039,.412,"32352b",M.PLAID)
	list.b(0,.021,0,.318,.009,.399,"d8c294")
	for i in 8:
		list.b(0,.026,-.126+.039*i,.268,.0009,.001,"a17e53")
	var names := ["林晓雪","周明","孙建国","罗大勇","关二爷","陈福来","陆明"]
	for i in names.size():
		write(list,names[i],Vector3(-.062,.027,-.106+.039*i),.021,INK)
		write(list,"到",Vector3(.081,.027,-.105+.039*i),.027,"8d3022",-.13)
	write(list,"四栋点名",Vector3(0,.027,-.154),.023,BLUE)
	list.flush()
	var page := model("翻页",Vector3(-.151,.029,0),0.,list.root)
	paper = page.root
	page.b(.144,0,0,.291,.002,.37,"e4cc99")
	for i in 11:
		page.b(.144,.002,-.156+.031*i,.259,.001,.001,"936d49")
	write(page,"退 押 登 记",Vector3(.138,-.002,.0),.04,RED)
	page.flush()

func _recorder() -> void:
	var recorder := model("磁带机",Vector3(.819,1.116,-.264),-17.)
	recorder.b(0,.044,0,.601,.559,.311,"59372b",M.WOOD)
	recorder.b(0,.044,.159,.562,.501,.046,"353738",M.ENAMEL)
	for side: float in SIDES:
		var wheel := model("盘",Vector3(.131*side,.143,.218),0.,recorder.root)
		spools.append(wheel.root)
		for j in 24:
			var a := TAU*j/24.
			wheel.b(.113*cos(a),.113*sin(a),0,.034,.011,.019,BRASS,M.BRASS,90.+15.*j)
			wheel.b(.074*cos(a),.074*sin(a),-.012,.021,.012,.031,"9d6741",M.WOOD,90.+15.*j)
		for j in 3:
			wheel.b(.055*cos(TAU*j/3.),.055*sin(TAU*j/3.),.012,.119,.032,.02,"bb9b69",M.BRASS,120.*j)
		wheel.b(0,0,.017,.041,.042,.04,"201f1e",M.ENAMEL,45.)
		wheel.flush()
		recorder.b(.13*side,-.096,.19,.192,.112,.041,"c99662",M.NEON)
		for i in 13:
			recorder.b(.13*side+.013*(i-6),-.065,.212,.002,.011,.003,"733b29")
		var needle := model("分贝",Vector3(.13*side,-.14,.217),0.,recorder.root)
		needles.append(needle.root)
		needle.b(0,.04,0,.004,.078,.005,"562721")
		needle.flush()
	recorder.flush()

func direct() -> void:
	var speak := voice(3.,2.796)
	var stop := beat(7.11,7.214)
	var reach := beat(6.301,7.114)-beat(7.296,8.27)
	var lift := beat(1.209,1.864)
	paper.rotation.z = 2.666*lift
	paper.visible = time < 1.851
	nurse.pose(time,.361-.274*beat(1.23,2.996)+.148*reach,-.224-.423*reach,speak,.081+.056*reach)
	button.position.y = .216-.019*stop
	var turn := Vector3(.409,-.393,-.096)
	var key := nurse.root.to_local(button.to_global(Vector3(0,.022,.0)))
	var contact := key - Basis.from_euler(turn)*Vector3(.0,-.037,.094)
	var hand := Vector3(-.253,1.174,.378).lerp(contact,reach)
	hand.y += .069*sin(reach*PI)
	nurse.reach(false,hand,turn)
	var left := Vector3(.321-.136*lift,1.126+.216*sin(PI*lift),.644)
	nurse.reach(true,left.lerp(Vector3(.316,1.119,.473),beat(1.679,2.408)),Vector3(.142,.378,.124))
	on_air.visible = time < 7.15
	closed.visible = not on_air.visible
	red_light.light_energy = .97*(1.-stop)
	for i in 2:
		var coast := clampf(time-7.156,.0,1.45)
		spools[i].rotation.z = -(minf(time,7.156)+coast*(1.-coast/2.9))*(3.1+i*.531)
		needles[i].rotation.z = .814-(.237+.831*speak+.116*sin(11.737*time+i))*(1.-stop)
	if time < 1.002:
		var q := glide(.0,1.002)
		shoot(Vector3(.481+.071*q,1.284,.846-.151*q),Vector3(.729,1.154,-.063),31.-3.*q)
	elif time < 2.476:
		var q := glide(1.002,2.476)
		shoot(Vector3(.441-.117*q,1.577-.137*q,.332),Vector3(.274,.918,.079),30.-q,-.071)
	elif time < 6.241:
		var q := glide(2.476,6.241)
		shoot(Vector3(.108+.312*q,1.343+.142*q,.962-.247*q),Vector3(.044,1.311,-.476),29.-4.*q,.0,.8)
	elif time < 7.541:
		var q := glide(6.241,7.541)
		shoot(Vector3(-.573+.061*q,1.424,.291-.104*q),Vector3(-.393,1.091,-.18),24.+2.*q)
	else:
		var q := glide(7.541,10.)
		shoot(Vector3(-.091+.266*q,1.398+.079*q,1.499+.706*q),Vector3(-.101,1.359,-.457),34.+2.*q,.0,.46)
