extends "res://remnant/ui/folio.gd"

const ART_NAMES := {"fire":"火蜥蜴胸针","jade":"阴阳镇魂玉","compass":"引力罗盘","":"空槽"}
const VISITS := ["初窥","戒备","拒客"]
const ROUTES := ["B2 与 C1 各有一块电池。在东维修竖井 X1 安装，并坚守 25 秒。",
	"收齐两块电池，切断东维修竖井旁两处根须，再在 X1 坚守 30 秒。",
	"旧竖井已经关闭。取两块电池和 C2 保险丝，回 B2 供电，到员工坡道 X2 坚守 40 秒。"]
const SHOP_STORIES := {
	"cat":"猫从抽屉上伸了个懒腰。阿璃说，昨晚它一直盯着父亲的铜像。",
	"father":"父亲定格在三十五岁那天。你替他擦掉指尖的铜绿，自己的手背也留下了一道绿痕。",
	"ticket":"当票只余三个字：程氏，押。阿璃把它夹回账册，空白页上慢慢浮起一笔。",
	"display":"展柜里每件东西都有来处。已经登记的来历，即使卖掉实物，账册也会记得。"
}

static func visit_name(number: int) -> String:
	return VISITS[clampi(number,1,3)-1]

func home(game, note: String = "") -> void:
	var data: Dictionary = game.profile
	_menu_background("home",450)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(rail,"岁 余 旧 物 铺       /       老 城",14,GOLD)
	_label(rail,"文明典当行",52,PAPER,true)
	_label(rail,"程 潜     ·     旧 物 鉴 定 与 收 藏",14,MINT)
	_line(rail)
	_label(rail,"父亲在三十五岁那年成了铜像。",20,PAPER,true)
	_copy(rail,"距三十五岁生日还剩%d天。今晚，周大炮送来委托：停运三年的地铁又在报站。" % maxi(0,30-int(data.day)))
	_label(rail,"归器 %.1f%%    ·    店款 %d 元" % [float(data.curse_units)/300.0,data.money],17,GOLD)
	_line(rail)
	_button(rail,"接续上次下潜    →" if game.active else "城区沙盘    /    查看委托    →","resume_run" if game.active else "board",true)
	if not game.active: _button(rail,"直接进站   /   初窥演练","practice/1")
	var desk_row := _row(rail)
	_button(desk_row,"鉴宝工作台","shop")
	_button(desk_row,"无字账册","journal")
	_button(desk_row,"行动手册","guide")
	_button(desk_row,"设置","settings")
	var row := _row(rail)
	_button(row,"看当票","ticket")
	_button(row,"擦拭铜像","father")
	_button(row,"摸猫","cat")
	_copy(rail,note if note else "店内点选柜台。进站后可用 WASD、方向键或左下方向盘行走。",14)
	var signpost := _panel(-276,-65,252,40,1,1,Color("#122925e5"))
	_label(_stack(signpost,13,6,223,0),"营业中     /     岁余旧物铺",16,GOLD)

func board(game, note := "") -> void:
	var p: Dictionary = game.profile
	var tier := clampi(int(p.entries_used)+1,1,3)
	_menu_background("board",510)
	_label(rail,"界 安 署    /    D-017    老 城 区",14,MINT)
	_label(rail,"青铜诡面站",38,PAPER,true)
	_copy(rail,"末班车没有到站。黑鸦小队的信号停在二号车厢。周大炮转交委托，阿璃在指示图上标出了东维修井。")
	var state := "开放"
	if p.closed: state="已永久封印"
	elif p.breached: state="已经倒灌"
	elif p.entry_locked or int(p.entries_used)>=3: state="入口锁死"
	if p.terminal: state="岁除"
	_label(rail,"%s    ·    世界期限 %d 天    ·    剩余 %d / 3 次" % [state,p.days_remaining, maxi(0,3-int(p.entries_used))],17,GOLD)
	_copy(rail,"下次配置　%s。%s" % [visit_name(tier),ROUTES[tier-1]])
	_copy(rail,"封印线　取 C2 黑鸦车厢的站长令，进入祭坛。击败祭司后摧毁核心，从 X3 逃生。")
	var phase: String = game.natural_phase()
	if phase: _label(rail,"自然阶段   "+phase,14,MINT)
	var tags: Array = p.get("next_traits",game.traits)
	var translated := PackedStringArray()
	for tag in tags: translated.append(game.trait_label(tag))
	if not translated.is_empty(): _copy(rail,"应激情报　"+"、".join(translated))
	if game.corpse_zone(): _copy(rail,"上次遗物包　"+game.corpse_zone())
	_label(rail,"完整封印预估悬赏   %d 元" % game.expected_bounty(tier),16,GOLD)
	if game.can_enter():
		_button(rail,"接受委托    /    第 %d 次下潜    →" % tier,"start",true)
	elif game.active: _button(rail,"接续当前行动    →","resume_run",true)
	else: _copy(rail,"本次正式委托已结束。可在独立演练中体验各次配置。")
	var row := _row(rail)
	for i in 3: _button(row,"演练·"+VISITS[i],"practice/"+str(i+1))
	var back := _row(rail)
	_button(back,"回店","home")
	if not p.terminal: _button(back,"歇业一天","rest_prompt")
	if note: _copy(rail,note,13)

func shop(game, note: String) -> void:
	var p: Dictionary = game.profile
	_menu_background("shop",550)
	_label(rail,"岁 余 旧 物 铺    /    存 货",14,GOLD)
	_label(rail,"鉴宝工作台",34,PAPER,true)
	_label(rail,"店款 %d 元    ·    已收录 %d 项    ·    声望 %d" % [p.money,p.collected_ids.size(),p.reputation],16,MINT)
	var entries := _scroll(rail,Vector2(475,137))
	for item in p.stock:
		var row := _row(entries)
		_label(row,str(item.label),15)
		if item.known:
			_button(row,"陈列","exhibit/"+str(item.id))
			if int(item.value)>0 and str(item.kind) not in ["jade","compass"]:
				_button(row,"出售 %d 元" % int(item.value),"sell/"+str(item.id))
				_button(row,"黑市","market/"+str(item.id))
			if str(item.kind) not in ["jade","compass"]: _button(row,"上交","donate/"+str(item.id))
		else: _button(row,"鉴定","appraise/"+str(item.id))
	if p.stock.is_empty(): _copy(entries,"柜台暂时空着。带回车站里的旧物，就能在这里鉴定、陈列或出售。")
	var seen := PackedStringArray()
	for item in p.display: seen.append(str(item.label))
	_copy(rail,"展柜　"+("空" if seen.is_empty() else "、".join(seen)))
	_line(rail)
	_label(rail,"出勤锦囊",18,GOLD)
	var slots: Array = p.equipped
	_copy(rail,"Q　%s　　 E　%s" % [ART_NAMES.get(slots[0],"空槽"),ART_NAMES.get(slots[1],"空槽")])
	for id in p.owned_artifacts:
		var row := _row(rail)
		_label(row,ART_NAMES.get(id,str(id)),15)
		if id in p.broken_artifacts: _button(row,"修复碎件","repair/"+str(id))
		else:
			_button(row,"装入 Q","equip0/"+str(id))
			if p.owned_artifacts.size()>1: _button(row,"装入 E","equip1/"+str(id))
	if note: _copy(rail,note,14)
	var provision := _row(rail)
	_button(provision,"备弹 12 发   96 元","buy")
	_button(provision,"领取救济","aid")
	_button(rail,"回到店面","home",true)

func guide() -> void:
	_overlay("行动手册","左键开火，按住右键专注。光束能压住人偶，也会暴露你的方向。")
	for line in ["WASD / 方向键 / 左下方向盘 移动　Shift 冲刺","Ctrl 蹲伏　空格 翻滚　鼠标瞄准　R 换弹　V 撬棍","F 交互　T 手电　Q / E 奇物　1 / 2 切武器","4 绷带　5 线香　Tab 背包　J 账册　M 线路"]:
		_label(rail,line,17)
	_line(rail)
	_copy(rail,"程潜每次下潜占用一次入场资格。死亡会掉包，留形失岁增加 8 个百分点；带回并首次登记文明旧物则能缓解归器。")
	_copy(rail,"奇物瞄准敌人时用于战斗，瞄准门锁或藏品时用于探索。在撤离装置、坍塌或防守期间可以调用逃生用途。")
	_button(rail,"合上手册","home",true)

func settings(bindings, note: String) -> void:
	_overlay("操作与镜头","镜头俯角 %d°　·　鼠标前瞻 %d%%" % [roundi(bindings.angle),roundi(bindings.lookahead*100)])
	var camera_row:=_row(rail)
	for angle in [36,40,48,55,60]: _button(camera_row,"%d°"%angle,"angle/"+str(angle))
	for ahead in [0.0,0.15,0.20,0.25]: _button(camera_row,"%d%%"%roundi(ahead*100),"look/"+str(ahead))
	var scroll:=_scroll(rail,Vector2(578,242))
	var row: HBoxContainer
	var i:=0
	for id: String in bindings.LABELS:
		if i%3==0: row=_row(scroll)
		_button(row,"%s   %s" % [bindings.LABELS[id],bindings.key_name(id)],"bind/"+id)
		i+=1
	_copy(rail,note if note else "点一个操作，再按下新的键位。设置保存在本机。")
	var footer:=_row(rail)
	_button(footer,"完成","settings_back",true)
	_button(footer,"恢复默认","settings_reset")

func journal(game, return_id: String) -> void:
	_overlay("无字账册","程氏旧录　·　归器 %.1f%%　·　生日还有 %d 天" % [float(game.profile.curse_units)/300.0, maxi(0,30-int(game.profile.day))])
	var entries := _scroll(rail,Vector2(580,332))
	if game.profile.journal.is_empty(): _copy(entries,"纸上还没有字。带它进站，亲眼见过的事才会显形。")
	for key in game.profile.journal:
		_label(entries,str(key).replace("J_BR_","旧录  "),13,GOLD)
		_copy(entries,str(game.profile.journal[key]),15)
		_line(entries)
	_button(rail,"合上账册",return_id,true)

func confirm_page(title: String, body: String, yes: String, no: String) -> void:
	_overlay(title,body)
	_button(rail,"确认","confirm/"+yes,true)
	_button(rail,"返回",no)

func results(game) -> void:
	var data: Dictionary = game.last_result
	_menu_background("result",526)
	_label(rail,"岁 余 旧 物 铺    /    回 店 账 单",14,MINT)
	var titles := {"EXTRACTED":"普通撤离","SEALED_ESCAPED":"封印生还","SEALED_LOST":"封印后失联","FAILED":"留形归来"}
	_label(rail,"岁除" if game.profile.terminal else titles.get(data.outcome,"行动结算"),39,PAPER,true)
	_copy(rail,str(data.reason))
	_label(rail,"归器    %.1f%%  →  %.1f%%" % [float(data.curse_before),float(data.curse_after)],22,GOLD)
	for key in data.curse_events:
		var value := float(data.curse_events[key])
		if not is_zero_approx(value): _label(rail,"%s    %+.2f" % [game.event_label(key),value],15)
	var names := PackedStringArray()
	for item in data.kept: names.append(str(item.label))
	_copy(rail,"带回  "+("无" if names.is_empty() else "、".join(names)))
	_copy(rail,"遗失 %d 件    ·    悬赏 %d 元    ·    世界日 %d" % [data.lost.size(),data.reward,data.day])
	if data.replay: _label(rail,"独立演练   ·   未动用正式档案",14,MINT)
	_button(rail,"回岁余旧物铺   →","home",true)
