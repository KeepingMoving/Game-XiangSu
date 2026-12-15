extends RefCounted
## Coordinates are local to the upright CRT (+Z out of the screen). The
## stationary interaction volume covers the guest, never the cabinet or dials.
const M:=preload("res://room404/world/model.gd")
const Props:=preload("res://scripts/apartment/item_models.gd")
const Supper:=preload("res://scripts/story/supper.gd")
const ELBOW_TO_PALM:=Vector3(-.075,-.257,.154)
const SHOULDERS:=Vector3(0,1.217,.368)
var _visitor:Node3D
var _torso:Node3D
var _head:Node3D
var _arms:Array[Node3D]=[]
var _bowl:Node3D
var _steam:Array[Node3D]=[]
var _contacts:Array[StaticBody3D]=[]
var _counter:Label3D
var _readout:Node3D
var _seconds:=-1
var _start:Vector3
var _catching:=false

func build(room)->void:
	_visitor=room._parts.visitor
	_torso=_visitor.get_node("Torso")
	_head=_torso.get_node("Head")
	_arms.append(_torso.get_node("Left"))
	_arms.append(_torso.get_node("Right"))
	var guest:M=room._model("supper_guest",room.TV)
	_contacts.append(guest.collider("tv_guest",0,1.181,.582,.448,.557,.34))
	# Fingers hang in front of the cabinet. A ray through them would
	# otherwise snap to the drawer behind her on a touch screen.
	for side:float in [-1.,1.]:
		_contacts.append(guest.collider("tv_guest",.248*side,.951,.681,.17,.536,.29))
	for body:StaticBody3D in _contacts:
		body.collision_mask=0
		body.collision_layer=0
	var bowl:M=room._model("supper_bowl",Vector3.ZERO,0.,"visitor")
	_bowl=bowl.root
	Props.build(bowl,"hot")
	_bowl.hide()
	for i:int in 3:
		var mist:M=bowl.joint("Steam"+str(i),Vector3.ZERO)
		for j:int in 5:
			mist.b(.009*sin(1.15*j),.012*j,.0,.009,.014,.009,"eadbb9" if j%2 else "c6c8b5")
		mist.flush(false)
		_steam.append(mist.root)
	# The display sits on the upper left of the glass, just clear of her hair.
	var readout:M=room._model("ad_readout",Vector3(-.307,1.407,.378),0.,"tv")
	_readout=readout.root
	readout.b(0,0,0,.23,.103,.006,"200f0d")
	_counter=readout.label("",0,.001,.005,.073,"ffedbe",true)
	readout.flush(false)
	_readout.hide()

func present(s:Dictionary)->void:
	var hungry:bool=s.mode=="room" and s.event=="drama" and s.ad_on_air
	var eating:bool=s.mode=="room" and s.get("supper_left",0.)>0.
	# Keep the drawer occluded until the guest has withdrawn. The bowl
	# is already spent, so a second press cannot target either object.
	var layer:=4 if (hungry and _torso.visible) or eating else 0
	if _contacts[0].collision_layer!=layer:
		for body:StaticBody3D in _contacts:body.collision_layer=layer
	_readout.visible=hungry
	if hungry and ceili(s.ad_left)!=_seconds:
		_seconds=ceili(s.ad_left)
		_counter.text="%03d秒"%_seconds
	if not eating:
		if _catching:
			_catching=false
			_bowl.hide()
			_visitor.visible=hungry or s.mode=="menu"
			for arm:Node3D in _arms:arm.rotation=Vector3.ZERO
		return
	if not _catching:
		_catching=true
		var camera:=_visitor.get_viewport().get_camera_3d()
		_start=_visitor.to_local(camera.to_global(Vector3(.155,-.264,-.491)))
		_bowl.show()
		_visitor.show()
		_torso.show()
	_pose(Supper.RECEIVE-s.supper_left)

func _pose(t:float)->void:
	var catch:=smoothstep(.0,.45,t)
	var lift:=smoothstep(.37,1.02,t)-smoothstep(1.41,1.84,t)
	var sip:=smoothstep(.82,1.23,t)-smoothstep(1.32,1.76,t)
	var swallow:=smoothstep(1.28,1.48,t)-smoothstep(1.48,1.7,t)
	var pull:=smoothstep(1.76,Supper.RECEIVE,t)
	var lean:=smoothstep(.0,.42,t)-smoothstep(.48,.94,t)
	_torso.position=SHOULDERS+Vector3(0,-.023*lean+.013*swallow,.08*lean-.91*pull)
	_torso.rotation=Vector3(.07*lean,0,0)
	_head.rotation=Vector3(.24*lean+.27*lift-.24*swallow,-.07*lean,.048*sip)
	var grip:=Vector3(0,.808+.127*lift+.033*sip,.84+.126*lean+.045*lift-.91*pull)
	_bowl.position=_start.lerp(grip,catch)+Vector3(0,.059*sin(PI*catch),0)
	_bowl.rotation=Vector3(.17*(1.-catch)+.38*sip,-.27*(1.-catch),.036*swallow)
	for i:int in _arms.size():
		var arm:=_arms[i]
		var side:=2.*i-1.
		var target:=grip+Vector3(.166*side,.089,.006)
		var toward:Vector3=_torso.transform.affine_inverse()*target-arm.position
		var palm:=ELBOW_TO_PALM*Vector3(side,1,1)
		var reach:=Quaternion(palm.normalized(),toward.normalized())
		arm.quaternion=Quaternion.IDENTITY.slerp(reach,smoothstep(.0,.38,t))
	for i:int in _steam.size():
		var rise:=fposmod(t*1.8+i*.317,1.)
		var mist:=_steam[i]
		mist.visible=t<1.68 and rise<.93
		mist.position=Vector3(-.093+.054*i+.015*sin(t*6.+i),.197+.129*rise,.008)
		mist.scale=Vector3.ONE*(.33+.65*sin(PI*rise))
