extends RefCounted
## 八签的次数、有效期和资格。越界、遮挡等先由现场检查。
const COOL := [0,12,15,10,12,16,14,15,0]
const SECOND := {1:5,3:5,4:8}
var diary
var data: Dictionary

func _init(book) -> void:
	diary = book
	data = diary.state.world.get_or_add("talents",{"cd":{},"second":{},"bundle":{},"last":{}})

func ready(n: int) -> bool:
	return n>=1 and n<=8 and (n<=3 or diary.state.owned.has("A%02d"%n))

func equip(n: int) -> bool:
	if not data.bundle.is_empty() or not ready(n): return false
	var i: int = diary.state.active
	if diary.state.signs[1-i]==n:
		diary.state.active = 1-i
	else:
		diary.state.signs[i] = n
	return true

func left(n: int) -> float:
	return data.cd.get(n,0.0)

func again(n: int) -> bool:
	return data.second.get(n,0.0)>0.0

func try_use(n: int,valid: bool) -> bool:
	if not valid or not ready(n): return false
	if again(n):
		data.second.erase(n)
		return true
	if left(n)>0: return false
	data.cd[n] = float(COOL[n])
	if SECOND.has(n): data.second[n] = float(SECOND[n])
	return true

func update(dt: float) -> void:
	for table: Dictionary in [data.cd,data.second]:
		for k in table.keys():
			table[k] = maxf(0,table[k]-dt)
			if table[k]<=0: table.erase(k)
