extends RefCounted
## The same tenement in 2005 and today. Southern facade at z=0, lobby at
## (0,0,1), television at (-2.14,10.72,.42). No gameplay collision here.
const M:=preload("res://room404/world/model.gd")
const Stage:=preload("res://scripts/story/cinema/final_stage.gd")
const IRON:="314544"
const SHADOW:="0d1b1d"
const TILE:="9e9a84"
const OXIDE:="743e32"
const PIPE:="567775"
const BULB:="ffe7b4"

static func build(set_:Stage)->void:
	var b:=set_.model("幸福小区四栋")
	var rng:=RandomNumberGenerator.new()
	rng.seed=504
	for tier:int in 4:
		var y:=tier*3.
		b.b(0.,y+1.5,-2.61,17.94,3.,5.22,"88847a",M.PAINT)
		b.b(0.,y+.43,.051,17.96,.86,.116,"385c59" if tier==0 else "7f7c73",M.PAINT)
		b.b(0.,y+.884,.093,17.99,.047,.052,"274344" if tier==0 else "5c6057")
		b.b(0.,y+2.92,.027,17.99,.15,.32,"565c56",M.PAINT)
		b.b(0.,y+2.847,.044,17.99,.076,.21,"343d39",M.PAINT)
		for bay:int in 6:
			var x:float=[-7.55,-4.98,-2.14,2.14,4.98,7.55][bay]
			var lit:bool=(tier*10+bay) in [0,4,10,13,15,21,24,30,32,35]
			_window(b,Vector3(x,y+1.72,0.),lit,bay+3*tier,tier==3 and bay==2)
			if tier>0 and (bay+tier*2)%4==0:_compressor(b,x,y+.73)
			if bay in [1,4] and tier>0:_balcony(b,x,y+.38,tier+bay)
			for c:int in (3 if set_.low else 10):
				var r:=rng.randf_range(.025,.22)
				var wall:=rng.randf_range(-1.03,1.02)
				var h:=rng.randf_range(.04,.48)
				b.b(x+wall,y+2.799-h*.5,.006,r,h,.012,"62645b" if c%3 else "6c6b61",M.PAINT)
				if not set_.low:b.b(x+wall*.92,y+.878-h*.5,.111,r,.71*h,.014,"5c6257",M.PAINT)
		if tier>0:
			b.b(0,y+1.62,.082,1.43,1.9,.17,IRON,M.ENAMEL)
			b.b(0,y+1.62,.185,1.25,1.68,.079,"76a294" if tier!=2 else "163133",M.CRT)
			for k:int in 6:b.b(0,y+.82+.31*k,.24,1.34,.043,.033,IRON,M.STEEL)
			b.b(0,y+1.62,.24,.054,1.7,.041,IRON,M.STEEL)
			for side:float in [-1.,1.]:b.b(side*.774,y+1.5,.096,.095,2.79,.19,"b6ab92",M.PAINT)
	_entrance(b)
	for x:float in [-8.86,-6.22,-3.38,-.836,.97,3.61,6.19,8.88]:
		b.b(x+.067,6.,.052,.188,12.,.11,"464e48")
		b.b(x,6.,.193,.143,12.08,.17,PIPE,M.STEEL)
		for j:int in 12:
			b.b(x,1.02*j+.65,.187,.189,.062,.227,IRON,M.STEEL)
			b.b(x+.062,1.02*j+.65,.306,.045,.062,.032,OXIDE,M.STEEL)
		b.b(x,.23,.314,.14,.42,.44,PIPE,M.STEEL,0.,0.,8.)
		b.b(x,.214,.545,.107,.13,.013,SHADOW)
	b.b(0,12.12,-2.21,18.67,.304,6.03,"686655",M.PAINT)
	b.b(0,12.02,.466,18.55,.076,.65,"374340")
	b.b(0,12.34,.57,18.6,.149,.23,"4c5652",M.PAINT)
	for i:int in 6:
		b.b(3.165,4.17+.88*i,.409,.154,.091,.66,IRON,M.STEEL)
	b.b(3.168,6.35,.709,1.,4.92,.28,"20292b",M.STEEL)
	b.b(3.169,6.35,.873,.934,4.83,.069,"641b18",M.ENAMEL)
	for side:float in [-1.,1.]:
		b.b(3.168+side*.432,6.35,.93,.031,4.78,.032,"e86a49",M.NEON)
	for i:int in 4:
		var cell:=b.label("幸福小区"[i],3.168,8.022-i*1.11,.958,.783,"ffad77",true)
		cell.outline_size=3
		cell.outline_modulate=Color("dd442c")
		b.pool(Vector3(3.16,8.-1.11*i,.99),Vector2(3.2,3.2),"ff3621",.43,true)
	var sign:=b.label("4",-.004,3.57,.974,.507,"edf3d4",true)
	sign.font_size=112
	sign.pixel_size=.51/112.
	b.b(0.,3.57,.888,.532,.73,.139,"1a4247",M.ENAMEL)
	_roof(b)
	b.flush()
	_city(set_,rng)
	_cables(set_)
	set_.lamp(Vector3(.0,2.42,1.49),"bbeede",4.7,4.65)
	set_.lamp(Vector3(3.05,5.44,1.1),"ff5331",3.97,4.84)
	set_.lamp(Vector3(-4.91,7.44,1.11),"f7b06f",2.92,3.9)
	set_.mist(Vector3(.0,1.21,1.5),Vector2(4.5,3.22),"b2f8d9",.26,.056)
	set_.mist(Vector3(3.,4.66,1.64),Vector2(4.6,7.1),"c34c38",.19,.23)

static func _window(m:M,base:Vector3,lit:bool,seed_:int,hero:bool)->void:
	var x:=base.x
	var y:=base.y
	var lamp:String=["e3a15b","b88452","7faaa1","bc814f"][seed_%4]
	m.b(x,y,.12,1.99,1.75,.214,"263537",M.ENAMEL)
	m.b(x,y,.257,1.83,1.59,.071,("163a42" if hero else lamp) if lit else "0d2021",M.CRT if lit else M.GLASS)
	m.b(x,y-.868,.31,2.12,.098,.59,"787465",M.PAINT)
	m.b(x,y+.925,.157,2.08,.081,.53,"6c6a58",M.PAINT)
	if lit and not hero:
		var shade:="3a362c" if seed_%4!=2 else "263632"
		m.b(x+.188,y-.47,.304,.429,.66,.021,shade)
		m.b(x-.59,y+.02,.304,.51,1.55,.021,shade,M.PLAID,3.)
		for j:int in 4:m.b(x+.594+j*.069,y,.31,.044,1.53,.036,shade,M.PLAID)
		m.pool(Vector3(x,y,.44),Vector2(3.4,2.9),lamp,.23,true)
	for i:int in 4:
		m.b(x-.93+i*.62,y,.352,.052,1.65,.072,"4a5650",M.STEEL)
	for off:float in [-.805,.38,.805]:m.b(x,y+off,.351,1.87,.048,.08,"576058",M.STEEL)
	if not hero and (seed_%3==1 or seed_%5==0):
		for j:int in 10:m.b(x-.987+j*.219,y-.15,.525,.027,1.39,.03,IRON,M.STEEL)
		for k:int in 2:m.b(x,y-.652+1.*k,.525,2.1,.043,.06,IRON,M.STEEL)

static func _balcony(m:M,x:float,y:float,t:int)->void:
	m.b(x,y,.786,2.51,.17,1.39,"717568",M.PAINT)
	m.b(x,y+.39,1.389,2.5,.725,.18,"486360",M.PAINT)
	m.b(x,y+.721,1.399,2.54,.079,.247,"99977d",M.PAINT)
	for i:int in 11:m.b(x-1.18+.236*i,y+.918,1.44,.021,.325,.031,IRON,M.STEEL)
	for i:int in 2:
		m.b(x,y+.814+i*.24,1.44,2.51,.038,.032,IRON,M.STEEL)
		m.b(x,y+2.41-i*.13,1.138,2.64,.039,.056,IRON,M.STEEL)
		m.b(x-1.21+i*2.42,y+1.22,1.44,.055,2.52,.049,IRON,M.STEEL)
	for i:int in 4:
		var tint:String=["923b3b","557779","ad915e","98947e"][(i+t)%4]
		m.b(x-.63+i*.437,y+1.873,1.133,.399,.848+i*.102,.034,tint,M.PLAID,3.-1.5*i)
		m.b(x-.76+i*.437,y+2.326,1.17,.056,.146,.029,"aa8b5b",M.WOOD)
	m.b(x,y+2.554,.924,2.63,.084,1.5,"335452",M.STEEL,0.,0.,11.)
	for j:int in 7:m.b(x-1.16+j*.39,y+2.593,.924,.071,.084,1.5,"5b827d",M.STEEL,0.,0.,11.)

static func _compressor(m:M,x:float,y:float)->void:
	m.b(x,y,.63,1.,.546,.48,"9c9e89",M.ENAMEL)
	m.b(x-.119,y,.885,.428,.418,.03,"28363a",M.STEEL)
	for j:int in 9:m.b(x-.119,y-.2+j*.051,.91,.464,.016,.018,"a7a18b",M.STEEL)
	for u:float in [-.35,.35]:m.b(x+u,y-.31,.482,.059,.092,.979,OXIDE,M.STEEL)
	m.b(x+.289,y+.142,.88,.182,.087,.061,"536c77")
	m.post(Vector3(x+.429,y,.527),Vector3(x+.89,y-.338,.259),.049,"aeab9a")

static func _entrance(m:M)->void:
	m.b(0.,1.272,.156,1.819,2.53,.249,SHADOW,M.PAINT)
	m.b(0,1.23,.342,1.481,2.31,.164,"304641",M.STEEL)
	m.b(0,1.75,.465,1.391,1.235,.164,"638779",M.CRT)
	for j:int in 10:m.b(-.702+.156*j,1.73,.572,.041,1.245,.057,"223737",M.STEEL)
	for h:float in [.142,1.054,2.34]:m.b(.0,h,.562,1.497,.061,.056,IRON,M.STEEL)
	m.b(0,1.24,.596,.067,2.32,.082,IRON,M.STEEL)
	m.b(-.153,1.069,.664,.038,.261,.052,"d3b16c",M.BRASS)
	m.b(.0,2.66,.674,2.63,.217,1.36,"566257",M.PAINT)
	m.b(.0,2.51,1.1,1.71,.04,.087,"b8ffdf",M.BULB)
	m.pool(Vector3(0.,2.49,1.28),Vector2(3.1,.74),"a6f7cd",.59,true)
	m.b(0.,.066,.754,2.34,.113,1.19,"665f50",M.FLOOR_TILE)
	for s:float in [-1.,1.]:
		m.b(s*.991,1.35,.226,.218,2.42,.342,"748577",M.PAINT)
		m.b(s*1.45,1.47,.214,.56,.7,.13,"3b4f48",M.STEEL)
		for i:int in 4:
			m.b(s*1.45,1.21+.17*i,.297,.49,.144,.078,"547065",M.STEEL)
			m.b(s*1.45,1.23+.17*i,.339,.354,.025,.01,"1c2824")

static func _roof(m:M)->void:
	m.b(-2.1,13.121,-.929,4.14,1.964,2.116,"596663",M.STEEL)
	m.b(-2.13,14.23,-.925,4.59,.154,2.692,"384b4a",M.STEEL,0.,0.,5.2)
	for j:int in 11:m.b(-4.+j*.378,13.11,.184,.04,1.91,.121,"354b49",M.STEEL)
	m.b(-1.14,13.07,.324,1.31,1.35,.196,SHADOW)
	m.b(-1.14,13.1,.433,1.168,1.184,.073,"ae805b",M.CRT)
	m.b(-1.14,13.05,.506,.055,1.212,.061,IRON)
	m.b(-1.14,13.29,.504,1.15,.071,.042,IRON)
	m.b(-2.52,13.516,.319,1.31,.419,.098,"1b4147",M.ENAMEL)
	m.label("公用水箱",-2.52,13.524,.381,.228,"b0bc94",true)
	for x:float in [-7.11,1.31,6.85]:
		m.b(x,13.636,-.422,.043,2.56,.046,IRON,M.STEEL)
		for j:int in 5:
			m.b(x+.232,14.162+j*.149,-.403,.935-.121*j,.031,.031,"283e42",M.STEEL,0.,31.)
		m.disk(x+1.84,12.85,-.765,.414,.92,"353f3d",M.STEEL)
		m.disk(x+1.84,13.35,-.765,.44,.08,"54625c",M.STEEL)

static func _city(stage:Stage,rng:RandomNumberGenerator)->void:
	var sky:=stage.model("灯火")
	for layer:int in 3:
		for i:int in 18:
			var x:=-41.3+4.62*i+layer*1.48
			var z:=-26.+layer*7.+rng.randf()
			var h:=rng.randf_range(10.,24.)-layer*3.54
			var c:String=["334752","1a323c","17252e"][layer]
			sky.b(x,h*.5,z,4.3,h,4.4,c,M.CRT)
			sky.b(x-.45,h+.45,z,1.93,.92,1.68,c,M.CRT)
			if i%3==0:
				sky.b(x,h+1.69,z,.053,1.714,.053,IRON,M.STEEL)
				sky.b(x,h+2.57,z,.087,.118,.117,"fc4027",M.BULB)
			if absf(x)>25. or (absf(x)<6. and h<14.):continue
			for j:int in range(5,int(h/2.25)):
				for k:int in 3:
					if rng.randf()<.78:continue
					sky.b(x-1.4+k*1.4,2.2*j,z+2.23,.788,.799,.09,"e2a265" if i%4 else "87abb1",M.CRT)
	for side:float in [-1.,1.]:
		sky.b(side*11.,5.,2.386,2.35,10.,12.81,"263935",M.PAINT)
		for tier:int in 3:
			var y:=tier*3.1+1.938
			sky.b(side*9.61,y+1.3,1.88,.58,.19,13.61,"2f4443",M.PAINT)
			for j:int in 4:
				var z:=j*3.3-2.76
				sky.b(side*9.71,y,z,.19,1.89,2.12,"121e1d")
				sky.b(side*9.58,y,z,.09,1.68,1.91,"7f522e" if j%2==tier else "15232a",M.CRT)
				sky.b(side*9.51,y,z,.091,1.81,.064,"132222")
				sky.b(side*9.51,y,z,.091,.071,1.98,"132222")
	sky.flush(false)

static func _cables(stage:Stage)->void:
	var c:=stage.model("过街线")
	for x:float in [5.36,-4.49]:
		var z:=5.43 if x>0. else 4.86
		c.b(x,5.,z,.219,10.,.241,"715f4e",M.PAINT)
		for i:int in 3:
			c.b(x,8.41+.66*i,z,1.92,.091,.087,"222c29",M.STEEL)
			for s:float in [-.82,-.46,.46,.82]:
				c.b(x+s,8.543+.66*i,z,.096,.233,.127,"b8bcab",M.ENAMEL)
		for i:int in 5:c.b(x,1.52+i*1.4,z,.275,.133,.286,"263634",M.STEEL)
		for i:int in 4:c.b(x,.281+.283*i,z,.25,.136,.256,"b99049",M.PAINT,0.,0.,-8.)
	for i:int in 8:
		var prev:=Vector3.ZERO
		for j:int in 33:
			var t:=j/32.
			var next:=Vector3(-9.82+20.*t,6.9+.53*i-1.61*sin(t*PI)+2.9*t+.18*sin(t*PI*3.+i),3.61+.452*i+1.8*t)
			if j>0:c.post(prev,next,.022 if i%3 else .037,"162022",M.STEEL)
			prev=next
	for i:int in 3:
		var prev:=Vector3.ZERO
		for j:int in 24:
			var t:=j/23.
			var end:=Vector3(-4.53+9.948*t,8.661+i*.653-(1.2+.25*i)*sin(PI*t),4.834+.55*t+i*.153)
			if j:c.post(prev,end,.047,"161f21",M.STEEL)
			prev=end
	c.b(-4.49,4.62,4.58,.174,.396,.442,IRON,M.STEEL)
	c.post(Vector3(-4.49,4.62,4.53),Vector3(-3.24,4.971,4.26),.077,IRON,M.STEEL)
	c.b(-3.24,4.862,4.26,.068,.29,.068,IRON)
	for j:int in 5:c.disk(-3.24,4.785-j*.044,4.26,.121+.055*j,.046,"394f44",M.STEEL)
	c.disk(-3.24,4.524,4.26,.24,.118,"ffda87",M.BULB)
	c.pool(Vector3(-3.24,4.537,4.26),Vector2(2.86,2.86),"ffb353",.61,true)
	c.pool(Vector3(-3.24,4.507,4.26),Vector2(4.41,.145),"feb96b",.48,true)
	c.flush()
	stage.spot(Vector3(-3.24,4.5,4.26),Vector3(-3.4,.5,4.46),"ffba62",8.51,7.6,55.)
	stage.mist(Vector3(-3.26,2.34,4.5),Vector2(6.8,4.49),"ee9945",.34,.008)
