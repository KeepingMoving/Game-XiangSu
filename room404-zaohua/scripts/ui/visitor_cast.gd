extends RefCounted
## Local +Z faces the eye. The hall camera can see details occluded from the doorway.
const M := preload("res://room404/world/model.gd")
const DARK := "232126"
const RED := "C92A2A"
const STEEL := "2E5873"
const GOLD := "D4A750"
const PAPER := "E6DEC8"
const PALE := "D9D2C5"
const SKIN := "DFAB83"
const HAIR := "3B2830"
const BERRY := "653957"

static func make(m: M, id: int, fake: bool, variant: int=0) -> void:
	var cloth: String = [DARK,"ECBB37",PAPER,STEEL,"A52B40","477984",DARK,"526442","765746","e0e6d9","40586b"][id]
	var tint:String={1:"eabb8d",3:"c4947d",6:"202326",7:"bd8364",8:"c2ab92",9:"c6bcae",10:"edba91"}.get(id,SKIN)
	var face := PALE if fake and id in [2,3,5] else tint
	var feet:M=m
	var hem := "33435A" if id in [1,2,5] else DARK
	for side: float in [-1.,1.]:
		var x := side*.113
		var raised:=0.095 if id==1 and variant==4 and side>0 else 0.
		m.b(x,.416,0,.182,.775,.196,hem)
		m.b(x,.175+raised,.003,.194,.06,.212,"423F43" if id==2 else hem)
		m.b(x,.084+raised,.04,.202,.11,.305,"322832")
		m.b(x,.027+raised,.04,.208,.038,.31,"715947")
		m.b(x,.102+raised,.147,.182,.048,.115,"473B43")
		m.b(x,.139+raised,.096,.116,.012,.052,PALE)
	if id==3 and fake and variant!=2:
		m.flush()
		m=m.joint("Upper",Vector3(0,.748,0)) as M
	# A four-piece coat with a dark fold and visible shoulder seams.
	var breadth: float = .518 if id==4 else .467
	var weave:int=M.FLORAL if id==4 else M.PLAID
	m.b(0,1.028,.007,breadth,.612,.298,cloth,weave)
	m.b(0,1.217,.004,breadth+.031,.192,.288,cloth,weave)
	m.b(0,1.317,.010,breadth-.028,.065,.247,cloth,weave)
	if id in [9,10] and variant==4:
		for side:float in [-1.,1.]:
			m.b(.056*side,1.281,.171,.072,.156,.023,"faf5e4" if id==9 else "6a9daa",0,side*-33.)
		if id==9:m.b(.0,1.246,.178,.041,.044,.015,"418285",M.ENAMEL)
	else:
		m.b(0,1.281,.155,.072,.113,.029,"403333")
		m.b(0,1.325,.17,.052,.047,.02,"8d5443")
	for j:int in 5:
		m.b(-.194+.098*j,.777,.16,.037,.033,.013,"44352d" if id!=4 else "772035",0,4*j)
	m.b(0,1.341,0,.401,.085,.258,cloth)
	m.b(0,.773,.01,.492,.07,.304,cloth)
	m.b(0,1.359,.01,.18,.18,.16,face)
	m.b(0,1.034,.147,.025,.566,.011,"594030" if id != 2 else PALE)
	if id!=2:
		for i in 4:
			m.b(0,1.172-.115*i,.167,.023,.023,.016,GOLD if id in [1,3,6] else DARK)
	for side: float in [-1.,1.]:
		var sleeve := face if id==2 else cloth
		m.b(.273*side,1.147,0,.154,.382,.217,sleeve,weave if id!=2 else 0,side*8.)
		m.b(.253*side,1.298,.003,.121,.105,.178,sleeve,0,side*27.)
		m.b(.314*side,1.249,.093,.038,.079,.037,"ede4c4" if id==1 else sleeve,0,side*22.)
		if id==4:
			for j:int in 3: _flower(m,side*.285,1.215-.109*j,.117)
		if id==2:
			m.b(.171*side,1.31,.17,.084,.20,.036,PALE,0,-11*side)
		m.b(.289*side,1.004,.02,.155,.052,.214,sleeve)
		m.b(.083*side,1.313,.15,.145,.074,.075,PALE if id in [3,6] else cloth,0,side*28.)
		if id in [1,3]:
			m.b(.269*side,1.14,0,.158,.055,.224,PAPER,0,side*8.)
		# Items are all held toward the door, well inside the eye's usable field.
		var hand := Vector3(.228*side,1.091,.302)
		if id==2 and side<0: hand = Vector3(-.236,1.31,.23)
		if id==2 and side>0 and fake and variant==4:hand=Vector3(.22,1.06,-.238)
		if id==4 and side<0 and fake: hand = Vector3(-.235,1.333,.27)
		if id==6: hand = Vector3(.263*side,.83,.136)
		m.post(Vector3(.29*side,1.006,.0),hand,.13,sleeve)
		m.b(hand.x,hand.y,hand.z,.128,.131,.119,face)
		for digit:int in 4:
			m.b(hand.x+.045*side,hand.y+.045-.03*digit,hand.z+.058,.077,.025,.064,"e5b089" if face==SKIN else face,0,-7.*side)
		m.b(hand.x-.047*side,hand.y+.051,hand.z+.087,.058,.071,.045,face,0,-side*26.)
		if id==4:
			for j in 3:
				_flower(m,side*(.099 if j!=1 else .15),1.239-.186*j,.153)
		if id==5:
			for i in 2:
				m.b(side*(.078+.113*i),1.041,.152,.032,.553,.013,"792E36")
		if id==7:
			m.b(side*.124,1.139,.162,.164,.137,.023,"786341",M.PLAID)
			m.b(side*.124,1.204,.179,.176,.033,.018,GOLD)
	if id==5:
		for row in 5:
			m.b(0,.823+.119*row,.161,.486,.033,.01,"323850")
	_head(m,id,fake,face,variant)
	_prop(m,id,fake,variant)
	m.flush()
	if id==6:
		m.root.scale.y = 1.2
	if id==3 and fake and variant!=2:
		feet.root.scale.y = 1.40
	if id==1 and fake and variant!=2:
		m.root.position.y = .15
	if not (id==6 and fake):
		feet.pool(Vector3(0,.008-feet.root.position.y/feet.root.scale.y,.0),Vector2(1.13,.78),DARK,.82)


static func _flower(m: M,x: float,y: float,z: float) -> void:
	m.b(x+.019,y-.033,z+.002,.046,.052,.009,"699044",0,25)
	m.b(x,y,z+.009,.077,.043,.011,"F88881")
	m.b(x,y,z+.012,.043,.086,.015,"E76F79")
	m.b(x,y,z+.021,.031,.03,.01,GOLD)


static func _head(m: M,id: int,fake: bool,skin: String,variant: int) -> void:
	if variant==4 and id in [9,10]:
		preload("res://scripts/story/visitor_heads.gd").build(m,id==9)
		return
	var hair := "807471" if id==2 else (BERRY if id==4 else HAIR)
	var head: M = m.joint("Head",Vector3(0,1.403,.01)) as M
	var ghost := skin==PALE
	var low := "a29993" if ghost else "bb7254"
	var mid := "c2bbac" if ghost else "d28a66"
	var high := "e3dfd1" if ghost else "efbb8b"
	if id==6:
		mid="25262b"
		high="23262c"
	var cheek := "c6b9b4" if ghost else ("ea8c77" if id==4 else "d89673")
	head.b(0,1.588,.012,.349,.302,.322,skin)
	head.b(0,1.557,.029,.371,.179,.254,skin)
	head.b(0,1.507,.054,.323,.135,.28,skin)
	head.b(0,1.445,.067,.277,.071,.233,mid)
	head.b(0,1.417,.082,.202,.043,.192,skin)
	head.b(0,1.418,.175,.12,.031,.039,high)
	if id!=6:
		var eyes: M=head.joint("Eyes",Vector3(0,1.573,.191)) as M
		var jaw: M=head.joint("Jaw",Vector3(0,1.457,.195)) as M
		for side:float in [-1.,1.]:
			var x:=side*.083
			head.b(side*.185,1.536,.06,.052,.096,.084,mid)
			head.b(side*.197,1.537,.102,.032,.04,.012,low)
			head.b(side*.193,1.505,.097,.037,.034,.029,high)
			head.b(side*.158,1.528,.139,.038,.104,.075,mid)
			head.b(side*.139,1.526,.174,.062,.054,.033,skin)
			head.b(side*.118,1.51,.193,.088,.039,.017,cheek)
			head.b(side*.139,1.526,.2,.043,.017,.013,high)
			head.b(side*.082,1.522,.2,.043,.012,.011,cheek)
			if id==4:
				head.b(side*.19,1.482,.108,.026,.032,.028,GOLD,M.STEEL)
				head.b(side*.195,1.491,.11,.018,.016,.02,"fff1a9")
				head.b(side*.083,1.474,.195,.012,.045,.01,mid,0,23*side)
			if id==4:
				for dot:int in 4:
					head.b(side*(.091+.018*dot),1.496+sin(dot*4.3)*.01,.205,.009,.007,.002,"d47a64")
			head.b(x,1.584,.181,.117,.073,.038,low)
			head.b(x,1.573,.197,.101,.043,.015,"76433a")
			head.b(x,1.547,.196,.103,.016,.017,mid)
			head.b(x,1.629,.184,.112,.047,.026,high)
			head.b(x,1.627,.204,.103,.023,.018,hair,0,side*(11. if (id==4 and fake) or id==3 else -8.))
			head.b(side*.143,1.622,.189,.031,.013,.023,hair,0,-side*24)
			eyes.b(x,1.572,.205,.095,.031,.013,"f8f0df")
			eyes.b(x,1.592,.212,.108,.014,.012,"3a2225",0,4.*side if id==4 else 0.)
			eyes.b(side*.076,1.573,.215,.047,.041,.013,"2e1b20")
			eyes.b(side*.076,1.56,.222,.029,.009,.009,"674133")
			eyes.b(side*.071-.009,1.58,.225,.012,.012,.008,"fffae6")
			head.b(side*.063,1.548,.202,.042,.012,.011,high)
			if id in [2,5] or (variant==4 and id==8):
				var rim:=DARK if id==5 else "82614a"
				for edge: float in [-1.,1.]:
					head.b(x,1.573+edge*.042,.237,.135,.012,.013,rim)
					head.b(x+edge*.068,1.573,.237,.011,.084,.013,rim)
				head.b(side*.169,1.59,.153,.017,.013,.174,rim,0,0.,-12.*side)
				head.b(side*.142,1.604,.247,.018,.009,.009,PAPER)
				head.b(side*.019,1.576,.237,.034,.012,.014,rim)
			if id==1:
				head.b(side*.159,1.518,.164,.032,.28,.057,"4b3c37",0,-side*13.)
				head.b(side*.091,1.395,.216,.163,.027,.049,"3c3428",0,side*14.)
				head.b(.0,1.389,.209,.104,.04,.056,"c69648")
				if side<0:
					head.b(-.171,1.546,.168,.041,.167,.092,"31393e")
					head.post(Vector3(-.164,1.523,.196),Vector3(-.112,1.472,.286),.014,"252c38")
					head.b(-.111,1.47,.291,.044,.029,.025,"253442")
			elif id==7:
				head.b(side*.059,1.481,.234,.102,.031,.028,"3f2822",0,-side*14.)
				head.b(side*.087,1.456,.212,.045,.041,.031,"4e352e",0,-side*32.)
				for j:int in 4:
					head.b(side*(.027+.023*j),1.414+.004*(j%2),.184,.013,.012,.012,"6e5144")
				head.b(side*.143,1.542,.213,.047,.008,.019,"87533b",0,side*11.)
			elif id==8:
				head.b(x,1.528,.211,.094,.019,.011,"8f6960")
				head.b(side*.159,1.578,.18,.045,.24,.073,"2b2727")
				head.b(side*.193,1.484,.139,.021,.138,.038,"41302c")
				head.b(side*.129,1.395,.21,.196,.064,.031,"3b5d56",M.PLAID,side*17.)
			if id==5:
				head.b(x,1.534,.209,.098,.018,.016,"785b62")
				if fake: eyes.b(x,1.573,.229,.087,.054,.02,"ff55cc",M.NEON)
			if id==2:
				head.b(side*.105,1.538,.209,.079,.01,.007,low,0,side*7)
				head.b(side*.073,1.479,.212,.073,.032,.031,"b2a491",0,side*-16)
				head.b(side*.056,1.487,.224,.058,.013,.014,"e2d1bb")
		head.b(0,1.556,.202,.047,.09,.048,skin)
		head.b(.009,1.561,.229,.019,.069,.009,high)
		head.b(0,1.519,.222,.066,.04,.054,skin)
		head.b(0,1.522,.246,.051,.019,.012,high)
		head.b(0,1.499,.218,.069,.013,.04,low)
		for side:float in [-1.,1.]:
			head.b(side*.037,1.512,.214,.023,.023,.026,mid)
			head.b(side*.024,1.499,.233,.017,.009,.012,"784234")
			head.b(side*.052,1.468,.209,.031,.019,.015,"713632",0,side*(21 if id in [4,8] else -11))
		head.b(0,1.462,.201,.111,.034,.017,"351821")
		head.b(0,1.479,.209,.086,.01,.015,"ab3a35" if id==4 else "8b493b")
		head.b(0,1.47,.214,.085,.011,.009,"f6e5cf")
		jaw.b(0,1.446,.218,.099,.038,.01,skin)
		jaw.b(0,1.457,.226,.094,.014,.014,"bc4b45" if id==4 else "924336")
		jaw.b(0,1.45,.23,.049,.006,.01,"f18b76")
		jaw.b(0,1.434,.208,.057,.009,.012,mid)
		if id in [2,4,7]:
			for j in 2: head.b(0,1.673+.021*j,.174,.162,.006,.006,mid)
		eyes.flush()
		jaw.flush()
	if id!=2:
		head.b(0,1.741,-.02,.398,.112,.36,hair)
		head.b(0,1.609,-.145,.4,.247,.117,hair)
		if id in [4,5] or (id==8 and variant==4):
			for i in 11:
				var x:=.035*(i-5.)
				head.b(x,1.752+.03*sin(i*.9),.156,.057,.129,.106,hair,0,-19.)
				head.b(x-.022,1.699+.023*sin(i*.9),.198,.051,.045,.051,"754367" if id==4 else "36232e",0,-24.)
	else:
		head.b(0,1.742,.014,.279,.062,.265,skin)
		head.b(0,1.779,.01,.209,.025,.203,high)
	for side:float in [-1.,1.]:
		head.b(side*.179,1.668,.009,.043,.164,.277,hair)
		head.b(side*.18,1.6,.083,.034,.098,.089,hair)
	if id==4:
		_curls(head,1.)
	if id in [1,3,6,7,8] and not (id==8 and variant==4):
		var cap:String={1:"e8b135",3:"296a84",6:"20262a",7:"d09037",8:DARK}[id]
		head.b(0,1.777,.018,.442,.103,.421,cap)
		head.b(0,1.839,.02,.381,.056,.366,cap)
		head.b(0,1.875,.021,.29,.027,.263,cap)
		head.b(0,1.73,.205,.45,.032,.191,cap)
		head.b(0,1.718,.214,.355,.019,.22,"1e3444" if id!=7 else "692f20")
		head.b(0,1.786,.239,.06,.06,.023,GOLD if id!=1 else STEEL,0,45.)
		head.b(0,1.786,.251,.044,.015,.009,PAPER)
		if id==7:
			head.b(0,1.805,.235,.189,.068,.026,"e2c47d")
			head.label("电 工",0,1.805,.256,.044,"78321a",true)
			for stripe:int in 3:
				head.b(.13*(stripe-1),1.881,.02,.026,.043,.291,"f9c459")
		if id==8:
			head.b(0,1.774,.217,.181,.071,.04,"57473b")
			head.label("2005",0,1.773,.245,.043,"d7cca6",true)
		if id==1:
			for side: float in [-1.,1.]:
				head.b(side*.185,1.898,0,.052,.139,.071,"F8D769",0,-side*19.)
		if id==8 and fake and variant!=2:
			for i in 6:
				head.b(.183+.026*sin(i*4),1.697-.035*i,.099,.098,.074,.195,"804574" if i%2 else "aa6291",0,28)
	head.flush()

static func _curls(head:M,scale_factor:float)->void:
	for j:int in 15:
		var a:=j*.287-.425
		var x:=cos(a)*.209*scale_factor
		var y:=1.598+sin(a)*.218
		var z:=.045+.026*sin(j*7.)
		var wool:String=["6a385a","714366","5e2f54"][j%3]
		head.b(x,y,z-.071,.113,.143,.328,wool,0,24.)
		for n:int in 6:
			var t:=a+n*1.047
			var dx:=x+.037*cos(t)
			var dy:=y+.038*sin(t)
			head.b(dx,dy,z+.088,.049,.047,.068,wool if n%2 else BERRY,0,27.)
			head.b(dx,dy+.019,z+.117,.041,.022,.025,"955e85" if n%3 else "824671",0,12.)
		head.b(x,y,z+.132,.033,.031,.016,"4b2444",0,17.)


static func _grip(m:M,x:float,y:float,z:float,d:float)->void:
	for i:int in 4:
		var here:=y+.048-.046*i
		m.b(x+d*.091,here,z-.004,.03,.037,.074,"d88e68",0,d*3.)
		m.b(x+d*.085,here,z+.026,.033,.034,.021,"edb185")
		m.b(x+d*.081,here+.004,z+.037,.016,.021,.004,"f2c9ac")
	m.b(x-d*.093,y+.05,z-.002,.036,.085,.052,"dda27c",0,d*13.)
	m.b(x-d*.087,y+.085,z+.019,.024,.034,.027,"edb992")

static func _phone(m: M,x: float,y: float,z: float) -> void:
	m.b(x,y,z,.177,.309,.043,DARK)
	m.b(x+.004,y,z-.009,.185,.294,.028,"463933",M.STEEL)
	m.b(x,y+.141,z+.022,.051,.005,.003,"888284")
	m.b(x+.046,y+.142,z+.022,.009,.009,.003,STEEL)
	for j:int in 4:m.b(x-.058+.006*j,y+.11+.0015*j,z+.038,.004,.005+.003*j,.003,"fff0c1")
	m.b(x+.051,y+.115,z+.038,.026,.01,.004,"d7f8ab")
	m.b(x,y-.067,z+.039,.133,.011,.006,"bd963f")
	m.b(x-.02,y-.067,z+.043,.09,.007,.005,"d45025")
	m.b(x+.027,y-.067,z+.044,.006,.013,.005,PAPER)
	m.b(x,y,z+.023,.148,.252,.012,"FFB62F",M.NEON)
	m.b(x,y+.105,z+.031,.151,.037,.009,"df3023")
	m.b(x,y+.008,z+.032,.151,.162,.008,"ffe489",M.NEON)
	m.label("就差\n0.01%\n砍一刀",x,y+.01,z+.04,.0315,"A01F13",true)
	m.b(x,y-.124,z+.036,.049,.014,.007,"8c7465")
	m.b(x,y-.087,z+.03,.111,.025,.01,RED)


static func _prop(m: M,id: int,fake: bool,variant: int) -> void:
	if variant==4 and preload("res://scripts/story/visitor_props.gd").dress(m,id,fake):return
	match id:
		1:
			m.b(0,1.061,.305,.415,.277,.285,"E9B735")
			m.b(0,1.193,.309,.444,.061,.306,STEEL)
			m.b(0,1.172,.468,.319,.053,.009,PALE,M.PLAID)
			m.label("三 〇 四",0,1.173,.478,.038,STEEL,true)
			for side:float in [-1.,1.]:
				m.b(side*.167,1.046,.454,.021,.19,.026,"cd7f30")
			m.label("麻辣烫",0,1.061,.453,.067,STEEL,true)
			if fake and variant!=1:
				for i in 7:
					m.b(.098+.049*sin(i*7),.937-.045*i,.411,.064,.053,.063,"7B345C" if i%2 else DARK,0,24.)
		2:
			for i in (6 if fake and variant!=2 else 5):
				m.b(-.33+.041*i,1.393+.012*sin(i),.267,.03,.145,.052,PALE if fake else SKIN)
			for side: float in [-1.,1.]:
				var x:= -.227+side*.051
				var lit:=fake and variant!=1
				var shell:="8a261d" if lit else "62402a"
				m.b(x,1.32,.334,.093,.083,.067,shell,M.WOOD,side*12.)
				m.b(x,1.32,.338,.069,.107,.068,shell,M.WOOD,side*12.)
				m.b(x,1.32,.37,.074,.071,.014,"cc3423" if lit else "785236",M.WOOD)
				m.b(x,1.32,.382,.047,.061,.011,"ff3823" if lit else "40271d",M.NEON if lit else M.WOOD)
				m.b(x,1.32,.389,.021,.046,.014,DARK)
				m.b(x-.01,1.341,.398,.013,.011,.009,"ffdeab" if lit else "936541")
			if variant!=4:
				m.b(.249,1.055,.385,.043,.246,.034,RED)
				m.b(.249,1.255,.385,.016,.193,.021,PALE,M.STEEL)
		3:
			var badge: M = m.joint("ID",Vector3(.092,1.244,.184)) as M
			badge.root.rotation.z = -.31 if fake and variant!=1 else 0.
			badge.b(.092,1.244,.185,.209,.094,.021,RED if fake and variant!=1 else STEEL)
			badge.label("房东亲戚" if fake and variant!=1 else "幸福物业",.092,1.245,.204,.04,PAPER,true)
			badge.flush()
			m.b(0,1.01,.362,.342,.23,.049,"6D4630")
			m.b(0,1.01,.39,.308,.21,.012,PAPER)
			m.label("抄表登记簿",0,1.032,.402,.045,STEEL,true)
			if fake:
				m.b(.348,1.031,-.105,.232,.286,.04,"26E070",M.NEON)
				m.label("¥485",.351,1.023,-.072,.072,DARK,true)
		4:
			if fake:
				# The thumb curls around the bezel, fingertips overlap the black case.
				var palm:M=m.joint("Phone",Vector3(-.232,1.302,.295)) as M
				_phone(palm,-.235,1.37,.366)
				_grip(palm,-.235,1.37,.366,-1.)
				palm.flush()
				for sign_x: float in ([-1.,1.] if variant!=1 else []):
					for h: float in [.894,1.443]:
						var claw:M=m.joint("Extra"+str(2*int(sign_x>0.)+int(h>1.)),Vector3(sign_x*.18,1.19,-.115)) as M
						var elbow:=Vector3(sign_x*.44,h-.165,-.349)
						claw.post(Vector3(sign_x*.18,1.19,-.115),elbow,.105,"8c273a",M.FLORAL)
						claw.post(elbow,Vector3(sign_x*.564,h-.024,-.238),.096,"ab3042",M.FLORAL)
						claw.b(sign_x*.527,h-.018,-.202,.145,.141,.086,SKIN)
						_phone(claw,sign_x*.531,h,-.162)
						_grip(claw,sign_x*.531,h,-.162,sign_x)
						claw.flush()
			else:
				m.disk(0,1.084,.354,.232,.105,STEEL)
				m.disk(0,1.147,.354,.256,.036,PALE)
				for i in 8:
					m.b(.139*cos(i*.785),1.189,.354+.123*sin(i*.785),.118,.092,.065,PAPER,0,.0,i*45.,12.)
		5:
			if fake:
				m.b(0,1.102,.34,.393,.239,.043,"FF55CC",M.NEON)
				m.label("996\n福报招聘官",0,1.104,.365,.054,DARK,true)
			else:
				for side: float in [-1.,1.]:
					m.post(Vector3(.231*side,1.03,.313),Vector3(.073*side,1.18,.332),.028,DARK)
					m.b(.064*side,1.188,.334,.052,.057,.055,PAPER)
					m.b(.046*side,1.221,.342,.022,.043,.02,GOLD)
		6:
			if fake and variant==2:
				m.b(.276,1.199,.003,.168,.176,.226,"7d447a",0,8.)
			if not fake:
				m.b(.276,1.199,.003,.168,.176,.226,RED,0,8.)
				m.label("夜巡",.299,1.2,.134,.044,PAPER,true)
				m.b(-.271,.65,.252,.175,.38,.159,RED)
				m.b(-.258,.831,.268,.158,.099,.133,DARK)
				m.b(-.276,.63,.338,.149,.119,.021,PAPER)
			m.b(0,1.202,.174,.074,.252,.023,"3A2B36")
		7:
			m.b(-.067,1.132,.308,.304,.201,.225,STEEL if fake else "865532")
			m.b(-.067,1.245,.328,.331,.059,.252,GOLD)
			m.label("通下水道" if fake and variant!=2 else "电工",-.071,1.153,.428,.049,PAPER,true)
			m.b(.221,1.202,.351,.027,.149,.023,PAPER)
			for k: float in [1.134,1.27]:
				m.b(.221,k,.353,.031,.028,.025,GOLD)
		8:
			if fake and variant!=1:
				for j in 6:
					m.b(.257+.028*j,.861+.06*sin(j),.14,.024,.203,.03,GOLD,M.STEEL,7.*j)
					m.b(.257+.028*j,.955+.06*sin(j),.14,.056,.053,.038,"FFE197",M.STEEL)
			else:
				m.b(-.226,1.181,.33,.052,.149,.054,PAPER)
				m.b(-.226,1.242,.33,.054,.052,.055,RED)
