extends Control
## 橘猫沿着足迹向右跑，表达载入活动，不估算剩余时间。
var elapsed := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	var step := sin(elapsed * 18)
	var fur := Color("ffac42")
	var ink := Color("a74824")
	var cream := Color("fff2d1")
	var x := 30 + fmod(elapsed * 210, 350)
	for i in 16:
		var p := Vector2(i * 24 + 22, 86 + 4 * (i % 2))
		draw_rect(Rect2(p, Vector2(8, 4)), Color(cream, 0.8 if p.x < x else 0.24))
	draw_set_transform(Vector2(x, 69 - absf(step) * 6), 0, Vector2(3,3))
	for leg in [-1, 1]:
		for pair in [-1, 1]:
			var foot := Vector2(pair * 5 + leg * step * 2, -1 + pair * leg * cos(elapsed * 18))
			draw_rect(Rect2(foot, Vector2(3,4)), cream if leg == 1 else ink)
	draw_rect(Rect2(-12,-8,7,3),fur)
	draw_rect(Rect2(-14,-13+step,3,7-step),fur)
	draw_rect(Rect2(-14,-15+step,3,3),cream)
	draw_rect(Rect2(-7,-9,15,9),fur)
	for stripe in [-5,-1,3]:
		draw_rect(Rect2(stripe,-9,2,4),ink)
	draw_rect(Rect2(4,-14,10,10),fur)
	for ear in [4,11]:
		draw_rect(Rect2(ear,-17,3,4),fur)
	draw_rect(Rect2(10,-11,2,2),Color("281812"))
	draw_rect(Rect2(11,-8,5,3),cream)
	draw_rect(Rect2(14,-9,2,2),ink)
