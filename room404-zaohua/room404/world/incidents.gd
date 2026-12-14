extends RefCounted
const M = preload("res://room404/world/model.gd")


static func ads(m: M, pink: bool) -> void:
	m.collider("flyer",0,.151,0,1.251,.302,1.031)
	var pile := m
	m = m.joint("Sheet",Vector3.ZERO) as M
	if pink:
		m.b(0,.041,.07,.812,.041,.611,"FC458E",M.NEON)
		m.b(0,.071,.067,.722,.023,.547,"B91259")
		m.label("阴间大厂",0,.098,-.071,.126,"FFEFF1",true).rotation.x=-PI*.5
		m.label("996 包投胎",0,.097,.146,.118,"FFD085",true).rotation.x=-PI*.5
		m.pool(Vector3(0,.111,.145),Vector2(1.734,.802),"FF1978",.43,true)
	else:
		for j in 6:
			var bundle := pile.joint("Bundle"+str(j),Vector3.ZERO) as M
			for k in 4:
				var i := j*4+k
				var x := .591*sin(i*17.21)
				var z := .559*cos(i*3.78)
				bundle.b(x,.012+.006*i,z,.299,.014,.173,"2A85C2" if i%2==0 else "FBC348",0,0,i*21.)
				bundle.b(x,.022+.006*i,z,.239,.011,.054,"EBDBAF" if i%2==0 else "3A597F",0,0,i*21.)
			bundle.flush()
		m.b(0,.204,.064,.696,.026,.395,"236997")
		m.b(0,.225,.064,.65,.019,.338,"FFCE49",M.LED)
		m.label("通下水道",0,.241,.032,.137,"862917",true).rotation.x=-PI*.5
		m.label("包通  ·  包修",0,.242,.17,.064,"362535",true).rotation.x=-PI*.5
	m.flush()


static func missing_table(m: M) -> void:
	for i in 8:
		for j in 8:
			if Vector2(i-3.5,j-3.5).length()<4.28:
				m.b((i-3.5)*.145,.739,(j-3.5)*.145,.145,.099,.145,
					"F023CB" if (i+j)%2==0 else "170E21",M.LED if (i+j)%2==0 else 0)
	for side in [-1.,1.]:
		for other in [-1.,1.]:
			m.post(Vector3(.23*side,0,.31*other),Vector3(.23*side,.74,-.19*other),.058,"292238")
	m.collider("table",0,.407,0,1.043,.814,1.043)
	m.flush()


static func platform(m: M, tag: String, radius: float) -> void:
	m.disk(0,.065,0,radius,.113,"CC864D",M.WOOD)
	m.disk(0,.114,0,radius*.882,.091,"734321",M.WOOD)
	for i in 19:
		var angle := TAU*i/19.
		m.b(cos(angle)*radius,.077,sin(angle)*radius,.041,.066,.142,"57DFBF",M.NEON,0,-rad_to_deg(angle))
	for side in [-1.,1.]:
		m.b(.26*side,.283,0,.061,.37,.064,"5D391F",M.WOOD)
	m.collider(tag,0,.086,0,radius*1.72,.172,radius*1.72,true)
	m.flush()


static func contract(m: M) -> void:
	m.collider("contract",0,0,.024,3.072,1.996,.206)
	m = m.joint("Page",Vector3.ZERO) as M
	m.b(0,0,0,3.052,1.991,.126,"773421",M.WOOD)
	m.b(0,0,.054,2.975,1.927,.111,"DDC296",M.PAINT)
	m.b(0,.869,.127,2.723,.026,.011,"9F261C")
	m.b(0,-.864,.127,2.719,.026,.011,"9F261C")
	m.label("404 室  ·  霸王条款",0,.599,.124,.263,"952818",true)
	m.label("水电另算    押金不退",0,.196,.124,.175,"442620",true)
	m.label("查房费    1300 元",-.312,-.127,.124,.198,"442620",true)
	m.label("最终解释权归王大妈所有",-.328,-.574,.124,.111,"78352D",true)
	m.flush(false)
	m = m.joint("Stamp",Vector3(.946,-.391,.166)) as M
	m.b(.946,-.391,.166,.708,.652,.056,"AF241B",0,14.)
	m.b(.946,-.391,.203,.631,.574,.046,"DFB68A",0,14.)
	m.label("已批",.946,-.387,.234,.246,"9E2015",true).rotation.z=.244
	m.flush(false)


static func cracks(m: M, index: int) -> void:
	var start := Vector3(-1.231+.48*(index%6),.374-.838*floorf(index/6.),.248)
	for i in 5:
		var ray := Vector3(cos(index*.728+i*TAU/5.),sin(index*.728+i*TAU/5.),0.)
		var kink := start+ray*.109+Vector3(ray.y,-ray.x,0)*.061
		var end := start+ray*(.211+.073*sin(i+index))
		m.post(start,kink,.031,"422323")
		m.post(kink,end,.017,"602A1F")
	m.b(start.x,start.y,.246,.151,.136,.057,"381614",0,index*47.)
	m.b(start.x,start.y,.282,.078,.061,.018,"170D0F",0,index*31.)
	m.flush(false)


static func warning(m: M) -> void:
	m.b(0,0,0,2.823,.334,.021,"64151A")
	m.label("阶梯电价超额扣款倒计时",0,0,.023,.197,"FF6757",true)
	m.flush(false)


static func report(m: M) -> void:
	m.b(0,0,0,.964,.503,.079,"662918",M.WOOD)
	m.b(0,0,.045,.913,.45,.031,"F2E6C2",M.PAINT)
	m.label("我要举报！",0,0,.071,.141,"A52218",true)
	m.flush()


static func doorway(m: M) -> void:
	m.b(0,1.281,0,1.493,2.562,.106,"131D21")
	m.b(0,1.286,.066,1.227,2.482,.031,"202B30")
	m.b(0,.401,.084,1.225,.771,.018,"182520")
	for side in [-1.,1.]:
		m.b(.634*side,1.243,.088,.113,2.456,.112,"40505A",M.STEEL)
		for i in 4:
			m.b(.644*side,.358+.559*i,.142,.113,.082,.076,"594030",M.STEEL,14.)
	m.b(0,2.563,.077,1.534,.182,.127,"3B4244",M.STEEL)
	m.b(0,2.507,.142,.809,.037,.063,"8CE7CA",M.NEON)
	m.pool(Vector3(0,2.532,.182),Vector2(2.051,.681),"B8DFB6",.31,true)
	m.flush()


static func ejected_grille(m: M) -> void:
	for side in [-1.,1.]:
		m.b(.506*side,0,0,.078,2.142,.091,"2B424B",M.STEEL)
		m.b(0,1.038*side,0,1.098,.087,.083,"304B56",M.STEEL)
	for i in 7:
		m.b((i-3)*.133,0,0,.041,2.07,.048,"375364",M.STEEL)
	m.b(0,.026,0,1.021,.464,.074,"3B535E",M.STEEL)
	m.b(.083,.012,.044,.495,.229,.019,"CEA46E",M.PAINT)
	m.label("404",.083,.012,.06,.168,"63231B")
	m.flush()


static func divine_burst(m: M) -> void:
	m.pool(Vector3(0,0,.42),Vector2(2.35,2.43),"FFAE23",.318,true)
	for i in 21:
		var phase := TAU*i/21.
		m.b(.503*cos(phase),.503*sin(phase),.013,.322,.023,.012,"FFB020",M.NEON,rad_to_deg(phase))
	m.flush(false)


static func notice(m: M) -> void:
	m.b(0,0,0,1.18,.325,.042,"FCDA80",M.PAINT,6.)
	m.label("插头我拔了！",0,.0,.031,.158,"7F281C",true).rotation.z=.106
	m.flush()
