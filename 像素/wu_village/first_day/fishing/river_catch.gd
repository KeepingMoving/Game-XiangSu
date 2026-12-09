extends RefCounted
## Public names and actions are read only after the line has landed.

enum Kind { NONE, SANDAL, RAY, CRUCIAN, CATFISH, LANTERN_JELLY, ECHO_SNAIL, PARASOL_CRAB }

# Jianguo has wanted one pan-sized crucian all morning. The strange guests bite more often.
const POOL := [Kind.CRUCIAN, Kind.CATFISH, Kind.CATFISH, Kind.SANDAL, Kind.SANDAL,
		Kind.RAY, Kind.RAY, Kind.LANTERN_JELLY, Kind.LANTERN_JELLY, Kind.ECHO_SNAIL,
		Kind.ECHO_SNAIL, Kind.PARASOL_CRAB, Kind.PARASOL_CRAB]

const ENTRIES := {
	Kind.SANDAL: {
		"name": "旧拖鞋", "model": ^"Sandal", "action": "倒扣在岸石上",
		"reveal": "鞋底冲上，后跟还往外吐河水。", "reaction": "建国弯腰看鞋底：“四十一。隔壁老张又得光着一只脚回去。”",
	},
	Kind.RAY: {
		"name": "影鳐", "model": ^"ShadowRay", "action": "托网看仔细",
		"reveal": "影鳐舒开银翅，翅面映出对岸的灶火。", "reaction": "建国侧着身子看：“我家烟囱冒烟了，她还等着我带菜呢。”",
		"kept": "托住影鳐，看了翅里的灶火，再放它归河。",
	},
	Kind.CRUCIAN: {
		"name": "鲫鱼", "model": ^"ShoreLife/Crucian", "action": "递鱼给建国",
		"reveal": "一条巴掌长的鲫鱼拍响了网沿。", "reaction": "建国蹲低把网兜稳：“刚好一锅！等我娘开饭，葱都切好了。”",
		"kept": "把鲫鱼放进建国的活水篓，今天的午饭有了。",
	},
	Kind.CATFISH: {
		"name": "鲶鱼", "model": ^"ShoreLife/Catfish", "action": "合拢网口",
		"reveal": "六根鱼须一探，鲶鱼沿着湿网扭了个弯。", "reaction": "建国横着网拦住：“胡子比我还长。先别让它蹿进草里。”",
		"kept": "合拢网口，把鲶鱼移进建国的活水篓。",
	},
	Kind.LANTERN_JELLY: {
		"name": "灯笼水母", "model": ^"ShoreLife/LanternJelly", "action": "替它遮光",
		"reveal": "一团橘光从网里升起来，垂着几条会发亮的灯穗。", "reaction": "建国仰起脸：“大白天还点着呢？拿网替它挡挡日头。”",
		"kept": "用网替灯笼水母遮了阵日头，看着它收光落回水中。",
	},
	Kind.ECHO_SNAIL: {
		"name": "回声螺", "model": ^"ShoreLife/EchoSnail", "action": "凑近听螺",
		"reveal": "青壳的螺掉进网底，壳口荡出一圈圈蓝纹。", "reaction": "建国偏过耳朵：“开饭啦——这是我娘昨天喊的那声！”",
		"kept": "听回声螺把昨天的饭点又喊了一遍，随后将它放归河里。",
	},
	Kind.PARASOL_CRAB: {
		"name": "伞骨蟹", "model": ^"ShoreLife/ParasolCrab", "action": "给它让道",
		"reveal": "蟹壳在背上撑开一把纸伞，八条腿横着找阴凉。", "reaction": "建国退开半步：“借过，借过！它把我当桥墩了。”",
		"kept": "把网让到一旁，伞骨蟹撑着伞沿岸溜回水里。",
	},
}
