extends Node3D
## 只在生活入口的当前实例切开原图。其余 ground 顶点仍是 Street 原有世界坐标，保留烘焙路纹。
const Soil = preload("soil.gd")
const Batch = preload("../../../world/landscape/block_batch.gd")
const Model = preload("../../scenery/shapes.gd")
const PALETTE = ["b26442","954831","c5704b","a45437","793b2c","ce754a","ab593e"]
const WOOD = ["b97740","bf8248","ab6734","cc9350","d6a263"]
var soil
var chunks := {}
var _lane: MeshInstance3D
var _slab: CollisionShape3D
var _old_mesh: Mesh
var cutaway: Node3D
var _rim: MultiMeshInstance3D
var _rim_before := true
var _rows: MultiMeshInstance3D
var _old_plants: MultiMesh

func setup(street: Node3D,rule) -> void:
	soil=rule
	soil.protect(street.terrain.get_image())
	var fixed := Batch.new(self)
	_strata()
	_cut(street,fixed)
	var rng := RandomNumberGenerator.new()
	rng.seed=15052
	for k in Soil.AREAS:
		_edges(fixed,k,rng)
		rebuild(k)
	_boards(fixed)
	_trim(fixed,rng)
	fixed.bake("VinesAndRoots")

func _without(shapes: Array,cut: Rect2) -> Array:
	var next := []
	for box: Rect2 in shapes:
		var overlap := box.intersection(cut)
		if not overlap.has_area():
			next.append(box)
			continue
		var nw := box.position
		var se := box.end
		var p := overlap.position
		var q := overlap.end
		for part: Rect2 in [Rect2(nw,Vector2(box.size.x,p.y-nw.y)),Rect2(nw.x,q.y,box.size.x,se.y-q.y),
			Rect2(nw.x,p.y,p.x-nw.x,q.y-p.y),Rect2(q.x,p.y,se.x-q.x,q.y-p.y)]:
			if part.has_area(): next.append(part)
	return next

func _cut(street: Node3D,b: Batch) -> void:
	_rim=street.get_node("CraterRim")
	_rim_before=_rim.visible
	_rim.hide()
	_lane=street.get_node("SunBakedLane")
	_old_mesh=_lane.mesh
	var size: Vector2 = _old_mesh.size
	for shape: CollisionShape3D in street.get_node("ProtectedTerrain").get_children():
		if shape.shape is BoxShape3D and shape.shape.size.x>200 and shape.shape.size.z>200 and shape.position.y<0:
			_slab=shape
			break
	assert(_slab!=null,"Street 主地面缺失")
	var extent: Vector3 = _slab.shape.size
	var slab := Vector2(extent.x,extent.z)
	var pieces := [Rect2(-size*0.5,size)]
	var solids := [Rect2(-slab*0.5,slab)]
	for region: Rect2i in Soil.AREAS.values():
		pieces=_without(pieces,Rect2(region))
		solids=_without(solids,Rect2(region))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_old_mesh.surface_get_material(0))
	surface.set_normal(Vector3.UP)
	for tile: Rect2 in pieces:
		var p := tile.position
		var q := tile.end
		for v: Vector2 in [p,Vector2(q.x,p.y),q,p,q,Vector2(p.x,q.y)]:
			surface.add_vertex(Vector3(v.x,0,v.y))
	_lane.mesh=surface.commit()
	_slab.disabled=true
	for tile: Rect2 in solids:
		var c := tile.get_center()
		b.solid(Vector3(c.x,_slab.position.y,c.y),Vector3(tile.size.x,extent.y,tile.size.y))
	# 田垄跨越数格，整行替换，只在暴露的原土上长出新叶。
	_rows=street.get_node("SweetPotato")
	_old_plants=_rows.multimesh
	var rows := MultiMesh.new()
	rows.transform_format=MultiMesh.TRANSFORM_3D
	rows.mesh=_old_plants.mesh
	rows.use_colors=true
	rows.instance_count=_old_plants.instance_count
	var j := 0
	for i in rows.instance_count:
		var axis := _old_plants.get_instance_transform(i)
		if axis.origin.x>=35 and axis.origin.x<41: continue
		rows.set_instance_transform(j,axis)
		rows.set_instance_color(j,_old_plants.get_instance_color(i))
		j+=1
	rows.visible_instance_count=j
	_rows.multimesh=rows

func _exit_tree() -> void:
	if is_instance_valid(_lane): _lane.mesh=_old_mesh
	if is_instance_valid(_rim): _rim.visible=_rim_before
	if is_instance_valid(_slab): _slab.disabled=false
	if is_instance_valid(_rows): _rows.multimesh=_old_plants

## 固定的地下边墙负责封闭，不允许从外壁钻进世界背面。
func _edges(b: Batch,k: String,rng: RandomNumberGenerator) -> void:
	var rect: Rect2i = Soil.AREAS[k]
	var c := Vector2(rect.get_center())
	var w: int = rect.size.x
	var bottom: int = Soil.BOTTOM[k]
	var base := Vector3(c.x,-bottom-0.15,c.y)
	b.solid(base,Vector3(w,0.3,w))
	b.box(base,Vector3(w,0.3,w),Color("8a432e" if k!="shoal" else "7b7762"))
	for side in 4:
		b.frame=Transform3D(Basis(Vector3.UP,side*PI*0.5),Vector3(c.x,0,c.y))
		b.solid(Vector3(0,-bottom*0.5,-w*0.5-0.12),Vector3(w, bottom,0.24))
		b.box(Vector3(0,-bottom*0.5,-w*0.5-0.12),Vector3(w,bottom,0.23),Color("6c392d"))
		for layer in bottom:
			var patches := 3 if k=="crater" else 1
			for band in patches:
				var x := -w*0.5
				var h := 1.0/patches
				while x<w*0.5-0.001:
					var span := minf(w*0.5-x,rng.randi_range(2,6)*0.2)
					var line := Vector3(x+span*0.5,-layer-(band+0.5)*h,-w*0.5)
					var tone := Color(PALETTE[rng.randi()%PALETTE.size()]).darkened(0.012*layer)
					if k=="shoal": tone=Color("928365")
					b.box(line,Vector3(span,h+0.002,rng.randf_range(0.025,0.19)),tone)
					if k=="crater":
						b.box(line+Vector3(0.08,0.02,0.075),Vector3(0.16,0.095,0.08),tone.lightened(0.1))
						if rng.randf()<0.12:
							b.box(line+Vector3(-0.06,0.11,0.09),Vector3(0.1,0.045,0.07),Color("ebad66"))
					x+=span
	b.frame=Transform3D.IDENTITY
	if k=="crater":
		for i in 360:
			var p := Vector3(50+rng.randf()*10,-14.997,53+rng.randf()*10)
			var chip := Color(["ad6039","9b5136","c57a4a","6b4d39"][i%4])
			b.box(p,Vector3(0.09*(1+i%4),0.018,0.1*(1+i%3)),chip)
	b.bake(k.to_pascal_case()+"Rocks")

## 批量改变后仅重建发生改变的一片。每柱一条碰撞，碎石、叶片、色带全用同一批网格。
func rebuild(k: String) -> void:
	if chunks.has(k):
		var previous: Node = chunks[k]
		remove_child(previous)
		previous.queue_free()
	var root := Model.root(self,Vector3.ZERO,k.to_pascal_case()+"Soil")
	chunks[k]=root
	var b := Batch.new(root)
	var rect: Rect2i = Soil.AREAS[k]
	var solid: StaticBody3D = root.get_node("ProtectedTerrain")
	solid.collision_layer=3
	var base: int = Soil.BOTTOM[k]
	for x in range(rect.position.x,rect.end.x):
		for z in range(rect.position.y,rect.end.y):
			if k=="crater" and z>=56: continue
			var c := Vector2i(x,z)
			var h: int = soil.depth(c)
			if h==base: continue
			var p := Vector3(x+0.5,-h,z+0.5)
			var length := float(base-h)
			b.solid(p-Vector3.UP*length*0.5,Vector3(1,length,1))
			var is_fill: bool = Vector3i(x,-h-1,z) in soil.data.blocks
			var ink := Color("b69761" if is_fill else PALETTE[absi(7*x+z*13+h)%7])
			if k=="shoal": ink=Color("997e5a" if (x+z)%2 else "b49b6e")
			b.box(p-Vector3.UP*length*0.5,Vector3(1,length,1),ink.darkened(0.11))
			for i in 8:
				var patch := Vector3((i%4-1.5)*0.25,0.0,(floori(i/4.0)-0.5)*0.5)
				b.box(p+patch,Vector3(0.245,0.023,0.486),ink.lightened(0.02*((x+z+i*7)%5)))
			if k=="slope" and h==0 and not is_fill:
				_sprout(b,p,absi(x*17+z*9))
			if k=="shoal" and h==0:
				b.box(p+Vector3(0.16,0.05,0.2),Vector3(0.21,0.115,0.14),Color("e0d9b5"))
				b.box(p+Vector3(0.31,0.02,0.15),Vector3(0.13,0.07,0.09),Color("fff5d9"))
			if k=="crater":
				for i in range(h,base):
					var front := Vector3(x+0.5,-i-0.55,z+1.0)
					b.box(front,Vector3(0.98,0.93,0.055),Color(PALETTE[(i+x)%7]))
					b.box(front+Vector3(0.14,0.19,0.035),Vector3(0.14,0.1,0.055),Color("ebb667" if i==7 else "a15f41"))
	b.bake("CutFace")

func _sprout(b: Batch,p: Vector3,n: int) -> void:
	for i in 4:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,n*0.42+PI*0.5*i)
		var leaf := p+dir*0.23+Vector3.UP*(0.12+0.035*i)
		b.beam(p+Vector3.UP*0.025,leaf,0.048,Color("76852d"))
		b.box(leaf,Vector3(0.25,0.065,0.19),Color(["6d8d36","92ab3a","afba3e","487633"][i]))
		b.box(leaf+dir*0.13,Vector3(0.12,0.05,0.11),Color("a7b749"))
	if n%3==0:
		b.box(p+Vector3(0,0.05,0),Vector3(0.21,0.25,0.27),Color("b64450"))
		b.box(p+Vector3(0,0.19,0),Vector3(0.13,0.08,0.14),Color("d56c54"))

func _walkway(b: Batch,at: Vector3,w: float,d: float,angle:=0.0) -> void:
	b.frame=Transform3D(Basis(Vector3.BACK,angle),at)
	b.solid(Vector3(0,-0.1,0),Vector3(w,0.2,d))
	var count := ceili(w/0.25)
	var unit := w/count
	for i in count:
		var point := Vector3(-w*0.5+(i+0.5)*unit,-0.065,0)
		b.box(point,Vector3(unit-0.009,0.13,d),Color(WOOD[(i*3)%5]))
		for side in [-1,1]:
			b.box(point+Vector3(0,0.067,side*(d*0.5-0.15)),Vector3(0.038,0.013,0.046),Color("63442e"))
		if i%3==0: b.box(point+Vector3(0.03,0.065,0.1),Vector3(0.032,0.005,d*0.36),Color("a76737"))
	for side in [-1,1]:
		b.box(Vector3(0,-0.215,side*(d*0.5-0.22)),Vector3(w+0.01,0.2,0.16),Color("71402a"))
		if angle!=0:
			for i in 6:
				var peg := Vector3((i/5.0-0.5)*(w-0.34),0,side*(d*0.5-0.06))
				b.box(peg+Vector3.UP*0.22,Vector3(0.095,0.62,0.1),Color("78422a"))
				b.box(peg+Vector3.UP*0.54,Vector3(0.12,0.105,0.12),Color("ffca67"))
			b.box(Vector3(0,0.44,side*(d*0.5-0.06)),Vector3(w-0.26,0.066,0.074),Color("d69b50"))
	b.frame=Transform3D.IDENTITY

func _boards(b: Batch) -> void:
	# 每层由西侧上岸，走过中间的检修台到东头，再沿同向坡道下到下一层。
	for i in 3:
		var y := -5.0*i
		_walkway(b,Vector3(55,y,59.1),10.0,2.2)
		_walkway(b,Vector3(59.275,y,61.6),1.45,2.8)
		_walkway(b,Vector3(50.725,y-5,61.6),1.45,2.8)
		_walkway(b,Vector3(55,y-2.5,61.6),sqrt(7.1*7.1+25),2.8,atan2(5.0,7.1))
		b.bake("Gangway"+str(i))
	_walkway(b,Vector3(50.65,0,55.5),1.3,5)
	_walkway(b,Vector3(55.65,0,53.65),8.7,1.3)
	_walkway(b,Vector3(50.65,-5,57),1.3,2)
	b.bake("NorthLink")

func _trim(b: Batch,rng: RandomNumberGenerator) -> void:
	for i in 40:
		var t := i*PI*0.5
		var dir := Vector3.FORWARD.rotated(Vector3.UP,t)
		var side := Vector3.RIGHT.rotated(Vector3.UP,t)
		var anchor := Vector3(55,0,58)+dir*4.92+side*(floori(i/4.0)-4.5)
		if dir.z>0.5 and anchor.x>58: continue
		if absf(dir.x)>0.5 and anchor.z>57.5: continue
		for r in 4:
			var rock := anchor+dir*0.26+side*(r*0.25-0.37)
			var s := rng.randf_range(0.08,0.23)
			b.box(rock,Vector3(0.32,s*2,0.39),Color(PALETTE[rng.randi_range(0,5)]))
		var end := anchor
		var n := rng.randi_range(6,18)
		for j in n:
			var next := end+Vector3.DOWN*0.185+side*rng.randf_range(-0.09,0.09)
			b.beam(end,next,0.047,Color("615328"))
			var leaf := next-dir*0.08+side*0.12*(1 if j%2==0 else -1)
			var hue := Color(["afbd47","7c953b","69802b","80ad4a"][j%4])
			b.box(leaf,Vector3(0.22,0.13,0.23),hue)
			b.box(leaf+Vector3.DOWN*0.09,Vector3(0.13,0.12,0.14),hue.darkened(0.07))
			end=next
		b.box(end-dir*0.155,Vector3(0.17,0.33,0.16),Color("b24a48"))
		b.box(end-dir*0.145-Vector3.UP*0.2,Vector3(0.1,0.16,0.12),Color("df775d"))
		for j in 6:
			var p := anchor+dir*rng.randf_range(0.14,0.39)+side*rng.randf_range(-0.4,0.4)
			b.box(p+Vector3.UP*0.09,Vector3(0.052,rng.randf_range(0.17,0.4),0.08),Color("819638"))
			if j%3==1: b.box(p+Vector3.UP*0.24,Vector3(0.13,0.095,0.13),Color("f5c456"))

## 北侧正交取景时补足镜头切过的地下断面。全为纯视觉批次，不干预原图高度和射线。
func _strata() -> void:
	cutaway=Model.root(self,Vector3.ZERO,"UndergroundSection")
	cutaway.hide()
	var b := Batch.new(cutaway)
	var rng := RandomNumberGenerator.new()
	rng.seed=5217
	for side in [-1,1]:
		var x: float=55+side*5
		var center := Vector3(x+side*6,-7.5,58.2)
		b.box(center,Vector3(12.0,15.0,0.24),Color("5c3126"))
		var height := -15.1
		while height< -0.001:
			var h := minf(-height,0.2*rng.randi_range(1,3))
			var count := 0.0
			var row := Color(["90442d","873b26","82462e","71361f","b06236","713d2c","713127"][rng.randi_range(0,6)])
			while count<5.2:
				var w := rng.randi_range(3,11)*0.13
				var p := Vector3(x+side*(count+w*0.5),height+h*0.5,rng.randf_range(57.88,58.03))
				var hue := row.lightened(rng.randf_range(0,0.11))
				b.box(p,Vector3(w+0.012,h-0.01,0.12),hue)
				for i in 3:
					b.box(p+Vector3(rng.randf_range(-w*0.39,w*0.39),h*(i-1)*0.19,-0.071),
						Vector3(0.07*(i+1),0.052,0.03),hue.darkened(0.11))
				count+=w
			height+=h
		for i in 5:
			var start := Vector3(x+side*rng.randf_range(0.06,1.73),-2.98*i,57.53)
			for j in rng.randi_range(8,18):
				var next := start+Vector3(0.15*sin(j*0.83+i*8.4),-0.15,0)
				b.beam(start,next,0.06,Color("623a24"))
				var tint := Color(["8e9f39","818733","64712e","82983f"][j%4])
				var l := next+Vector3(0.09*(1 if j%2 else -1),0,-0.075)
				b.box(l,Vector3(0.225,0.15,0.16),tint)
				b.box(l-Vector3.UP*0.07,Vector3(0.125,0.15,0.11),tint.darkened(0.14))
				start=next
			b.box(start+Vector3.DOWN*0.17,Vector3(0.19,0.37,0.19),Color("b74c48"))
			b.box(start+Vector3(0.035,-0.37,0),Vector3(0.119,0.16,0.13),Color("ec775c"))
		for i in 90:
			var p := Vector3(x+side*rng.randf_range(0.08,4),rng.randf_range(-15,-0.3),57.81)
			b.box(p,Vector3(0.11,0.09,0.125),Color("d9ad59"))
			b.box(p+Vector3(-0.085,0.085,0),Vector3(0.077,0.06,0.085),Color("edcf9d"))
	b.box(Vector3(55,-15.9,57.45),Vector3(26,1.79,1.1),Color("562d24"))
	b.bake("CutEarth",null,false)
