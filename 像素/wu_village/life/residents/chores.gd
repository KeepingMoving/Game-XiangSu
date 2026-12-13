extends RefCounted
## 晨间工作只按到岗的有效时间推进。已送信保留到下一封替换，手账不记工分。
const SCHOOL:=Vector3(44.89,1.34,-69.46)
const LAMP:=Vector3(74.87,0.76,40.92)
const BAG:=Vector3(-34.08,0.74,-21.74)
const FURNITURE := [
	[SCHOOL*Vector3(1,0,1),Vector3(0.84,1.74,0.36)],
	[LAMP*Vector3(1,0,1),Vector3(0.42,1.18,0.36)],
	[BAG*Vector3(1,0,1),Vector3(0.52,0.77,0.39)]
]
const POST := 133
const POST_AT := Vector3(-16,0,6)
const JOBS := {
	3:[103,"wash",6.4,"蓝花布翻到了向阳面"],
	5:[105,"trade",5.8,"给晚来的人包了份早点"],
	8:[108,"write",6.1,"晨报已经分好"],
	16:[116,"repair",5.1,"修好的灯放在检修棚"],
	19:[119,"write",6.8,"小黑板写好了一个雨字"],
	20:[120,"sweep",5.1,"叶子扫成了小堆"],
	21:[121,"write",3.65,"村委会贴了新门牌"]
}
const LETTERS := [
	"有福叔把报纸上的小天气图圈了起来。
旁边写着，今儿有雨，只下在你指的地方。",
	"吴婶来取昨天的碗。她问桌边少了哪一双筷子。
我写了个“狗”字，她给我退回来两回。",
	"有张倒着拍的相片，村小的九个影子同举一只碗。
背后写着，饭点也算出勤。",
	"桂兰婶写信来，说窗花一夜换了三回方向。
她给纸龙钉了颗不怕水的扣子。",
	"借住屋收。送你一张空白的报纸。
底下只印着，今天带谁第一次上路？"
]
var data: Dictionary

func _init(book) -> void:
	data=book.state.world.get_or_add("chores",{"day":0,"sent":0,"read":0,"reply":0,"effort":{}})
	start(book.state.day)

func start(day: int) -> void:
	if day==data.day: return
	data.day=day
	data.effort.clear()
	for id in JOBS: data.effort[id]=0.0
	data.post_time=0.0

func should_post(r: Dictionary) -> bool:
	return r.id==8 and data.sent!=data.day and data.effort[8]>=1.0

func work(r: Dictionary,dt: float) -> void:
	if r.id==8 and r.site==POST and should_post(r) and r.p.distance_squared_to(POST_AT)<0.05:
		data.post_time+=dt
		if data.post_time>=1.05:
			data.sent=data.day
			r.task="替借住屋掖好信封"
			r.duty="write"
			r.act="write"
		return
	if not JOBS.has(r.id) or data.effort[r.id]>=1.0: return
	var activity: Array=JOBS[r.id]
	if r.site!=activity[0] or r.duty!=activity[1] or r.act!=r.duty or r.p.distance_squared_to(r.goal)>0.05: return
	data.effort[r.id]=minf(1.0,data.effort[r.id]+dt/activity[2])

func result(id: int) -> String:
	if id==8 and data.day==data.sent: return "晨报在借住屋门边" if unread() else "收到了回信" if data.sent==data.reply else "晨报已拆开"
	if not JOBS.has(id) or data.effort[id]<1.0: return ""
	return JOBS[id][3]

func unread() -> bool:
	return data.sent>data.read

func letter() -> String:
	if data.sent==0: return ""
	var text: String=LETTERS[(data.sent-1)%LETTERS.size()]
	if data.reply==data.sent-1 and data.reply>0: text="上回捎的话收到啦。纸上还有点槐花香。

"+text
	return text
