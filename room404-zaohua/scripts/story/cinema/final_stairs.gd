extends "res://scripts/story/cinema/final_stage.gd"
## 结清 · The twelve concrete treads are the clock. Plant the support foot
## on its step and let the other pass the nosing before dropping in height.
const RISE := .162
const RUN := .288
const INTERVAL := .63
const FIRST := 1.2
var hero: Actor
var cash: Node3D
var phone: Node3D
var pool: MeshInstance3D
var high: SpotLight3D

func build() -> void:
	light("648396",.52,"adccd5")
	var m := model("十二级台阶")
	m.b(0,-.094,2.131,5.,.188,6.65,"535c57",M.FLOOR_TILE)
	for j in 12:
		var y := (j+1)*RISE
		var z := -(j+1)*RUN
		m.b(0,y*.5-.01,z,1.82,y-.02,RUN,"66665e",M.PAINT)
		m.b(.0,y-.024,z+.01,1.866,.048,RUN+.018,"988c79",M.STEEL)
		for k in 3:
			m.b(0,y+.001,z+.113-.019*k,1.812,.003,.007,"484b42",M.STEEL)
		m.b(.0,y-.031,z+.171,1.829,.019,.008,"bfa870")
		if j % 3 == 0:
			m.b(.818,y+.467,z,.047,.926,.047,"313d3c",M.STEEL)
			m.b(.818,y+.071,z,.095,.142,.095,"655139",M.BRASS)
		for k in 3:
			m.b(.813,y+.428+.054*k,z-.096*k,.018,.829,.018,"354747",M.STEEL)
	m.b(0,.913,-4.86,2.71,2.062,2.54,"686c61",M.FLOOR_TILE)
	for side: float in SIDES:
		for j in 2:
			var x := .819*side
			var height := .942 if j == 0 else .197
			m.post(Vector3(x,height,.156),Vector3(x,height+2.124,-3.62),.079 if j==0 else .036,"744732" if j==0 else "364440",M.WOOD if j==0 else M.STEEL)
			if j == 0:
				m.post(Vector3(x,height-.061,.156),Vector3(x,height+2.062,-3.62),.036,"ae8351",M.BRASS)
		m.b(.821*side,.468,.122,.069,.946,.072,"30474a",M.STEEL)
		m.b(.821*side,.909,.122,.127,.142,.148,"64402c",M.WOOD)
		m.b(.821*side,1.011,.122,.086,.062,.086,"b78c52",M.BRASS)
	m.b(-1.001,2.302,-1.46,.155,6.2,9.92,"a39d83",M.PAINT)
	m.b(-.899,1.809,-1.965,.057,1.592,4.58,"436261",M.PAINT,0,0,29.35)
	m.b(-.866,2.496,-1.57,.037,.038,4.581,"553e2b",M.WOOD,0,0,29.35)
	m.b(.0,3.31,-5.691,3.81,5.75,.166,"837b66",M.PAINT)
	m.b(.0,2.44,-5.598,3.81,1.034,.031,"426866",M.PAINT)
	m.b(.0,2.971,-5.576,3.83,.029,.045,"533d32",M.WOOD)
	frame_window(m,Vector3(.25,3.798,-5.46),1.841,1.531,"5f462b")
	for i in 6:
		m.b(-.494+.29*i,3.793,-5.374,.021,1.46,.022,"4b4941",M.STEEL)
	m.b(2.424,2.23,-1.253,.186,5.954,10.93,"736456",M.PAINT)
	m.b(2.281,.782,-1.253,.141,1.571,10.93,"3d5551",M.PAINT)
	for j in 3:
		m.b(1.948+.103*j,2.43,-4.917,.087,6.132,.087,"6e4a31",M.STEEL)
	for j in 4:
		var z := -4.277+j*1.966
		m.b(2.272,2.963,z,.08,2.58,1.539,"333831",M.WOOD)
		for k in 6:
			m.b(2.214,2.959,z+.244*(k-2.5),.081,2.531,.222,"e7ac6f",M.NEON)
		m.b(2.151,2.191,z,.079,.058,1.477,"5f493a",M.WOOD)
		m.b(2.151,3.365,z,.079,.036,1.477,"5f493a",M.WOOD)
		m.b(2.197,1.638,z,.379,.127,1.829,"928268",M.PAINT)
	for i in 6:
		var y := .826+.039*i
		m.b(-.871,y,.38,.057,.021,.852,"997753" if i%2 else "533b2c",M.WOOD)
	m.b(-.871,1.73,-.741,.082,.541,.521,"314e56",M.ENAMEL)
	m.label("3F",-.82,1.738,-.741,.222,"f4c677",true,90.)
	m.b(-.87,3.713,-3.57,.045,.562,.516,"304c46",M.ENAMEL)
	m.label("4F",-.835,3.712,-3.57,.219,"e1c589",true,90.)
	m.flush()
	var landing := model("顶层")
	landing.b(-.17,4.99,-3.761,3.13,.342,.116,"635740",M.WOOD)
	landing.b(-.17,4.829,-3.761,1.458,.047,.081,"ffeca0",M.BULB)
	landing.b(-.45,2.619,-4.067,.734,1.338,.068,"6f4432",M.WOOD)
	for i in 5:
		landing.b(-.749+.149*i,2.611,-4.023,.122,1.249,.061,"895438",M.WOOD)
	landing.b(-.453,2.862,-3.984,.409,.198,.034,"273f3e",M.ENAMEL)
	landing.label("404",-.453,2.859,-3.958,.131,"ffe5a3")
	landing.b(0,1.955,3.065,4.89,4.151,.127,"65858b",M.PAINT)
	landing.b(0,.496,2.986,4.89,1.05,.061,"36585e",M.PAINT)
	landing.b(0,1.034,2.95,4.89,.063,.061,"5c3c29",M.WOOD)
	landing.b(.052,1.655,2.915,1.934,2.832,.04,"f5b279",M.NEON)
	for i in 8:
		landing.b(-.875+i*.26,1.657,2.863,.034,2.951,.065,"484b4a",M.STEEL)
	for i in 4:
		landing.b(.047,.384+i*.875,2.863,2.013,.046,.095,"383e3f",M.STEEL)
	landing.b(.635,1.444,2.792,.616,.374,.049,"17433c",M.ENAMEL)
	landing.label("出　口",.635,1.444,2.752,.138,"ffdb9a",true,180.)
	landing.flush()
	mist(Vector3(.051,1.511,1.945),Vector2(2.15,3.4),"ffc077",.286,.291)
	high = spot(Vector3(.777,4.08,-2.648),Vector3(-.451,1.542,-2.44),"ffd5a2",4.568,6.31,42.)
	spot(Vector3(2.027,3.227,1.045),Vector3(-.398,.754,-.241),"ffd597",6.4,6.,39.)
	lamp(Vector3(-.627,2.122,-1.204),"68b3c1",1.62,4.6)
	lamp(Vector3(.911,1.096,-.86),"ff9d58",1.51,3.4)
	lamp(Vector3(-.382,1.756,1.143),"7dabc4",1.78,3.1)
	for j in 3:
		mist(Vector3(.57,2.174+j*.498,-.884-j*1.154),Vector2(2.944,4.14),"ffc483",.21,-.83)
	dust(Vector3(0,1.97,-1.393),Vector3(1.88,3.5,4.8))
	hero = Actor.new(self, Actor.HERO, Vector3.ZERO)
	var receiver := model("旧手机",Vector3.ZERO,0.,hero.root)
	phone = receiver.root
	receiver.b(0,0,0,.021,.158,.079,"1c262a",M.ENAMEL)
	receiver.b(-.013,.0,.0,.011,.143,.071,"2e393b",M.STEEL)
	receiver.b(-.021,.051,-.019,.008,.023,.023,"131a1d",M.ENAMEL)
	receiver.b(-.026,.051,-.02,.003,.01,.011,"4c7281",M.ENAMEL)
	receiver.b(-.01,-.047,.044,.044,.029,.026,"e4a077",M.SKIN,-7.)
	receiver.b(-.013,-.041,.057,.017,.014,.006,"f5c399",M.SKIN,-7.)
	receiver.flush()
	var bills := model("退押",Vector3(.0,.009,.067),11.,hero.hand(true))
	cash = bills.root
	for i in 9:
		bills.b(.0,.001*i,.002*i,.156,.001,.074,"c4705c" if i%2 else "f3b392",0,0,-i*2.)
	write(bills,"100",Vector3(.029,.013,.019),.026,"922c27")
	bills.flush()
	pool = m.pool(Vector3.ZERO,Vector2(.621,.32),"100d0c",.8)

func _foot(index: int) -> Vector3:
	return Vector3(0.,RISE,-RUN)*clampi(12-index,0,12)

func direct() -> void:
	# After the twelfth impact, finish lowering the hips and trailing
	# foot to the landing. Freezing at tick 12 would leave both afloat.
	var tick := clampf((time-FIRST)/INTERVAL+1.,0.,13.)
	var base := floori(tick)
	var p := fposmod(tick,1.)
	var land := beat(8.23,8.771)
	var turn := beat(8.86,10.03)
	var listen := beat(12.54,14.28)
	var move := _foot(0).lerp(_foot(12),clampf((tick-.46)/12.,0.,1.))
	hero.root.position = move + Vector3(.043*sin(tick*PI),-.023*pow(sin(PI*p),2.),.108*land)
	hero.root.rotation.y = -.067-.457*turn-.673*listen
	hero.pose(time,.193-.188*beat(3.41,4.68)+.181*beat(5.01,5.97)-.135*turn-.126*listen,
		.112-.35*turn-.49*listen,voice(4.05,.75)+voice(10.3,2.14),.053-.059*turn,.015)
	var lower := beat(12.43,13.77)
	var wrist := Vector3(-.149-.097*lower,1.474-.504*lower,.041+.206*lower)
	hero.reach(false,wrist,Vector3(-1.47+.86*lower,1.476,-.069))
	phone.position = wrist+Vector3(.028,.088-.026*lower,.008+.036*lower)
	phone.rotation = Vector3(-.081+.681*lower,-.132,.064)
	hero.reach(true,Vector3(.195+.052*listen,1.071-.207*turn,.286+.062*sin(PI*tick)-.145*turn),Vector3(.3+.52*turn,-.26,.59))
	for j in 2:
		var fixed := (base+j)%2 == 0
		var leg := _foot(base)
		if not fixed:
			# Lead with the knee. The heel passes the nosing before the
			# sole comes down, including the short first and last strides.
			var previous := _foot(base-1)
			var next := _foot(base+1)
			leg.z = lerpf(previous.z,next.z,smoothstep(.03,.78,p))
			leg.y = lerpf(previous.y,next.y,smoothstep(.12,.985,p))
		var lift := 0. if fixed else sin(PI*p)
		leg.y += lift*.14
		var sole := leg-move + Vector3(.107*(1.-2.*j),.023*pow(sin(PI*p),2.),.082*(2.*j-1.)*land)
		hero.step(j==0,sole,lift*.15)
	pool.position = _foot(base)+Vector3(0,.003,.192*land)
	var v := hero.root.position
	if time < 3.22:
		var q := glide(.0,3.22)
		shoot(Vector3(.553-.249*q,1.392+.32*q,1.884-.554*q),v+Vector3(0,1.066+.19*q,0),35.-9.*q,-.083+.052*q)
	elif time < 5.71:
		var q := glide(3.22,5.71)
		shoot(v+Vector3(-.565+.311*q,1.721,.878+.032*q),v+Vector3(-.059,1.562,.081),27.+q)
	elif time < 8.86:
		var q := glide(5.71,8.86)
		shoot(v+Vector3(.492-.213*q,.315+.146*q,1.042),v+Vector3(.011,.219,.023),29.-q,.046)
	elif time < 12.88:
		var q := glide(8.86,12.88)
		shoot(Vector3(-.682+.412*q,1.45+.157*q,1.514-.436*q),v+Vector3(-.102,1.53,.072),26.-3.*q)
	else:
		var q := glide(12.88,16.)
		# Move up with the flight, keeping the camera clear of the step
		# nosings during the last pullback, including the held credit frame.
		shoot(Vector3(.373+.201*q,1.793+.963*q,-2.105-1.282*q),Vector3(-.127,1.287,.292),39.+3.*q)
