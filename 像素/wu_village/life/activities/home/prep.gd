extends RefCounted
## 六套可借的器具。状态只记录可观察到的摆放，计时只在院内和有主客时累计。
const Visit = preload("visit.gd")
const NAMES := ["向阳纸箱与竹帘","浅水盆与薯架","白布与竹筛","荷叶与檐碗","纸屋与门铃","遮布与行李铃"]
const CLUES := ["阿柚想把尾巴伸出来。转动向阳帘，让光落在箱底。",
	"麻薯要泡水，小熨斗才肯慢慢打喷嚏。别让薯皮烤焦。",
	"拉帘，旋转竹筛，让柳一人躲在暗处，后排还能看球。",
	"荷叶要垫在枣下面。弹起来时按空格喊阿柚，再点檐碗。",
	"把车位画在墙上。数数三扇门上的凹点，按顺序叫客。",
	"给长板留一片影子，门边留路，敲铃叫队伍过来。"]
var data: Dictionary
var elapsed := 0.0
var roast: float:
	get: return data.roast
	set(value): data.roast=value
var who: Array = []
var giggle := 0.0
var _held := 0.0
var _live := false

func _init(page: Dictionary) -> void:
	data = page
	data.merge({"kit":"","warm":false,"gap":false,"bath":false,"turned":[false,false,false],
		"burnt":false,"roast":0.0,"date":"","passed":{},"covered":false,"sieve":0,"high":false,"raised":false,"path":false,
		"route":[],"bang":0,"shade":false,"bell":false,"given":false,"played":{},"wait":{},"work":0})

func index() -> int:
	return Visit.FREE.find(data.kit)

func story() -> String:
	return "H%02d"%(1+index())

func clear() -> void:
	elapsed = 0.0
	_held = 0.0
	_live = false
	giggle = 0

func reset() -> void:
	clear()
	roast = 0.0
	data.date = ""
	data.passed = {}
	data.work = 0
	data.warm = false
	data.gap = false
	data.bath = false
	data.turned = [false,false,false]
	data.burnt = false
	data.covered = false
	data.sieve = 0
	data.high = false
	data.raised = false
	data.path = false
	data.route = []
	data.bang = 0
	data.shade = false
	data.bell = false
	data.given = false

func turn(id: String) -> String:
	data.work += 1
	match id:
		"warmth":
			data.warm = not data.warm
			return "阳光落到箱底了。" if data.warm else "亮在箱子口，猫往后缩了缩。"
		"gap":
			data.gap = not data.gap
			return "空出一条尾巴缝。" if data.gap else "小板合上，尾巴没处放了。"
		"bathe":
			data.bath = not data.bath
			return "麻薯泡上了，趁喷嚏变慢，把三根薯都翻个面。" if data.bath else "水盆推开了，火蹿上来了。"
		"new_batch":
			roast = 0.0
			data.turned = [false,false,false]
			data.burnt = false
			return "换了三根新的。先照顾旁边那盆水。"
		"drape":
			data.covered = not data.covered
			return "后排的灯不刺眼了。" if data.covered else "光射过来了，水母缩回了杯后。"
		"reel":
			data.sieve = (data.sieve+1)%3
			return ["灯光朝着杯子。","球正落在后排的视线上。","一排星星。这下看不清球了。"][data.sieve]
		"lily":
			data.raised = not data.raised
			return "荷叶挪到枣下了。" if data.raised else "荷叶滑到边上。"
		"wall_space":
			data.high = not data.high
			data.route.clear()
			data.bang = 0
			return "车位爬上了墙。按 1、2、3 个点的次序敲铃。" if data.high else "车位落地，挡着门了。"
		"push_board":
			data.shade = not data.shade
			if not data.shade: data.bell = false
			return "影子压住长板的一头。" if data.shade else "板子翘起来了。"
		"side_path":
			data.path = not data.path
			if not data.path: data.bell=false
			return "墙边空出一条路。" if data.path else "小凳挡在墙边。"
		"ring_bags":
			data.bell = data.path and data.shade
			return "行李铃响了，三个客人一起往里走。" if data.bell else "缺牙绕不过来，看看矮凳和长板。"
	if id.begins_with("spud"):
		if data.burnt: return "烤过头啦，去炉边换三根新的。"
		data.turned[int(id.right(1))] = true
		return "翻好 %d 根，喷嚏还有一会儿。"%data.turned.count(true)
	if id.begins_with("ding"):
		var n := int(id.right(1))
		if not data.high: return "车位还在门口，里面的人出不来。"
		if n==[1,2,0][data.route.size()%3]:
			if data.route.size()<3: data.route.append(n)
			return "对上第 %d 扇门。"%data.route.size()
		data.route.clear()
		return "空耳翻译成了隔壁那家。按凹点从少到多再来。"
	return ""

func step(seconds: float,here: bool,ready: bool,cat: bool,ray: bool,other_shade: bool) -> String:
	var key := story()
	_live = here and ready and (data.work>0 or key=="H02") and not data.played.has(key)
	if not _live:
		clear()
		return ""
	elapsed += seconds
	var ok := false
	match key:
		"H01": ok = data.warm and data.gap and cat
		"H02":
			roast += seconds*(0.25 if data.bath and ray else 1.0)
			if roast>9.0 and false in data.turned: data.burnt = true
			giggle = fmod(roast,1.74)
			ok = ray and data.bath and false not in data.turned and not data.burnt
		"H03": ok = (data.covered or other_shade) and data.sieve==1 and ray
		"H04": ok = data.given and data.date!="" and data.passed.get("uid","")==data.date
		"H05": ok = data.high and data.route.size()==3 and ray
		"H06": ok = data.bell and data.path and data.shade and ray
	_held = _held+seconds if ok else 0.0
	var duration := 2.0 if key in ["H01","H03"] else 0.45 if key in ["H05","H06"] else 0.0
	return key if ok and _held+0.000001>=duration else ""

## 只查这桌起效的摆放、原件和伙伴，不以菜单项、动画或客人数量计章。
func stamps(key: String) -> Array:
	var stamps: Array = []
	var placed := false
	var changed := false
	match key:
		"H01": placed=data.warm and data.gap
		"H02": changed=data.bath and data.turned.count(true)==3 and not data.burnt
		"H03": placed=data.covered and data.sieve==1
		"H04":
			var p: Dictionary=data.passed
			if not data.given or data.date=="" or p.get("uid","")!=data.date: return []
			if p.cat and p.miss: stamps.append("反悔大师")
			if p.cat and p.leaf: stamps.append_array(["牵线搭桥","土法炼金"])
			placed=p.leaf and data.raised
		"H05":
			placed=data.high and data.route.size()==3
			changed=placed
		"H06":
			placed=data.bell and data.path and data.shade
			changed=placed
	if placed: stamps.append("心里有数")
	if changed: stamps.append("花样翻新")
	return stamps
