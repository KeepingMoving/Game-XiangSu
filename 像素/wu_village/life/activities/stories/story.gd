extends "../site.gd"
## 仅持续成功时结算。离开、切段和存读档均不会保留未完成的计时。
const Gate = preload("conditions.gd")
const Ensemble = preload("../../visitors/ensemble.gd")
const Scenery = preload("story_props.gd")
var timer := Gate.new(240)
var now := 0.0
var event := ""
var center := Vector3.ZERO
var watching := 0.0
var lines := ""
var book: Node3D

func prepare(key: String,p: Vector3,steps:=240) -> void:
	event = key
	center = p
	timer = Gate.new(steps)
	data.merge({"done":false,"participated":false,"seen":false,"day":0,"method":"","routes":{},"visits":0})

func live(dt: float,dist:=14.0) -> bool:
	now += dt
	if not close(center,dist):
		timer.reset()
		watching = 0.0
		return false
	if data.done: return false
	if not data.participated and not data.seen:
		watching += dt
		if watching>=38.0:
			data.seen = true
			diary.news(event,"路过"+str(Catalog.EVENTS[event]),lines,0)
			observe()
	return true

func observe() -> void:
	pass

func touch() -> void:
	data.participated = true
	data.seen = false
	host.gesture("wave",0.46)
	diary.save()

func done(legend: String,joke: String,method: String,stamps: Array) -> bool:
	if not data.participated or data.done: return false
	var record := func():
		data.done = true
		data.day = diary.state.day
		data.method = method
		data.routes[method] = true
		data.visits += 1
	return mark(event,legend,joke,stamps,method,record)

func replay_here() -> void:
	host.menu("again",Catalog.EVENTS[event],"上回用了「"+data.method+"」。换个办法会留下不同的痕迹。\n首通的工分已经结过了。",[["重新摆好",_reset],["先留着",host.ui.dismiss]],"同一场可以再试。")

func _reset() -> void:
	host.ui.dismiss()
	for key in initial(): data[key] = initial()[key]
	data.done = false
	data.participated = false
	data.seen = false
	watching = 0
	timer.reset()
	reopen()
	diary.save()
	say("重新摆好了。","paper")

func reopen() -> void:
	pass

func on_shift(_next: bool) -> void:
	timer.reset()
	watching = 0
