extends Control

const SCALE := 2.3
var player := Vector3.ZERO
var heading := Vector3.FORWARD
var points: Array = []
var tracks: Array = []
var visited: Dictionary = {}

func refresh(position_3d: Vector3, facing: Vector3, landmarks: Array, enemies: Array, known: Dictionary) -> void:
	player = position_3d
	heading = facing
	points = landmarks
	tracks = enemies
	visited = known
	queue_redraw()

func project_point(world: Vector3) -> Vector2:
	return size * 0.5 + Vector2(world.x - player.x,world.z - player.z) * SCALE

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO,size)
	draw_rect(bounds,Color("#0e2322e6"))
	for cell: Vector2i in visited:
		var p := project_point(Vector3(cell.x*5,0,cell.y*5))
		var rect := Rect2(p,Vector2.ONE*5*SCALE).intersection(bounds)
		if rect.has_area(): draw_rect(rect,Color("#35504b"))
	for point in points:
		var p := project_point(point.position)
		if bounds.grow(-4).has_point(p):
			draw_rect(Rect2(p-Vector2.ONE*2,Vector2(4,4)),Color("#f3ca82"))
	for world: Vector3 in tracks:
		var p := project_point(world)
		if bounds.grow(-4).has_point(p): draw_circle(p,2.4,Color("#e97d65"))
	var center := size*0.5
	draw_circle(center,3.5,Color("#b0ffe2"))
	draw_line(center,center + Vector2(heading.x,heading.z).normalized()*10,Color("#b0ffe2"),2)
