extends RefCounted
## The last act is a contract inside the room. Never opens the physical door.
const Kit:=preload("res://scripts/story/story_kit.gd")
const B:=preload("res://scripts/story/almanac.gd")
const Bag:=preload("res://scripts/lease/inventory.gd")
const AD_SECONDS:=119.
const SPEAKERS:=["tv","mirror","bed","luo","altar","elder","former"]
const DIALOGUE:=[
	"小陆不吃韭菜，你也不吃？趁热吃。我把你碗里破皮的挑过来。",
	"白线六寸三毛，猫眼蹭掉漆八块，敲杯投诉三十，白天空置七十。你嫌我算得细？那年火灾后，追债的堵在楼道。我儿子蹲楼梯上写作业，声控灯灭了都不敢跺脚。",
	"今天能搬，带九百。……给下一个人回句话，你别多心。",
	"我不是不知道这屋子会出事。可这世道，穷人出事了还能再招——我的钱，不能出事。",
	"上面写着“本人已领回押金玖佰元”。按在这儿，签了字，九百就归你。"
]
const CUES:=["她提着两碗饺子，顺手把破的挑进了自己碗里。","她拨着算盘。只有那颗白线缝过的纽扣，一动不动。","老年机屏幕亮了。收件人写着“新租客”。","右手递笔，左手却一直藏在玻璃板底下。","红印泥盒弹开。她攥住了我的手腕。"]
const NAMES:={"liu":"小刘","mirror":"周明","elder":"陈福来","wang":"王阿姨","guard":"红袖章","bed":"孙建国","former":"陆明","rider":"张强"}
const SLOT:=["左","中","右"]

static func witnesses(g)->Array:
	# Household favours such as supper grant aid without counting as a signed statement.
	var list:Array=[]
	for key:String in g.s.friends:
		if key in NAMES and (key!="elder" or not g.has("lost")):list.append(NAMES[key])
	return list

static func begin(g)->void:
	var s:Dictionary=g.s
	if s.night!=7 or not g.exploring():return
	g.mode("table")
	s.toast_left=0.
	s.clock="05:45"
	s.trial=0
	g.fx("door_chain","door")
	g.later(.55,"bowl_drop","table")
	talk(g)

static func talk(g)->void:
	var s:Dictionary=g.s
	var rows:Array=[]
	match s.trial:
		0:rows=[["surname","她叫错了","我没说过自己姓陆。谁给您写的字？"],["bowl","把碗推回去","饺子留给陆师傅。先退押金。"]]
		1:
			if "whole" in s.proof:rows.append(["first","翻到第十三页","老李二十，陈叔四十。以前您也给人免过租。"])
			rows.append_array([["button","摸摸衣扣","您替我缝扣子那会儿，也算好了价钱？"],["account","要底单","我没住人的白天，您把这屋又租给谁了？"]])
		2:
			if "whole" in s.proof and g.has("luo"):rows.append(["fourteen","把第十四页摊在她面前","十一月八号债就清了。隔天罗家那九百呢？"])
			rows.append_array([["phone","听她回电话","钥匙还在我手里，下一家就能搬了？"],["object","追问","您账上怎么把人写成了家具？"]])
		3:
			if g.has("warn"):rows.append(["warning","想起张强的提醒","您的左手，在替谁挪纸？"])
			rows.append_array([["carbon","按住桌沿","玻璃下面硌着什么？"],["reverse","翻一翻","签收以前，让我看看背面。"]])
		4:
			if g.has("report"):rows.append(["hotline","压下市民热线回执","三件原件都交了。六点五十五，等他们来。"])
			if "half" in s.proof:rows.append(["half","对齐合同残页","陆明留下的半张，刚好拼上。"])
			if s.seal>0:rows.append(["seal","盖退回印签","把原件退回经手人。"])
			rows.append_array([["tear","抽出蓝纸","抓住桌边露出来的纸角，用力一扯。"],["sign","签字收款","取回九百，赶九点的终面。"]])
	s.cue=CUES[s.trial]
	g.show("talk","王桂兰",DIALOGUE[s.trial],rows,"退租核验　/　%d · 5"%(s.trial+1))
	g.speak("landlady",s.body)

static func respond(g,text:String,actor:String="landlady")->void:
	g.show("answer","王桂兰" if actor=="landlady" else "我",text,[["continue","听她往下说"]],"退租核验")
	g.speak(actor,text)

static func split(g,id:String)->void:
	var s:Dictionary=g.s
	if id=="seal":s.seal-=1
	g.fx({"seal":"forfeit_stamp","hotline":"document_drop","half":"contract_open"}.get(id,"lease_tear"),"table")
	g.mode("audit")
	s.clock="06:55"
	s.board=1
	s.circuits.light=true
	s.fake_boxes=[]
	s.left_slot=(s.proof.size()+s.confirmed.size())%3
	s.scan=-1
	if "guard" in s.friends:
		s.aid_time=5.
		g.fx("guard_board")
	g.later(.27,"wall_collapse")
	meter(g)

static func meter(g)->void:
	var s:Dictionary=g.s
	var text:="绿色账单从玻璃下铺满了整间房。石碑正面的两行数字，重叠在一起。"
	var rows:Array=[["lights","拉闸关灯","绕到背面，看看复写纸上的字。"]]
	if not s.circuits.light:
		text="石碑背面的两张底单，被同一颗锈钉穿在一起。户号给磨掉了。"
		if "meter" in s.proof:text+="\n夹子里老李那张底单贴上去，二一八八的钉眼正对四〇四。"
		elif "misfile" in s.proof:text+="\n夹子里那张存根，八〇三一写在四〇四后面。"
		rows=[["residential","二一八八","认领这张底单。"],["commercial","八〇三一","认领这张底单。"]]
		if g.has("guan"):text+="\n关二爷的金光从纸背透了出来。"
		if "mirror" in s.friends:text+="\n周明把镜子转正。“二一八八，看清了吗？”"
	g.show("audit","谁家的电表",text,rows,"合约楼道　/　第一联")
	if not s.circuits.light and "mirror" in s.friends:g.speak("mirror","二一八八，看清了吗？")
	elif s.circuits.light and s.aid_time<=0.:g.speak("landlady","两张单钉在一起，哪有分开的道理。")

static func hands(g)->void:
	var s:Dictionary=g.s
	s.board=2
	var detail:="她把右手背到身后。三只左手，同时按住了纸。"
	if "blue407" in s.proof:detail+="\n四〇七号通告背面的圆印还硌着手。"
	elif "coupon4" in s.proof:detail+="\n那张节电联上，红色的长方印记还没干。"
	if "aligned" in s.proof:detail+="\n我摸到了昨天那一道错开的裁口。"
	if "bed" in s.friends:detail+="\n孙建国从地板缝里指向"+SLOT[s.left_slot]+"边。"
	if s.ad_left>0.:detail+="\n林晓雪按下暂停。“"+_tv_reply(g)+"”"
	var rows:Array=[]
	for i:int in 3:
		if i not in s.fake_boxes:rows.append(["hand"+str(i),"查看"+SLOT[i]+"侧","看掌印下的票据。"])
	g.show("hands","三只左手",detail,rows,"合约楼道　/　第二联")

static func _tv_reply(g)->String:
	return g.Supper.RESCUE if g.has("fed_tv") else "跳过扣九百！两位，先看完广告。"

static func inspect(g,index:int)->void:
	var s:Dictionary=g.s
	s.scan=index
	var right:bool=index==s.left_slot
	var clue:="指腹下有一圈圆形的凹痕，渗着蓝。抬起手指，上联的名字在下联低了一行。" if right else ("纸上印着一个红长方章。两行字恰好重合。" if (index+1)%3==s.left_slot else "圆章是蓝墨画的。纸背平整，摸不到任何凹痕。")
	var rows:Array=[["pull","抽走蓝纸"],["again","退后细看"]]
	if Kit.available(s):rows.insert(1,["break","敲碎红印泥盒"])
	g.show("inspect",SLOT[index]+"侧的手",clue,rows,"三只左手")

static func slip(g)->void:
	g.tension(18)
	g.fx("abacus")
	if g.s.vigilance>=100:
		g.fail("错行落款","戒备满格，没能在合同上找回名字。","她轻轻按住你的手指。纸背凹下去一个陌生的名字。")
	else:g.hint("印泥的颜色深了一层。")

static func roll(g)->void:
	var s:Dictionary=g.s
	s.board=3
	var i:int=s.roll
	if i>=7:
		var rows:Array=[["agent","经手人，王桂兰！","请您自己答到。"]]
		if can_take(g):rows.append(["takeover","接过钥匙串","把冥币和五楼凭证一起推给陈叔。"])
		g.show("signature","还有一个人","她的拇指死死按在合同右下角。压着的三个字是“经手人”。",rows,"第三联　/　最后一栏")
		return
	var item:Array=g.book.roll[i]
	var options:Array=[]
	var pos:int=(i*2+s.confirmed.size()+1)%3
	for j:int in 3:
		var k:int=(i+(j+pos)%3)%7
		options.append(["name"+str(k),g.book.roll[k][1]])
	g.show("roll",item[0],"她念完物件，等着我填旁边的空格。",options,"四栋点名　/　%d · 7"%(i+1))
	g.speak("landlady",item[0])

static func can_take(g)->bool:
	return not g.has("report") and "elder" in g.s.friends and not g.has("lost") and Bag.has(g.s,"money") and ("loan" in g.s.proof or "drawing" in g.s.proof)

static func result(g)->int:
	if g.has("report"):return 3
	var count:=witnesses(g).size()
	return 1 if count>=3 else (2 if count>0 else 5)

static func choose(g,id:String)->void:
	var s:Dictionary=g.s
	if s.mode=="table" and s.trial<4 and s.page=="talk":
		s.ask=s.list[g.option(id)][2]
	match id:
		"surname":respond(g,"陆明。快印店出来的，字正。替我打了四个字，“本人自愿”。给了八毛，没少他的。")
		"bowl":respond(g,"小陆那一碗，早就记在账上了。")
		"first":respond(g,"那时候人家也帮过我。我儿子写作业，陈叔就拿核桃敲暖气管，把灯震亮。")
		"button":respond(g,"我就剩六寸线头，也得收起来。那三万罚款滚成了六万八。")
		"account":respond(g,"人不在，屋也没闲着。它替你守着东西，总得吃饭。")
		"fourteen":respond(g,"二〇一二年十一月八日债清，九号吞了罗家九百。上周五，陆明还没出事，您就把下一张招租纸贴出去了。","tenant")
		"phone":respond(g,"电话一挂，招租纸就该贴了。空一天，少收一天的钱。")
		"object":respond(g,"单间只住一个人。剩下的，都算物件，抵扣违约金。")
		"warning","carbon","reverse":
			g.fx("carbon_drag","table")
			respond(g,"她递笔的右手没动，左手却把蓝复写纸往下挪了一行。上面领钱，底下留人。","tenant")
		"continue":
			s.trial+=1
			g.fx("abacus" if s.trial==1 else ("keyboard" if s.trial==2 else "document_drop"),"table")
			talk(g)
		"sign":
			g.show("sign","两张纸一起签？","上联写着“押金已退”。下联的签名线却低了一行。",[["cancel","抽回手"],["confirm","确认在双联落款"]],"落款　/　本人确认")
		"cancel":talk(g)
		"confirm":
			g.fx("pencil_sign","table")
			end(g,6)
		"hotline","half","seal","tear":split(g,id)
		"lights":s.circuits.light=false;g.fx("grid_toggle");meter(g)
		"commercial":slip(g)
		"residential":
			g.fx("seal_release")
			s.scan=-1
			# Leases saved before the handover rule retain their earned favour.
			var assisted:bool=g.has("fed_tv") or g.has("ad_watched")
			if assisted:
				g.award(16)
				s.ad_left=AD_SECONDS
				g.fx("ad_jam")
				g.speak("tv",_tv_reply(g),"tv")
			if "wang" in s.friends:
				s.vigilance=floori(s.vigilance*.5)
				g.note("王阿姨","没豁口的碗，放心吃。","aunt" if not assisted else "")
				g.fx("bowl_drop")
			hands(g)
		"again":s.scan=-1;hands(g)
		"pull","break":
			var right:bool=s.scan==s.left_slot
			if right and id=="pull":
				g.fx("lease_tear")
				g.mode("roll")
				roll(g)
			elif not right and id=="break" and Kit.spend(s):
				g.fx("chips")
				s.fake_boxes.append(s.scan)
				s.scan=-1
				hands(g)
			else:slip(g)
		"next_name":s.roll+=1;roll(g)
		"agent":
			g.fx("forfeit_stamp")
			s.ask="经手人，王桂兰！"
			g.show("keeper","王桂兰","纸底透出旧字。守契人王桂兰，无人接替，原职续任。\n她苦笑。“头一年我也只打算住七天。”",[["last","翻到背面","可每回招租纸都是您自己贴的。"]],"经手人")
			g.speak("landlady","头一年我也只打算住七天。")
		"last":
			g.show("last","王桂兰","她朝门外低低地答了一声。\n“到。”",[["settle","收起最后一联"]],"四栋　/　点名结束")
			s.ask="可每回招租纸都是您自己贴的。"
			g.speak("landlady","到。")
		"takeover":
			if can_take(g):
				Bag.spend(s,"money")
				end(g,4)
		"settle":end(g,result(g))
		"turn_out":
			g.fx("clothes")
			g.mark("shoe_end")
			film(g)
		"forward":next_panel(g)
		_:
			if id.begins_with("hand"):inspect(g,int(id.right(1)))
			if id.begins_with("name"):
				if int(id.right(1))!=s.roll:slip(g);return
				var pair:Array=g.book.roll[s.roll]
				g.fx("answer_leaf")
				var words:String=g.Supper.PRESENT if s.roll==0 and g.has("fed_tv") else pair[2]
				g.show("named",pair[1],"“"+words+"”",[["next_name","下一位"]],"已到　/　"+pair[0])
				s.ask=pair[1]
				g.speak(SPEAKERS[s.roll],words)

static func end(g,num:int)->void:
	var s:Dictionary=g.s
	s.end_no=num
	s.clock="07:00"
	s.ep=0
	s.full=num==3 and g.has("testimony") and g.has("sent")
	s.end_time=0.
	s.end_duration=12.
	s.balance=240 if num in [5,6] else 90240
	s.deposit=0
	if num not in g.history.cases:g.history.cases.append(num)
	if num!=3:g.award(num)
	g.speak("","","stop")
	g.committed.emit()
	if num==6:
		g.mode("shoes")
		g.show("shoes","门边","我想走，身体却只剩下两只旧鞋。",[["turn_out","把鞋尖摆朝门外"]])
	else:film(g)

static func film(g)->void:
	var s:Dictionary=g.s
	g.mode("film")
	var text:Array=B.ENDINGS[s.end_no]
	g.show("end",g.book.cases[s.end_no-1],text[1]+"\n"+text[2],[["forward","翻到下一页" if s.full else "收起档案"]],"结局 %02d　/　07:00"%s.end_no)
	g.fx("refund" if s.end_no in [1,2,3] else "forfeit_stamp")
	g.speak("tenant",s.body)

static func next_panel(g)->void:
	var s:Dictionary=g.s
	if s.full and s.ep<3:
		var c:Array=B.EPILOGUE[s.ep]
		s.ep+=1
		s.age=0.
		if s.ep==3 and not s.replay:g.award(3)
		g.show("epilogue",c[0],c[1]+"\n"+c[2],[["forward","下一幕" if s.ep<3 else "收起档案"]],"一个都不少　/　%d · 3"%s.ep)
		g.fx(["","bed_token","radio_click","door_handle"][s.ep])
		g.speak(["","nurse","nurse","former"][s.ep],["","爸。","四栋，点完了，一个都不少。","姨！八个！"][s.ep])
	elif s.replay:g.back_to_album()
	else:
		g.checkpoint={}
		g.committed.emit()
		g.home()

static func tick(g,prev:float,dt:float)->void:
	var s:Dictionary=g.s
	s.aid_time=maxf(0.,s.aid_time-dt)
	if s.mode=="audit" and s.board==2 and s.ad_left>0.:
		s.ad_left=maxf(0.,s.ad_left-dt)
	if s.mode=="film" and s.age>=s.end_duration and prev<s.end_duration and s.full and s.ep<3:next_panel(g)
