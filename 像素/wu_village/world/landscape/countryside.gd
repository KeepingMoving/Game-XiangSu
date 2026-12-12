extends RefCounted
## Cross-village details are grouped by 32 m tile for camera culling.
const Batch := preload("block_batch.gd")
const Garden := preload("garden.gd")
const Hamlet := preload("hamlet.gd")
const GREEN := [Color("719338"), Color("7b9b4f"), Color("5a8747"), Color("a6a642")]

var b: Batch
var garden: Garden
var rand: RandomNumberGenerator

func _init(batch: Batch, plants: Garden) -> void:
	b = batch
	garden = plants
	rand = plants.rand

func plant(hamlet: Hamlet, map: Image) -> void:
	_docks()
	_fields()
	for tx in range(-4, 4):
		for tz in range(-4, 4):
			var tile := Vector2(tx,tz) * 32.0
			var trees := 0
			for i in 24:
				var at := (tile + Vector2(rand.randf(),rand.randf()) * 32.0).snapped(Vector2.ONE * 0.25)
				if maxf(absf(at.x), absf(at.y)) < 24.0:
					continue
				if not _open(at, map) or hamlet.near_shell(at, 2.9):
					continue
				var pos := Vector3(at.x,0,at.y)
				if trees < 4 and i % 2 == 0:
					if pos.z > 78.0 and absf(pos.x) > 16.0:
						_bamboo(pos)
					else:
						garden.tree(pos, rand.randf_range(4.5,8.0), GREEN[rand.randi_range(0,3)])
					trees += 1
				else:
					garden.verge(pos, Vector3.RIGHT * 2.0, 5)
			b.bake("Meadow_%d_%d" % [tx, tz])

func _open(point: Vector2, map: Image) -> bool:
	# Keep the road surface and two metres on either side clear of new trees.
	var uv := Vector2i((point / 256.0 + Vector2.ONE * 0.5) * map.get_size().x)
	for offset: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var px := uv + offset * 7
		if px.x < 0 or px.y < 0 or px.x >= map.get_width() or px.y >= map.get_height():
			return false
		var channels := map.get_pixelv(px)
		if channels.r > 0.1 or channels.b > 0.1:
			return false
	return true

func _bamboo(pos: Vector3) -> void:
	b.solid(pos+Vector3.UP*1.5,Vector3(0.63,3,0.63))
	for i in 4:
		var root := pos + Vector3((i%2)-0.5,0,(i/2)-0.5)*0.52
		var height := rand.randf_range(4.1,7.3)
		b.box(root+Vector3.UP*height*0.5,Vector3(0.143,height,0.143),Color("5b7939"))
		for j in range(1,int(height / 0.6)+1):
			b.box(root+Vector3.UP*0.6*j, Vector3(0.165,0.065,0.165),Color("a5af5a"))
		for j in 4:
			var axis := Vector3.RIGHT.rotated(Vector3.UP,j*1.57+i)
			var end := root + Vector3.UP*(height-j*0.52) + axis
			b.beam(end-axis-Vector3.UP*0.52,end,0.08,Color("6f8d3e"))
			b.box(end,Vector3(0.66,0.23,0.68),GREEN[j])

func _docks() -> void:
	for at: Vector3 in [Vector3(-30,0,42), Vector3(-75,0,47)]:
		for i in range(19):
			var wood := Color("af733e") if i%2 else Color("955d38")
			b.box(at+Vector3(0,0.045,i*0.52),Vector3(3.25,0.09,0.49),wood)
			if i%6 == 0:
				for side in [-1,1]:
					var post := at+Vector3(side*1.56,0.33,i*0.52)
					b.box(post,Vector3(0.18,0.66,0.18),Color("654630"))
					b.box(post+Vector3.UP*0.28,Vector3(0.2,0.09,0.20),Color("d1a875"))
	for i in range(24):
		var f := i / 23.0
		var plank := Vector3(-30,0.041,42).lerp(Vector3(-42,0.041,48),f)
		b.box(plank,Vector3(0.562,0.082,2.04),Color("bc8252"),Basis(Vector3.UP,0.46365))
	for i in 35:
		var p := Vector3(rand.randf_range(-45,-21),0.047,rand.randf_range(55,65))
		b.box(p,Vector3(0.74,0.074,0.57),Color("559657"))
		if i % 4 == 0:
			b.box(p+Vector3.UP*0.14,Vector3(0.315,0.28,0.315),Color("e88d92"))
			b.box(p+Vector3.UP*0.27,Vector3(0.18,0.12,0.18),Color("ffe8bb"))
	b.bake("FishingPier")

func _fields() -> void:
	for i in 4:
		garden.crops(Vector3(-92+4*i,0,-31),11)
	b.bake("SugarCane")
	for i in 11:
		var start := Vector3(26+i*2,0,31)
		b.box(start + Vector3(0,0.045,3.6), Vector3(1.22,0.09,7.5),Color("87452d"))
		for j in 14:
			var root := start + Vector3(0,0.15,0.55*j)
			b.box(root, Vector3(0.71,0.24,0.39), GREEN[(i+j)%4])
			b.box(root+Vector3(0.26,0.11,-0.05), Vector3(0.34,0.13,0.35),GREEN[2])
	b.bake("SweetPotato")
	for i in 40:
		var t := i * TAU / 40
		var rim := Vector3(55,0.073,58) + Vector3(cos(t),0,sin(t))*rand.randf_range(5.8,7.1)
		b.box(rim,Vector3(0.83,0.35,0.61),Color("80432d").darkened(rand.randf()*0.4))
	b.bake("CraterRim")
