extends "res://scripts/story/cinema/final_papers.gd"
## 交接 · 九张，红笔一划，五〇四终于有了门牌。
const Family := preload("res://room404/world/cast.gd")
const FLAT := Vector3(8.,0.,0.)
var wang: Actor
var chen: Actor
var notes: Array[Node3D] = []
var ledger: Node3D
var guan: Node3D
var fingers: Node3D
var sleeve: Node3D
var correction: Array[Label3D] = []
var door: Node3D

func build() -> void:
	counter(true)
	wang = Actor.new(self,Actor.WANG,Vector3(-.343,0,-.759),7.,.93)
	for i in 9:
		var bill := model("退款")
		notes.append(bill.root)
		bill.b(0,.0,.0,.163,.0008,.074,"e5ad94")
		bill.b(0,.00055,0,.155,.0006,.067,"bf5c53")
		bill.b(0,.00093,.0,.147,.0004,.062,"e7ac8b")
		for k in 9:
			bill.b(-.031+.004*k,.0014,0,.001,.0007,.053,"b57264")
		write(bill,"100",Vector3(.037,.0016,.004),.029,"953734")
		write(bill,"壹佰",Vector3(-.056,.0016,-.012),.012,"992822")
		bill.flush()
	var god := model("值守像",Vector3(.251,-.345,-.643),-22.)
	guan = god.root
	Family.general(god)
	var dais := model("木龛",Vector3(.259,.766,-.614))
	dais.b(0,.061,0,.636,.12,.453,"4b2423",M.WOOD)
	dais.b(0,.119,0,.653,.024,.473,BRASS,M.BRASS)
	dais.b(0,.153,0,.602,.057,.418,"761d23",M.WOOD)
	dais.label("值　守",0,.066,.232,.067,"dcac66")
	dais.flush()
	var book := model("退单簿")
	ledger = book.root
	book.b(0,0,0,.436,.032,.324,"426355",M.PLAID)
	book.b(0,.017,0,.419,.008,.315,"a49171")
	book.b(0,.023,0,.433,.003,.315,"ebd9b1")
	for i in 7:
		book.b(.012,.024,-.086+i*.036,.361,.001,.001,"a36643")
	book.b(-.046,.025,.022,.001,.001,.218,"ad7555")
	write(book,"幸福小区　／　退单簿",Vector3(.0,.026,-.118),.023,"632e1b")
	write(book,"公用水箱",Vector3(-.106,.026,-.067),.023,INK)
	for i in 4:
		write(book,["民用","商用","经手人","合计"][i],Vector3(-.118,.026,.008+.036*i),.016,"85644d")
		write(book,["2188","8031","04 号","玖佰元"][i],Vector3(.086,.026,.008+.036*i),.016,"5a6456")
	for i in 5:
		var line := write(book,["5","0","4","陈福","来"][i],Vector3([-.016,.0,.017,.072,.118][i],.027,-.065+.002*sin(i)),.029,BLUE,-.045)
		correction.append(line)
	for i in 8:
		book.b(-.205,.025,-.133+.037*i,.038,.013,.007,"774431",M.PLAID)
	book.flush()
	var push := model("接簿",Vector3(.28,1.,-.36))
	fingers = push.root
	push.b(0,.017,-.093,.143,.128,.144,"265a39",M.PLAID)
	push.b(0,.054,-.002,.155,.072,.038,"b78641",M.BRASS)
	for i in 4:
		push.b(-.054+i*.035,.014,.044,.033,.043,.107,"c86036",M.SKIN,0,0,14.)
	push.flush()
	var arm := model("衣袖")
	sleeve = arm.root
	arm.b(.0,.5,0,.108,1.09,.106,"235136",M.PLAID)
	arm.b(.0,.858,0,.111,.098,.114,"ca8646",M.BRASS)
	arm.flush()
	red_pen(false)
	_landing()

func _landing() -> void:
	var wall := model("五〇四",FLAT)
	for s: float in SIDES:
		wall.b(1.728*s,1.68,0,2.4,3.36,.16,"b99e75",M.PAINT)
		wall.b(.569*s,1.112,.12,.093,2.259,.16,"573932",M.WOOD)
		wall.b(1.772*s,.637,.107,2.36,1.274,.061,"536d5d",M.PAINT)
		wall.b(1.773*s,1.294,.141,2.344,.044,.039,"423b30",M.WOOD)
		wall.b(1.27*s,1.73,.167,.077,3.44,.073,"645c49",M.STEEL)
		for i in 5:
			wall.b(1.27*s,.334+.647*i,.167,.108,.049,.101,BRASS,M.BRASS)
	wall.b(0,2.71,0,1.164,1.082,.17,"b99e75",M.PAINT)
	wall.b(0,2.213,.126,1.22,.088,.154,"5a392f",M.WOOD)
	wall.b(0,1.421,-1.97,4.,2.86,.12,"674330",M.PAINT)
	frame_window(wall,Vector3(0,1.57,-1.724),1.46,1.24,"654931")
	for i in 13:
		wall.b(.447+.029*i,1.67,-1.619+.025*cos(i*1.87),.031,1.61,.072,"99523b" if i%2 else "682c29",M.PLAID)
	wall.b(.946,1.675,.136,.521,.348,.061,"174951",M.ENAMEL)
	wall.b(.946,1.675,.171,.49,.317,.015,"eec889",M.ENAMEL)
	wall.b(.946,1.675,.182,.474,.30,.012,"255860",M.ENAMEL)
	wall.label("504",.946,1.706,.196,.159,"ffdd98",true)
	wall.label("陈福来",.946,1.587,.195,.064,"fff2bf",true)
	wall.flush()
	var leaf := model("家门",FLAT+Vector3(-.52,0,.041))
	door = leaf.root
	leaf.b(.52,1.092,0,1.036,2.19,.082,"553d2e",M.WOOD)
	for i in 6:
		leaf.b(.108+i*.162,1.117,.051,.129,2.087,.054,"714635",M.WOOD)
	for y: float in [.26,1.15,1.984]:
		leaf.b(.52,y,.073,1.029,.082,.061,"544332",M.WOOD)
	leaf.b(.843,1.183,.114,.109,.26,.048,BRASS,M.BRASS)
	leaf.b(.879,1.174,.15,.153,.051,.084,BRASS,M.BRASS)
	leaf.flush()
	chen = Actor.new(self,Actor.CHEN,FLAT+Vector3(.049,0,-.63),16.,.932)
	mist(FLAT+Vector3(-.081,1.384,-.48),Vector2(1.9,2.28),"ffba72",.28,-.34)
	lamp(FLAT+Vector3(.44,2.22,-1.17),"ffb567",2.11,3.81)
	lamp(FLAT+Vector3(-1.13,1.5,.75),"a5dbed",1.46,3.1)
	spot(FLAT+Vector3(1.94,2.91,1.31),FLAT+Vector3(0,1.5,.0),"ffe6b6",4.62,5.2,37.)
	dust(FLAT+Vector3(.4,1.6,.32),Vector3(2.4,.85,1.34))

func direct() -> void:
	var count := clampf((time-.11)/.35,.0,9.)
	var draw := sin(PI*fposmod(count,1.))
	var pass_book := beat(3.77,4.62)
	wang.pose(time,.29-.24*pass_book,.193+.24*pass_book,.0,.218-.119*pass_book)
	wang.reach(false,Vector3(-.131+.04*draw,.968+.067*draw,.486+.069*draw),Vector3(.31,.51,-.33))
	wang.reach(true,Vector3(.096,.992,.461),Vector3(.024,-.33,.23))
	for i in 9:
		var q := smoothstep(i,i+.97,count)
		var fall := sin(q*PI)
		notes[i].position = Vector3(-.306+.031*q+.002*i,.977+.004*i,.0).lerp(Vector3(-.432+.019*i,.815+.0031*i,.043+.008*i),q)
		notes[i].position.z -= .241*(1.-q)
		notes[i].position.y += fall*.068
		notes[i].rotation = Vector3(.65*fall,.26-i*.066,.34*fall)
	ledger.position = Vector3(.169,.831,lerpf(-.151,.192,pass_book))
	ledger.rotation.y = -.128+.194*pass_book
	guan.rotation.x = .07*sin(pass_book*PI)
	var retract := beat(4.65,5.67)
	fingers.position = ledger.position+Vector3(.014+.091*retract,.062+.334*retract,-.217-.444*retract)
	var elbow := guan.transform * Vector3(.192,1.512,.071)
	var extension := fingers.position+Vector3(0,.0,-.062)-elbow
	sleeve.transform = Transform3D(Basis(Quaternion(Vector3.UP,extension.normalized()))*Basis.from_scale(Vector3(1,extension.length(),1)),elbow)
	sleeve.visible = time>3.37 and time<5.96
	fingers.visible = sleeve.visible
	strike(7.15,Vector3(.007,.859,.131),.109)
	if time >= 7.611 and time < 10.344:
		var write_on := beat(7.684,8.45)
		var written := clampf((time-8.45)/1.398,0.,1.)
		var up := beat(9.841,10.256)
		var end := Vector3(-.025+.165*written+.006*sin(51.*time),.028,-.071+.008*cos(44.*time))
		pen.position = Vector3(.116,.859,.124).lerp(ledger.transform*end,write_on)
		pen.position += Vector3(.124*up,.052*sin(write_on*PI)+.108*up,-.124*up)
		pen.rotation = Vector3(.189,.177,-.374+.048*sin(43.*time))
		pen.visible = true
	for i in correction.size():
		correction[i].visible = time > 8.603+.286*i
	var open := beat(10.66,11.93)
	door.rotation.y = 1.372*open
	# The sash opens inwards. Step back around its free edge before
	# approaching the threshold, then lean out under the new plaque.
	var retreat := beat(10.57,11.211)
	var enter := beat(11.673,12.712)
	chen.root.position = FLAT+Vector3(.049+.165*(retreat-enter),.0,-.659-.629*retreat+1.119*enter)
	chen.pose(time,.09-.17*beat(11.28,12.62),.11-.26*open,.0,.089)
	chen.reach(false,Vector3(-.387,1.185,.198),Vector3(.33,-1.1,0))
	if time < 1.59:
		var q := glide(0,1.59)
		shoot(Vector3(-.022,1.394,1.173-.17*q),Vector3(-.237,1.337,-.47),32.-q)
	elif time < 3.45:
		var q := glide(1.59,3.45)
		shoot(Vector3(-.584+.182*q,1.259,.546),Vector3(-.351,.865,.009),37.-3.*q)
	elif time < 5.96:
		var q := glide(3.45,5.96)
		shoot(Vector3(.773-.593*q,1.247+.467*q,1.126-.367*q),Vector3(.151,1.307-.471*q,-.362+.519*q),36.-4.*q)
	elif time < 10.42:
		var q := glide(5.96,10.42)
		shoot(Vector3(.009+.178*q,1.368-.083*q,.391-.129*q),Vector3(.158,.855,.131),31.-3.*q,-.044+.075*q)
	else:
		var q := glide(10.42,15.)
		shoot(FLAT+Vector3(.957-.621*q,1.411+.157*q,1.68+.183*q),FLAT+Vector3(.815-.331*open,1.612-.114*open,.0),30.+4.*q)
