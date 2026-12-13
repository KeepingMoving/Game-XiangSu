extends Node3D
## 可吹散的热雾只影响近处视野，不改变检修件的温度。每天各生成一次。
const M = preload("../../scenery/shapes.gd")
const POSITIONS := [Vector3(25.57,0,-16.1),Vector3(34.85,0,32.47),Vector3(59.64,0,57.94)]
var sites := POSITIONS
var clouds := []
var pieces := []
var fade := {}
var time := 0.0
var host
var data: Dictionary

func setup(scene,saved: Dictionary) -> void:
	host=scene
	data=saved
	data.merge({"gust_available":false,"cleared":{}})
	for p in sites:
		var heap:=M.root(self,p,"Mist")
		var group: Array=[]
		for j in 12:
			group.append(M.cube(heap,Vector3.ZERO,Vector3(0.24+j%3*0.06,0.19,0.26),"fddcac" if j%3 else "ffffdc",0.18,0.28))
		clouds.append(heap)
		pieces.append(group)

func step(dt: float,block: Callable) -> void:
	time+=dt
	var walk: bool=data.ice>0 and data.gust_available and not host.controls.driving and host.controls.keys.has(KEY_SHIFT) and Vector2(host.player.velocity.x,host.player.velocity.z).length()>1.8
	for i in sites.size():
		var heap: Node3D=clouds[i]
		var gap: float=host.feet.distance_squared_to(sites[i])
		var gone: bool=data.cleared.get(i,0)==host.diary.state.day
		if fade.has(i):
			fade[i]=maxf(0,fade[i]-dt)
			if fade[i]<=0: fade.erase(i)
		heap.visible=gap<400 and (not gone or fade.has(i))
		if not heap.visible: continue
		if walk and gap<=3.6 and not gone and not block.call(host.feet+Vector3.UP,sites[i]+Vector3.UP*0.72):
			data.cleared[i]=host.diary.state.day
			data.gust_available=false
			fade[i]=0.38
			host.tell("热雾散了，脚下的路露出来了。","water")
			host.diary.save()
			walk=false
		var lift: float=1.0-fade[i]/0.38 if fade.has(i) else 0.0
		for j in pieces[i].size():
			var puff: Node3D=pieces[i][j]
			var r:=fmod(time*0.73+j*0.163,1.0)
			var size: float=(0.28+0.78*sin(r*PI))*(1-lift)
			puff.scale=Vector3.ONE*maxf(0.015,size)
			puff.position=Vector3(0.47*cos(j*2.31+r)+lift*j*0.15,0.38+r*1.48+lift*0.68,0.44*sin(j*3.51+r))
