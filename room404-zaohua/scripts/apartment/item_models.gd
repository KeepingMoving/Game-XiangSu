extends RefCounted
## Each prop is authored at room scale with a base pivot. The hand uses the same geometry.
const M=preload("res://room404/world/model.gd")
const RED:="c52e26"
const RIM:="8b1d1b"
const DARK:="332928"
const TAN:="bc9353"
const BONE:="eedeb9"
const MILK:="f2ead6"
const BLUE:="264f65"
const SKIN:="e6a37e"
const GREEN:="456c48"

static func build(m:M,item:String,units:int=1)->void:
	match item:
		"thermos": _thermos(m)
		"noodles","hot": _noodles(m,item=="hot")
		"mop": _mop(m)
		"incense","white":
			for i:int in range(units):
				var x:float=.019*(i-(units-1)*.5)
				m.b(x,.171,0,.011,.339,.011,RED if item=="incense" else MILK,0,-i*1.4)
				m.b(x,.049,0,.009,.098,.009,TAN,M.WOOD)
				m.b(x+.004*i,.342,0,.013,.012,.013,DARK)
			m.b(0,.107,0,maxf(.03,units*.02),.028,.019,TAN,M.BRASS)
		"smoke":
			m.b(0,.066,.0,.088,.133,.044,RIM)
			m.b(0,.07,.023,.088,.102,.003,RED,M.ENAMEL)
			m.b(0,.098,.024,.076,.004,.004,TAN,M.BRASS)
			m.b(0,.016,.024,.084,.005,.004,TAN,M.BRASS)
			m.label("华 子",0,.069,.027,.029,BONE,true)
			m.b(0,.129,.0,.085,.025,.044,MILK)
			for i:int in 5:
				var y:=.15+.008*sin(i*5.)+.014*(i%2)
				m.b(.015*(i-2),y,0,.013,.054,.013,MILK)
				m.b(.015*(i-2),y+.026,0,.013,.027,.013,TAN)
		"money":
			for k:int in 5:
				m.b(.003*sin(k),.057,.005*k,.231,.114,.005,["a68a57","c6a073","dfc489"][k%3],0,k-2.)
			m.b(0,.058,.023,.209,.095,.003,"725234")
			m.b(0,.058,.025,.203,.088,.002,"d2b582")
			m.b(.062,.057,0,.023,.119,.062,RIM)
			m.label("天地银行",-.024,.081,.029,.021,DARK,true)
			m.label("100000000",-.024,.039,.03,.024,RIM,true)
		"tape":
			for i:int in 24:
				var t:=i*TAU/24.
				m.b(.069*cos(t),.093+.069*sin(t),0,.034,.022,.056,DARK,M.ENAMEL,rad_to_deg(t))
				m.b(.049*cos(t),.093+.049*sin(t),0,.006,.016,.055,BONE,0,rad_to_deg(t))
			m.b(.086,.057,0,.012,.11,.055,DARK,0,-12.)
		"driver":
			m.b(0,.067,0,.046,.135,.049,RED,M.ENAMEL)
			for i:int in 4: m.b(0,.026+i*.019,0,.049,.007,.052,RIM)
			m.b(0,.135,0,.053,.017,.053,BLUE,M.ENAMEL)
			m.b(0,.216,0,.014,.163,.014,"bcb9ab",M.STEEL)
			m.b(0,.299,0,.014,.03,.005,"a7aca8",M.STEEL)
			m.b(0,.299,0,.005,.03,.014,"a7aca8",M.STEEL)
		"dumpling":
			m.disk(0,.026,0,.103,.039,BONE,M.ENAMEL)
			m.disk(0,.065,0,.143,.054,MILK,M.ENAMEL)
			m.disk(0,.095,0,.161,.018,BLUE,M.ENAMEL)
			m.disk(0,.106,0,.153,.011,MILK,M.ENAMEL)
			for j:int in 9:
				var x:=.11*cos(j*.899) if j<7 else .02
				var z:=.11*sin(j*.899) if j<7 else .043*(-1 if j==7 else 1)
				m.b(x,.125,z,.075,.034,.05,"f2e1b9",M.ENAMEL,0,-j*56.)
				for i:int in 3:m.b(x+.015*(i-1),.146,z,.016,.013+.012*(i%2),.021,"faf4de",0,9.*(i-1))
	m.flush(false)

static func _thermos(m:M)->void:
	# Swan neck, folded wire bale, floral enamel, cork stopper, and a deep red cup.
	m.disk(0,.02,0,.103,.042,"512b28",M.ENAMEL)
	m.disk(0,.046,0,.108,.017,"cda65f",M.BRASS)
	m.disk(0,.236,0,.108,.37,RED,M.ENAMEL,17)
	m.disk(0,.37,0,.11,.013,TAN,M.BRASS)
	m.disk(0,.428,0,.101,.021,RIM,M.ENAMEL)
	m.disk(0,.453,0,.084,.03,"d0b785",M.STEEL)
	m.disk(0,.477,0,.062,.021,"66543c",M.STEEL)
	m.disk(0,.506,0,.059,.047,"b48a54",M.WOOD)
	m.disk(0,.538,0,.063,.017,"d7a260",M.WOOD)
	for y:float in [.138,.375]:
		m.b(.137,y,0,.094,.039,.052,RIM,M.ENAMEL)
		m.b(.134,y,.029,.021,.021,.01,TAN,M.BRASS)
	m.b(.18,.266,0,.035,.224,.051,RIM,M.ENAMEL)
	m.b(.181,.254,0,.041,.151,.053,"6c3425",M.ENAMEL)
	for i:int in 6:
		m.b(-.115,.129+.042*i,0,.011,.016,.041,"e1b67a",M.BRASS)
	for i:int in 5:
		var a:=TAU*i/5.
		m.b(.037*cos(a),.237+.036*sin(a),.104,.039,.041,.009,BONE,M.ENAMEL,rad_to_deg(a))
	m.b(0,.239,.113,.034,.034,.008,"ffd474",M.BRASS,45.)
	m.b(-.024,.184,.11,.022,.051,.007,GREEN,0,38.)
	m.b(.025,.179,.11,.022,.049,.007,GREEN,0,-35.)
	m.b(0,.33,.108,.085,.037,.008,"8c221f")
	m.label("双 喜",0,.331,.115,.022,BONE,true)
	m.b(-.073,.257,.083,.009,.186,.005,"f39565")

static func _noodles(m:M,hot:bool)->void:
	m.disk(0,.012,0,.113,.023,MILK)
	for j:int in 6: m.disk(0,.036+j*.024,0,.116+.005*j,.025,RED if j in [1,2,3,4] else "eda849",M.ENAMEL,15)
	m.disk(0,.172,0,.149,.018,MILK,M.ENAMEL)
	m.b(0,.101,.136,.184,.068,.006,RIM)
	m.label("红烧牛肉面",0,.101,.143,.031,"ffeeb9",true)
	if not hot:
		m.disk(0,.184,0,.149,.007,RED,M.ENAMEL,17)
		m.b(.097,.19,.1,.057,.007,.052,TAN,0,0,38.)
		m.disk(0,.192,0,.092,.004,"edb537")
		m.disk(0,.195,0,.071,.005,RED)
	else:
		m.disk(0,.184,0,.132,.007,"814323",M.WATER)
		for j:int in 65:
			var a:=j*2.398
			var r:=.113*sqrt((j+1.)/65.)
			var colour:=GREEN if j%7==0 else (RIM if j%9==0 else "f2c876")
			m.b(r*cos(a),.193+.003*sin(j*4.),r*sin(a),.032 if j%7 else .019,.012,.015,colour,0,0,j*49.)
		for side:int in [-1,1]:m.b(.014*side+.063,.278,-.047,.012,.272,.012,"ddb06b",M.WOOD,-21+side*4.,0,20.)

static func _mop(m:M)->void:
	m.b(0,.813,0,.043,1.45,.041,"b58053",M.WOOD)
	m.b(0,1.492,0,.05,.124,.054,RIM)
	m.b(0,1.561,0,.054,.023,.057,"674730")
	m.b(0,.182,0,.12,.078,.092,BLUE,M.STEEL)
	for j:int in 23:
		var t:=TAU*j/23.
		var b:=Vector3(cos(t)*.148,.033+.009*sin(j),sin(t)*.118)
		var from:=Vector3(cos(t)*.046,.162,sin(t)*.032)
		var shade:String=["b2a78f","746f65","a29d8d","d5c49e"][j%4]
		m.post(from,b,.036,shade,M.PLAID)
		m.b(b.x,.019,b.z,.094,.032,.038,shade,M.PLAID,0,-rad_to_deg(t))
	for j:int in 3:m.b(0,.219+.015*j,0,.075,.011,.076,"a09683",M.STEEL)
