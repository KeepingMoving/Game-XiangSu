extends RefCounted
## R04 用于两秒的车尾上升气流。每件东西保留原落脚高度，受风只改变竖直分量。
var bike
var site
var state:Dictionary

func _init(market)->void:
	site=market
	bike=site.bike
	state=site.data.get_or_add("wake",{})

func sample(id:String,ground:Vector3,dt:float,free:bool)->Vector3:
	if not free or not ground.is_finite():
		state.erase(id)
		return ground
	var inside:=false
	if site.host.controls.driving and site.data.gust>0.0 and site.host.diary.state.owned.has("T08"):
		var p:Vector3=bike.to_local(ground)
		inside=absf(p.x)<0.95 and p.z>1.05 and p.z<3.89 and absf(p.y)<1.28
		if inside: inside=not site.wind_blocked(bike.to_global(Vector3(0,0.7,1.03)),ground)
	if not inside and not state.has(id): return ground
	var s:Dictionary=state.get_or_add(id,{"y":0.0,"v":0.0})
	var add:float=4.0 if inside and s.y<2.9 else -16.0
	s.v=minf(5.0,s.v+add*dt)
	s.y+=s.v*dt
	if s.y<=0:
		state.erase(id)
		return ground
	return ground+Vector3.UP*s.y
