extends RefCounted
## Built in local wall coordinates. +Z faces the apartment, the inner edge
## of the wall lies at z=0. Neither open passage has an invisible backstop.
const M = preload("res://room404/world/model.gd")
const PLASTER := "E6DEC8"
const GREEN := "6E8C7A"
const STEEL := "2E5873"
const BRASS := "D4A750"
const PIPE := "4A433E"


static func segment(m: M, left: float, right: float, height: float) -> void:
	var x: float = (left+right)*.5
	var w: float = right-left
	m.b(x,height*.5,-.15,w,height,.28,GREEN,M.PAINT)
	m.b(x,(1.2+height)*.5,-.045,w,height-1.2,.09,PLASTER,M.PAINT)
	m.b(x,.60,-.043,w,1.20,.09,GREEN,M.PAINT)
	m.b(x,1.20,.006,w,.052,.016,"4F6D41")
	m.b(x,.065,.01,w,.13,.04,PIPE,M.WOOD)
	m.b(x,.13,.03,w,.019,.015,"7C482B",M.WOOD)
	m.collider("wall",x,height*.5,-.15,w,height,.30)


static func lintel(m: M, x: float, bottom: float, top: float, width: float) -> void:
	var y: float = (top+bottom)*.5
	m.b(x,y,-.15,width,top-bottom,.28,GREEN,M.PAINT)
	m.b(x,y,-.045,width,top-bottom,.09,PLASTER,M.PAINT)
	m.collider("wall",x,y,-.15,width,top-bottom,.3)


static func fixed_wall(m: M, south: bool) -> void:
	var x: float = .0 if south else -.8
	var w: float = 2.2 if south else 3.
	segment(m,-4,x-w*.5,3.6)
	segment(m,x+w*.5,4,3.6)
	lintel(m,x,3.14 if south else 2.8,3.6,w)
	m.b(0,3.57,-.10,8.25,.096,.44,"7C482B",M.WOOD)
	m.b(0,3.49,.027,8,.064,.08,"B87D4B",M.WOOD)
	for side: int in [-1,1]:
		m.b(3.97*side,1.8,-.055,.085,3.6,.32,"7C482B",M.WOOD)
	for y: float in [3.19,3.24]:
		m.b(0,y,.042,8,.031,.032,PIPE,M.STEEL)
	for i: int in 9:
		var offset: float = float(i)*.93-3.8
		m.b(offset,3.215,.047,.052,.141,.06,"B87D4B",M.STEEL)
		m.b(offset,3.245,.081,.015,.015,.01,PIPE)
	if south:
		m.b(-1.38,3.2,.09,.22,.21,.13,"9E9589",M.STEEL)
		m.b(-1.38,2.36,.04,.032,1.63,.033,PIPE,M.STEEL)
		m.b(-1.38,1.5,.064,.177,.18,.11,"D9D2C5")
		m.b(-1.38,1.52,.12,.084,.086,.067,PLASTER)
	m.flush()


static func door_surround(m: M) -> void:
	for i: int in [-1,1]:
		segment(m,.92*i-.18,.92*i+.18,2.24)
	lintel(m,0,2.24,3.14,2.2)
	m.flush()


static func north_memorial(m: M) -> void:
	# In v4 a mounted calendar occupies the old balcony door recess.
	m.b(0,1.1,-.151,1.118,2.2,.282,GREEN,M.PAINT)
	m.b(0,1.695,-.047,1.118,1,.095,PLASTER,M.PAINT)
	m.b(0,.604,-.043,1.118,1.208,.091,GREEN,M.PAINT)
	m.b(0,1.215,.006,1.118,.052,.016,"4F6D41")
	m.b(0,.065,.01,1.118,.13,.04,PIPE,M.WOOD)
	m.b(0,.13,.03,1.118,.019,.015,"7C482B",M.WOOD)
	m.b(0,1.76,.035,.83,1.17,.07,"7C482B",M.WOOD)
	m.b(0,1.76,.079,.764,1.10,.02,"C92A2A")
	m.b(0,1.676,.102,.693,.876,.03,PLASTER,M.PAINT)
	m.label("二〇〇五",0,2.204,.096,.106,PLASTER)
	m.label("福",0,1.834,.138,.403,"C92A2A").rotation.z=PI
	m.label("风 调 雨 顺",0,1.486,.138,.078,PIPE)
	for i: int in 6:
		m.b(.09*(i-2.5),1.345,.132,.056,.052,.012,"C92A2A" if i==0 else PIPE)
	m.flush()


static func shattered_edge(m: M, half_width: float, height: float) -> void:
	# Uneven plaster chips and exposed brick stay outside the navigable gap.
	for side: int in [-1,1]:
		for i: int in 14:
			var w: float = .084+.073*sin(i*5.3+side)
			var y: float = height*(i+.5)/14.
			m.b(side*(half_width+.025),y,-.094,w,.164,.293,
				"B87D4B" if i%3==0 else "9E9589",M.PAINT,6.*side)
			m.b(side*(half_width+.041),.018,-.061+.293*cos(i),w,.04,.089,
				"7C482B" if i%3==0 else "9E9589",M.PAINT,0,i*37.)
	for i: int in 19:
		m.b((i-9)*half_width*.108,height,-.14,.131,.07+.052*cos(i*2.),.326,"9E9589",M.PAINT)
	m.flush()


static func panel(m: M) -> Label3D:
	m.b(0,0,0,.63,.669,.148,STEEL,M.STEEL)
	m.b(0,0,.082,.58,.614,.073,"9E9589",M.STEEL)
	m.b(0,.188,.125,.488,.178,.031,"232126")
	var meter: Label3D = m.label("00404",.0,.193,.147,.121,"FFD27D",true)
	for i: int in 3:
		var x: float = .181*(i-1)
		m.b(x,-.067,.13,.129,.227,.038,"232126")
		m.b(x,-.243,.124,.156,.072,.022,"232126")
		m.label(["主灯","电视","香炉"][i],x,-.242,.14,.055,"FFD27D",true)
	for i: int in [-1,1]:
		for j: int in [-1,1]:
			m.b(.266*i,.289*j,.122,.022,.022,.013,PIPE,M.STEEL)
	m.collider("breaker",0,.0,.073,.67,.713,.40)
	m.flush()
	return meter


static func lever(m: M) -> void:
	m.b(0,.041,.035,.045,.109,.045,PIPE,M.STEEL)
	m.b(0,.083,.051,.114,.070,.067,"C92A2A")
	m.b(0,.086,.087,.078,.017,.012,BRASS)
	m.flush()


static func bolt(m: M) -> void:
	for i: int in 9:
		m.b(.52+.046*i,1.34-.013*sin(i*.3927),.164,.068,.03,.023,BRASS,M.STEEL,0,0,i%2*45.)
	m.b(.813,1.34,.149,.086,.153,.071,STEEL,M.STEEL)
	m.b(.813,1.34,.178,.065,.117,.042,BRASS,M.STEEL)
	m.flush()
