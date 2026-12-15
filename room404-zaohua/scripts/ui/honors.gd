extends RefCounted
## Four columns in a property ledger. Only found records contain full conditions and names.
const Ink:=preload("res://scripts/ui/ink.gd")
const Print:=preload("res://room404/ui/print_shop.gd")
const Cases:=preload("res://autoload/EndingDatabase.gd")
const CATEGORIES:=["EXPLORE","VISIT","RESIDENT","HARDCORE","FINALES","INCIDENTS"]
const LABELS:=["家务探索","隔门问话","室友人情","查房挑战","退租去向","监控档案"]
const RUBY:=Color("9c281e")
var a:Ink
var p:Print
func _init(printer:Print)->void:
	p=printer
	a=Ink.new(p)

func compose(root:Control,s:Dictionary,tab:int,pick:int)->void:
	var stage:=p.layer(root,Rect2((root.size-Vector2(1824,968))*.5,Vector2(1824,968)))
	var r:=Rect2(0,0,1824,958)
	p.shadow(stage,r,Vector2(11,21))
	a.texture(stage,r,3,Color("6e4123"))
	a.texture(stage,r.grow(-19),1,Color("344c3f"))
	a.label(stage,Rect2(67,33,1031,111),"幸福小区租客红黑榜",65,Ink.CREAM,true)
	var tally:="荣誉  %02d / 20     去向  %d / 6"%[s.ach_ids.size(),s.final_ids.size()]
	if tab==5:tally="监控已归档   %02d / 06"%s.get("case_ids",[]).size()
	a.fit(stage,Rect2(1034,46,424,93),tally,34,Ink.BRASS,false,2)
	a.button(stage,Rect2(1501,41,261,101),"back","返回","metal",Ink.JADE,38,"back")
	for j:int in LABELS.size():
		var b:=a.button(stage,Rect2(64+284*j,172,274,99),"honor_tab_"+str(j),LABELS[j],"index",RUBY if j>=4 else Ink.BLUE,37)
		b.marked=tab==j
	var list:=a.sheet(stage,Rect2(73,295,808,601),-.5,Color("e9d6ae"))
	var rows:Array=s.finales if tab==4 else s.achievements.filter(func(item:Dictionary)->bool:return item.category==CATEGORIES[tab])
	if tab==5:
		for id:String in Cases.ENDINGS:
			var entry:Dictionary=Cases.ENDINGS[id].duplicate()
			entry.id=id
			rows.append(entry)
	var selected:=clampi(pick,0,rows.size()-1)
	var active:Dictionary=rows[selected]
	var unlocked:Array=s.final_ids if tab==4 else s.ach_ids
	if tab==5:unlocked=s.get("case_ids",[])
	var earned:bool=active.id in unlocked
	var spacing:float=573./rows.size()
	for i:int in rows.size():
		var record:Dictionary=rows[i]
		var known:bool=record.id in unlocked
		var text:=_name(record,known,tab)
		var b:=a.button(list,Rect2(24,13+spacing*i,759,spacing-.5),"honor_row_"+str(i),text,"list",Ink.JADE if known else Color("785c43"),34,("%02d"%(i+1)) if tab==5 else record.id.right(2))
		b.marked=known
		if selected==i:
			p.flat(list,Rect2(13,24+i*spacing,9,spacing-22),RUBY)
			p.flat(list,Rect2(28,22+i*spacing,750,spacing-21),Color("bb46220d"))
	var pennant:=p.layer(stage,Rect2(966,300,759,606))
	_fabric(pennant,earned)
	a.fit(pennant,Rect2(72,61,622,117),_name(active,earned,tab),54,Ink.CREAM,true,1)
	var description:String
	if tab==5:
		description="成就　"+active.achievement_name+"\n"+active.breach_rule if earned else "尚无监控记录"
	elif tab==4:
		description=(active.category+"   ·   "+active.mark) if earned else "尚无退租记录"
	else:description=active.desc if earned else active.hint
	description=description.replace("[","").replace("]","").strip_edges()
	var text:=a.label(pennant,Rect2(85,182,587,204),description,35,Ink.CREAM,false,1,true)
	text.add_theme_constant_override("line_spacing",-4)
	var title:="已登记" if earned else ("待归档" if tab==4 else "待盖章")
	a.stamp(pennant,Rect2(271,412,225,76),title,-4.,Color("f0c16c") if earned else Color("a8ae94"))
	Ink.slide(pennant,Vector2(0.,-22.),.2)

func _name(info:Dictionary,known:bool,tab:int)->String:
	if known:return info.title
	if tab==5:return "尚未归档"
	if tab==4:return "去向不明"
	return info.get("veiled_title",info.title)

func _fabric(n:Control,collected:bool)->void:
	n.draw.connect(func()->void:
		var cloth:=Color("931d16") if collected else Color("243a34")
		var thread:=Color("ddb050") if collected else Color("959576")
		var shape:=PackedVector2Array([Vector2(18,23),Vector2(741,23),Vector2(741,477),Vector2(380,572),Vector2(18,477)])
		n.draw_colored_polygon(shape,cloth)
		for x:int in range(22,741,6):
			var y:=562.-absf(x-380)*.265
			n.draw_line(Vector2(x,30),Vector2(x,y),Color("f7de8d08"),2.)
			n.draw_line(Vector2(x,y),Vector2(x,y+33+2.*sin(x)),thread.darkened(.17+.09*sin(x)),5.)
		n.draw_polyline(PackedVector2Array([Vector2(41,33),Vector2(41,457),Vector2(380,546),Vector2(717,457),Vector2(717,33)]),thread,4.)
		n.draw_line(Vector2(119,158),Vector2(644,158),thread,2.)
		n.draw_rect(Rect2(-6,5,772,30),Color("5a3422"))
		n.draw_rect(Rect2(-6,8,772,20),Color("b17b46"))
		n.draw_rect(Rect2(-6,10,772,6),Color("efce78"))
		for x:int in [1,758]:
			n.draw_circle(Vector2(x,19),21,thread)
			n.draw_circle(Vector2(x-4,14),8,Color("fff6ad")))
