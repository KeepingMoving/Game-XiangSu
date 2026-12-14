extends RefCounted
## Small details at the perimeter leave all navigation and interaction lines unchanged.
const M = preload("res://room404/world/model.gd")


static func entry_mat(m: M) -> void:
	m.b(0,.009,0,1.53,.018,.764,"754638",M.PLAID)
	m.b(0,.02,0,1.465,.008,.691,"A0754D",M.PLAID)
	m.b(0,.027,0,1.384,.009,.62,"804E37",M.PLAID)
	for i in 2:
		m.b(0,.035,.271*(1-2*i),1.251,.007,.026,"D3AC69")
	for side in [-1.,1.]:
		m.b(side*.632,.035,.0,.031,.008,.56,"C19A5E")
		m.b(side*.58,.035,.0,.1,.009,.1,"D1A361",0,0,45.)
	m.label("出 入 平 安",0,.041,0,.189,"E2B974").rotation.x=-PI*.5
	m.flush()


static func shoes(m: M) -> void:
	for pair in 5:
		for j in 2:
			var x := j*.184 + .399*pair
			var z := -.065+j*.058+.045*sin(pair*5.)
			m.b(x,.035,z,.149,.064,.315,"48332B")
			m.b(x,.072,z,.149,.025,.314,"D1BE99")
			m.b(x,.094,z-.073,.156,.033,.146,"CFB18A")
			m.b(x,.142,z-.055,.155,.098,.109,["80321E","264054","90613d","63714a","884950"][pair],M.PLAID)
			for k in 3:
				m.b(x,.193,z-.082+k*.026,.09,.009,.016,"EBC895")
			m.pool(Vector3(x,.011,z),Vector2(.42,.65),"170C09",.58)
	m.flush()


static func cases(m: M) -> void:
	m.b(0,.172,0,.672,.341,.47,"7D552E",M.WOOD)
	m.b(.043,.439,0,.582,.196,.439,"99764A",M.WOOD)
	for x in [-.219,.209]:
		m.b(x,.171,.0,.061,.359,.481,"41261A")
		m.b(x,.45,0,.052,.19,.454,"593A26")
		m.b(x,.43,.234,.071,.071,.023,"AA884B",M.STEEL)
		m.b(x,.199,.245,.068,.064,.027,"BA9059",M.STEEL)
	m.b(0,.23,.26,.151,.037,.036,"2E1D16")
	m.b(0,.462,.237,.123,.026,.028,"4A2917")
	m.b(-.069,.121,.245,.197,.084,.012,"D7C497",0,-7.)
	m.pool(Vector3(0,.012,0),Vector2(1.4,.95),"231509",.57)
	m.flush()


static func plant(m: M) -> void:
	m.disk(0,.032,0,.202,.064,"5E4731",M.WOOD)
	m.disk(0,.137,0,.151,.199,"875338")
	m.disk(0,.256,0,.183,.112,"A86140")
	m.disk(0,.325,0,.211,.049,"C6855C")
	m.disk(0,.358,0,.16,.022,"453021")
	for i in 13:
		var angle := TAU*float(i)/13.
		var radius := .144+.15*absf(sin(5.51*i))
		var height := .674+.26*cos(i*4.8)
		var stem := Vector3(cos(angle)*radius,height,sin(angle)*radius)
		m.post(Vector3(0,.351,0),stem,.015,"435B2D")
		for j in 3:
			var leaf := stem*(.86+.154*j)-Vector3(0,.071*j,0)
			m.b(leaf.x,leaf.y-.043*j,leaf.z,.106,.115,.065,
					["3E602A","5F833C","314B28","748C43"][i%4],0,19.*j,32.*i)
	m.pool(Vector3(0,.012,0),Vector2(.76,.71),"1A110A",.69)
	m.flush()


static func stool_fan(m: M) -> void:
	# A small blue desk fan atop an old packing crate.
	m.b(0,.224,.0,.582,.448,.541,"A37847",M.WOOD)
	m.b(0,.214,.022,.559,.034,.519,"785735",M.WOOD)
	m.b(-.119,.214,.275,.178,.099,.016,"D5C295")
	m.b(-.119,.214,.286,.127,.027,.012,"796743")
	m.b(0,.478,0,.341,.067,.233,"627787",M.STEEL)
	m.b(0,.614,0,.091,.283,.092,"415B66",M.STEEL)
	m.b(.119,.524,.063,.052,.045,.036,"AB3026")
	m.b(0,.907,-.063,.212,.201,.211,"476472",M.STEEL)
	for i in 4:
		var angle := i*PI*.5
		m.b(.121*sin(angle),.907+.121*cos(angle),.038,.097,.163,.046,
				"7BA4AF",M.STEEL,-i*90.+27.)
	for i in 24:
		var angle := i*TAU/24.
		var x := .268*sin(angle)
		var y := .907+.268*cos(angle)
		m.b(x,y,.052,.074,.023,.116,"687782",M.STEEL,-i*15.)
		m.post(Vector3(0,.907,.136),Vector3(x,y,.105),.011,"96A9A8",M.STEEL)
	m.b(0,.907,.149,.091,.091,.027,"728D9A",M.STEEL)
	m.pool(Vector3(0,.011,0),Vector2(1.24,1.1),"1F1009",.6)
	m.flush()


static func clock_face(m: M) -> void:
	m.b(0,0,0,.533,.504,.081,"5B301B",M.WOOD)
	m.b(0,0,.048,.451,.423,.044,"D6C796",M.PAINT)
	for j in 12:
		var a := j*PI/6.
		m.b(.176*sin(a),.176*cos(a),.079,.016,.029,.016,"493323",0,-j*30.)
	m.post(Vector3(0,0,.085),Vector3(.101,.059,.085),.021,"2E2924")
	m.post(Vector3(0,0,.085),Vector3(.166,0,.085),.014,"3F2B20")
	m.b(0,0,.105,.028,.026,.022,"82211B")
	m.flush()


static func cylinder(m: M) -> void:
	m.disk(0,.112,0,.112,.224,"587775",M.STEEL)
	m.disk(0,.254,0,.103,.083,"759698",M.STEEL)
	m.disk(0,.328,0,.082,.071,"486875",M.STEEL)
	m.disk(0,.388,0,.063,.067,"B28C51",M.WOOD)
	m.b(.124,.226,0,.021,.183,.047,"A89167",M.STEEL)
	for y in [.13,.32]:
		m.b(.097,y,0,.083,.026,.046,"C2A262",M.STEEL)
	m.flush()


static func dust(m: M) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for j in 62:
		var size := rng.randf_range(.0014,.0063)
		m.b(rng.randf_range(-.73,.73),rng.randf_range(-.94,.25),rng.randf_range(-.75,.75),
				size,size,size,"FFE6A6",M.LED)
	m.flush(false)
