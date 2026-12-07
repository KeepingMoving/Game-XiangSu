extends Control
## Clipped corners and oxidised brass rim shared by field instruments.
@export var plate := Color("#111818ee")
@export var metal := Color("#aa8956")
@export var cut := 5.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var w := size.x - 1
	var h := size.y - 1
	if minf(w,h)<=cut*2: return
	var corners := PackedVector2Array([Vector2(cut,0),Vector2(w-cut,0),Vector2(w,cut),Vector2(w,h-cut),
		Vector2(w-cut,h),Vector2(cut,h),Vector2(0,h-cut),Vector2(0,cut),Vector2(cut,0)])
	draw_colored_polygon(corners,plate)
	draw_polyline(corners,Color(metal,0.60),1,true)
	for origin in [Vector2(0,0),Vector2(w,0),Vector2(w,h),Vector2(0,h)]:
		var dx := 1.0 if origin.x==0 else -1.0
		var dy := 1.0 if origin.y==0 else -1.0
		var hinge: Vector2=origin + Vector2(cut*dx,cut*dy)
		draw_line(hinge,hinge+Vector2(6*dx,0),metal,1)
		draw_line(hinge,hinge+Vector2(0,5*dy),metal,1)
