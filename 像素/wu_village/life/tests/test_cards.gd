extends "play_case.gd"
var count:=0
var margin:=INF
func validate(id: String) -> void:
	await process_frame
	await process_frame
	var page=game.ui
	var body: Label
	for kid in page.panel.get_children():
		if kid is Label and kid.autowrap_mode==TextServer.AUTOWRAP_WORD_SMART: body=kid
	if not body:
		check(false,"没有排版控件 "+id)
		return
	var bottom: float=body.position.y+maxf(body.get_minimum_size().y,body.size.y)
	var first: float=page.buttons[0].position.y
	var gap: float=first-bottom
	if gap<margin:
		print("CARD ",id," y ",body.position.y," h ",body.size.y," min ",body.get_minimum_size().y," lines ",body.get_line_count()," stop ",first," gap ",gap)
		margin=gap
	check(gap>=8,"正文与首排按钮至少相隔八像素 "+id+" "+str(gap))
	check(page.panel.position.y>=0 and page.panel.size.y<=700,"整张纸能放进 720p "+id)
	count+=1
func exercise() -> void:
	await start_life()
	for n in range(1,22):
		game.guide.friend_card(n)
		await validate("friend "+str(n))
		game.guide.routine(n)
		await validate("routine "+str(n))
		game.sites.people.use("r%02d"%n,false)
		await validate("chat "+str(n))
	for n in range(1,22):
		game.diary.meet("r%02d"%n,"聊过一天，留意明早的礼物。")
		game.guide.friend_card(n)
		await validate("familiar "+str(n))
	for i in 3:
		game.diary.news(str(i),"吴大爷刚才念出了非常长的报纸内容","一双拖鞋让出了半步，然后一辆飞碟带着另一只拖鞋回到了吴家村。",5)
	game.guide.ledger()
	await validate("ledger")
	game.guide.past({"day":2,"total":19,"news":game.diary.state.news})
	await validate("archive")
	game.menu("issue","试排","栏头\n一抖竿能把塘水分成两堵墙，水底还有人晾鞋。盼有一回能在天黑前钓到自己的板凳。\n\n眼下   鱼塘钓台  ·  钓鱼\n歇脚   吴二叔家\n还没正式说过话。",[["收起",game.ui.dismiss]])
	await validate("newspaper")
	game.guide.help()
	await validate("help")
	game.guide.map()
	await validate("map")
	var entries: Array=[]
	for i in 10: entries.append(["看看这位乡亲",game.ui.dismiss])
	game.menu("detail","回访", "朋友  吴二叔家\n眼下 正在钓鱼\n"+("阴天多云，二叔的竹竿已经斜靠在岸边。\n").repeat(5)+"把木桶里那条鱼留给你了。",entries)
	await validate("pagination")
	print("Cards ",count," min margin ",margin)
	game.free()
	finished=true
