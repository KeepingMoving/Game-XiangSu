extends Control
## North-up survey. The wall plan is read from the station's solid geometry.
const SCALE := 3.7
const CELL_M := 5.0
var player := Vector3.ZERO
var heading := Vector3.FORWARD
var points: Array = []
var tracks: Array = []
var visited: Dictionary = {}
var walls: Array[Rect2] = []

func refresh(position_3d: Vector3, facing: Vector3, landmarks: Array, enemies: Array, known: Dictionary) -> void:
	player=position_3d
	heading=facing
	points=landmarks
	tracks=enemies
	visited=known
	queue_redraw()

func project_point(world: Vector3) -> Vector2:
	return size*0.5 + Vector2(world.x-player.x,world.z-player.z)*SCALE

func _draw() -> void:
	var bounds:=Rect2(Vector2.ZERO,size)
	draw_rect(bounds,Color("#131a19"))
	var surveyed:=bounds.grow(-1)
	for cell: Vector2i in visited:
		var origin:=Vector3(cell.x*CELL_M,0,cell.y*CELL_M)
		var patch:=Rect2(project_point(origin),Vector2.ONE*CELL_M*SCALE).intersection(surveyed)
		if not patch.has_area(): continue
		draw_rect(patch,Color("#414a41"))
		var cell_world:=Rect2(Vector2(origin.x,origin.z),Vector2.ONE*CELL_M)
		for wall in walls:
			var segment:=wall.intersection(cell_world)
			if not segment.has_area(): continue
			var at:=project_point(Vector3(segment.position.x,0,segment.position.y))
			var clipped:=Rect2(at,segment.size*SCALE).intersection(patch)
			if clipped.has_area(): draw_rect(clipped,Color("#b8ad90"))
	for i in range(1,4):
		draw_line(Vector2(size.x*i/4.0,0),Vector2(size.x*i/4.0,size.y),Color("#c0aa7920"))
		draw_line(Vector2(0,size.y*i/4.0),Vector2(size.x,size.y*i/4.0),Color("#c0aa7920"))
	for point in points:
		var p:=project_point(point.position)
		if bounds.grow(-4).has_point(p): draw_rect(Rect2(p-Vector2.ONE*2,Vector2(4,4)),Color("#edc67e"))
	for actor: Vector3 in tracks:
		var p:=project_point(actor)
		if bounds.grow(-4).has_point(p): draw_circle(p,2.7,Color("#df7055"))
	var center:=size*0.5
	var dir:=Vector2(heading.x,heading.z).normalized()
	var right:=Vector2(-dir.y,dir.x)
	draw_colored_polygon(PackedVector2Array([center+dir*6,center-dir*4+right*3.5,center-dir*3-right*3.5]),Color("#fed07b"))
	draw_arc(center,8,0,TAU,28,Color("#eabf6c65"),1,true)
