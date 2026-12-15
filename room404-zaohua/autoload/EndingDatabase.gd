extends Node
## Independent incident IDs. Never infer these from the classic END_01..06.
const ENDINGS := {
	"ending_door_open": {
		"cam_prefix": "入户监控",
		"default_time": "00:47",
		"night_tag": "第一夜 · 门禁失守",
		"title": "结局一：热情的代价",
		"seal_text": "违约",
		"is_good_ending": false,
		"breach_rule": "违背守则第一条：未核实身份前切勿解开门链",
		"epitaph": "“门链滑落的脆响成了今夜最后的动静。它笑着挤进玄关，顺手替你反锁了防盗门。”",
		"achievement_id": "ach_open_door",
		"achievement_name": "开门揖盗"
	},
	"ending_taboo_504": {
		"cam_prefix": "监控中断",
		"default_time": "03:14",
		"night_tag": "第四夜 · 租赁终止",
		"title": "结局二：五〇四的空缺",
		"seal_text": "抹除",
		"is_good_ending": false,
		"breach_rule": "违背禁忌：直戳破绽提及“五〇四”",
		"epitaph": "“老旧防盗门没能挡住那把红柄起子。次日清晨，四〇四室的合租名单上多了一个熟悉的名字。”",
		"achievement_id": "ach_loose_lips",
		"achievement_name": "多嘴的租客"
	},
	"ending_tv_channel4": {
		"cam_prefix": "客厅监控",
		"default_time": "02:00",
		"night_tag": "第三夜 · 信号异常",
		"title": "结局三：雪花屏里的第四人",
		"seal_text": "滞留",
		"is_good_ending": false,
		"breach_rule": "违背守则第四条：凌晨两点后严禁直视电视四频道雪花",
		"epitaph": "“关公像前的香灰早已凉透。电视机里的人影爬出屏幕，而你被永远留在了老式显像管的噪点里。”",
		"achievement_id": "ach_midnight_viewer",
		"achievement_name": "午夜观众"
	},
	"ending_chore_neglect": {
		"cam_prefix": "走廊监控",
		"default_time": "04:19",
		"night_tag": "第五夜 · 卫生不达标",
		"title": "结局四：租客守则第零条",
		"seal_text": "清理",
		"is_good_ending": false,
		"breach_rule": "违背基础条款：未在子夜前清扫水渍与厨余垃圾",
		"epitaph": "“月租三百元买不来保洁服务。既然你不肯打扫房间，凶宅便亲自把你当成垃圾清理了出去。”",
		"achievement_id": "ach_lazy_tenant",
		"achievement_name": "懒惰的代价"
	},
	"ending_landlady_assimilate": {
		"cam_prefix": "全屋监控",
		"default_time": "05:59",
		"night_tag": "第七夜 · 查房通过",
		"title": "结局五：金牌合租人",
		"seal_text": "同化",
		"is_good_ending": false,
		"breach_rule": "触发隐藏条款：在房东查房时误签《无期限续租补充协议》",
		"epitaph": "“包租婆满意地收起红印泥，夸你比前几任都懂规矩。明天起，该由你去敲响新室友的房门了。”",
		"achievement_id": "ach_300_rmb_worth",
		"achievement_name": "月租三百的含金量"
	},
	"ending_true_checkout": {
		"cam_prefix": "楼道监控",
		"default_time": "06:00",
		"night_tag": "第七夜 · 黎明破晓",
		"title": "结局六：押一付三 · 圆满退租",
		"seal_text": "结清",
		"is_good_ending": true,
		"breach_rule": "达成生存条件：守住七夜底线并经拨盘电话核验全员真身",
		"epitaph": "“晨光刺破老旧楼道的霉味，包租婆极不情愿地退还了三百元押金。这大概是你这辈子赚得最辛苦的一笔钱。”",
		"achievement_id": "ach_nail_house",
		"achievement_name": "凶宅钉子户"
	}
}

func time_for(id:String, clock:String)->String:
	var row:Dictionary=ENDINGS[id]
	if not row.is_good_ending and clock.length()==5 and clock[2]==":":
		if clock.left(2).is_valid_int() and clock.right(2).is_valid_int():
			var hours:=int(clock.left(2))
			var minutes:=int(clock.right(2))
			if hours in range(24) and minutes in range(60) and clock=="%02d:%02d"%[hours,minutes]:
				return clock
	return row.default_time

func achievement_ids(files:Array)->Array:
	var result:Array=[]
	for id:String in files:
		result.append(ENDINGS[id].achievement_id)
	return result
