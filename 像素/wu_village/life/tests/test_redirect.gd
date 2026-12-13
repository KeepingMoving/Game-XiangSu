extends "play_case.gd"
const Flight := preload("../activities/delivery/flight.gd")
func exercise() -> void:
	var f:=Flight.new()
	var d=f.initial()
	d.leaf=Vector3(200,0,200)
	for letter in ["O","U"]:
		var aim:=Vector3(0,1.42,-5)
		var shot: Dictionary=f.launch(Vector3.ZERO,aim,0)
		shot.frames={letter:{"p":Vector3(0,0,-5.45),"mode":0}}
		var result: Dictionary=f.preview(d,shot)
		check(result.get("letter","")==letter and result.hit==-5,"字牌可接 "+letter)
		check(not shot.has("used") and shot.p.z==0,"预览不动本体")
	var shot:=f.launch(Vector3.ZERO,Vector3(0,1.42,-5),0)
	shot.frames={"L":{"p":Vector3(0,0,-4.82),"mode":0}}
	var before:=f.preview(d,shot)
	var result: Dictionary={}
	var steps:=0
	while result.is_empty() and steps<400:
		result=f.step(d,shot,steps*Flight.STEP)
		steps+=1
	check(absf(shot.v.z)<0.01 and shot.v.x>5.59,"L 把水平切向转过直角")
	check(steps<400 and shot.get("used",[]).size()==1 and result.p.distance_to(before.p)<0.001,"同一块每段只弹一次且实飞对齐")
	shot=f.launch(Vector3.ZERO,Vector3(0,1.42,-5),0)
	shot.frames={"L":{"p":Vector3(0,0,-4.82),"mode":1}}
	var other:=f.preview(d,shot)
	check(other.get("turn",Vector3.ZERO).x< -0.99 and before.get("turn",Vector3.ZERO).x>0.99,"左右转向预览和实飞相同")
	check(other.p.x< -0.45 and before.p.x>0.45,"反装向另一边拐")
	check(not f.can_redirect({"used":["a","b","c","d"]},"L") and not f.can_redirect({"used":["U"]},"U"),"每段最多四个字")
	finished=true
