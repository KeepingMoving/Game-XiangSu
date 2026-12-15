extends RefCounted
## Close-up props use the physical room's metres. Nothing here has a collider.
## They are bound to the cut's clock, so pause, frame drops and skipping cannot
## leave a tween or a prop in the playable room.
const Tenant:=preload("res://scripts/apartment/tenant_model.gd")
const M:=preload("res://scripts/apartment/palette_model.gd")
const Face:=preload("res://room404/assets/archive_semibold.otf")
var root:Node3D
var paint:ShaderMaterial
var fade:GradientTexture2D
var plate:Node3D
var four:Node3D
var greens:Node3D
var needle:Node3D
var thread:Node3D
const ROW_GAP:=.023
const COIL_COUNT:=32
var purse:Node3D
var coil:MultiMeshInstance3D
var purse_hand:Node3D
var owner_lip:Node3D
var signing:Node3D
var shift:Node3D
var keyring:Node3D
var blue:Node3D
var sheet:Node3D
var front:Label3D
var writing:Label3D
var pieces:Array[Node3D]=[]
var stills:Array[Node3D]=[]
var key_light:OmniLight3D

func model(id:String,pos:Vector3,turn:float=.0,on:Node3D=null)->M:
	var part:=M.new(root if not on else on,id,paint,Face,pos,turn)
	part.root.set_meta("fade",fade)
	return part

func build(a:Node3D)->void:
	root=Node3D.new()
	root.name="LeaseInserts"
	a.add_child(root)
	purse_hand=a._parts.boss.get_node("Coat/Point")
	owner_lip=a._mouths.landlady
	paint=a._surface
	fade=a._fade
	door()
	sew()
	papers()
	leaving()
	conclusion()
	key_light=OmniLight3D.new()
	root.add_child(key_light)
	key_light.light_color=Color("fcd698")
	key_light.omni_range=1.3
	key_light.light_energy=.9
	key_light.hide()
	root.hide()

func door()->void:
	var m:=model("Number",Vector3(-.088,2.263,3.711),180.)
	plate=m.root
	m.b(0,0,0,.596,.248,.038,"633728",M.WOOD)
	m.b(0,0,.023,.566,.214,.018,"cdbe98",M.ENAMEL)
	for x in [-.256,.256]:
		m.b(x,.0,.039,.023,.021,.011,"82583d",M.STEEL)
		m.b(x,.0,.046,.012,.003,.005,"472e28")
	for i:int in 2:m.label("40"[i],-.143+.144*i,0,.037,.163,"58251a")
	m.flush()
	var n:=model("Four",Vector3(.142,0,.048),.0,plate)
	four=n.root
	n.b(0,0,0,.132,.188,.013,"dfd0a8",M.ENAMEL)
	n.label("4",0,0,.011,.168,"58251a")
	n.b(0,.078,.017,.018,.018,.008,"7c5037",M.STEEL)
	n.flush()
	var basket:=model("Groceries",Vector3(.556,.963,2.704))
	greens=basket.root
	for j:int in 16:
		var theta:=TAU*j/16.
		basket.b(.13*cos(theta),.0,.115*sin(theta),.063,.236,.034,"905532" if j%2 else "a57945",M.WOOD,0.,-j*22.5)
	for j:int in 8:
		var base:=Vector3(.047*cos(4*j),.045,.071*sin(j*4.))
		var end:=base+Vector3(.134*cos(j*2.),.192+.056*cos(j*6.3),.083*sin(j*2.))
		basket.post(base,end,.036,"efe4af")
		basket.b(end.x,end.y,end.z,.103,.153,.043,"578145" if j%2 else "375536",M.PLAID,17*j,28*j)
		basket.b(end.x,end.y+.038,end.z,.072,.144,.021,"678943",0,-j*8.)
	for side:float in [-1.,1.]:
		basket.post(Vector3(side*.114,.08,.0),Vector3(side*.058,.378,.0),.018,"b27944",M.WOOD)
	basket.b(.0,.378,.0,.134,.02,.02,"c18b52",M.WOOD)
	basket.flush()

func _pinch(m:M,skin:String="d49b78",sleeve:String="842921")->void:
	# Index finger points down towards the pinched object. A narrow thumbnail
	# and contrasting cuff keep the grip legible in the paper insert.
	m.b(.011,.074,.016,.082,.086,.063,skin,M.SKIN,12.)
	for j:int in 3:
		m.b(.037+j*.009,.042+j*.016,-.002,.028,.059,.039,"be8665",M.SKIN,16.)
	m.b(.006,.034,-.027,.03,.066,.031,skin,M.SKIN,15.)
	m.b(.0,.006,-.019,.028,.028,.033,skin,M.SKIN,18.)
	m.b(-.016,.03,.013,.036,.054,.032,skin,M.SKIN,-18.)
	m.b(-.011,.009,.017,.031,.028,.029,"daa37f",M.SKIN,-18.)
	m.b(-.011,.009,.034,.019,.015,.004,"f5d5b4",M.SKIN,-18.)
	m.b(.034,.134,.02,.077,.056,.07,"bf8965",M.SKIN,19.)
	m.b(.059,.204,.024,.13,.156,.118,sleeve,M.PLAID,-27.)
	m.b(.039,.158,.02,.113,.018,.121,"d59461",M.PLAID,-27.)
	m.b(.135,.348,.042,.156,.207,.149,sleeve,M.PLAID,-31.)
	m.b(.107,.228,.074,.029,.026,.033,"e7be89",0,19.)

func sew()->void:
	var pin:=model("Needle",Vector3.ZERO)
	needle=pin.root
	_pinch(pin,"d49b78","b2232e")
	# The introductory camera pulls back past the elbow on a wide monitor.
	# Continue the sleeve to the near shoulder outside the left edge.
	pin.b(.275,.561,.108,.18,.358,.187,"a82731",M.PLAID,-32.)
	pin.b(.44,.792,.196,.206,.334,.2,"bd1b2e",M.PLAID,-37.)
	pin.b(.20,.445,.137,.169,.028,.057,"92182a",M.PLAID,-32.)
	for stitch:Vector3 in [Vector3(.127,.317,.121),Vector3(.295,.57,.205),Vector3(.455,.777,.297)]:
		pin.b(stitch.x,stitch.y,stitch.z,.069,.025,.007,"df6368",M.PLAID,-27.)
		pin.b(stitch.x,stitch.y,stitch.z,.025,.069,.007,"df6368",M.PLAID,-27.)
		pin.b(stitch.x,stitch.y,stitch.z+.005,.018,.018,.008,"ffba75",0,6.)
	pin.post(Vector3(-.037,-.009,-.002),Vector3(.039,.005,.001),.0029,"e0d5bc",M.STEEL)
	pin.flush()
	var cotton:=model("SixInches",Vector3.ZERO)
	thread=cotton.root
	cotton.b(0,.5,0,.0021,1.,.0021,"fcf5d9",M.ENAMEL)
	cotton.flush(false)
	var coin:=model("Purse",Vector3(-.42,1.16,2.592),180.)
	purse=coin.root
	coin.b(0,0,0,.187,.139,.098,"732c25",M.PLAID)
	coin.b(.0,-.017,.0,.221,.104,.115,"a43431",M.PLAID)
	for sign_x in [-1.,1.]:
		coin.b(sign_x*.02,.085,.0,.028,.033,.026,"ddaf64",M.BRASS)
		coin.b(sign_x*.059,.053,.043,.117,.019,.022,"ceab68",M.BRASS)
	coin.flush()
	var cotton_end:=model("TwoTurns",Vector3.ZERO,.0,purse)
	for i:int in COIL_COUNT:
		cotton_end.post(_loop_point(i),_loop_point(i+1),.0038,"faf0d6",M.ENAMEL)
	cotton_end.flush(false)
	coil=cotton_end.root.get_child(0) as MultiMeshInstance3D

func _loop_point(index:int)->Vector3:
	var angle:=index*TAU/16.
	return Vector3(.019*cos(angle)+index*.00019,.017*sin(angle),0.)

func _cord(start:Vector3,tip:Vector3)->void:
	var delta:=tip-start
	thread.visible=delta.length_squared()>.000001
	if thread.visible:
		var pose:=Basis(Quaternion(Vector3.UP,delta.normalized()))
		thread.global_transform=Transform3D(pose.scaled_local(Vector3(1.,delta.length(),1.)),start)

# She pulls the thread taut, nips it and winds two turns by the purse clasp.
# All offsets are derived from the same clock as the shot, including on replay.
func _save_thread(t:float)->void:
	var lowering:=smoothstep(22.94,23.67,t)
	var lip:=owner_lip.to_global(Vector3(.002,.008,.015))
	var local_tip:=Vector3(-.105,.252,.475)
	var neutral:=purse_hand.basis
	var reach:=purse_hand.to_local(lip)
	var pinch:=Basis(Quaternion(local_tip.normalized(),reach.normalized()))
	purse_hand.basis=neutral*Basis.IDENTITY.slerp(pinch,.97*(1.-lowering))
	purse.position=purse_hand.to_global(local_tip)+Vector3(-.006,-.086,-.07)
	var wind:=smoothstep(23.21,24.81,t)
	var fold:=smoothstep(24.89,25.45,t)
	var turns:=floori(wind*COIL_COUNT)
	coil.multimesh.visible_instance_count=turns
	coil.position=Vector3(-.011,.104-.083*fold,.088-.075*fold)
	var edge:=coil.to_global(_loop_point(turns))
	var tail:=edge+Vector3(.151*cos(wind*TAU*2.),-.116+.025*sin(wind*TAU*2.),-.069)*(1.-wind)
	_cord(edge,lip.lerp(tail,smoothstep(22.86,23.17,t)))

func papers()->void:
	var pen:=model("ReceiptInk",Vector3.ZERO)
	signing=pen.root
	_pinch(pen)
	pen.b(.0,.054,.0,.013,.18,.013,"204770",M.ENAMEL)
	pen.b(.0,.142,.0,.017,.043,.015,"202c31",M.STEEL)
	pen.b(.0,-.038,.0,.011,.021,.011,"cda969",M.BRASS)
	pen.b(.0,-.052,.0,.005,.019,.005,"302814",M.STEEL)
	pen.flush()
	var hand:=model("UnderTheGlass",Vector3.ZERO,55.)
	shift=hand.root
	_pinch(hand)
	hand.flush()
	var paper:=model("ReversePage",Vector3(-.094,1.113,-.344))
	sheet=paper.root
	paper.b(0,-.139,0,.268,.278,.005,"f8e8c8")
	paper.b(0,-.232,.004,.241,.023,.002,"923b29")
	front=paper.label("15",0,-.114,.006,.156,"294e64")
	writing=paper.label("给下一位住户\n零四号收",0,-.143,-.004,.033,"645950")
	writing.rotation.x=PI
	paper.flush(false)
	for j:int in 6:
		var page:=model("PageEdge"+str(j),Vector3.ZERO)
		page.b(0,0,0,.263,.017,.003,"e4d5bc")
		page.flush(false)
		pieces.append(page.root)

func leaving()->void:
	var keys:=model("AnEmptyTurn",Vector3.ZERO,14.)
	keyring=keys.root
	for i:int in 26:
		var angle:=TAU*i/26.
		keys.b(.053*cos(angle),.053*sin(angle),.0,.014,.006,.007,"bea16a" if i%4 else "fede98",M.BRASS,90.+i*360./26.)
	keys.b(.034,-.074,.002,.031,.049,.009,"866841",M.BRASS,-12.)
	keys.b(.034,-.146,.003,.016,.114,.01,"d8b36f",M.BRASS)
	for i:int in 4:keys.b(.047,-.158-.012*i,.002,.015+.005*cos(i*4.),.009,.008,"d4aa73",M.BRASS)
	keys.b(-.043,-.045,.0,.016,.038,.011,"a89777",M.STEEL,32.)
	keys.b(-.056,-.087,.0,.048,.077,.017,"1c5c53",M.ENAMEL,-19.)
	keys.label("404",-.055,-.085,.012,.018,"f9e4a9",true).rotation.z=-.33
	var grip:=model("Hold",Vector3(.0,.053,0.),.0,keyring)
	_pinch(grip,"cc926f","185051")
	grip.flush()
	keys.flush()
	var stub:=model("Lead",Vector3.ZERO)
	blue=stub.root
	stub.b(.0,0,0,.022,.131,.022,"156bb4",M.ENAMEL)
	stub.b(.0,-.067,0,.019,.018,.018,"deab62",M.WOOD)
	stub.b(.0,-.082,0,.011,.015,.013,"234479")
	stub.flush()

func _slip(m:M,word:String,x:float,z:float,y:float=.022,tone:String="47392c")->void:
	m.b(x,y,z,.296,.008,.371,"e9d5a7")
	m.b(x,y+.005,z-.077,.253,.002,.006,"7d3928")
	for i:int in 5:m.b(x-.012,y+.005,z-.039+.037*i,.226,.002,.002,"996f40")
	m.label(word,x,y+.006,z-.122,.033,tone).rotation.x=-PI*.5

func conclusion()->void:
	# Physical still lifes on the same round table. Four has the same
	# stationery as the signing cut. The sixth outcome uses the actual shoes.
	for i:int in 5:
		var stage:=model("After"+str(i+1),Vector3(-.032,.78,.021),-11.)
		stills.append(stage.root)
		var m:=stage
		match i:
			0:
				m.b(.0,.011,0,.381,.026,.418,"303f41",M.PLAID)
				_slip(m,"退房总账",0,0,.036)
				m.label("水箱",-.062,.045,-.037,.028,"5b544a").rotation.x=-PI*.5
				m.b(-.064,.05,-.037,.081,.003,.004,"a72822",0,0,14.)
				m.label("504　陈福来",.0,.048,.045,.032,"245684").rotation.x=-PI*.5
				m.b(.107,.067,.036,.014,.018,.194,"265e93",M.ENAMEL,0.,-12.)
			1:
				m.b(-.071,.027,.0,.172,.049,.321,"172129",M.ENAMEL,0.,6.)
				m.b(-.071,.054,.0,.155,.006,.278,"294547",M.ENAMEL,0.,6.)
				m.label("妈",-.068,.061,-.01,.055,"f5e2b8",true).rotation.x=-PI*.5
				for k:int in 3:m.b(-.085+k*.021,.061,.091,.007,.004,.02+.02*sin(k+1.),"b3c59b")
				for k:int in 9:
					m.b(.089+k*.009,.025+.004*k,-.02,.093,.003,.21,"a74838" if k%2==0 else "bd7a62",0,0,-12.+k*4.)
				m.label("玖佰",.128,.062,-.032,.03,"f5d5ad").rotation.x=-PI*.5
			2:
				m.b(.0,.011,.0,.402,.029,.46,"724831",M.WOOD)
				_slip(m,"市民热线",0,0,.036)
				m.label("12345",-.011,.043,-.046,.052,"284960").rotation.x=-PI*.5
				m.label("已受理",-.024,.046,.08,.045,"a72b1d").rotation.x=-PI*.5
				m.b(.081,.053,.014,.027,.022,.331,"ca9f46",M.BRASS,0.,-16.)
				for j:int in 14:m.b(.038+j*.006,.066,.153-j*.021,.014,.003,.003,"2e3230",0.,0.,-16.)
			3:
				m.b(.0,.015,.041,.304,.009,.393,"214b79",M.PLAID)
				_slip(m,"自愿续租",.0,-.02,.029,"833721")
				m.disk(.062,.064,.051,.073,.071,"6c311b",M.WOOD)
				m.disk(.062,.1,.051,.059,.009,"a11d15")
				m.b(.078,.171,.042,.043,.14,.041,"6b3820",M.WOOD,-20.)
			4:
				m.b(0,.009,0,.413,.009,.348,"ae8353",M.PLAID,0.,9.)
				m.b(0,.015,.0,.341,.009,.323,"dbc393",M.PAINT,0.,-11.)
				for j:int in 3:
					var cx:=.085 if j==1 else (-.085 if j==0 else .0)
					var cz:=-.061 if j<2 else .084
					for k:int in 9:
						var r:float=.082*sqrt(1.-pow((k-2.)/7.,2.))
						m.disk(cx,.031+.014*k,cz,r,.015,"ffe6b5" if k>=4 else "d7be8d",0,13)
					m.b(cx,.15,cz,.054,.011,.042,"fbebc3")
		stage.flush()

func animate(s:Dictionary,human:Node3D,cabinet:Node3D)->void:
	var start:bool=s.mode=="intro"
	var ep:bool=s.mode=="film" and s.ep==0 and s.end_no<=5
	root.visible=start or ep
	if not root.visible:return
	var shot:String=s.intro_shot if start else ""
	var t:float=s.age
	plate.visible=shot in ["sign","landlady","door","keys"]
	four.rotation.z=(1.-smoothstep(16.97,17.79,t))*3.39+.07*sin((t-17.78)*16.)*(1.-smoothstep(17.8,18.25,t)) if t<18.85 else .0
	greens.visible=shot in ["sign","landlady"]
	greens.position.x=.562+.041*sin(t*4.8)
	greens.position.y=.967+.042*cos(t*6.34)
	purse.visible=shot=="landlady"
	purse.rotation.z=.12*sin(4.12*t)
	needle.visible=shot=="button"
	thread.visible=false
	if purse.visible:_save_thread(t)
	if needle.visible:
		var k:float=fposmod((t-18.85)*.704,1.)
		var a:=human.to_global(Tenant.THREAD)
		var b:=a+Vector3(.012-.166*sin(PI*k),.023+.044*sin(PI*k),.018+.117*sin(PI*k))
		needle.global_position=b
		needle.rotation.z=1.9+.163*sin(TAU*k)
		_cord(a,b)
	signing.visible=shot in ["paper","carbon"] and t<34.77
	shift.visible=(shot=="carbon" and t<36.64) or (shot=="sign" and t<18.4)
	if signing.visible:
		signing.position=Vector3(.188+.027*sin(t*19.),.848+.005*cos(t*44.)+.43*smoothstep(33.94,34.83,t),.164+.012*sin(t*33.))
		signing.rotation.z=.475+.025*sin(33.*t)
	if shift.visible:
		if shot=="carbon":
			var k:=smoothstep(34.50,35.99,t)
			shift.position=Vector3(.279+.32*smoothstep(36.,36.64,t),.808,.212+ROW_GAP*k)
			shift.rotation=Vector3(.882,.449,-1.23)
		else:
			shift.position=Vector3(-.23,.0,3.594)+Vector3(.0,1.767+.494*(smoothstep(16.25,17.01,t)-smoothstep(17.89,18.4,t)),.0)
			shift.rotation=Vector3(.087,.034,2.59)
	keyring.visible=shot=="keys"
	keyring.position=Vector3(.144,1.426-.312*(1.-smoothstep(49.5,50.37,t)),3.391)
	keyring.rotation=Vector3(.051*sin(t*2.8),2.51+.22*sin(t*1.7),.27*sin(t*4.59))
	blue.visible=shot=="coat"
	if blue.visible:
		var drop:=clampf((t-45.11)/1.44,0.,1.)
		blue.position=Vector3(-2.473+.28*drop,maxf(.03,1.429-1.49*drop*drop),3.021-.22*drop)
		blue.rotation.z=-11.*drop
		cabinet.get_node("Right").rotation.y=1.25+.07*sin(13.*t)
	sheet.visible=shot=="turn_page"
	for edge in pieces:edge.visible=sheet.visible
	if sheet.visible:
		var a:=smoothstep(58.3,60.67,t)
		var theta:float=lerpf(-.119,-3.23,a)+.08*sin(t*8.)*(1.-a)
		sheet.rotation.x=theta
		var tip:=sheet.position+sheet.basis*Vector3(.0,-.14,.0)
		for i:int in pieces.size():
			var bend:=theta+sin(PI*a)*i*.112
			pieces[i].rotation.x=bend
			var segment:=pieces[i].basis*Vector3.DOWN*.016
			pieces[i].position=tip+segment*.5
			tip+=segment
	for i:int in stills.size():stills[i].visible=ep and s.end_no==i+1
	key_light.visible=keyring.visible or ep or needle.visible
	key_light.light_energy=.32 if ep else .89
	key_light.position=Vector3(-.299,1.866,3.084) if keyring.visible else (Vector3(.944,1.46,.982) if needle.visible else Vector3(.217,1.38,.358))
