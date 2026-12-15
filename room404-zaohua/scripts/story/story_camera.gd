extends RefCounted
## Fixed interior cameras, all measurements in metres. The player never crosses the threshold.
var _clock:=0.
var _active:=""
var _from:Transform3D
var _blend:=0.
var _vfov:=0.

func _shot(s:Dictionary)->Array:
	match s.intro_shot:
		"sign":return [Vector3(-.79,1.986,2.54),Vector3(-.11,2.169,3.72),33.]
		"button":
			var amount:=smoothstep(18.91,20.33,s.age)-smoothstep(21.46,22.69,s.age)
			return [Vector3(1.734,1.541,1.738).lerp(Vector3(1.584,1.356,1.172),amount),Vector3(1.384,1.445,.56).lerp(Vector3(1.222,1.222,.734),amount),40.-11.*amount]
		"landlady":
			var clasp:=smoothstep(23.14,23.91,s.age)*(1.-smoothstep(25.34,26.18,s.age))
			return [Vector3(.26,1.662,1.293).lerp(Vector3(.05,1.513,1.697),clasp),
				Vector3(.064,1.542,3.14).lerp(Vector3(-.363,1.145,2.603),clasp),50.-11.*clasp]
		"room":return [Vector3(2.58,2.186,2.444),Vector3(-.211,1.093,-1.348),68.]
		"paper":return [Vector3(.414,1.265,.481),Vector3(.174,.815,.047),36.]
		"carbon":
			var draw:=smoothstep(34.3,36.12,s.age)
			return [Vector3(.415,1.24,.523),Vector3(.218,.8,.09+.068*draw),37.]
		"strip":return [Vector3(-.272,.718,-1.488),Vector3(-.693,.176,-2.778),54.]
		"shoes":return [Vector3(.443,.535,2.624),Vector3(1.861,.107,3.355),39.]
		"coat":return [Vector3(-1.332,1.414,1.777),Vector3(-2.676,1.221,3.077),43.]
		"door":return [Vector3(.791,1.563,1.465),Vector3(.036,1.452,3.862),51.]
		"keys":return [Vector3(.489,1.423,2.913),Vector3(.125,1.411,3.392),42.]
		"turn_page":return [Vector3(.063,1.208,.213),Vector3(-.093,1.012+.249*smoothstep(58.48,60.01,s.age),-.356),43.]
		_:return [Vector3(1.447,1.546,2.405),Vector3(-.237,1.274,-2.378),62.]

func frame(s:Dictionary,cam:Camera3D,player:Camera3D,dt:float)->void:
	_clock+=dt
	var eye:Vector3
	var target:Vector3
	var fov:=46.
	var focus:String=s.mode+":"+str(s.get("page",""))
	if s.mode in ["breach","receipt"]:return
	if s.mode=="menu":
		eye=Vector3(1.989,1.566,2.13)
		target=Vector3(.849,1.392,.718)
		fov=37.
	elif s.mode=="intro":
		var shot:=_shot(s)
		eye=shot[0]
		target=shot[1]
		fov=shot[2]
		eye=eye.lerp(target,.074*s.intro_t)
		focus+=":"+s.intro_shot
	elif s.mode=="table":
		eye=Vector3(.22,1.526,1.106)
		target=Vector3(.222,1.099,-1.281)
		fov=50.
		focus="tribunal"
		if s.trial==3:target.y+=.27;fov=39.
		if s.trial==4:eye.y=1.361;target.y-=.11
	elif s.mode=="shoes" or (s.mode=="film" and s.end_no==6):
		eye=Vector3(.218,.254,2.516)
		target=Vector3(.634,.119,3.423)
		fov=34.
	elif s.mode=="film":
		eye=Vector3(.055,1.636,.53)
		target=Vector3(.325,.793,.072)
		fov=42.
		eye=eye.lerp(Vector3(.02,.895,.08),.078*smoothstep(.0,6.,s.age))
	elif s.hiding:
		eye=Vector3(-2.604,1.273,2.678)
		target=Vector3(.04,1.19,3.61)
	elif s.mode=="sleep":
		eye=Vector3(-3.054,1.021,-1.111)
		target=Vector3(.704,2.716,-.295)
	elif s.page=="mirror":
		eye=Vector3(2.039,1.309,-.521)
		target=Vector3(3.755,1.073,.242)
		fov=58.
	elif s.page=="bed":
		eye=Vector3(-.99,.494,-.223)
		target=Vector3(-2.172,.33,-.91)
	elif s.page=="tv":
		eye=Vector3(.189,1.364,-1.604)
		target=Vector3(.701,1.35,-3.366)
		fov=49.
	else:
		_active=""
		if not player.current:player.make_current()
		return
	if not cam.current:cam.make_current()
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.near=.027
	cam.far=48.
	if focus!=_active:
		_from=cam.global_transform if _active else player.global_transform
		_active=focus
		_vfov=cam.fov
		_blend=1. if s.mode in ["intro","menu","film","shoes"] else .0
	_blend=minf(1.,_blend+dt*3.46)
	eye+=Vector3(sin(.42*_clock)*.018,.008*sin(1.147*_clock),.01*sin(.71*_clock))
	var pose:=Transform3D(Basis.IDENTITY,eye).looking_at(target,Vector3.UP)
	cam.global_transform=_from.interpolate_with(pose,smoothstep(0.,1.,_blend))
	cam.fov=lerpf(_vfov,fov,smoothstep(0.,1.,_blend))
