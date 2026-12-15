extends RefCounted
## Insert on the apartment side of the real door plate. The brass bevel
## surrounds a recessed sclera, moving pupil, shutters and a fixed glint.
const M:=preload("res://scripts/apartment/palette_model.gd")
const LENS:=Vector3(0.,1.55,3.752)
var ring:Node3D
var gaze:Node3D
var top:Node3D
var bottom:Node3D

func mount(owner)->void:
	var rim:M=owner.model("VisitorGlass",LENS,180.)
	ring=rim.root
	rim.b(.0,.0,.001,.124,.115,.016,"201d19",M.STEEL)
	for i:int in 40:
		var angle:=TAU*i/40.
		var c:=cos(angle)
		var s:=sin(angle)
		rim.b(.051*c,.051*s,.015,.015,.009,.029,"65412a" if i%4==0 else "94683d",M.BRASS,rad_to_deg(angle))
		rim.b(.046*c,.046*s,.031,.006,.0076,.005,"c39a5d",M.BRASS,rad_to_deg(angle))
		rim.b(.041*c,.041*s,.027,.005,.007,.01,"241a17",M.STEEL,rad_to_deg(angle))
	# Concave, chipped ivory. Individual stepped facets remain visible
	# at minimum focus and reflect the green stair light from the room.
	for j:int in range(-6,7):
		var dist:=absf(j/6.)
		var span:=.071-.039*dist*dist
		rim.b(.0,j*.0032,.012-.004*dist,span,.0033,.007,"8c6651" if abs(j)>4 else "bcb89f",M.ENAMEL)
	rim.b(-.021,.017,.034,.009,.003,.001,"739796",M.ENAMEL,40.)
	rim.b(-.016,.021,.034,.005,.002,.001,"c1edcf",M.LED,32.)
	rim.b(.024,-.016,.034,.003,.003,.001,"80b7b5",M.ENAMEL)
	rim.flush(false)
	var pupil:M=owner.model("Gaze",Vector3(.0,.0,.017),.0,ring)
	gaze=pupil.root
	for i:int in 20:
		var theta:=TAU*i/20.
		pupil.b(.011*cos(theta),.011*sin(theta),0,.014,.0048,.005,"58321f" if i%3 else "39201b",M.STEEL,rad_to_deg(theta))
	pupil.b(.0,.0,.002,.016,.021,.006,"16121b")
	pupil.b(.0,.0,.002,.021,.016,.006,"17131a")
	pupil.b(.003,.005,.006,.0031,.0031,.001,"f6cb9b",M.LED)
	pupil.flush(false)
	for d:float in [1.,-1.]:
		var lid:M=owner.model("UpperLid" if d>0. else "LowerLid",Vector3.ZERO,0.,ring)
		if d>0.:top=lid.root
		else:bottom=lid.root
		lid.b(.0,.016*d,.025,.078,.032,.002,"151419")
		for i:int in range(-6,7):
			var x:=i/6.
			lid.b(x*.0058,-d*.008*x*x,.026,.006,.003,.002,"321b1d" if abs(i)<5 else "19151a")
		lid.flush(false)
	ring.hide()

func frame(shot:String,t:float)->void:
	ring.visible=shot in ["keys","door"]
	if not ring.visible:return
	var opening:=smoothstep(55.97,56.46,t)*(1.-smoothstep(57.59,57.72,t))
	var blink:=smoothstep(56.713,56.786,t)*(1.-smoothstep(56.794,56.918,t))
	var gap:=opening*(1.-blink)
	top.position.y=.019*gap
	bottom.position.y=-.015*gap
	gaze.position.x=.011-.017*smoothstep(56.39,56.51,t)+.006*smoothstep(56.904,57.01,t)
	gaze.position.y=-.005+.007*smoothstep(56.33,56.62,t)
