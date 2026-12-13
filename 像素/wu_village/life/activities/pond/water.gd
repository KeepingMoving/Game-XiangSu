extends RefCounted
## 不记录拿到甘蔗与否。连续水流和杯口实物是两类不同的有效证据。
var wet := 0
var sipped := false

func contact(base_gap: float,tip_gap: float,angle_deg: float,flowing: bool) -> void:
	if sipped: return
	if flowing and base_gap<=0.30 and tip_gap<=0.30 and absf(angle_deg)<=15.0:
		wet += 1
	else: wet = 0
	sipped = wet>=120

func pour(cup: Vector3,mouth: Vector3,full: bool) -> bool:
	if full and cup.distance_squared_to(mouth)<=0.62*0.62: sipped = true
	return sipped
