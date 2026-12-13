extends RefCounted
## 站位是玩家落脚点，不挪人物或桌子。顺序对应路单快捷键。
const STOPS := [
	{"name":"吴家公厨", "host":"吴婶  ·  试试低碗", "feet":Vector3(21.5,0,-6), "yaw":0.0},
	{"name":"裁缝社", "host":"何闲  ·  屋檐上菜", "feet":Vector3(-21.9,0,36.4), "yaw":0.97},
	{"name":"老槐树", "host":"吴大爷  ·  借力送云鲸", "feet":Vector3(6.85,0,5.23), "yaw":0.03},
	{"name":"鱼塘钓台", "host":"二叔  ·  请云鲸等等", "feet":Vector3(-30,0,43.25), "yaw":-2.26},
	{"name":"吴大爷家", "host":"阿柚  ·  留个座", "feet":Vector3(33.4,0,9.6), "yaw":-2.90}
]

static func recommended(served: Array, at: Vector3) -> int:
	for i in 3:
		if not served[i] and at.distance_to(STOPS[i].feet)>2.0:
			return i
	return served.find(false) if served.has(false) else 0
