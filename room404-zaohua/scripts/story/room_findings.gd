extends "res://scripts/ui/findings.gd"
## Only actual inventory is pictured. The desk holds stowed objects, never a copy.
const B:=preload("res://scripts/story/almanac.gd")

func present(root:Control,g,animate:bool)->void:
	var s:Dictionary=g.s
	match s.page:
		"drawer":_storage(root,s,animate)
		"table":_almanac(root,s)
		"notice":notice(root,{"story":true,"notice":s.notice,"notice_text":s.body,"circuits":s.circuits})
		"mat":_flyer(root,s)
		"chain","stool","strip","wardrobe","bin","shoes","sleep","mirror","bed":_inspect(root,s)
		_:push_error("Unmapped room inspection: "+s.page)

func _storage(root:Control,s:Dictionary,animate:bool)->void:
	var stage:=_wood(root,s.title)
	var desk:bool=s.drawer=="desk"
	var files:Array=[]
	var objects:Array=[]
	var options:Array=[]
	for row:Array in s.list:
		if row[0].begins_with("take_"):objects.append(row)
		elif row[0] in ["ledger","supplement"]:files.append(row)
		else:options.append(row)
	a.fit(stage,Rect2(112,160,1352,78),s.body,35,Ink.CREAM,false,1)
	if files:
		for i:int in files.size():
			var width:=706./files.size()
			a.option(stage,Rect2(774+width*i,53,width-13.,98),files[i],"tag",Ink.BLUE if i==0 else Ink.JADE,30)
	else:
		a.fit(stage,Rect2(857,60,586,77),"寄存  × %02d"%objects.size() if desk else "四栋 404   /   第%d夜"%s.night,32,Ink.CREAM,true,2)
	if objects.is_empty():
		var label:="暂时没有寄存的物品。" if desk else "没有别的东西了。"
		a.label(stage,Rect2(157,326,1256,124),label,41,Ink.CREAM,true,1)
	var small:=desk and objects.size()>4
	var across:=6 if small else 4
	var step:=230. if small else 352.
	var w:=211. if small else 321.
	for i:int in objects.size():
		var row:Array=objects[i]
		var item:String=row[0].trim_prefix("take_")
		var line:=floori(i/float(across))
		var x:=785.-step*.5*mini(across,objects.size()-line*across)+step*(i%across)+(step-w)*.5
		var caption:String=row[1]
		if desk:
			caption=("取回" if not small else "")+s.item_names[item]
			if s.items[item]>1:caption+=" ×"+str(s.items[item])
		_card(stage,Rect2(x,247.+line*170.,w,152 if small else 318),item,row[0],caption,small)
	var total:=options.size()-1
	var spacing:=minf(661.,1370./maxi(1,total))
	for i:int in total:
		a.option(stage,Rect2(785.+(i-total*.5)*spacing+10.,595.,spacing-20.,99.),options[i],"index",Ink.BLUE,33)
	a.option(stage,Rect2(521,712,526,109),options.back(),"tag",Ink.JADE,38,"back")
	if animate:Ink.slide(stage,Vector2(0,-29),.18)

func _almanac(root:Control,s:Dictionary)->void:
	var table:=p.layer(root,Rect2((root.size-Vector2(1640,878))*.5,Vector2(1640,878)))
	var rect:=Rect2(Vector2.ZERO,table.size)
	p.shadow(table,rect.grow(16))
	a.texture(table,rect.grow(16),3,Color("502e20"))
	a.texture(table,rect,3,Color("96633e"))
	for i:int in range(1,5):
		p.flat(table,Rect2(4,175*i,1632,3),Color("351f1a78"))
		p.flat(table,Rect2(9,175*i+3,1624,2),Color("e4a25f66"))
	var stub:=a.sheet(table,Rect2(192,70,589,734),6.4,Color("a9c2bc"),false)
	a.stamp(stub,Rect2(238,599,271,94),"押金自留",6.,Ink.BLUE)
	var leaf:=a.sheet(table,Rect2(83,81,622,666),-3.)
	p.flat(leaf,Rect2(0,0,622,119),Ink.RED)
	a.fit(leaf,Rect2(42,12,538,103),"幸福小区    老黄历",49,Ink.CREAM,true,1)
	for i:int in 6:
		p.flat(leaf,Rect2(58+97*i,-23,21,57),Color("4f3826"))
		p.flat(leaf,Rect2(62+97*i,-29,14,62),Color("cfb482"))
	var day:=a.label(leaf,Rect2(16,134,590,279),str(14+s.night),226,Ink.RED,true,1)
	day.add_theme_constant_override("outline_size",5)
	day.add_theme_color_override("font_outline_color",Ink.RED)
	a.label(leaf,Rect2(34,421,554,85),B.NIGHTS[s.night][0],48,Ink.RED,true,1)
	a.divider(leaf,63,523,490,Color("b16f53"))
	a.fit(leaf,Rect2(35,541,552,86),s.calendar,39,Ink.INK,true,1)
	var paper:=a.sheet(table,Rect2(829,49,728,769),1.,Color("f8e8bf"))
	a.tape(paper,Vector2(318,1),214,4.)
	a.paragraph(paper,Rect2(62,54,597,110),s.body,35,Ink.PEN,true)
	a.divider(paper,63,175,595,Ink.PEN)
	var count:int=s.list.size()-1
	var step:=minf(110.,438./count)
	for i:int in count:
		a.option(paper,Rect2(54,187+i*step,617,step-4.),s.list[i],"list",Ink.BLUE,37,"%02d"%(i+1))
	a.option(paper,Rect2(134,634,455,103),s.list.back(),"tag",Ink.JADE,37,"back")
	Ink.slide(leaf,Vector2(0,22),.19)

func _flyer(root:Control,s:Dictionary)->void:
	var group:=p.layer(root,Rect2((root.size-Vector2(1034,831))*.5,Vector2(1034,831)),-1.4)
	var colour:Color={"qr":Color("c7dbb2"),"pink":Color("fcc4b8"),"ads":Color("f5e1ad")}[s.trash]
	var paper:=a.sheet(group,Rect2(44,16,943,629),-2.,colour)
	a.punch(paper,Vector2(16,33),565)
	a.fit(paper,Rect2(83,49,783,103),s.title,58,Ink.RED,true,1)
	a.divider(paper,85,163,763,Ink.RED)
	a.divider(paper,85,171,763,Ink.RED)
	if s.trash=="qr":
		var code:=p.layer(paper,Rect2(359,207,225,225))
		code.draw.connect(func()->void:
			var rng:=RandomNumberGenerator.new()
			rng.seed=404
			code.draw_rect(Rect2(-12,-12,249,249),Color("fbf1cc"))
			for i:int in 25:
				for j:int in 25:
					if rng.randi()%2:code.draw_rect(Rect2(i*9,j*9,9,9),Ink.OIL)
			for xy:Vector2 in [Vector2.ZERO,Vector2(162,0),Vector2(0,162)]:
				code.draw_rect(Rect2(xy,Vector2(63,63)),Ink.OIL)
				code.draw_rect(Rect2(xy+Vector2(9,9),Vector2(45,45)),colour)
				code.draw_rect(Rect2(xy+Vector2(18,18),Vector2(27,27)),Ink.OIL))
	else:
		a.fit(paper,Rect2(124,205,703,86),"代领人" if s.trash=="ads" else "应聘人",41,Ink.INK,true)
		a.divider(paper,114,334,710)
		a.fit(paper,Rect2(123,344,647,82),"签 名  ____________________",37,Ink.PEN)
		a.stamp(paper,Rect2(596,267,206,86),"本人",9.)
	a.divider(paper,84,481,764,Color("8957479f"),true)
	a.fit(paper,Rect2(87,491,778,101),s.body,36,Ink.PEN,true,1)
	for i:int in 2:
		a.option(group,Rect2(33+494*i,696,470,108),s.list[i],"tag",Ink.JADE,39)
	if s.mode!="breach":Ink.slide(group,Vector2(0,34))

func _inspect(root:Control,s:Dictionary)->void:
	var card:=a.sheet(root,Rect2(root.size.x-859,(root.size.y-832.)*.5,764,832),.92)
	var tone:=Ink.BLUE
	a.tape(card,Vector2(294,5),242,5.)
	a.punch(card,Vector2(20,52),725)
	var small:String=s.label if s.label else "幸福小区    /    四栋 404"
	a.fit(card,Rect2(74,44,597,56),small,28,tone,true)
	a.fit(card,Rect2(71,105,626,100),s.title,48,Ink.RED,true)
	a.divider(card,74,216,613,Ink.RED)
	a.paragraph(card,Rect2(76,242,619,168),s.body,35,Ink.INK)
	var step:=minf(116.,379./s.list.size())
	for i:int in s.list.size():
		a.option(card,Rect2(73,421+i*step,621,step-8.),s.list[i],"index",tone,35)
	Ink.slide(card,Vector2(24,2),.16)
