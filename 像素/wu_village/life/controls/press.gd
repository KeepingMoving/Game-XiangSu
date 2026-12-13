extends RefCounted
## 一次按住只能提交一次。由实时时间而非减速后的游戏时间计长短按。
const AIM := 0.18
const TAP := 0.22
const HOLD := 1.2
const RING := 0.60
const RESCUE := 2.0
const EPS := 0.0000001
var code := 0
var lock := ""
var elapsed := 0.0

func start(key: int,id: String) -> bool:
	if code: return false
	elapsed = 0.0
	lock = id
	code = key
	return true

func clear() -> void:
	code = 0
	lock = ""
	elapsed = 0.0

func advance(delta: float) -> void:
	if code: elapsed += maxf(delta,0.0)

func aiming() -> bool:
	return code==MOUSE_BUTTON_LEFT and elapsed+EPS>=AIM

func limit() -> float:
	return RING if lock=="bell" else HOLD

func finish(key: int,id: String) -> String:
	if key!=code: return ""
	var same := lock==id
	var t := elapsed+EPS
	clear()
	if not same: return ""
	match key:
		KEY_E:
			if id=="bell": return "hold" if t>=RING else "tap"
			if t<TAP: return "tap"
			if t>=HOLD: return "hold"
		MOUSE_BUTTON_LEFT: return "place" if t<AIM else "throw"
		MOUSE_BUTTON_RIGHT: return "cancel" if t<TAP else "observe"
		KEY_R: return "recall" if t<RESCUE else "recover"
	return ""
