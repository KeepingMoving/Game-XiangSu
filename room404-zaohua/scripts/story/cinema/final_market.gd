extends RefCounted
## Stall shared by the hungry and the reunited endings, modelled in metres.
## Steam is keyed to the lid, not to the engine frame rate.
const M := preload("res://room404/world/model.gd")
const SIDES := [-1.,1.]
var cover: Node3D
var steam: Array[Node3D] = []
var table: Node3D
var origin: Vector3

func _init(setup, position: Vector3, dumplings: bool) -> void:
	origin = position
	var cart: M = setup.model("早点摊",position)
	table = cart.root
	cart.b(0,.403,0,1.5,.76,.839,"703423",M.WOOD)
	for i in 17:
		cart.b(-.704+.088*i,.414,.432,.086,.697,.048,"76442f" if i%2 else "72412e",M.WOOD)
	for side in SIDES:
		cart.b(.731*side,.432,.448,.051,.733,.061,"40251b",M.WOOD)
		cart.b(.704*side,1.481,-.294,.046,1.442,.052,"694838",M.WOOD)
		cart.b(side*.396,.231,.461,.078,.079,.013,"cf9c55",M.BRASS,45.)
	cart.b(0,.838,0,1.615,.098,.935,"55342b",M.WOOD)
	cart.b(0,.893,0,1.604,.018,.925,"af8959",M.WOOD)
	cart.b(0,.511,.473,1.051,.284,.037,"9e1d12",M.PAINT)
	cart.label("王 姨 水 饺" if dumplings else "手 工 馒 头",0,.514,.499,.165,"ffdf92")
	for i in 12:
		var tint := "a53322" if i%2 else "e6bf8a"
		cart.b(-.815+.148*i,2.223,.039,.149,.042,1.351,tint,M.PLAID,0,0,14.)
		cart.b(-.815+.148*i,1.977,.694,.147,.168,.027,tint,M.PLAID)
		cart.b(-.815+.148*i,1.883,.694,.125,.036,.027,tint,M.PLAID)
	cart.b(0,2.049,.619,1.833,.034,.064,"705134",M.WOOD)
	cart.b(.281,1.956,.006,.008,.382,.007,"4e4035")
	cart.disk(.281,1.779,.006,.114,.042,"7c3521",M.ENAMEL)
	cart.disk(.281,1.724,.006,.043,.079,"ffe4a4",M.BULB)
	cart.pool(Vector3(.281,1.714,.006),Vector2(.672,.518),"ffc279",.253,true)
	cart.pool(Vector3(.022,.909,.095),Vector2(.813,.591),"31211c",.822)
	var sign := Vector3(.396,1.028,.144)
	cart.b(sign.x,sign.y,sign.z,.308,.244,.023,"723d23",M.WOOD)
	cart.b(sign.x,sign.y,.16,.29,.227,.012,"203f37",M.PAINT)
	cart.label("鲜 肉" if dumplings else "白面馒头",sign.x,1.075,.173,.056,"f3ddaa",true)
	cart.label("八个" if dumplings else "八毛一个",sign.x,.987,.174,.049,"ffd983",true)
	for j in 3:
		var y := .941+.059*j
		cart.disk(-.497,y,-.115,.114,.027,"c7c2aa",M.ENAMEL)
		cart.disk(-.497,y+.026,-.115,.135,.042,"f1e8c9",M.ENAMEL)
		cart.disk(-.497,y+.046,-.115,.138,.009,"305a70",M.ENAMEL)
	cart.disk(-.516,1.003,.193,.061,.195,"7c3025",M.ENAMEL)
	for i in 13:
		var x := -.551+.0058*i
		cart.b(x,1.174,.193+.021*sin(i*2.16),.008,.286+.071*sin(i*1.74),.008,"714829",M.WOOD,6.-i)
	cart.flush()
	setup.lamp(position+Vector3(.27,1.544,.262),"ffbd86",.62 if dumplings else 1.02,1.881)
	var bamboo: M = setup.model("蒸笼",Vector3(-.082,.901,.114),0.,table)
	var lid: M = setup.model("笼屉盖",Vector3(-.082,1.183,.114),0.,table)
	cover = lid.root
	for j in 36:
		var a := TAU*j/36.
		var x := .231*sin(a)
		var z := .231*cos(a)
		var color := "b7783f" if j%4 else "c39351"
		bamboo.b(x,.113,z,.042,.218,.021,color,M.WOOD,0,10.*j)
		lid.b(x,-.043,z,.043,.155,.024,"a96b37",M.WOOD,0,10.*j)
		lid.b(1.04*x,-.087,1.04*z,.044,.014,.011,"805133",M.WOOD,0,10.*j)
		for k in 3:
			bamboo.b(x*1.03,.029+.086*k,z*1.03,.044,.013,.011,"815027",M.WOOD,0,10.*j)
		if j%5 == 0:
			bamboo.b(x*1.047,.129,z*1.047,.022,.156,.009,"efbd72",M.PLAID,0,10.*j)
	for i in 17:
		var x := -.206+.0257*i
		var span := 2.*sqrt(.221*.221-x*x)
		bamboo.b(x,.194,0,.022,.023,span,"c88c51",M.WOOD)
		lid.b(x,.023,0,.025,.018,span,"e2ac5e",M.WOOD)
		lid.b(0,.018,x,span,.016,.025,"bb8348",M.WOOD)
	for s in SIDES:
		lid.b(s*.076,.048,0,.031,.046,.037,"8d562c",M.WOOD)
	lid.b(.0,.073,0,.184,.022,.051,"693b21",M.WOOD)
	if dumplings:
		for i in 8:
			var a := TAU*i/8.
			_dumpling(bamboo,Vector3(.132*cos(a),.209,.132*sin(a)),a)
	else:
		for i in 3:
			var a := TAU*i/3.+1.61
			_bun(bamboo,Vector3(.112*cos(a),.209,.112*sin(a)))
	bamboo.flush()
	lid.flush()
	for j in 3:
		var p := position+Vector3(-.239+.144*j,1.628,-.019+.012*j)
		steam.append(setup.mist(p,Vector2(.471+.052*j,.815),"f9e5c5",.172 if dumplings else .307,.14-.16*j,true))
	cover.visible = not dumplings

func _bun(m: M, at: Vector3) -> void:
	for i in 8:
		var r := .079*sqrt(1.-pow((i-2.)/5.75,2.))
		m.disk(at.x,at.y+.006+.012*i,at.z,r,.0127,"eed6a2" if i < 2 else "f6e2ba",0,15)
	for i in 9:
		var a := TAU*i/9.
		m.b(at.x+.028*cos(a),at.y+.098,at.z+.028*sin(a),.041,.011,.012,"f9e4bf",0,0,-rad_to_deg(a))
	m.disk(at.x,at.y+.105,at.z,.018,.008,"fff2d4",0,9)

func _dumpling(m: M, at: Vector3, angle: float) -> void:
	for i in range(-4,5):
		var q := i*.25
		var h := .052-.027*q*q
		var x := at.x+.044*q*cos(angle)-.017*q*q*sin(angle)
		var z := at.z+.044*q*sin(angle)+.017*q*q*cos(angle)
		m.b(x,at.y+.5*h,z,.013,h,.045-.018*q*q,"eac895",0,0,-rad_to_deg(angle))
		m.b(x,at.y+h,z,.014,.016,.012,"ebc995" if i%2 else "ffe0ae",0,12.*q,-rad_to_deg(angle))

func lift(t: float) -> void:
	cover.position = Vector3(-.082-.517*t,1.236+.331*t,.114-.22*t)
	cover.rotation = Vector3(-.261*t,0,-.742*t)
	for plume in steam:
		plume.visible = t > .041
		plume.scale.y = maxf(.01,t)
		plume.position.y = origin.y+1.119+.509*t
