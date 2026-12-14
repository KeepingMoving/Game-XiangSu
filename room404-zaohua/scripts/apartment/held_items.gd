extends Node3D
## Foreground objects are cached once per silhouette, sharing the world-space dimensions.
const Props=preload("res://scripts/apartment/item_models.gd")
const M=preload("res://room404/world/model.gd")
const Finish=preload("res://scripts/apartment/grip.gdshader")
const FONT=preload("res://room404/assets/sans.ttf")
const WRIST:="3b5f73"
const SKIN:="d59473"
const POS:={
	"thermos":[Vector3(-.131,-.243,0.),.93],
	"mop":[Vector3(0,-.435,-.112),.5],
	"hot":[Vector3(-.096,-.088,0.),1.385],
	"noodles":[Vector3(-.096,-.088,0.),1.385],
	"incense":[Vector3(0,-.084,0.),1.07],
	"white":[Vector3(0,-.084,0.),1.07],
	"tape":[Vector3(-.049,-.012,-.02),1.55],
	"money":[Vector3(-.087,-.021,-.062),1.28],
	"smoke":[Vector3(-.017,-.019,-.011),1.53],
	"driver":[Vector3(.0,-.103,-.01),1.34],
	"dumpling":[Vector3(-.096,-.08,0.),1.29]
}
var paint:=ShaderMaterial.new()
var pieces:Dictionary={}
var steam_parts:Array[Node3D]=[]
var _id:=""
var _key:=""
var _age:=0.
var _equip:=0.
var _use:=0.
var _cup:Node3D
var _water:Node3D

func _ready()->void:
	paint.shader=Finish
	paint.set_shader_parameter("iron_map",preload("res://room404/assets/materials/metal.png"))
	paint.set_shader_parameter("board_map",preload("res://room404/assets/materials/timber.png"))
	for i:int in 6:
		var bit:=M.new(self,"Vapor"+str(i),paint,FONT)
		bit.b(0,0,0,.011,.021,.012,"dbe6e2",M.NEON)
		bit.flush(false)
		steam_parts.append(bit.root)
	var stream:=M.new(self,"Pour",paint,FONT)
	for i:int in 10:
		stream.b(-.031*i,-.0081*i*i,0,.018,.022+.016*i,.014,"bcd2cd",M.WATER,-21.+2.*i)
	stream.flush(false)
	_water=stream.root
	_water.visible=false

func _make(item:String,count:int)->Node3D:
	var hub:=Node3D.new()
	add_child(hub)
	if item:
		var info:Array=POS[item]
		var part:=M.new(hub,"Item",paint,FONT,info[0])
		part.root.scale=Vector3.ONE*float(info[1])
		Props.build(part,item,count)
	var carry:bool=item in ["noodles","hot","dumpling"]
	var at:=Vector3(-.032,-.131,.011) if carry else Vector3(.061,-.026,.032)
	if item=="mop": at.z=-.086
	var hand:=M.new(hub,"Sleeve",paint,FONT,at)
	hand.b(.019,.0,.0,.148,.147,.093,SKIN)
	hand.b(.03,-.034,.042,.131,.108,.071,"d99b74",0,9.)
	hand.b(.065,-.132,.087,.142,.171,.132,SKIN,0,21.,0,-24.)
	hand.b(.119,-.235,.135,.169,.105,.17,WRIST,M.PLAID,24.,0,-19.)
	hand.b(.128,-.223,.131,.185,.038,.183,"578399",M.PLAID,24.,0,-19.)
	hand.b(.168,-.356,.204,.193,.226,.196,"2c4958",M.PLAID,24.,0,-19.)
	for i:int in 4:
		var y:=.054-.033*i
		hand.b(-.058,y,.039,.098,.03,.061,"d59671" if i!=3 else "bb775b",0,-6.+i)
		hand.b(-.115,y,.014,.043,.029,.048,"e6ae84",0,-12.,22.)
	hand.b(.008,.057,.087,.105,.052,.047,"e6aa80",0,-31.)
	hand.b(-.039,.083,.082,.058,.054,.051,"f0b48e",0,-7.)
	hand.b(-.043,.089,.108,.032,.022,.004,"f2c8ac",0,-12.)
	hand.flush(false)
	if carry: hand.root.rotation_degrees.z=13.
	return hub

func equip(item:String,count:int,powered:bool)->void:
	paint.set_shader_parameter("ambient",1. if powered else .1)
	var amount:=clampi(count,1,3) if item=="incense" else 1
	var code:=item+str(amount)
	if _key==code:return
	if _key in pieces:pieces[_key].visible=false
	_key=code
	_id=item
	_equip=1.
	if not pieces.has(code):pieces[code]=_make(item,amount)
	_cup=pieces[code]
	_cup.show()

func act()->void: _use=1.

func update(dt:float,moving:bool,hold:float)->void:
	_age+=dt
	_equip=move_toward(_equip,0.,dt*4.3)
	_use=move_toward(_use,0.,dt*3.9)
	var wave:=sin(_age*(11. if moving else 2.1))*(.013 if moving else .006)
	position=Vector3(.076+wave*.62,-.076+wave-.42*_equip*_equip,-1.069+_equip*.056-.12*sin(_use*PI))
	rotation=Vector3(.16+.02*sin(_age*3.),-.305,-.08+wave+.37*_equip)
	if _id in ["hot","noodles","dumpling"]: rotation.x=.326+wave
	if _id=="mop":
		rotation.z=-2.404+.052*sin(_age*2.)
		rotation.x=.63
		_cup.get_node("Sleeve").rotation.z=2.45
	if hold>0:
		var gesture:=smoothstep(.0,.165,hold)*(1.-smoothstep(.844,1.,hold))
		position.x-=gesture*.045
		if _id=="thermos":
			rotation.z+=gesture*1.28
			position.y+=.121*gesture
		if _id=="mop":
			rotation.z+=.28*gesture*sin(_age*12.)
			position.z-=gesture*.12
		if _id=="driver":rotation.z+=gesture*sin(_age*21.)*1.33
	_water.visible=_id=="thermos" and hold>.22 and hold<.83
	if _water.visible:
		_water.position=Vector3(-.132,.246,.02)
		_water.rotation.z=-rotation.z
		_water.scale.x=.66+.045*sin(_age*37.)
	var hot:=_id in ["hot","dumpling","thermos"]
	for i:int in steam_parts.size():
		var part:=steam_parts[i]
		part.visible=hot and hold==0
		if part.visible:
			var t:=fposmod(_age*.72+i*.167,1.)
			part.position=Vector3(-.111+.045*sin(_age*5.+i),(.234 if _id=="thermos" else .117)+.141*t,.022*cos(_age+i))
			part.scale=Vector3.ONE*(.074+.91*sin(PI*t))
			part.rotation.z=sin(_age*6.+i)
