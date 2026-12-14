extends "res://scripts/boss/voxel_set.gd"
## The apartment, landing and bathroom use separate coordinates in one shot sequence.
## No physics or external state. The same local clock drives the hand, bills, camera and tap.
const Evidence:=preload("res://scripts/apartment/evidence.gd")
const LANDING:=Vector3(-13.,0,0)
const PICKUP:=Vector3(-.44,.857,.039)
const HAND_SHADE:="d6936d"
const SKIN:="f2ba91"
var stage:Node3D
var refund:Node3D
var palm:Node3D
var fingers:Array[Node3D]=[]
var drops:Array[Node3D]=[]
var stream:Node3D

func build(parent:Node3D,mat:ShaderMaterial)->void:
	material=mat
	var construction:=batch(parent,"LeavingBlockFour",LANDING)
	stage=construction.root
	_landing(construction)
	var bundle:=batch(stage,"Deposit",PICKUP)
	Evidence.payout(bundle)
	refund=bundle.root
	_hand()
	_water(parent)

func _landing(m:Model)->void:
	m.b(0,-.087,1.08,4.78,.17,4.17,TILE,Model.FLOOR_TILE)
	m.b(0,-2.19,-6.09,4.7,.184,3.45,TILE,Model.FLOOR_TILE)
	m.b(0,.22,-7.71,4.8,5.06,.181,LIME,Model.PAINT)
	m.b(0,-1.49,-7.591,4.8,1.238,.082,GREEN,Model.PAINT)
	m.b(.09,-.07,-7.53,1.45,.69,.074,LEAF,Model.STEEL)
	m.label("三  楼",.09,-.07,-7.46,.384,LIME,true)
	m.b(.09,.546,-7.437,1.81,.073,.105,"d3f2ec",Model.BULB)
	m.b(0,3.227,-2.25,4.8,.144,10.41,LIME,Model.PAINT)
	for side:int in [-1,1]:
		m.b(2.332*side,.61,-2.34,.196,5.34,10.625,LIME,Model.PAINT)
		m.b(2.21*side,.583,1.09,.066,1.202,4.181,GREEN,Model.PAINT)
		m.b(2.172*side,1.169,1.09,.071,.082,4.181,LEAF,Model.PAINT)
		m.b(1.816*side,1.61,-1.127,1.022,3.35,.148,LIME,Model.PAINT)
		m.b(1.816*side,.59,-1.022,1.022,1.18,.084,GREEN,Model.PAINT)
		m.b(1.816*side,1.17,-.966,1.022,.077,.066,LEAF)
		m.b(1.816*side,1.767,-.967,.811,.438,.119,STEEL,Model.STEEL)
		m.label("404" if side<0 else "四 层",1.816*side,1.767,-.877,.216,LIME,true)
		m.b(1.763*side,-1.491,-2.812,1.012,3.127,3.68,GREEN,Model.PAINT)
		m.b(1.763*side,-1.503,-6.056,1.012,1.249,3.143,GREEN,Model.PAINT)
		for y:float in [.253,.993]:
			m.post(Vector3(1.211*side,y,-.852),Vector3(1.211*side,y-2.108,-4.681),.069 if y>.4 else .033,BOARD if y>.4 else STEEL,Model.WOOD if y>.4 else Model.STEEL)
	for j:int in 12:
		var z:=-1.15-j*.299
		var y:=-.175*(j+1)
		m.b(0,y-.102,z,2.541,.205,.302,"a9a298",Model.FLOOR_TILE)
		m.b(0,y+.002,z+.135,2.531,.022,.038,TRIM,Model.STEEL)
		for side:int in [-1,1]:m.b(side*1.211,y+.531,z,.034,1.102,.034,STEEL,Model.STEEL)
	m.b(-.677,.790,.0,1.506,.119,.842,BOARD,Model.WOOD)
	m.b(-.677,.669,.0,1.394,.13,.749,WOOD,Model.WOOD)
	for a:int in [-1,1]:
		for b:int in [-1,1]:m.b(-.677+.626*a,.335,.32*b,.089,.661,.097,WOOD,Model.WOOD)
	m.b(-.95,.86,-.064,.49,.017,.552,LIME,Model.PAINT,0,-12)
	for k:int in 6:m.b(-.95+.014*k,.873,-.253+.064*k,.36,.003,.011,TRIM,0,0,-12.)
	m.b(-1.013,.88,.037,.164,.007,.071,RED,0,0,-20.)
	# A few objects on the landing set the scale of the descent.
	for k:int in 3:
		var x:=1.347+.357*(k%2)
		var y:=.205+(.413 if k==2 else .0)-2.1
		m.b(x,y,-6.528,.353,.407,.522,BOARD,Model.WOOD)
		m.b(x,y,-6.256,.07,.399,.018,"93744b",Model.PAINT)
		m.b(x-.079,y+.073,-6.243,.124,.083,.011,PAPER)
	for k:int in 2:
		m.b(-1.811+.137*k,.053,-7.511,.079,4.427,.077,TRIM,Model.STEEL)
	for k:int in 4:
		m.b(-1.738,-1.93+k*1.164,-7.402,.336,.062,.146,STEEL,Model.STEEL)
	m.b(-1.233,-.879,-7.363,.471,.688,.261,STEEL,Model.STEEL)
	m.b(-1.233,-.879,-7.223,.418,.626,.033,"717e79",Model.STEEL)
	m.b(-1.233,-.75,-7.197,.311,.131,.019,TRIM)
	m.b(-1.233,-1.005,-7.184,.126,.156,.079,RED,Model.ENAMEL)
	m.b(.0,2.599,-1.021,2.689,.534,.108,LIME,Model.PAINT)
	m.b(0,2.557,-.92,1.142,.309,.064,LEAF)
	m.label("安 全 出 口",0,2.557,-.861,.179,"daffd1",true)
	m.pool(Vector3(-.498,.853,.062),Vector2(.602,.342),BLACK,.64)
	m.flush()
	glow(stage,Vector3(-.131,2.441,.5),"ffc982",2.04,4.28)
	glow(stage,Vector3(-.611,.546,-3.71),"c2e8e3",1.64,5.444)
	glow(stage,Vector3(.064,.75,-6.31),"cfe1f8",1.88,4.11)

func _hand()->void:
	var h:=batch(stage,"RightHand")
	palm=h.root
	h.b(.13,.026,.017,.15,.051,.12,SKIN)
	h.b(.197,.034,.073,.146,.068,.124,HAND_SHADE,0,0,-37.)
	h.post(Vector3(.224,.023,.103),Vector3(.337,.0,.247),.116,SKIN)
	h.post(Vector3(.303,.0,.211),Vector3(.662,-.182,.632),.157,STEEL,Model.PLAID)
	h.post(Vector3(.3,.0,.215),Vector3(.347,-.022,.254),.169,"254253",Model.PLAID)
	h.b(.087,-.005,.093,.113,.046,.049,HAND_SHADE,0,7.,25)
	h.b(.023,-.019,.104,.081,.038,.04,SKIN,0,0,-8)
	h.flush()
	for i:int in 4:
		var digit:=batch(palm,"Knuckle",Vector3(.101,.018,-.052+.033*i))
		var span:=.11-.012*absf(i-2)
		digit.b(-span*.5,.0,0,span,.036,.03,SKIN)
		digit.b(-span,-.015,0,.045,.03,.028,HAND_SHADE,0,52.)
		digit.flush(false)
		fingers.append(digit.root)

func _water(parent:Node3D)->void:
	var tap:=batch(parent,"Rinse",Vector3(.0,1.103,-1.061))
	tap.b(.0,-.049,0,.019,.108,.019,"b8edfa",Model.WATER)
	tap.b(.005,-.06,-.004,.005,.096,.016,"e5f6ee",Model.ENAMEL)
	tap.flush(false)
	stream=tap.root
	for i:int in 9:
		var splash:=batch(parent,"Splash")
		splash.b(.0,.0,.0,.009,.012,.006,"b1dbed",Model.ENAMEL)
		splash.flush(false)
		drops.append(splash.root)
	var deposit:=batch(parent,"SavedPayment",Vector3(.617,.936,-.827),11.)
	for j:int in 13:deposit.b(0,j*.008,0,.24,.008,.15,RED if j%2 else "ebaf95",Model.PAINT,0,-j*.72)
	deposit.b(0,.053,0,.066,.111,.16,WARM,Model.PAINT)
	deposit.flush(false)

func animate(cam:Camera3D,t:float,finish:bool)->void:
	var splash:=smoothstep(3.67,3.83,t)*(1.-smoothstep(5.23,5.64,t))
	stream.visible=splash>.0
	stream.scale.y=maxf(.001,splash)
	for i:int in drops.size():
		var p:=fposmod(3.6*t+.112*i,1.)
		drops[i].visible=splash>.34
		drops[i].position=Vector3(.083*cos(i*5.)*p,1.012+.161*p*(1.-p),-1.061+(.044+.089*sin(i*5.))*p)
	if t<1.38:
		var reach:=smoothstep(0.,.66,t)
		var pull:=smoothstep(.73,1.373,t)
		var slip:=Vector3(.412*pull,.235*sin(PI*pull)-.137*pull,.646*pull)
		refund.position=PICKUP+slip
		refund.rotation=Vector3(.16*pull,-.34*pull,-.08*pull)
		palm.position=refund.position+Vector3(.0,.121,0)+Vector3(.494,.228,.675)*(1.-reach)
		palm.rotation=refund.rotation
		var close:=smoothstep(.54,.774,t)
		for k:int in fingers.size():fingers[k].rotation.z=lerpf(-.49,.231,close)
		_shot(cam,Vector3(.008,1.487,.944).lerp(Vector3(-.248,1.393,.764),reach)+Vector3(.17,.093,.068)*pull,Vector3(-.43,.913,.04),47.+7.*pull)
	elif t<3.446:
		var a:=(t-1.38)/2.066
		var p:=smoothstep(-.108,1.199,a)
		var bob:=sin(a*PI*12.)
		var height:=1.553-2.063*clampf((p-.189)/.78,.0,1.)
		_shot(cam,Vector3(.104+.045*bob,height+.054*absf(bob),.065-4.969*p),Vector3(.055,height-4.144+3.407*p,-3.92-4.487*p),67.)
		cam.rotate_object_local(Vector3.BACK,.019*bob)
	else:
		var ease:=smoothstep(3.45,6.83,t)
		var pan:=.59 if finish else 0.
		var tilt:=.162*sin(PI*smoothstep(3.57,5.06,t))
		_shot(cam,Vector3(.76,1.504,1.442).lerp(Vector3(.02-pan,1.831,.222),ease)-Vector3.UP*tilt,Vector3(.194,1.218,-1.22).lerp(Vector3(-pan,1.937,-1.47),ease),52.-ease*7.,false)

func _shot(cam:Camera3D,start:Vector3,focus:Vector3,deg:float,stairs:=true)->void:
	var loc:Node3D=stage if stairs else stage.get_parent()
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.fov=deg
	cam.global_position=loc.to_global(start)
	cam.look_at(loc.to_global(focus))
