extends RefCounted
## Discrete gameplay evidence; never create or remove physics bodies during a shot.
const M = preload("res://room404/world/model.gd")
const CRACK := "FF55CC"
const GREEN := "26E070"
const INK := "232126"
const WHITE := "E6DEC8"
const RED := "FF3B30"
const GOLD := "FFD27D"
const BRICKS := {
	"brick1": Vector3(-3.95,.60,1.22),
	"brick2": Vector3(1.60,.60,-3.95),
	"brick3": Vector3(2.20,.60,-3.95),
}
# Position, inward surface normal as yaw, height, text. The ceiling uses
# positive X rotation, i.e. its text faces the floor.
const TRACES := {
	"T02": [Vector3(-3.39,1.44,2.41),90.,.067,"电表双数\n五指接烟"],
	"T03": [Vector3(.0,3.57,-.93),0.,.134,"关公掉帧时，红字不可信"],
	"T04": [Vector3(.2,2.91,-3.81),0.,.137,"别替她跳广告   快转身"],
	"T08": [Vector3(.0,2.363,3.776),180.,.084,"蓝圆章才算数"],
}


static func brick(m: M, tag: String) -> void:
	m.b(0,0,.005,.401,.405,.145,INK)
	m.b(0,0,.081,.380,.370,.022,"6E8C7A",M.PAINT,-2.)
	for i: int in [-1,1]:
		m.b(.19*i,0,.097,.019,.395,.014,CRACK,M.LED,-2.)
		m.b(0,.19*i,.097,.397,.019,.014,CRACK,M.LED,-2.)
	m.b(.08,.106,.098,.023,.154,.011,CRACK,M.LED,24.)
	m.b(.12,.052,.098,.076,.02,.011,CRACK,M.LED,-16.)
	m.b(.127,-.034,.098,.022,.185,.011,CRACK,M.LED,-17.)
	m.pool(Vector3(0,0,.124),Vector2(.91,.91),CRACK,.35,true)
	m.collider(tag,0,0,.04,.422,.422,.161)
	m.flush(false)


static func cubby(m: M) -> void:
	m.b(0,0,-.03,.393,.393,.074,"4A433E",M.PAINT)
	m.b(0,0,.006,.341,.337,.012,INK)
	m.b(-.072,-.042,.018,.126,.196,.017,"B87D4B",M.PAINT,15.)
	m.b(.023,-.126,.025,.181,.061,.022,"9E9589",M.PAINT,-17.)
	m.flush()


static func trace(m: M, tag: String) -> void:
	var spec: Array = TRACES[tag]
	var h: float = spec[2]
	var w: float = h*4. if tag=="T02" else h*String(spec[3]).length()
	var writing: Label3D = m.label(spec[3],0,0,.01,h,GREEN,true)
	writing.outline_size = 7
	writing.outline_modulate = Color(INK)
	writing.rotation.z = -.026 if tag=="T08" else .03
	writing.line_spacing = 5.
	m.pool(Vector3(0,0,.0),Vector2(w*1.27,h*4.),GREEN,.18,true)
	# Wardrobe doors open in darkness, but its blocking box stays put. Put
	# the reading probe just outside the opening, aligned with the ink.
	m.collider(tag,0,0,.71 if tag=="T02" else .01,w*1.1,h*2.7,.031)


static func placard(m: M) -> Label3D:
	m.b(0,0,0,1.42,1.177,.045,"7C482B",M.WOOD)
	m.b(0,0,.029,1.359,1.132,.024,"B87D4B",M.WOOD)
	m.b(0,0,.048,1.262,1.026,.018,"C92A2A",M.PAINT)
	for side: int in [-1,1]:
		m.b(0,.462*side,.058,1.155,.013,.007,GOLD)
		m.b(.578*side,0,.058,.013,.923,.007,GOLD)
		m.b(.607*side,.486,.061,.028,.028,.019,"D4A750",M.STEEL)
	m.label("物 业 通 告",0,.316,.066,.146,GOLD,true)
	m.b(0,.194,.069,1.03,.009,.009,GOLD)
	var text: Label3D = m.label("",0,-.013,.067,.067,WHITE,true)
	text.line_spacing=5.
	m.label("幸福小区 · 4 栋",-.234,-.356,.066,.063,GOLD,true)
	m.collider("notice",0,0,.041,1.426,1.187,.105)
	m.flush()
	return text


static func message(text: String) -> String:
	var body: String = text.substr(text.find("】")+1) if text.begins_with("【") else text
	var lines: PackedStringArray = []
	for i: int in range(0,mini(body.length(),45),15):
		lines.append(body.substr(i,15))
	return "\n".join(lines)


static func seal(m: M, official: bool) -> void:
	var pigment: String = "2E5873" if official else "C92A2A"
	m.root.rotation.z = .0 if official else -.269
	if official:
		for i: int in 16:
			var x: float = .012*(i-7.5)
			var span: float = sqrt(.096*.096-x*x)
			m.b(x,0,0,.013,2*span,.015,WHITE,M.NEON)
			m.b(x,0,.008,.0125,1.76*span,.007,pigment,M.NEON)
		m.label("业委会",0,0,.017,.049,WHITE,true)
	else:
		m.b(0,0,0,.307,.153,.023,WHITE,M.NEON)
		m.b(0,0,.014,.289,.131,.013,pigment,M.NEON)
		m.label("房东代章",0,0,.024,.063,WHITE,true)
		m.label("嘻",.17,.064,.024,.104,RED,true)
	m.flush(false)


static func code(m: M) -> void:
	# A conspicuous, synthetic (non-payable) pattern.
	m.b(0,0,0,.666,.772,.035,"4F6D41")
	m.b(0,0,.02,.603,.718,.021,GREEN,M.NEON)
	for i: int in 13:
		for j: int in 13:
			var a: int = mini(i,12-i)
			var b: int = mini(j,12-j)
			var dark: bool = (i*i+3*j+i*j+3*j*j)%7>3
			if a<5 and b<5 and (i<5 or j>7):
				dark = maxi(absi(a-2),absi(b-2))!=1
			if dark:
				m.b((i-6)*.04,(j-6)*.04-.066,.038,.041,.041,.018,INK)
	m.label("公摊 485 元",0,.267,.039,.086,INK,true)
	m.pool(Vector3(0,0,.064),Vector2(1.2,1.2),GREEN,.34,true)
	m.collider("trash",0,0,0,.75,.83,.10)
	m.flush(false)


static func fifth_leg(m: M) -> void:
	m.post(Vector3(.0,.037,.384),Vector3(.0,.419,.172),.084,"C92A2A")
	m.b(.0,.038,.401,.093,.064,.159,"C92A2A")
	m.b(.0,.177,.311,.102,.043,.098,RED,M.NEON)
	m.collider("stool",0,.18,.296,.129,.37,.294)
	m.flush()


static func white_sticks(m: M) -> void:
	for i: int in 4:
		var x: float = (i-1.5)*.062
		m.b(x,1.319,.307,.023,.341,.024,WHITE,M.NEON)
		m.b(x,1.492,.307,.027,.031,.029,RED,M.NEON)
	m.flush()


static func frugal(m: M) -> void:
	m.b(0,1.345,0,.32,.16,.148,"4F6D41")
	m.b(0,1.493,0,.35,.153,.202,"4F6D41")
	m.b(0,1.542,.108,.352,.073,.038,"D4A750",M.STEEL)
	m.b(0,1.635,.01,.484,.122,.167,"D4A750",M.STEEL)
	m.b(0,1.82,0,.244,.231,.184,"C92A2A")
	m.b(0,1.97,0,.32,.093,.213,"4F6D41")
	m.b(0,2.043,0,.192,.063,.146,"4F6D41")
	for side: int in [-1,1]:
		m.b(.169*side,1.65,0,.188,.141,.175,"D4A750",M.STEEL,16.*side)
		m.b(.062*side,1.841,.11,.071,.041,.027,RED,M.NEON)
		m.b(.064*side,1.886,.122,.103,.029,.044,INK,0,21.*side)
		m.b(.064*side,1.729,.125,.141,.077,.044,INK,0,-24.*side)
	m.b(0,1.657,.131,.138,.232,.073,INK)
	m.pool(Vector3(0,1.84,.149),Vector2(.52,.235),RED,.26,true)
	m.flush()


static func fake_hand(m: M) -> void:
	# Spread all six fingertips in front of the board, clear of its lower edge.
	m.b(.336,0,0,.839,.129,.144,"D9D2C5")
	m.b(.856,-.011,0,.312,.086,.309,"D9D2C5")
	for i: int in 5:
		var z: float = float(i-2)*.073
		var length: float = .229-absf(float(i-2))*.031
		m.b(.996+length*.5,-.006,z,length,.056,.045,"D9D2C5")
		m.b(.977+length,.019,z,.041,.013,.029,WHITE)
	m.b(.977,.005,.18,.215,.054,.052,"D9D2C5",0,0,-25.)
	m.flush()


static func empty_bowl(m: M) -> void:
	m.disk(0,0,0,.17,.173,"B87D4B")
	m.disk(0,.086,0,.181,.034,WHITE)
	m.disk(0,.104,0,.163,.015,INK)
	m.root.rotation.x = .734
	m.flush()


static func payout(m: M) -> void:
	for i: int in 13:
		m.b(0,.008*i,.0,.244,.008,.142,"C92A2A" if i%2 else "B87D4B",M.PAINT,0,i*1.26)
	m.b(0,.057,0,.06,.125,.196,"D4A750")
	m.label("¥ 1,300",0,.238,.015,.092,GOLD,true)
	m.flush()


static func embers(m: M, phase: int) -> void:
	# A single batch per height band. Hand out several sizes so pixels
	# stay visible on a phone without the cost of a particle simulation.
	for i: int in 41:
		var a: float = i*2.399963+phase*1.143
		var r: float = .28+2.88*float((i+phase*11)%41)/40.
		var d: float = .013+.004*float(i%5)
		m.b(cos(a)*r,.551*sin(a*6.11),sin(a)*r,d,d*1.51,d,GOLD,M.NEON,a*32.)
	m.flush(false)
