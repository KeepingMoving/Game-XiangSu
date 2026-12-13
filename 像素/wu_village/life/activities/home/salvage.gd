extends RefCounted
## 六个有位置的箱子，提前按日抽取。见证人只从看得见手部的真实角色选。
const BOXES := {
	17:[Vector3(6.95,0,-93.72),"车站绿桶","旧票根","铜扣"],
	2:[Vector3(-39.0,0,-9.77),"店后纸箱","薄荷","顶针"],
	29:[Vector3(27.66,0,-29.12),"礼堂厨余桶","菜谱","钢勺"],
	52:[Vector3(75.8,0,39.2),"观察屋旧件箱","收音机旋钮","铝片"],
	10:[Vector3(46.06,0,-69.26),"小学回收架","粉笔头","橡皮"],
	7:[Vector3(-21.62,0,-20.96),"村委旧报筐","村长金牙","旧报纸"]
}
const OWNER := {"顶针":"r03","村长金牙":"r21","旧票根":"r17","收音机旋钮":"r16","菜谱":"r04","粉笔头":"r19"}
var diary
var data: Dictionary

func _init(book) -> void:
	diary = book
	data = diary.state.world.get_or_add("boxes",{"day":0,"drops":{},"searched":{},"returned":{},"witness":{},"bun":false})
	dawn()

func dawn() -> void:
	if data.day==diary.state.day: return
	data.day = diary.state.day
	data.witness = {}
	data.searched = {}
	for n in BOXES:
		var ix: int = 2+diary.draw(2)
		var id: String = BOXES[n][ix]
		if id in OWNER and (id in data.returned or diary.state.bag.get(id,0)>0): id = BOXES[n][5-ix]
		data.drops[n] = id
	diary.save()

func finding(n: int) -> String:
	return data.drops.get(n,"")

func spotted(rows: Array,hand: Vector3,ray: Callable) -> String:
	var best := 12.00001
	var id := ""
	for r in rows:
		var delta: Vector3 = hand-r.p
		var dist := delta.length()
		if dist>best or (is_equal_approx(dist,best) and r.id>=id): continue
		delta.y = 0
		if r.dir.dot(delta.normalized())<0.35: continue
		if not ray.call(r.p,hand): continue
		best = dist
		id = r.id
	return id

func search(n: int,held: float,moved: float,visible: bool,witness: String,guard: bool) -> Dictionary:
	if not visible or held<1.2 or moved>0.4 or n not in BOXES or data.searched.has(n): return {"ok":false}
	var id := finding(n)
	var count := 2 if (guard or data.get("pouch",false)) and not OWNER.has(id) else 1
	var apply := func():
		data.searched[n] = true
		if count==2 and not guard: data.pouch=false
		diary.state.bag[id] = diary.state.bag.get(id,0)+count
		if witness!="" and not guard and not data.witness.has(witness):
			diary.meet(witness,"在旧物箱旁碰了面",-15)
			data.witness[witness] = true
			diary.news("find","翻到一件老东西","有人递来一张小纸条，上头画着"+id+"。",1)
			if witness=="r03" and not data.bun:
				data.bun = true
				diary.state.bag["热馒头"] = 1
	if diary.confirm("","",[],apply)<0: return {"ok":false}
	return {"ok":true,"id":id,"count":count}

func give(id: String,recipient: String) -> int:
	if OWNER.get(id,"")!=recipient or diary.state.bag.get(id,0)<=0 or data.returned.has(id): return -1
	var apply := func():
		data.returned[id]=true
		diary.state.bag.erase(id)
		diary.meet(recipient,"归还了"+id,15)
		diary.news("return","还回一件"+id,"差点把一件老东西当成了废品。",4)
	return diary.confirm("favor","归还"+id,[],apply)
