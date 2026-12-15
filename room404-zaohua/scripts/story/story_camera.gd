extends RefCounted
## Fixed interior cameras, all measurements in metres. The player never crosses the threshold.
# Inspection inserts. Offsetting the optical axis keeps the real prop to
# the left of the paper slip without moving it or its interaction point.
const DETAILS:={
	"chain":[Vector3(.18,1.432,2.46),Vector3(-.384,1.324,3.849),49.],
	"shoes":[Vector3(2.044,1.66,1.723),Vector3(1.86,.129,3.271),63.],
	"stool":[Vector3(-1.734,.628,.874),Vector3(-.944,.308,-.055),46.],
	"strip":[Vector3(-.454,.584,-2.283),Vector3(-.83,.084,-2.857),45.],
	"wardrobe":[Vector3(-.818,1.346,1.859),Vector3(-3.212,1.147,2.467),63.],
	"bin":[Vector3(-1.339,.916,2.5),Vector3(-1.891,.317,3.396),53.],
	"sleep":[Vector3(-1.337,1.18,.217),Vector3(-3.141,.479,-.991),55.],
	"bed":[Vector3(-1.205,.59,-.91),Vector3(-1.949,.274,-.381),49.],
}
var mark:=Vector3.ZERO
var iris:=.0
var _clock:=0.
var _active:=""
const Rest:=preload("res://scripts/story/night_rest.gd")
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
	if s.mode=="intro":
		var shot:=_shot(s)
		eye=shot[0]
		target=shot[1]
		fov=shot[2]
		# The edit is cut on objects, not on a new sentence. A continuous
		# move across two captions must not jump back to its first mark.
		var turn:=Vector3.UP.cross(eye.direction_to(target)).normalized()
		var range_m:=eye.distance_to(target)
		var t:float=s.intro_t
		iris=.47
		match s.intro_shot:
			"sign":
				t=smoothstep(16.,18.85,s.age)
				eye+=turn*.23*(1.-t)
				iris=.71
			"button":
				var near:=smoothstep(18.89,20.37,s.age)-smoothstep(21.52,22.67,s.age)
				iris=.52+.33*near
			"landlady":
				t=clampf((s.age-22.71)/7.29,0.,1.)
				eye+=turn*(.126-.239*t)
				iris=.51
			"room":
				eye+=turn*(.48-.92*t)
				target.x+=.67-.77*t
				iris=.09
			"paper","carbon":
				t=clampf((s.age-32.55)/4.71,0.,1.)
				eye+=turn*(.035-.07*t)
				iris=.26
			"strip":
				eye+=turn*(.263*t-.14)
				iris=.63
			"shoes":
				eye+=turn*(.49*t-.21)
				iris=.28
			"coat":
				var fall:=smoothstep(45.61,46.61,s.age)
				eye=eye.lerp(Vector3(-1.737,.437,2.244),fall)
				target=target.lerp(Vector3(-2.157,.041,2.782),fall)
				fov=43.-11.*fall
				iris=.38+.36*fall
			"door":
				if s.age>54.:
					var near:=smoothstep(54.01,56.986,s.age)
					eye=Vector3(.293,1.576,2.845).lerp(Vector3(.004,1.558,3.563),near)
					target=Vector3(.0,1.55,3.732)
					fov=43.-6.*near
					iris=.52+.39*near
					range_m=eye.distance_to(target)
				else:eye+=turn*(.14*t-.18)
			"keys":
				t=clampf((s.age-49.5)/4.7,.0,1.)
				iris=.84
			"turn_page":
				t=clampf((s.age-58.)/7.,.0,1.)
				iris=.65
		eye=eye.lerp(target,.105*smoothstep(0.,1.,t))
		var moment:float=s.age
		eye+=Vector3(.004*sin(moment*2.1),.0034*cos(moment*2.87),.003*sin(moment*1.88))*minf(1.,range_m)
		mark=target
		focus+=":"+s.intro_shot
	elif s.mode=="table":
		eye=Vector3(.22,1.526,1.106)
		target=Vector3(.222,1.099,-1.281)
		fov=50.
		focus="tribunal"
		if s.trial==3:target.y+=.27;fov=39.
		if s.trial==4:eye.y=1.361;target.y-=.11
	elif s.mode=="shoes":
		eye=Vector3(.218,.254,2.516)
		target=Vector3(.634,.119,3.423)
		fov=34.
	elif s.hiding:
		eye=Vector3(-2.604,1.273,2.678)
		target=Vector3(.04,1.19,3.61)
	elif s.mode=="sleep":
		eye=Vector3(-3.054,1.021,-1.111)
		target=Vector3(.704,2.716,-.295)
		if s.unfinished:
			var wake:=smoothstep(.39,.91,s.age)
			var impact:float=maxf(0.,s.age-Rest.IMPACT)
			var jolt:=exp(-impact*9.)*sin(impact*59.)
			var rush:=smoothstep(.31,.94,impact)
			eye+=Vector3(.044*jolt,.134*wake+.076*jolt,.29*wake-.086*rush)
			target=target.lerp(Vector3(.013,1.45+.17*jolt,3.79),wake)
			target=target.lerp(Vector3(-2.52,1.635,-.271),rush)
			fov=46.-11.*wake+9.*rush+1.9*jolt
	elif s.page=="mirror":
		eye=Vector3(2.039,1.309,-.521)
		target=Vector3(3.755,1.073,.242)
		fov=58.
	elif s.page in DETAILS:
		var angle:Array=DETAILS[s.page]
		eye=angle[0]
		target=angle[1]
		fov=angle[2]
		var right:=eye.direction_to(target).cross(Vector3.UP).normalized()
		var half_angle:=tan(deg_to_rad(fov)*.5)
		var aspect:=cam.get_viewport().get_visible_rect().size.aspect()
		if s.page=="shoes":
			# Translate the whole rig. Panning alone foreshortens the row of five pairs.
			var pan:=right*eye.distance_to(target)*half_angle*.75
			eye+=pan
			target+=pan
		else:target+=right*eye.distance_to(target)*half_angle*.63
		fov=rad_to_deg(2.*atan(half_angle*maxf(1.,(16./9.)/maxf(1.,aspect))))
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
	if s.mode=="intro":
		var aspect:=cam.get_viewport().get_visible_rect().size.aspect()
		fov=rad_to_deg(2.*atan(tan(deg_to_rad(fov)*.5)*maxf(1.,(16./9.)/maxf(1.,aspect))))
	else:eye+=Vector3(sin(.42*_clock)*.018,.008*sin(1.147*_clock),.01*sin(.71*_clock))
	var pose:=Transform3D(Basis.IDENTITY,eye).looking_at(target,Vector3.UP)
	cam.global_transform=_from.interpolate_with(pose,smoothstep(0.,1.,_blend))
	cam.fov=lerpf(_vfov,fov,smoothstep(0.,1.,_blend))
