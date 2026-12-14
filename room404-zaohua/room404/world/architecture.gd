extends RefCounted
## The four walls detach individually for the dollhouse view.
const M = preload("res://room404/world/model.gd")


static func wall(m: M, side: String) -> void:
	if side in ["north","south"]:
		var center := -2.5 if side=="north" else 0.
		_plaster(m,(-4.+center-.558)*.5,4.+center-.558)
		_plaster(m,(4.+center+.558)*.5,4.-center-.558)
		m.b(center,2.897,-.147,1.116,1.406,.292,"506554")
		m.b(center,2.897,-.045,1.116,1.406,.09,"E6DEC8",M.PAINT)
	else:
		_plaster(m,0,8.)
	m.b(0,3.57,-.1,8.25,.096,.44,"5c4034",M.WOOD)
	m.b(0,3.49,.027,8.0,.064,.08,"B99F7F",M.WOOD)
	for x in [-3.97,3.97]:
		m.b(x,1.8,-.055,.085,3.6,.32,"865E42",M.WOOD)
	# Surface-mounted conduits with ceramic saddles and junction boxes.
	for y in [3.12,3.17]:
		m.b(0,y,.042,8,.031,.032,"423D38",M.STEEL)
	for i in 9:
		var x := float(i)*.93-3.8
		m.b(x,3.145,.047,.052,.141,.06,"968571",M.STEEL)
		m.b(x,3.202,.081,.015,.015,.01,"41362E")
	var box_x: float = {"north":1.85,"east":2.3,"south":-1.35,"west":.94}[side]
	m.b(box_x,3.13,.067,.22,.20,.134,"756753",M.STEEL)
	m.b(box_x,3.13,.12,.185,.17,.05,"B8AC96",M.STEEL)
	for j in 2:
		m.b(box_x+.042*j,2.29,.04,.03,1.58,.033,"50483C",M.STEEL)
	if side != "east":
		m.b(box_x,1.46,.065,.165,.18,.107,"CAC3AB")
		m.b(box_x,1.48,.116,.075,.093,.064,"F2E5CC")
		m.b(box_x,1.43,.144,.075,.022,.016,"706456")
	if side == "north":
		for i in 3:
			m.b(-.62+i*.038,.77,.03,.025,1.38,.026,"4D382E",M.STEEL)
		m.b(-.57,1.43,.05,.18,.14,.077,"E6D7BC",M.STEEL)
		m.b(-.57,1.43,.09,.09,.074,.073,"312E2E")
		m.b(-.57,1.16,.11,.025,.6,.025,"2A282B")
		# A tiny framed mountain print.
		m.b(-1.285,2.155,.05,.72,.95,.065,"61361D",M.WOOD)
		m.b(-1.285,2.155,.089,.636,.868,.03,"CFB793",M.PAINT)
		m.b(-1.285,2.155,.104,.535,.768,.01,"A1B7AE")
		m.b(-1.179,2.369,.12,.149,.159,.017,"BD5129")
		m.b(-1.179,2.369,.127,.185,.115,.01,"BD5129")
		for j in 17:
			var ht := .21 + .16*cos(j*.365) + .077*sin(j*1.2)
			m.b(-1.541+j*.032,1.776+.5*ht,.121,.032,ht,.022,"597769")
			m.b(-1.541+j*.032,1.776+.35*(.43-ht),.133,.032,.7*(.43-ht),.016,"344B49")
		m.b(-1.285,1.8,.151,.54,.055,.021,"C1A578")
		m.label("山 河 安 康",-1.285,1.73,.151,.062,"392719")
	if side == "south":
		m.b(1.682,1.94,.07,.86,.64,.1,"695944",M.WOOD)
		m.b(1.682,1.94,.117,.82,.6,.025,"9D7046",M.WOOD)
		for i in 3:
			m.b(1.47+.21*i,1.91+.067*(i%2),.14+.008*i,.245,.35,.008,
					["EBCB96","9FC6B0","D2C5B0"][i],0,6.0*i-5)
			m.b(1.48+.21*i,2.05+.067*(i%2),.15+.008*i,.017,.022,.02,"982219")
			for j in 5:
				m.b(1.47+.21*i,1.98-.04*j+.067*(i%2),.15+.008*i,.153,.012,.006,"765847")
		m.label("物业公告",1.682,2.162,.163,.065,"FFE3A8")
	m.collider("wall",0,1.8,-.15,8,3.6,.3)
	m.flush()


static func _plaster(m: M, x: float, w: float) -> void:
	m.b(x,1.8,-.15,w,3.6,.28,"506554")
	m.b(x,2.41,-.045,w,2.38,.09,"E6DEC8",M.PAINT)
	m.b(x,.61,-.043,w,1.22,.09,"6E8C7A",M.PAINT)
	m.b(x,1.215,.006,w,.052,.016,"354B3A")
	m.b(x,.065,.01,w,.13,.04,"4A433E",M.WOOD)
	m.b(x,.13,.03,w,.019,.015,"76543E",M.WOOD)


static func landing(m: M, stairs: bool) -> void:
	# Visible only when a leaf is rotating. The room perimeter keeps its collision.
	m.b(0,-.076,-1.08,2.58,.132,2.62,"726C61",M.FLOOR_TILE)
	m.b(0,2.536,-1.08,2.58,.142,2.62,"ACA283",M.PAINT)
	m.b(0,.64,-2.373,2.58,1.28,.132,"376052",M.PAINT)
	m.b(0,1.897,-2.373,2.58,1.234,.132,"B4B6A0",M.PAINT)
	m.b(0,1.303,-2.269,2.58,.061,.1,"2A4135",M.STEEL)
	for side in [-1.,1.]:
		m.b(1.223*side,1.86,-1.173,.125,1.275,2.353,"BAC0AD",M.PAINT)
		m.b(1.223*side,.611,-1.173,.125,1.223,2.353,"567866",M.PAINT)
		m.b(1.14*side,1.224,-1.173,.09,.057,2.353,"21362E")
		m.b(.935*side,1.226,-2.173,.091,2.463,.09,"6B7064",M.STEEL)
		m.b(.944*side,2.247,-1.27,.056,.051,2.02,"463C34",M.STEEL)
	m.b(0,2.241,-2.088,.99,.159,.188,"536459",M.STEEL)
	m.b(0,2.21,-1.98,.844,.055,.053,"CCFFE5",M.NEON)
	m.pool(Vector3(0,2.19,-1.91),Vector2(1.55,.65),"A4FEC2",.32,true)
	if stairs:
		for i in 7:
			var y := .078+.139*i
			var z := -.734-.234*i
			m.b(.085,y,z,1.702,.18,.26,"666960",M.PAINT)
			m.b(.085,y+.094,z+.029,1.732,.043,.242,"A4A696",M.FLOOR_TILE)
			m.b(.825,y+.492,z,.031,.811,.026,"364636",M.STEEL)
		m.post(Vector3(.826,.91,-.679),Vector3(.826,1.804,-2.183),.06,"95502F",M.WOOD)
		m.b(-.325,1.716,-2.239,.564,.413,.039,"2D4B3F",M.STEEL)
		m.label("4  F",-.325,1.726,-2.196,.233,"CEEDD4",true)
	else:
		m.b(0,1.672,-2.168,2.026,1.422,.05,"17273C")
		for i in 13:
			var x := (i-6)*.149
			var h := .574+.33*sin(i*2.93)
			m.b(x,.982+h*.5,-2.101,.149,h,.045,"0C1526")
			m.b(x,.999+h*.7,-2.058,.068,.062,.017,"E0AB47",M.NEON)
		for j in 11:
			m.b((j-5)*.205,.609,-1.239,.036,1.242,.059,"584634",M.STEEL)
		m.b(0,1.216,-1.233,2.27,.053,.085,"90413A",M.STEEL)
	m.flush()


static func window(m: M) -> void:
	# Evening skyline through the gauze curtains, above the bed.
	m.b(0,2,.044,2.38,1.6,.065,"584743",M.WOOD)
	m.b(0,2,.085,2.2,1.4,.04,"26394A")
	for i in 19:
		var x := (i-9)*.11
		var h := .4+.34*cos(i*3.1)+.19*sin(i*1.2)
		if h > .0:
			m.b(x,1.3+h*.5,.113,.11,h,.032,"141D2C")
			if h>.31:
				m.b(x,1.48+.051*(i%3),.134,.035,.04,.008,"E2AD58",M.LED)
	for i in 9:
		m.b((i-4)*.27,2,.142,.022,1.5,.032,"3A464C",M.STEEL)
	for y in [1.28,2.29,2.72]:
		m.b(0,y,.15,2.3,.072,.071,"A1917C",M.WOOD)
	m.b(0,2,.169,.069,1.5,.06,"998269",M.WOOD)
	m.b(0,1.233,.118,2.58,.087,.238,"C5AC8B",M.WOOD)
	m.b(0,2.91,.181,2.78,.046,.046,"583420",M.WOOD)
	for direction in [-1.0,1.0]:
		m.b(direction*1.41,2.91,.181,.11,.085,.085,"AC773E",M.STEEL)
		for i in 7:
			var x: float = direction*(.775+.086*i)
			var length := 1.74 + float(i%3)*.05
			m.b(x,2.86-length*.5,.204+.042*(i%2),.088,length,.045,
					["8e4d39","be7a55"][i%2],M.FLORAL)
			m.b(x,2.878,.185,.029,.08,.064,"A4825F",M.STEEL)
			m.b(x,2.985-length,.207+.042*(i%2),.088,.08,.047,"623D36")
	m.flush()


static func door(m: M, is_green: bool) -> void:
	var panel := "365363" if is_green else "864B39"
	var rim := "182B35" if is_green else "4B2B22"
	var trim := "59727B" if is_green else "AE7353"
	var glow := "25DB6A" if is_green else "FF3724"
	for x in [-.607,.607]:
		m.b(x,1.145,-.132,.113,2.292,.349,rim,M.STEEL)
		m.b(x,1.13,.025,.096,2.265,.16,panel,M.STEEL)
		m.b(x,1.13,.116,.014,2.265,.027,trim,M.STEEL)
		for y in [.25,2.08]:
			m.b(x,y,.11,.052,.16,.052,rim,M.STEEL)
	m.b(0,2.236,.028,1.328,.117,.165,panel,M.STEEL)
	m.b(0,.034,.052,1.224,.068,.186,trim,M.STEEL)
	m.b(0,2.223,-.129,1.207,.163,.352,rim,M.STEEL)
	var casing := m
	m = casing.joint("Leaf", Vector3(.556,1.089,.065)) as M
	m.b(0,1.111,.046,1.112,2.151,.013,"152027")
	for i in 9:
		var x := float(i-4)*.122
		m.b(x,1.109,.062,.032,2.12,.044,panel,M.STEEL)
		if i%2==0:
			for y in [.38,1.95]:
				m.b(x+.051,y,.073,.126,.043,.045,trim,M.STEEL)
				m.b(x+.101,y+.033,.074,.024,.19,.042,panel,M.STEEL)
	for y in [.123,.768,1.43,2.121]:
		m.b(0,y,.082,1.134,.047,.064,trim,M.STEEL)
	m.b(0,1.09,.067,1.117,.613,.064,panel,M.STEEL)
	m.b(.192,1.22,.106,.55,.222,.027,"D5BB95",M.PAINT)
	m.label("404" if is_green else "阳台",.192,1.22,.126,.155,"4A251B")
	m.b(-.431,1.083,.123,.116,.277,.066,rim,M.STEEL)
	m.b(-.431,1.145,.173,.075,.112,.076,"AF8039",M.STEEL)
	var lever := m.joint("Lever",Vector3(-.432,1.01,.189)) as M
	lever.b(-.33,1.01,.189,.24,.044,.077,"BE9A63",M.STEEL)
	lever.b(-.244,1.01,.202,.076,.057,.084,"C09B63",M.STEEL)
	lever.flush()
	m.b(-.434,.946,.162,.024,.043,.02,"161A1C")
	m.b(0,1.55,.11,.134,.127,.051,"B78C55",M.STEEL)
	m.b(0,1.55,.14,.08,.08,.03,"161A1C")
	m.b(.014,1.56,.16,.021,.02,.02,"7DA3B1")
	m.flush()
	m = casing
	m.b(0,2.61,.013,1.08,.402,.14,"373E3A",M.STEEL)
	m.b(0,2.61,.082,1.02,.345,.042,"E3D6AB",M.STEEL)
	m.b(0,2.61,.115,.975,.302,.046,"0B532F" if is_green else "6C1815",M.NEON)
	m.label("安全出口" if is_green else "应急上报",0,2.61,.146,.194,"DCFFE3" if is_green else "FFE0CA",true)
	m.pool(Vector3(0,2.61,.16),Vector2(1.74,.68),glow,.15,true)
	m.collider("green" if is_green else "red",0,1.161,.035,1.282,2.322,.169)
	m.flush()


static func base(m: M) -> void:
	m.b(0,-.289,0,8.72,.272,8.72,"50372E",M.WOOD)
	m.b(0,-.172,0,8.76,.069,8.76,"BA8957",M.WOOD)
	m.b(0,-.095,0,8.58,.16,8.58,"78563B",M.WOOD)
	m.b(0,-.05,0,8,.10,8,"ACA092",M.FLOOR_TILE)
	m.collider("floor",0,-.118,0,8.5,.236,8.5)
	m.flush()


static func lower_floor(m: M) -> void:
	# Keep the broken shell selectable after the intact floor is hidden.
	for signum in [-1.,1.]:
		m.collider("floor",2.91*signum,-.14,0,2.18,.28,8.)
		m.collider("floor",0,-.14,2.91*signum,3.64,.28,2.18)
	m.collider("floor",0,-2.48,0,8.42,.16,8.42)
	m.b(0,-2.48,0,8.42,.16,8.42,"73695E",M.FLOOR_TILE)
	for i in 4:
		var yaw := float(i)*90.
		var dir := Vector3(0,0,-4).rotated(Vector3.UP,deg_to_rad(yaw))
		m.b(dir.x,-1.2,dir.z,8,2.4,.19,"72604D",M.PAINT,0,yaw)
	for i in 20:
		for j in 20:
			var x := float(i-10)*.4+.2
			var z := float(j-10)*.4+.2
			var t := 2.15 + .35*cos(i*2.41+j*.37)
			if Vector2(x,z).length() > t:
				m.b(x,-.14,z,.4,.28,.4,"A5988A",M.FLOOR_TILE)
			elif Vector2(x,z).length() > t-.3:
				m.b(x,-.11,z,.4,.061,.03,"613D33",M.STEEL)
	for j in 7:
		m.b(-1+j*.42,-2.16,-1.2+j*.3,.42,.47,.36,"D79E5B",M.WOOD,0,j*27)
	m.b(0,-2.35,0,2.8,.07,1.22,"BBA783")
	m.label("304  ·  装修中",0,-2.30,0,.31,"461A0A").rotation.x = -PI*.5
	m.flush()


static func lamp(m: M) -> void:
	m.disk(0,3.554,0,.149,.091,"362D26",M.STEEL)
	m.b(0,3.279,0,.025,.511,.024,"33241E")
	m.b(0,3.046,0,.075,.064,.074,"4C3523")
	m.b(0,2.98,0,.119,.083,.121,"795739",M.STEEL)
	m.b(0,2.93,0,.092,.044,.093,"D99945",M.STEEL)
	for j in 7:
		m.disk(0,2.898-.029*j,0,[.043,.059,.085,.106,.102,.078,.038][j],.029,"FFE8A3",M.BULB,7)
	m.flush(false)
