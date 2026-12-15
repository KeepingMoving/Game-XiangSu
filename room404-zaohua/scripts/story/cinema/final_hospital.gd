extends "res://scripts/story/cinema/final_stage.gd"
## 仁爱医院 · Two pairs of shoes, two bottles of milk. The daughter waits
## for an answer before he takes her hand.
var father: Actor
var daughter: Actor
var drape: Node3D

func build() -> void:
	light("8fa7b1",.53,"ffca84")
	var m := model("仁爱医院")
	m.b(0,-.112,0,8.,.22,7.,"889494",M.FLOOR_TILE)
	m.b(0,1.861,-1.851,8.,3.81,.184,"b7c5bb",M.PAINT)
	m.b(0,.523,-1.751,8.,1.047,.06,"427170",M.PAINT)
	m.b(0,1.083,-1.701,8.,.063,.094,"31514e",M.ENAMEL)
	m.b(0,.082,-1.708,8.,.151,.091,"405951",M.ENAMEL)
	for i in 3:
		m.b(0,.007,.381+.024*i,8.,.004,.016,"b5a578",M.PLAID)
	frame_window(m,Vector3(-.993,1.928,-1.647),1.865,1.477,"377073")
	for i in 9:
		m.b(-1.791+.194*i,1.948,-1.583,.017,1.378,.034,"637973",M.STEEL)
	m.b(1.184,1.919,-1.618,1.367,.392,.069,"e0e0cc",M.ENAMEL)
	m.b(1.184,1.919,-1.568,1.325,.351,.062,"21646b",M.ENAMEL)
	m.label("仁 爱 医 院",1.309,1.919,-1.531,.158,"def1d0",true)
	for s: float in SIDES:
		m.b(.729+.039*s,1.919,-1.528,.041,.128,.018,"d6eecc",0,-s*37.)
	for i in 3:
		var x := .424+.49*i
		m.b(x,.473,-1.203,.474,.052,.451,"436764",M.ENAMEL)
		m.b(x,.687,-1.419,.474,.434,.044,"5c8583",M.ENAMEL,0,0,-7.)
		for j in 4:
			m.b(x-.145+.097*j,.689,-1.385,.021,.232,.007,"3c635e",0,0,0,-7.)
		for s in SIDES:
			m.b(x+.158*s,.227,-1.188,.029,.467,.034,"978852",M.BRASS)
	m.b(.909,.358,-1.218,1.474,.074,.087,"a58659",M.STEEL)
	for i in 2:
		var x := -.397-.141*i
		var tint := "e6d9b8"
		m.disk(x,1.238,-1.547,.052,.161,tint,M.ENAMEL)
		m.disk(x,1.327,-1.547,.044,.028,tint,M.ENAMEL)
		m.disk(x,1.363,-1.547,.031,.063,tint,M.ENAMEL)
		m.disk(x,1.398,-1.547,.037,.021,"c24b36",M.ENAMEL)
		m.b(x,1.242,-1.492,.072,.073,.006,"346574",M.ENAMEL)
		m.label("奶",x,1.242,-1.486,.047,"f2ddb7")
	for x: float in [-.387,.387]:
		m.pool(Vector3(x,.001,.02),Vector2(.98,.701),"152839",.62)
		for i in 5:
			m.pool(Vector3(x,.003,.035*i),Vector2(.446,.253),"132e35",.13)
	m.flush()
	var curtain := model("病房帷帘",Vector3(-1.331,2.819,-1.39))
	drape = curtain.root
	for k in 33:
		var x := -.032*k
		var z := .053*sin(k*.86)
		curtain.b(x,-1.291,z,.041,2.546,.073,"448681" if k%4 else "3e7278",M.PLAID)
		curtain.b(x,-.592,z+.009,.043,.127,.073,"c1ddbd",M.PLAID)
		curtain.b(x,-.677,z+.009,.043,.019,.073,"c1ddbd")
	curtain.flush()
	father = Actor.new(self,Actor.FATHER,Vector3(-.341,0,-.094),54.,.975)
	daughter = Actor.new(self,Actor.NURSE,Vector3(.352,0,-.045),-55.,.939)
	var band := model("住院腕带",Vector3(.0,0,-.037),0.,father.hand(true))
	band.b(0,.003,0,.102,.071,.031,"80c5d0",M.PLAID)
	band.b(0,.004,.017,.072,.044,.004,"e5ead6")
	band.flush()
	spot(Vector3(-1.371,2.541,-1.296),Vector3(.348,1.023,.142),"ffce88",5.12,5.13,39.)
	lamp(Vector3(-.549,1.83,.963),"ffd199",1.54,3.267)
	lamp(Vector3(1.283,1.758,.93),"b4e2ed",2.14,3.52)
	lamp(Vector3(.391,.321,.741),"fff0ca",1.04,1.84)
	mist(Vector3(-.679,1.613,-.672),Vector2(2.924,2.923),"fdd58b",.246,.52)
	dust(Vector3(0,.903,.011),Vector3(1.73,1.734,.84))

func direct() -> void:
	var raise := beat(4.49,5.99)
	var together := beat(6.43,7.67)
	var count := 0.
	for k in 4:
		count += beat(.51+k*.7,.818+k*.7)
	var attention := voice(4.4,.48)
	var answer := voice(6.3,.48)
	var nod := beat(6.18,6.51)-beat(6.52,6.98)
	father.pose(time,.56-.581*raise+.143*nod,.161-.061*count+.428*raise,answer,.177-.131*raise)
	daughter.pose(time,.289-.318*beat(2.61,4.42)+.076*together,-.22-.157*raise,attention,.075)
	var held := Vector3(-.006,.975+.119*together,.13)
	var first := father.root.transform.affine_inverse()*held
	var second := daughter.root.transform.affine_inverse()*(held+Vector3(.031,.024,.002))
	father.reach(true,Vector3(.251,.833+.023*cos(count*TAU),.212).lerp(first,together),Vector3(1.17-.86*together,.114,.156))
	daughter.reach(false,Vector3(-.229,.778,.064).lerp(second,beat(3.85,6.96)),Vector3(1.32-together,.138,-.33))
	drape.rotation.x = -.035-.03*sin(time*2.13)
	if time < 3.09:
		var q := glide(.0,3.09)
		shoot(Vector3(-.583+1.293*q,.173+.104*q,.863+.163*q),Vector3(-.343+.192*count,.061,.024),28.+3.*q,.013)
	elif time < 4.89:
		var q := glide(3.09,4.89)
		shoot(Vector3(-.256+.243*q,1.451+.068*q,1.069),Vector3(.237,1.451,.013),29.-3.*q)
	elif time < 7.08:
		var q := glide(4.89,7.08)
		shoot(Vector3(.421-.213*q,1.23+.347*q,.844+.147*q),Vector3(-.253,1.412+.091*q,.03),28.-3.*q)
	else:
		var q := glide(7.08,10.)
		shoot(Vector3(-.151+.398*q,1.356+.084*q,1.631+.727*q),Vector3(.063,1.352,.031),34.+4.*q,.0,.67)
