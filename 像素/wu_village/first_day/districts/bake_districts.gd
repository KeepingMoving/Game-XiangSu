extends SceneTree
## Rebuild using Godot --headless --path 像素 --script res://wu_village/first_day/districts/bake_districts.gd

const Kit := preload("res://wu_village/first_day/districts/district_architecture.gd")
const Layout := preload("res://wu_village/first_day/districts/district_layout.gd")
const Voxels := preload("res://wu_village/world/voxel_batch.gd")
const PATH := "res://wu_village/first_day/districts/meshes/"

var failed := false


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PATH))
	for kind: StringName in [&"dye",&"tea",&"forge",&"noodle",&"mill",&"house",&"gate",&"tree",&"booth"]:
		var kit := Kit.new()
		_save(kit.make(kind), str(kind))
	for sector in 4:
		_save(_roadside(sector),"roadside_%d" % sector)
	quit(1 if failed else 0)


func _save(mesh: ArrayMesh, model: String) -> void:
	mesh.resource_name = model
	var result := ResourceSaver.save(mesh,PATH+model+".res",ResourceSaver.FLAG_COMPRESS)
	if result != OK:
		push_error("Cannot bake district asset %s (%s)" % [model,error_string(result)])
		failed = true


func _roadside(sector: int) -> ArrayMesh:
	var b := Voxels.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 300126 + sector
	var z0 := 18+sector*58
	if sector < 2:
		for crossing: int in [53,67,79,93]:
			if crossing >= z0 and crossing < z0+58:
				_market_lanterns(b,crossing)
	# Survey stones and wheel ruts follow every lane, with continuous breaks at junctions.
	for road: Rect2 in Layout.ROADS:
		var along_z := road.size.y > road.size.x
		var length := road.size.y if along_z else road.size.x
		for step in range(ceili(length/2.1)):
			var dist := step*2.1+0.95
			var x := road.get_center().x if along_z else road.position.x+dist
			var z := road.position.y+dist if along_z else road.get_center().y
			if z < z0 or z >= z0+58:
				continue
			var on_main := road == Layout.ROADS[0]
			var old_stone := z >= 45 and z < 97 and on_main
			if old_stone:
				for row in 2:
					var from_x := -3.94
					while from_x < 3.86:
						var width := minf(rng.randf_range(0.97,1.81),3.94-from_x)
						var at := Vector3(x+from_x+width*0.5,0.026,z-0.52+row*1.05)
						b.box(at,Vector3(width-0.038,0.035,1.01),
								[Color("#928a7d"),Color("#8c8376"),Color("#97907e"),Color("#85877b")][rng.randi_range(0,3)])
						from_x += width
			var offset := (road.size.x if along_z else road.size.y)*0.5+0.29
			for side: float in [-1.0,1.0]:
				var verge := Vector2(x+side*offset if along_z else x,z if along_z else z+side*offset)
				if _in_other_road(verge,road):
					continue
				var at := Vector3(verge.x,0.047,verge.y)
				if old_stone or step%4 == 0:
					b.box(at,Vector3(0.3,0.08,1.30) if along_z else Vector3(1.30,0.08,0.3),
							Color("#a99a7d"))
				if step%3 == 1:
					for blade in 3:
						b.box(at+Vector3(rng.randf_range(-0.22,0.22),0.19,rng.randf_range(-0.25,0.25)),
								Vector3(0.07,rng.randf_range(0.24,0.47),0.08),Color("#899457"),
								Basis(Vector3.FORWARD,rng.randf_range(-0.5,0.5)))
	# Linen on outdoor drying racks, trellises, sheaves and bee boxes mark the
	# four working landscapes. Leave all roads and every building apron clear.
	for x in range(-114,120,12):
		for z in range(z0+5,mini(244,z0+58),10):
			var at := Vector2(x+rng.randf_range(-3.4,3.4),z+rng.randf_range(-2,2))
			if not _field_space(at):
				continue
			var p := Vector3(at.x,0,at.y)
			if at.x < -34 and at.y > 90 and at.y <158 and rng.randf() < 0.4:
				for end: float in [-1.0,1.0]:
					b.box(p+Vector3(end*2.0,1.2,0),Vector3(0.11,2.4,0.12),Kit.WOOD)
				b.box(p+Vector3(0,2.34,0),Vector3(4.31,0.1,0.12),Kit.WOOD)
				for cloth in 3:
					b.box(p+Vector3(-1.38+cloth*1.31,1.70,0),Vector3(1.17,1.36,0.09),
							[Kit.TEAL,Color("#6f839c"),Color("#8b9eb0")][cloth])
			elif at.x > 40 and at.y > 100 and rng.randf() < 0.6:
				for post in 4:
					var a := p+Vector3(post*0.7,0,0)
					b.box(a+Vector3(0,0.82,0),Vector3(0.09,1.64,0.12),Kit.WOOD)
					b.box(a+Vector3(0,0.92,0),Vector3(0.44,0.89,0.32),Color("#869461"))
				b.box(p+Vector3(1.04,1.43,0),Vector3(2.5,0.11,0.13),Kit.OCHRE)
			elif at.y>55 and rng.randf()<0.5:
				for tier in 4:
					var w := 1.55-0.31*tier
					b.box(p+Vector3(0,0.23+tier*0.34,0),Vector3(w,0.40,w),
							[Color("#c8a466"),Color("#bd985a")][tier%2])
			else:
				for clump in 5:
					var shift := Vector3(rng.randf_range(-2,2),0,rng.randf_range(-2,2))
					b.box(p+shift+Vector3.UP*0.11,Vector3(0.18,0.22,0.13),Color("#8a955d"))
	var holder := Node3D.new()
	var mesh := b.attach(holder,Voxels.palette_material()).mesh as ArrayMesh
	mesh.surface_set_material(0,Voxels.palette_material())
	holder.free()
	return mesh


func _market_lanterns(b: Voxels, z: float) -> void:
	var red := Color("#b74e36")
	var ochre := Color("#e4ad63")
	var ink := Color("#635345")
	var top := 4.9
	for x: float in [-6.1,6.1]:
		b.box(Vector3(x,2.62,z),Vector3(0.14,5.24,0.14),Kit.WOOD)
		b.box(Vector3(x,4.91,z),Vector3(0.24,0.16,0.32),ochre)
	for i in 10:
		var x1 := -6.1+i*1.22
		var x2 := x1+1.22
		var y1 := top-0.49*(1.0-pow(x1/6.1,2))
		var y2 := top-0.49*(1.0-pow(x2/6.1,2))
		var a := Vector3(x1,y1,z)
		var d := Vector3(x2,y2,z)-a
		b.box(a+d*0.5,Vector3(0.044,0.044,d.length()),ink,Basis.looking_at(d,Vector3.UP))
		if i%2 == 0 and i>0:
			var at := a-Vector3.UP*0.39
			b.box(at+Vector3.UP*0.24,Vector3(0.038,0.45,0.038),ink)
			b.box(at,Vector3(0.37,0.49,0.35),red)
			b.box(at,Vector3(0.44,0.27,0.43),red.lightened(0.09))
			for side: float in [-1,1]:
				b.box(at+Vector3.UP*0.25*side,Vector3(0.30,0.09,0.28),ochre)
			b.box(at-Vector3.UP*0.38,Vector3(0.07,0.20,0.07),ochre)


func _in_other_road(at: Vector2, current: Rect2) -> bool:
	for road: Rect2 in Layout.ROADS:
		if road != current and road.grow(0.3).has_point(at):
			return true
	return false


func _field_space(at: Vector2) -> bool:
	if _in_other_road(at,Rect2()) or Layout.WORKS.has_point(at):
		return false
	for entry: Array in Layout.SHOPS:
		if at.distance_squared_to(entry[2]) < 95:
			return false
	for centre in Layout.cottage_centres():
		if at.distance_squared_to(centre) < 75:
			return false
	return absf(at.x)>19 or at.y>102
