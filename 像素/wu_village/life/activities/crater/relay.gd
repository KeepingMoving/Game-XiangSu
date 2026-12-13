extends RefCounted
## E15 身份和交接规则。挂钩、藤架、弹道不直接写收据。
const X := [51.4,56.75,53.65,58.15]
const Z := 57.4
const RADIUS := 0.87
const STEP := 1.0/120.0
const AIR_TIME := (13.28+sqrt(13.28*13.28-160.0))/16.0

func initial(uid: String) -> Dictionary:
	return {"uid":uid,"cool":false,"at":"rack","safe":0,"high":0,"route":[],"done":false}

static func floor_y(i: int) -> float:
	return -15.0+5.0*i

static func mouth(i: int,t:=0.0) -> Vector3:
	return Vector3(X[i]+(0.62*sin(t*1.4) if i==3 else 0.0),floor_y(i)+1.0,Z)

static func ball(i: int,speed: float,t: float) -> Vector3:
	return mouth(i)+Vector3(clampf(speed,-10,10)*0.64*t,13.28*t-8*t*t,0.0)

func original(d: Dictionary,item: Dictionary) -> bool:
	return d.uid!="" and item.get("source","")=="crater" and item.get("id","")=="E15" and item.get("uid","")==d.uid

func pick(d: Dictionary,item: Dictionary) -> bool:
	if not original(d,item) or d.at not in ["net","rack"] or d.done: return false
	d.at="hand"
	return true

func cool(d: Dictionary) -> void:
	d.cool=true

func recall(d: Dictionary) -> void:
	if d.done: return
	d.at="net" if d.safe in [1,2] else "rack"

## 中途入兜与退热架都只保存原件位置，返回 true 唯一代表冷件已入检修筐。
func receive(d: Dictionary,item: Dictionary,i: int,method: String) -> bool:
	if not original(d,item) or d.at!="hand" or d.done: return false
	if i<1 or i>3 or i<d.high or (i==d.high and i!=3): return false
	d.safe=i
	d.high=maxi(d.high,i)
	if d.route.is_empty() or d.route.back()!=method: d.route.append(method)
	d.done=i==3 and d.cool
	d.at="basket" if d.done else ("rack" if i==3 else "net")
	return d.done
