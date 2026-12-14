extends RefCounted
## Local forward is +Z. Each figure is a separate movable voxel assembly.
const M = preload("res://room404/world/model.gd")


static func general(m: M) -> void:
	# Robe, split hem, brass dragon pauldrons and a three-layer beard.
	for side in [-1.,1.]:
		m.b(side*.098,1.297,.005,.117,.091,.152,"281E1B")
		m.b(side*.101,1.355,.022,.124,.073,.135,"AC7434",M.STEEL)
		m.b(side*.112,1.427,.004,.162,.156,.153,"265937",0,side*9.)
		m.b(side*.12,1.395,.084,.024,.155,.028,"EDB340",M.STEEL,side*9.)
	m.b(0,1.555,0,.357,.199,.201,"2E6138")
	m.b(0,1.51,.085,.368,.074,.066,"AA4420")
	m.b(0,1.515,.127,.088,.083,.023,"EEB540",M.STEEL)
	m.b(0,1.514,.147,.048,.048,.021,"865421",0,45.)
	m.b(0,1.65,.011,.361,.14,.19,"B5762C",M.STEEL)
	for side in [-1.,1.]:
		for i in 4:
			m.b(side*(.202+.009*i),1.721-.034*i,.042,.121,.031,.187,
					["D19430","F7C259","CA812A","AB5720"][i],M.STEEL,side*21.)
		m.b(side*.207,1.569,.063,.094,.119,.127,"236139")
		m.b(side*.187,1.522,.105,.079,.078,.073,"DA4823")
	m.post(Vector3(-.256,1.296,.142),Vector3(-.303,1.89,.148),.022,"AA531B",M.WOOD)
	m.b(-.297,1.867,.142,.053,.101,.044,"C6953E",M.STEEL)
	m.b(-.336,1.947,.147,.079,.149,.023,"CAC3AC",M.STEEL,17.)
	m.b(-.353,2.026,.147,.033,.069,.022,"E8DEB7",M.STEEL,37.)
	m.b(0,1.843,.022,.253,.223,.187,"962016")
	m.b(0,1.822,.103,.206,.187,.104,"D33319")
	m.b(0,1.817,.158,.051,.047,.041,"F05724")
	for side in [-1.,1.]:
		m.b(side*.064,1.862,.158,.081,.026,.022,"1F1513",0,side*17.)
		m.b(side*.064,1.843,.16,.057,.013,.017,"FFE1A8",0,side*17.)
		m.b(side*.056,1.843,.169,.018,.018,.012,"211B1B")
		m.b(side*.069,1.778,.167,.108,.043,.038,"241E1C",0,-side*24.)
		m.b(side*.092,1.709,.177,.037,.153,.051,"181815",0,side*12.)
	for i in 7:
		var length := .23-absf(3.-i)*.031
		m.b((i-3)*.021,1.758-length*.5,.15,.026,length,.045,
				["211917","302526","171611"][i%3])
	m.b(0,1.945,.017,.267,.072,.211,"316337")
	m.b(0,1.978,-.025,.198,.076,.188,"387341")
	m.b(0,1.927,.122,.272,.026,.039,"DEA32A",M.STEEL)
	m.b(0,1.948,.156,.044,.052,.022,"C8290C")
	m.flush()


static func pixel_general(m: M) -> void:
	m.b(0,1.383,0,.328,.236,.202,"36492C",0,-13.)
	m.b(.044,1.624,.017,.231,.224,.218,"AA2D1A",0,11.)
	m.b(-.013,1.764,.014,.273,.093,.196,"233A25",0,-9.)
	m.b(0,2.027,.185,.692,.177,.031,"161F3A")
	m.label("省电模式  ·  3 FPS",0,2.026,.213,.072,"77DCFF",true)
	m.flush()


static func tv_resident(m: M) -> void:
	m = m.joint("Torso",Vector3(0,1.217,.368)) as M
	m.b(0,1.175,.424,.382,.365,.189,"E4DBCD",0,0,0,14.)
	m.b(0,1.266,.48,.437,.158,.148,"F5EDE0")
	for side in [-1.,1.]:
		var x: float = side*.235
		m.post(Vector3(x*.74,1.28,.49),Vector3(x*1.24,1.045,.593),.122,"DCD4C9")
		var arm := m.joint("Left" if side<0 else "Right",Vector3(x*1.24,1.057,.599)) as M
		arm.post(Vector3(x*1.24,1.057,.599),Vector3(x*.92,.843,.765),.097,"F1EEE1")
		arm.b(x*.92,.8,.753,.093,.097,.086,"DAB99B")
		for j in 4:
			arm.b(x*.92+(j-1.5)*.023,.739-.019*sin(j),.77,.017,.086,.022,"E6CEAF")
		arm.flush()
	m.flush()
	m = m.joint("Head",Vector3(0,1.266,.602)) as M
	m.b(0,1.291,.602,.262,.291,.211,"1C191D")
	m.b(0,1.266,.673,.211,.233,.12,"E4D7C0")
	var mouth := m.joint("Mouth",Vector3(.013,1.224,.74)) as M
	mouth.b(.013,1.206,.74,.067,.036,.012,"42141B")
	mouth.b(.013,1.187,.745,.049,.009,.008,"983837")
	mouth.flush(false)
	articulate(mouth.root,0.)
	m.b(.037,1.298,.74,.035,.025,.009,"301B1D")
	m.b(0,1.425,.625,.237,.096,.216,"15151B")
	for i in 13:
		var x := float(i-6)*.026
		var length := .117 if absf(x)<.057 else .426+.123*sin(i*4.25)
		if i == 4:
			length=.374
		m.b(x,1.437-length*.5,.729-absf(x)*.3,.029,length,.061,
				["14141A","1F1E26","262733","181821"][i%4])
	m.flush()


static func vip(m: M, ending := false) -> void:
	m.collider("tv",0,2.369,.104,1.89,.745,.078)
	m = m.joint("Billboard",Vector3(0,2.37,.1)) as M
	m.b(0,2.369,.047,1.923,.746,.097,"80561B")
	m.b(0,2.369,.101,1.875,.684,.032,"F2B234",M.NEON)
	for s in [-1.,1.]:
		for signum in [-1.,1.]:
			m.b(.909*s,2.369+.317*signum,.128,.081,.081,.033,"FFD678",M.NEON)
	m.b(0,2.369,.127,1.83,.641,.036,"2E1E13")
	m.b(0,2.012,.134,.402,.185,.083,"FFB529",M.NEON)
	m.label("VIP",0,2.012,.184,.125,"402411",true)
	m.label("已续费连续包月" if ending else "非会员观看惊吓",0,2.523,.155,.208,"FFE5A3",true)
	m.label("本月仅需 15 元" if ending else "需等待 119 秒",0,2.263,.155,.211,"FFCB5C",true)
	m.pool(Vector3(0,2.36,.171),Vector2(2.65,1.15),"FFA023",.095,true)
	m.flush(false)


## The hinge sits at the upper lip. All positions are absolute samples, so a
## paused, repeated or skipped line cannot accumulate offsets on the head.
static func articulate(joint: Node3D, opening: float) -> void:
	joint.scale = Vector3(1.0-.137*opening,.22+.99*opening,1.)


static func face(m: M, skin: String, hair: String, kind: String) -> void:
	var aunt := kind in ["landlord","neighbor"]
	var elder := kind == "elder"
	m.b(0,.039,0,.461,.402,.393,skin,M.SKIN)
	m.b(0,-.022,.014,.494,.243,.373,skin,M.SKIN)
	m.b(0,-.124,.045,.443,.156,.314,skin,M.SKIN)
	m.b(0,-.248,.088,.274,.083,.239,skin,M.SKIN)
	m.b(0,-.162,.101,.378,.175,.217,skin,M.SKIN)
	m.b(0,.227,0,.521,.105,.431,hair)
	for side in [-1.,1.]:
		m.b(side*.254,-.042,.018,.073,.116,.084,skin,M.SKIN)
		m.b(side*.255,-.04,.067,.039,.06,.018,"c68260",M.SKIN)
		m.b(side*.164,-.123,.186,.092,.103,.058,skin,M.SKIN)
		m.b(side*.106,.019,.198,.143,.111,.026,"BD765A",M.SKIN)
		m.b(side*.109,-.045,.214,.103,.023,.015,"D99673",M.SKIN)
		m.b(side*.112,-.038,.228,.092,.01,.009,"edbe95",M.SKIN)
		m.b(side*.103,.036,.225,.119,.014,.021,"322226",0,side*6.)
		m.b(side*.066,.111,.208,.101,.027,.014,"F3C8AA",M.SKIN)
		m.b(side*.177,.025,.208,.04,.01,.011,"AA694D",M.SKIN,side*14.)
		m.b(side*.179,-.085,.207,.098,.043,.029,"EC8066" if aunt else "D88C73",M.SKIN)
		m.b(side*.154,-.073,.223,.049,.017,.008,"F2A384",M.SKIN)
		m.b(side*.207,-.066,.219,.034,.015,.008,"D9906E",M.SKIN)
		m.b(side*.105,.007,.206,.124,.046,.036,"FFF2D9")
		m.b(side*.092,.008,.226,.061,.051,.021,"261A1B")
		m.b(side*.093,-.011,.238,.039,.012,.011,"835039")
		m.b(side*.088,.021,.241,.017,.016,.011,"FFF1DA")
		if not aunt:
			m.b(side*.111,.069,.212,.152,.031,.028,hair,0,side*6.)
		m.b(side*.237,.111,.101,.061,.216,.22,hair)
		if aunt:
			m.b(side*.257,-.119,.068,.059,.065,.059,"eeb865",M.BRASS)
			m.b(side*.247,-.108,.102,.026,.031,.012,"ffe1b1")
			m.b(side*.103,-.145,.221,.018,.064,.008,"BE6E53",M.SKIN,side*27.)
			m.b(side*.083,-.119,.223,.026,.015,.011,"D88D66",M.SKIN)
			m.b(side*.232,-.121,.153,.033,.063,.036,"C0795D",M.SKIN)
			var brow := m.joint("BrowL" if side<0 else "BrowR",Vector3(side*.111,.069,.212)) as M
			brow.b(side*.111,.069,.212,.152,.031,.028,hair)
			brow.flush()
	m.b(0,-.019,.22,.06,.137,.068,"de9874",M.SKIN)
	m.b(-.009,-.012,.258,.026,.108,.014,"f2bd95",M.SKIN)
	m.b(0,-.062,.243,.073,.061,.062,"df9b76",M.SKIN)
	m.b(0,-.084,.238,.118,.037,.051,"C47C5A",M.SKIN)
	m.b(0,-.068,.279,.04,.019,.012,"efb38e",M.SKIN)
	for side:float in [-1.,1.]:
		m.b(side*.039,-.094,.266,.025,.012,.011,"763f31")
	m.b(0,-.237,.213,.134,.023,.009,"e7ab8b",M.SKIN)
	if aunt:
		m.b(0,-.143,.23,.154,.021,.024,"AF3140")
		m.b(.163,-.142,.219,.014,.014,.009,"44282c")
	var lip := -.161 if elder else -.146
	var mouth := m.joint("Mouth",Vector3(0,lip,.219)) as M
	mouth.b(0,lip-.032,.219,.169,.064,.026,"48151E")
	mouth.b(0,lip-.017,.234,.13,.017,.011,"F7E7C1")
	mouth.b(0,lip-.065,.228,.129,.017,.016,"B74847" if aunt else "94352D")
	mouth.flush(false)
	articulate(mouth.root,0.)
	if aunt:
		var lids := m.joint("Lids",Vector3(0,.01,.246)) as M
		for side in [-1.,1.]:
			lids.b(.103*side,.01,.244,.135,.072,.014,skin,M.SKIN)
			lids.b(.103*side,-.002,.25,.102,.013,.011,"442621")
		lids.flush()
	if not elder:
		for i in 11:
			var x := float(i-5)*.05
			m.b(x,.206+.04*sin(i*.55),.208,.059,.137,.094,hair,0,-13.)
	else:
		m.b(0,.233,.009,.369,.108,.343,skin)
		m.b(0,.166,.211,.211,.014,.01,"BF896D")
		m.b(0,.134,.211,.211,.014,.01,"C79477")
		m.b(0,-.137,.247,.209,.042,.029,"DFD7C1")
	if aunt:
		for i in 23:
			var phase := (i-11)*.191
			var x := .32*sin(phase)
			var y := .317*cos(phase)+.027
			var shade: String = ["4D2B43","66384F","593657","3B243E","714362"][i%5]
			var depth := .019*sin(i*2.153)
			m.b(x,y,-.032+depth,.135,.139,.359,shade,0,i*17.)
			m.b(x*.913,y*.95,.151+depth,.108,.118,.177,shade,0,i*11.)
			m.b(x*.97,y+.032,.198+depth,.073,.065,.093,"805071",0,21.)
			m.b(x*.965-.015,y+.036,.243+depth,.021,.03,.013,"a67485",0,26.)
		if kind=="neighbor":return
		# A little gilt peony pin distinguishes the landlady from the neighbor.
		for i:int in 6:
			m.b(-.267+.039*cos(i*TAU/6.),.201+.037*sin(i*TAU/6.),.265,.044,.048,.021,"aa2635",M.ENAMEL,30.*i)
		m.b(-.267,.201,.286,.038,.038,.02,"ffc682",M.BRASS)


static func noodle_worker(m: M, fake: bool) -> void:
	if fake:
		m.b(0,1.082,.132,.661,.859,.038,"1C1B20")
		m.flush()
		var chest := m
		m = chest.joint("Head",Vector3(0,1.483,.172)) as M
		m.b(0,1.487,.172,.456,.519,.094,"151118",0,90.)
		m.b(.031,1.485,.218,.421,.413,.075,"C7BBA7",0,90.)
		for j in [-.103,.103]:
			m.b(.119,1.484+j,.259,.071,.09,.024,"230E10")
			m.b(.121,1.484+j,.279,.026,.029,.012,"FF210F",M.NEON)
		m.flush()
		m = m.joint("Smile",Vector3(-.082,1.484,.272)) as M
		for j in 11:
			var x := -.103+absf(j-5)*.0083
			m.b(x,1.484+.029*(j-5),.271,.112,.031,.037,"951414")
			m.b(x+.031*(1.-(j%2)*2.),1.484+.029*(j-5),.291,.041,.031,.021,"FBDFC2")
		m.flush()
		m = chest.joint("Arms",Vector3(0,1.12,.147)) as M
		for side in [-1.,1.]:
			m.post(Vector3(side*.232,1.12,.14),Vector3(side*.299,.921,.48),.116,"1E191D")
			m.b(side*.307,.964,.509,.121,.132,.087,"111017")
			for j in 4:
				m.b(side*.307+(j-1.5)*.028,1.081,.521,.019,.132,.037,"1E181D",0,(1.5-j)*6)
		m.flush()
		return
	m.b(0,.463,.15,.59,.11,.102,"BC2418")
	for side in [-1.,1.]:
		m.b(side*.241,.322,.14,.073,.203,.056,"B1211A")
		m.b(side*.119,.51,.174,.127,.52,.108,"2B3744")
	m.b(0,.972,.152,.495,.51,.086,"D7D6C5")
	m.b(0,1.081,.209,.061,.287,.051,"334760")
	m.post(Vector3(-.217,1.118,.156),Vector3(-.291,.91,.225),.107,"B7CBD0")
	m.post(Vector3(.217,1.118,.156),Vector3(.319,.937,.209),.107,"B7CBD0")
	m.b(.311,1.029,.277,.142,.218,.044,"282428",0,-7.)
	m.b(.311,1.029,.304,.116,.184,.026,"5998BE",M.LED,-7.)
	m.flush()
	m = m.joint("Bowl",Vector3(-.097,.934,.254)) as M
	m.b(-.097,.934,.254,.239,.229,.181,"A52617")
	m.b(-.097,1.058,.254,.271,.029,.216,"EFC77D")
	m.b(-.229,.954,.263,.084,.09,.084,"D0A383")
	for j in 3:
		m.b(-.204,.937+.027*j,.316,.069,.02,.054,"E4B990")
	m.label("红烧",-.097,.948,.356,.072,"FFDA65")
	m.flush()
	var strands := m.joint("Strands",Vector3(-.07,1.058,.289)) as M
	for i in 4:
		strands.b(-.098+.019*i,1.149,.289,.012,.154+.026*i,.013,"E8CB74")
	strands.flush()
	m = m.joint("Sticks",Vector3(-.138,1.127,.309)) as M
	m.b(-.154,1.127,.304,.071,.074,.063,"D7AE83")
	m.b(-.021,1.166,.301,.281,.017,.018,"7E492B",M.WOOD,18.)
	m.b(-.002,1.178,.315,.281,.016,.018,"7E492B",M.WOOD,8.)
	m.flush()


static func landlord(m: M) -> void:
	var red := "A52733"
	var dark := "781C2B"
	var support := m
	support.collider("boss",0,1.38,.062,1.25,2.76,.782)
	m = support.joint("Coat",Vector3.ZERO) as M
	var board := m.joint("Offer",Vector3(-.662,1.443,.18)) as M
	var torch := m.joint("Point",Vector3(.662,1.443,.18)) as M
	for side in [-1.,1.]:
		m.b(side*.209,.131,.112,.322,.232,.477,"331B1F")
		m.b(side*.21,.677,.016,.311,.953,.31,"382739")
		m.b(side*.51,1.849,.009,.283,.322,.419,red,0,-side*13.)
		m.post(Vector3(side*.56,1.869,0),Vector3(side*.656,1.441,.174),.284,red)
		var elbow := board if side<0. else torch
		elbow.post(Vector3(side*.662,1.443,.18),Vector3(side*.58,1.616,.495),.226,dark)
		elbow.b(side*.581,1.638,.536,.192,.193,.205,"DD9B79",M.SKIN)
		for k:int in 4:elbow.b(side*.567,1.704-.046*k,.634,.178,.039,.049,"E8A27B",M.SKIN)
		elbow.b(side*.491,1.674,.6,.07,.119,.071,"e5a584",M.SKIN,side*23.)
	m.b(0,1.502,0,.979,.962,.595,red,M.PLAID)
	m.b(0,1.211,0,1.016,.317,.67,dark)
	m.b(0,1.901,0,.838,.262,.451,"B43238")
	m.b(0,1.521,.312,.063,.831,.068,dark)
	for i in 5:
		m.b(0,1.205+.162*i,.351,.064,.052,.024,"442126")
	for i in 11:
		var x := .158+.239*(i%2)
		var y := 1.131+(i/2)*.141
		for side in [-1.,1.]:
			var zz := .342 if y<1.37 else .312
			m.b(x*side,y,zz,.103,.047,.021,"E86F6A")
			m.b(x*side,y,zz,.047,.103,.022,"E86F6A")
			m.b(x*side,y,zz+.016,.034,.034,.017,"FAD083")
			m.b((x-.063)*side,y-.035,zz,.047,.032,.031,"6B893B",0,24.)
			m.b(.615*side,1.459+.043*i,.252,.097,.043,.031,"D95D58" if i%3==0 else "A72A34")
	for side in [-1.,1.]:
		m.b(side*.167,1.954,.276,.147,.396,.118,"652034",0,-side*49.)
	m.pool(Vector3(0,.014,0),Vector2(2.12,1.59),"160910",.64)
	m.flush()
	board.flush()
	torch.flush()
	lease(board.joint("Lease",Vector3(-.59,1.724,.645)) as M)
	var key := torch.joint("Key",Vector3(.581,1.651,.675)) as M
	key.b(.581,1.651,.675,.156,.151,.035,"F1C55F",M.STEEL)
	key.b(.581,1.665,.694,.084,.078,.027,"775423")
	key.b(.581,1.464,.671,.051,.321,.031,"DCA936",M.STEEL)
	key.b(.545,1.348,.671,.111,.051,.031,"E7B54B",M.STEEL)
	key.b(.541,1.423,.671,.117,.033,.031,"E7B54B",M.STEEL)
	key.flush()
	m = board.joint("Badge",Vector3(-.598,1.803,.579)) as M
	m.b(-.598,1.803,.579,.271,.432,.121,"402B2A",0,7.)
	m.b(-.598,1.804,.657,.232,.386,.055,"DAB892",0,7.)
	m.label("查房",-.598,1.817,.694,.101,"A82620",true).rotation.z=.122
	m.flush()
	m = torch.joint("Torch",Vector3(.569,1.703,.609)) as M
	m.b(.569,1.703,.609,.164,.157,.425,"31252A")
	m.b(.569,1.703,.766,.225,.225,.142,"602322")
	m.b(.569,1.703,.852,.196,.193,.065,"FF3921",M.NEON)
	m.b(.569,1.703,.885,.106,.102,.018,"FFAF76",M.NEON)
	m.pool(Vector3(.569,1.703,.941),Vector2(1.1,1.1),"FF3615",.67,true)
	m.flush()


static func lease(m: M) -> void:
	m.b(-.589,1.698,.63,.733,.843,.074,"623F23",M.WOOD)
	m.b(-.589,1.7,.679,.669,.793,.031,"FFE1AC")
	m.b(-.589,2.087,.704,.217,.068,.042,"8D8277",M.STEEL)
	m.b(-.589,1.869,.701,.573,.014,.009,"9E2015")
	m.label("404 室合租",-.589,1.959,.713,.099,"912417",true)
	m.label("月租 300 元",-.589,1.748,.712,.106,"45220C",true)
	m.label("第七晚退房",-.589,1.595,.712,.092,"432112",true)
	m.b(-.589,1.437,.701,.561,.127,.014,"A82015",0,-3.)
	m.label("奖励 1000 元",-.589,1.438,.716,.079,"FFDA80",true).rotation.z=-.053
	m.flush()


static func hand(m: M, fraud: bool) -> void:
	var anchor := m
	m = m.joint("Reach",Vector3(.49,.212,0)) as M
	forearm(m)
	m = m.joint("Gift",Vector3(1.329,.232,.0)) as M
	held_item(m,anchor,fraud)


static func forearm(m: M) -> void:
	m.b(.827,.212,0,.839,.129,.144,"B9AD97",0,0,0,0)
	m.b(1.179,.201,.0,.235,.086,.211,"DBD2BC")
	for i in 4:
		m.b(1.363-.012*absf(1.5-i),.21,(i-1.5)*.056,.196,.057,.04,"DFCFB1",0,0,3.*i)
	m.b(1.227,.254,.121,.122,.055,.065,"DCBFA2",0,21.)
	m.flush()


static func held_item(m: M, anchor: M, fraud: bool) -> void:
	if fraud:
		# Decorative bitmap, deliberately not an actual payment QR code.
		m.b(1.369,.54,0,.068,.646,.514,"073B26")
		m.b(1.41,.55,0,.019,.613,.487,"52F990",M.NEON)
		for i in 15:
			for j in 15:
				var x := i if i<8 else 14-i
				var y := j if j<8 else 14-j
				var ink := (i*i+j*3+i*j*7+j*j*13)%11>4
				if x<5 and y<5 and (i<8 or j>7):
					ink = maxi(absi(x-2),absi(y-2)) != 1
				if ink:
					m.b(1.423,.296+.026*j,-.182+.026*i,.008,.026,.026,"142C23")
		m.label("公摊电费",1.431,.81,.0,.061,"153028",true,90.)
		m.label("485 元",1.431,.736,.0,.062,"153028",true,90.)
		m.pool(Vector3(1.468,.547,0),Vector2(1.2,1.24),"25DC60",.21,true)
		anchor.collider("bed",1.372,.532,.0,.141,.677,.534)
	else:
		m.b(1.324,.318,.03,.041,.224,.05,"F3E7D1",0,-24.)
		m.b(1.279,.236,.03,.042,.07,.057,"BA7330",0,-24.)
		m.b(1.281,.247,.144,.087,.199,.134,"B91B19",0,-18.)
		m.b(1.314,.312,.144,.096,.035,.145,"DEAC57",M.STEEL, -18.)
		m.label("华子",1.37,.242,.14,.041,"FFE7B8",true,90.)
		anchor.collider("bed",1.293,.299,.03,.267,.338,.322)
	m.flush()


static func elder_hole(m: M) -> void:
	m.disk(0,-.016,0,.596,.044,"271A1B",0,17)
	for i in 21:
		var phase := float(i)*.299
		m.b(.569*cos(phase),-.044,.569*sin(phase),.168,.11+.027*sin(i),.021,
				["A09580","B4A58E","7D6F61"][i%3],M.PAINT,10.*i,-rad_to_deg(phase)+90.)
	for side in [-1.,1.]:
		m.b(side*.379,-.093,.173,.152,.11,.164,"D7B396")
		for i in 4:
			m.b(side*.379+(i-1.5)*.04,-.165,.227,.029,.087,.035,"C69D7E")
	m.collider("ceiling",0,-.157,0,1.134,.32,1.134)
	m.flush()


static func walnut(m: M) -> void:
	for j in 11:
		var u := float(j-5)*.2
		var radius := .289*sqrt(1.047-u*u)
		m.disk(0,u*.052,0,radius,.052,"5F422B" if j%2==0 else "442E23",M.WOOD,11)
		m.b(0,u*.052,0,.036,.052,2.05*radius,"281D1A")
	m.pool(Vector3(0,-.281,0),Vector2(1.02,.85),"190E09",.51)
	m.flush()


static func winner(m: M) -> void:
	m.b(0,.776,0,.389,.54,.315,"CE9F55",M.PLAID)
	for side in [-1.,1.]:
		m.b(side*.131,.501,.146,.173,.179,.446,"374A57")
		m.b(side*.133,.31,.325,.169,.41,.163,"364C5D")
		m.b(side*.13,.081,.387,.172,.152,.241,"2A211F")
		m.pool(Vector3(side*.13,.017,.387),Vector2(.351,.558),"170F08",.68)
		m.post(Vector3(.218*side,.949,0),Vector3(.287*side,.847,.284),.113,"E2A24B")
		m.b(.274*side,.852,.349,.108,.087,.095,"E5B58E")
	m.b(0,.903,.35,.478,.21,.059,"E9A1A0")
	m.label("1300 元",0,.91,.387,.099,"852127")
	m.flush()


static func elder_body(m: M) -> void:
	m.b(0,.857,.0,.456,.497,.255,"DCD1B0",M.PLAID)
	m.b(.0,.72,.0,.508,.31,.307,"EEE4C7",M.PLAID)
	m.b(0,1.071,.123,.119,.072,.05,"BD9076")
	for side in [-1.,1.]:
		m.b(.119*side,.363,.0,.187,.529,.198,"16313C")
		m.b(.119*side,.063,.04,.196,.117,.266,"3D3025")
		m.b(.119*side,.089,.076,.196,.079,.222,"926242")
	m.post(Vector3(-.207,1.039,0),Vector3(-.285,.664,.06),.104,"CA9876")
	m.post(Vector3(.211,1.021,0),Vector3(.4,1.189,.03),.101,"C6926C")
	m.pool(Vector3(0,.009,.012),Vector2(1.08,1.16),"21150F",.7)
	m.flush()


static func wave(m: M) -> void:
	m.b(0,.117,0,.108,.239,.104,"DBA479")
	m.b(0,.264,0,.136,.118,.086,"D7A072")
	for i in 4:
		m.b((i-1.5)*.036,.365,.024,.026,.11-.012*absf(i-2),.043,"E2B383",0,(1.5-i)*8.)
	m.b(-.081,.29,.043,.05,.093,.049,"DAA97B",0,23.)
	m.flush()


static func thumbs_up(m: M) -> void:
	m.b(.228,1.653,.186,.129,.146,.091,"E88A44")
	m.b(.185,1.748,.19,.057,.127,.052,"DE6625")
	for i in 3:
		m.b(.251,1.615+i*.046,.23,.093,.038,.039,"F7AB61")
	m.flush()


static func all_good(m: M) -> void:
	m.b(.89,.235,0,.81,.142,.144,"CFAD8D")
	m.post(Vector3(1.211,.235,.0),Vector3(1.4,.547,0),.122,"E4C5A3")
	m.b(1.438,.615,.0,.16,.176,.121,"DDB08C")
	m.b(1.492,.751,.024,.054,.19,.068,"EBC09D",0,5.)
	m.b(1.368,.709,.044,.071,.042,.053,"E1B48F")
	m.b(1.344,.752,.044,.035,.059,.053,"E1B48F")
	m.b(1.392,.806,.044,.085,.04,.053,"E1B48F")
	for i in 3:
		m.b(1.464+i*.047,.804-.016*i,.008,.032,.166,.049,"E2B892",0,-i*10.)
	m.flush()
