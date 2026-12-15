extends RefCounted
## An unfinished visit catches up with a sleeper. The calendar owns the order.
const Book:=preload("res://scripts/story/almanac.gd")
const IMPACT:=1.12
const FALL:=2.1
const TITLE:="门外还有人"
# What remains in the flat the following morning. Leave the caller's identity open.
const TRACES:={
	"liu":"门链连着两颗螺丝，落在枕头上。小刘说他没敢再敲，门缝里却有人替你签收了第三十八台电脑。",
	"chen":"陈叔在楼上听见铁门倒了。他拄着拐下来，两瓶奶还立在门外。屋里的脚印，一直走到你床头。",
	"drama":"铁门砸在地上，电视自己亮了。二台拍的是你的床。有人从镜头后递来一副碗筷。",
	"meter":"门框整个歪了。老李回来取底单时，电表还在转。住户一栏空着，用电人数却多了一个。",
	"nurse":"小满在楼下捡到了自己的胸牌。楼上铁门一声巨响，值班室的呼叫器亮了。四〇四没有病床。",
	"wang":"铁门向里倒下，八只饺子滚了一地。王姨后来数了三回，没数清床边那双光脚是谁的。",
	"sun":"床底那只手又来拽你的被角。门框碎了，它猛地缩了回去。屋里只剩一只压扁的红白纸盒。",
	"copy":"铁皮被从门框上整张扯下。陈叔说他一宿没下楼。录音里，他还在床头问你睡了没。",
	"zhang":"门锁被撞进鞋柜。泥脚印从玄关走到床头，又踩着天花板，慢慢走了回去。",
	"double":"门口那声巨响，电话那头的小刘也听见了。他没敢挂。天快亮时，听筒里有个人学你打了个哈欠。",
	"guard":"红袖章在门口画了四个方格。铁门飞进屋里时，粉笔还在他手上。第五个方格，画在你的枕头上。",
	"repair":"赵师傅找上来时，门框已经裂成了两半。报修单上多了一行小字。门不用修了，屋里没人了。",
	"qing":"许青隔着楼板听见门闩崩开。第二天风衣还挂在原处，衣兜里装着半截铅笔，还有你的房门钥匙。",
	"lu":"外头的铁门倒了，床边的人却从里头把门带上了。天亮点名，四〇四应了一声。用的是你的嗓子。"
}

static func can_try(s:Dictionary)->bool:
	# The bed and the TV each already have a live encounter with its own controls.
	return s.mode=="room" and s.night in range(1,7) and s.event not in ["sun","drama"] and s.delay<=0. and not s.paused

static func complete(s:Dictionary)->bool:
	return s.night in range(1,7) and s.event_index==Book.EVENTS[s.night].size() \
		and not s.event and not s.visitor and not s.ad_on_air and not s.delay

static func bedside(s:Dictionary)->String:
	if s.event=="drama":return "荧光隔着被子，一明一灭。"
	if s.visitor:
		return "门缝里的光断成三截。那双鞋还在原地。" if s.visited else "楼道灯亮着。门外那人换了只脚站。"
	if complete(s):return "脚步声下了最后一级台阶。门缝里那线光也灭了。"
	if s.night==7:return "天快亮了。枕头底下压着昨天的日历。"
	match Book.EVENTS[s.night][s.event_index][0]:
		"drama":return "客厅静得很。电视机壳里，轻轻响了一声吞咽。"
		"sun":return "床板底下有人翻了个身，挨着你的背，咳了两声。"
		"double":return "楼下有人边上楼边打电话。听筒里也有上楼的声音。"
		"guard":return "粉笔在楼下吱了一声。接着，又近了一层。"
	if s.event_index>0:return "刚才那人下楼了。隔了一会儿，又有一串脚步往上走。"
	return "隔壁关了门。有人在楼下跺了跺脚，楼道灯一层层亮上来。"

static func lie_down(g)->void:
	var s:Dictionary=g.s
	if not can_try(s) or s.page!="sleep":return
	if not complete(s):
		var row:Array=Book.EVENTS[s.night][s.event_index]
		s.unfinished=row[0]
		s.clock=row[1]
	elif not s.locked:
		g.fail("门禁失守","门链还挂在一旁。","半夜有人轻轻推开了门，像回自己家一样。")
		return
	elif s.ghosts.get("mirror")=="fake":
		g.fail("镜里的空碗","玻璃里那只空碗还在等。","灯一灭，筷子就在枕边响了。")
		return
	g.begin_sleep()
	if not s.unfinished:
		g.later(1.45,"morning_alarm","clock")
		return
	g.later(.24,"inner_knock","door")
	g.later(.54,"door_handle","door")
	g.later(.87,"door_chain","door")
	g.later(IMPACT,"furniture_split","door")
	g.later(1.34,"corridor_step","inside")
	g.later(1.61,"terrazzo_step","near")
	g.later(1.94,"terrazzo_step","bed")

static func tick(g)->void:
	var s:Dictionary=g.s
	if s.age<FALL:return
	if s.unfinished:
		var reason:="你睡下了。楼道里还有人在等你应门。"
		if s.visited and s.visitor:reason="门外那人话没说完，你就回去睡了。"
		elif s.unfinished=="drama":reason="你睡下时，电视里还有个人饿着。"
		elif s.unfinished=="sun":reason="你翻了个身，没理会床底的动静。"
		g.fail(TITLE,reason,"“"+TRACES[s.unfinished]+"”")
	else:g.tomorrow()
