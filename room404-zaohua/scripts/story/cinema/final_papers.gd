extends "res://scripts/story/cinema/final_stage.gd"
## Four branches share the lease counter. Film 1 returns to the yellow side
## of the paper. Films 4–6 follow the same sheet down to its carbon copy.
const TOP := .805
var slip: Node3D
var carbon: Node3D
var pen: Node3D
var crossed: Node3D
var desk_lamp: OmniLight3D

func counter(day: bool) -> void:
	light("637889" if day else "49657a", .51 if day else .38, "d79975" if day else "719fbd")
	spot(Vector3(-1.49,2.449,.734),Vector3(-.08,.915,.0),"ffcf90" if day else "f7c782",3.41,5.,36.)
	lamp(Vector3(1.29,1.812,.819),"90d4fa" if day else "72b4d6",1.49,3.2)
	lamp(Vector3(.78,2.11,-1.16),"ffb963" if day else "6ca8d1",1.96,3.45)
	var oak := model("押金柜台")
	for i in 7:
		oak.b(0,.754,(i-3)*.186,2.64,.102,.185,["875338","88573d","905e41"][i%3],M.WOOD)
	oak.b(0,.739,.649,2.7,.139,.03,"583523",M.WOOD)
	oak.b(0,.774,.666,2.68,.012,.015,BRASS,M.BRASS)
	oak.b(0,.386,.54,2.5,.74,.067,"4b3327",M.WOOD)
	oak.b(.011,.807,.04,1.41,.004,.824,"3b3430",M.PLAID)
	oak.b(.011,.810,.04,1.399,.004,.814,"4d5144",M.PLAID)
	for i in 2:
		var width := 1.37-.015*i
		for side: float in SIDES:
			oak.b(.011,.813,.04+side*(.39-.009*i),width,.001,.001,"b08853")
			oak.b(.011+side*width*.5,.813,.04,.001,.001,.78-.018*i,"b08853")
	for i in 28:
		var p := -.56+.041*i
		oak.b(p,.8055,.533,.002,.001,.007 if i%5 else .015,"432b22")
	oak.flush()
	var hall := model("四栋值班室")
	hall.b(0,.614,-1.853,7.9,1.228,.18,"335454",M.PAINT)
	hall.b(0,1.241,-1.722,7.9,.071,.071,"55392c",M.WOOD)
	hall.b(0,2.41,-1.86,7.9,2.306,.177,"947453" if day else "5f706c",M.PAINT)
	hall.b(0,.0,0,7.9,.063,4.36,"62605b",M.FLOOR_TILE)
	frame_window(hall,Vector3(1.101,1.975,-1.676),1.17,1.29,"533d2c",true)
	hall.b(1.101,1.975,-1.704,1.19,1.31,.023,"ffd48d" if day else "689fbe",M.NEON)
	for i in 11:
		hall.b(1.101,2.536-.112*i,-1.618,1.12,.031,.056,"775d41",M.WOOD,0,0,26.)
	hall.b(1.092,1.996,-1.672,.048,1.26,.081,"574635",M.WOOD)
	hall.b(-.976,1.868,-1.616,1.68,1.24,.227,"473426",M.WOOD)
	for i in 4:
		for k in 6:
			var x := -1.65+.267*k
			var y := 1.421+.292*i
			hall.b(x,y,-1.491,.259,.276,.066,"634432" if (i+k)%3 else "74533d",M.WOOD)
			hall.b(x,y+.026,-1.449,.124,.044,.016,"b59262",M.BRASS)
			hall.b(x,y+.027,-1.439,.101,.03,.007,"ceba95")
			hall.b(x,y-.041,-1.411,.072,.016,.07,"ac7b48",M.BRASS)
	for i in 5:
		hall.b(-.21,1.16-i*.043,-1.602,.348,.039,.214,"a88661",M.PLAID,0,-4.*i)
	hall.b(.043,1.921,-1.664,.286,.581,.063,"5b3125",M.WOOD)
	hall.b(.043,1.921,-1.624,.233,.521,.017,"9c3620",M.PAINT)
	hall.label("四\n栋",.043,1.919,-1.606,.149,"ffc172")
	hall.flush(false)
	var green := model("老式台灯",Vector3(-.844,TOP,-.076),27.)
	green.disk(0,.022,0,.162,.044,"3d352c",M.STEEL)
	green.disk(0,.049,0,.111,.018,BRASS,M.BRASS)
	green.disk(0,.157,0,.019,.229,BRASS,M.BRASS)
	green.disk(0,.094,0,.035,.067,"523a22",M.BRASS)
	green.b(0,.426,0,.438,.142,.174,"1d5a46",M.ENAMEL)
	green.b(0,.499,0,.407,.036,.147,"2d7a58",M.ENAMEL)
	green.b(0,.369,.0,.462,.027,.199,"a28442",M.BRASS)
	green.b(0,.35,.0,.426,.017,.18,"ffc872",M.BULB)
	for s: float in SIDES:
		green.post(Vector3(.249*s,.266,0),Vector3(0,.264,0),.017,BRASS,M.BRASS)
		green.post(Vector3(.242*s,.258,0),Vector3(.242*s,.431,0),.017,BRASS,M.BRASS)
		green.b(.237*s,.422,.0,.064,.051,.05,BRASS,M.BRASS)
	for i in 16:
		green.b(-.171,.341-i*.012,.061,.008,.011,.007,BRASS,M.BRASS)
	green.disk(-.171,.137,.061,.012,.03,"765c34",M.BRASS)
	green.pool(Vector3(0,.343,.066),Vector2(.97,.68),"ffa549",.24,true)
	green.pool(Vector3(0,.002,0),Vector2(.73,.56),"140e0c",.84)
	green.flush()
	desk_lamp = lamp(Vector3(-.731,1.091,.057),"ffbe68",.77,1.31)
	mist(Vector3(.89,1.529,-.733),Vector2(2.59,2.27),"ffd08d" if day else "7ab3dc",.148,-.65)
	dust(Vector3(.1,1.184,-.461),Vector3(2.3,1.23,1.24))
	var stamp := model("印泥",Vector3(.471,.814,.228),-15.)
	stamp.b(0,.012,0,.144,.024,.105,"321f23",M.STEEL)
	stamp.b(0,.026,0,.138,.011,.097,BRASS,M.BRASS)
	stamp.b(0,.029,0,.13,.008,.09,"981816",M.PLAID)
	for i in 4:
		stamp.disk(-.062,.017+i*.009,-.146,.039,.011,"60241d",M.WOOD)
	stamp.disk(-.062,.059,-.146,.026,.024,BRASS,M.BRASS)
	stamp.disk(-.062,.097,-.146,.021,.062,"7c2924",M.WOOD)
	stamp.disk(-.062,.14,-.146,.036,.032,"9f311f",M.WOOD)
	stamp.disk(-.062,.156,-.146,.031,.006,"6c2018",M.WOOD)
	stamp.pool(Vector3(-.062,.003,-.146),Vector2(.22,.19),"19130e",.68)
	stamp.flush()
	var book := model("手账",Vector3(.813,TOP,-.237),19.)
	for i in 4:
		var y := .039*i
		book.b(0,.018+y,0,.414,.037,.334,"d3c4a1")
		book.b(0,.036+y,0,.421,.005,.343,["34554e","483030"][i%2],M.PLAID)
		book.b(-.203,.018+y,0,.031,.039,.349,"46352d",M.PLAID)
	write(book,"幸福小区　／　底档",Vector3(.009,.158,.0),.028,"c8a366")
	book.flush()

func receipt(number: int) -> void:
	var base := model("底联",Vector3(.0,.815,.05))
	base.b(0,.002,0,.423,.004,.271,PAPER)
	for i in 6:
		base.b(0,.004,.095-i*.034,.387,.0008,.0009,"92785e")
	write(base,"四栋　　留 守 人 登 记",Vector3(.0,.005,-.095),.028,INK)
	write(base,"本人自愿",Vector3(-.095,.005,.048),.025,RED)
	if number == 6:
		write(base,"04 号",Vector3(.074,.005,.048),.033,BLUE,-.04)
	base.flush()
	var copy := model("蓝色复写纸",Vector3(.0,.821,.054))
	carbon = copy.root
	copy.b(0,0,0,.449,.0018,.212,"184c88",M.PLAID)
	copy.b(0,.001,-.097,.434,.0007,.001,"709bca")
	for i in 30:
		copy.b(-.212+.0145*i,.001,.096,.007,.0009,.002,"4b7eaf")
	copy.flush()
	var leaf := model("收款联",Vector3(.0,.825,-.073))
	slip = leaf.root
	leaf.b(0,0,.10,.407,.002,.197,"ecdcb9")
	for i in 4:
		leaf.b(0,.001,.053+i*.035,.368,.0007,.001,"9e6850")
	for s in SIDES:
		leaf.b(.184*s,.001,.105,.001,.0007,.106,"9e6850")
	leaf.b(.0,.001,.105,.001,.0007,.106,"9e6850")
	write(leaf,"四栋　押金收款联",Vector3(0,.002,.031),.026,"632519")
	write(leaf,"押金",Vector3(-.118,.002,.071),.021,INK)
	write(leaf,"玖佰元整",Vector3(.081,.002,.071),.024,"823328")
	write(leaf,"收款人",Vector3(-.118,.002,.14),.022,INK)
	write(leaf,"04 号" if number == 6 else "＿＿＿＿",Vector3(.076,.002,.139),.029,BLUE,-.043)
	write(leaf,"第 04 号　　　　盖章有效",Vector3(-.04,.002,.174),.012,"866e52")
	leaf.flush()
	red_pen()

func red_pen(custodian := true) -> void:
	var tool := model("水笔")
	pen = tool.root
	tool.b(0,.004,0,.002,.008,.002,"631d22")
	tool.b(0,.013,0,.006,.014,.006,BRASS,M.BRASS)
	tool.b(0,.073,0,.011,.109,.011,"7b1920",M.ENAMEL)
	tool.b(0,.091,0,.012,.008,.012,BRASS,M.BRASS)
	tool.b(0,.143,0,.014,.037,.014,"392525",M.ENAMEL)
	tool.b(0,.153,0,.015,.003,.015,BRASS,M.BRASS)
	# Fingers close around the barrel and lead back out of the insert.
	tool.b(.033,.061,.012,.059,.028,.029,"d69469",M.SKIN,-19.)
	tool.b(.004,.069,.012,.023,.019,.024,"efb38f",M.SKIN,21.)
	tool.b(-.008,.071,.015,.006,.012,.015,"f3c4a3",M.SKIN,17.)
	tool.b(.043,.041,.008,.087,.022,.019,"c58867",M.SKIN,-6.)
	tool.b(.066,.064,-.008,.118,.049,.055,"d09775",M.SKIN,12.)
	tool.b(.144,.088,-.008,.094,.076,.098,"66353a" if custodian else "173239",M.PLAID,16.)
	tool.b(.286,.157,-.018,.239,.101,.112,"8c3343" if custodian else "21454a",M.PLAID,26.)
	tool.flush()
	var mark := model("划线")
	crossed = mark.root
	mark.b(.079,0,0,.158,.0007,.003,"b83120")
	mark.b(.065,.00015,.0007,.124,.0004,.003,"9f2422")
	mark.flush(false)

func strike(start: float, from: Vector3, span: float) -> void:
	var q := beat(start,start+.46)
	crossed.position = from
	crossed.rotation.y = .042
	crossed.scale.x = maxf(.001,q)*span/.158
	var lift := 1.-beat(start-.49,start)+beat(start+.46,start+.92)
	pen.position = from+Vector3(span*q+.027*lift,.16*lift,-.042*span*q-.119*lift)
	pen.rotation = Vector3(.186,.19,-.423+.133*q)
	pen.visible = time > start-.52 and time < start+1.01
	crossed.visible = time >= start
