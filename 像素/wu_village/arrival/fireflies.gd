extends Node2D

var elapsed := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	var area: Vector2 = get_parent().size
	for i in 39:
		var t := elapsed * (0.4 + i % 6 * 0.07) + i * 12.3
		var p := Vector2(fposmod(i * 179.0 + 22 * sin(t), area.x), fposmod(i * 251.0 - t * 18, area.y))
		var light := Color(1.0, 0.91, 0.52, 0.34 + 0.3 * sin(2.0 * t))
		draw_rect(Rect2(p, Vector2.ONE * (2 + i % 3)), light)
