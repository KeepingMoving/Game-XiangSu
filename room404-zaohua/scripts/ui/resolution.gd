extends RefCounted
const Print:=preload("res://room404/ui/print_shop.gd")
const Ink:=preload("res://scripts/ui/ink.gd")
const INFO:=[
	[],
	["幸福小区四栋","荣誉楼长聘书","自即日起，聘任四〇四室租客为本栋永久荣誉楼长，终身免租。","押金及看房补贴      + ¥1,300\n连续包月会员             − ¥15","实收  ¥1,285"],
	["房屋租赁收据","拿钱跑路","新家很好。唯一的问题是，洗脸时总能闻到红烧牛肉面的味道。","押金及看房补贴      + ¥1,300\n新住址月租                  ¥2,500","实收  ¥1,300"],
	["幸福街道办事处","锦旗换押金","联合检查已完成。楼顶违建限期整改，房东退还全部押金，另行赔付违约金。","押金到账                       ¥300\n锦旗一面            热心租客","违建克星"],
	["四栋产权变更登记","反客为主","原业主移交四〇四室，欠付的工资与历年押金，从即日起逐笔清算。","钥匙                   一大串\n保洁员                王秀兰","新任收租真君"],
	[],
	["幸福小区常住人口","第六位老房客","租约永久续期。枕下多了半包烟，床底多了一只手。","登记住址         404 室床底\n下次交房              06:55","永久续租"]]
var a:Ink
var p:Print
var fade:ColorRect
var stamp:Control
var line:Label
var caption:Label
var note:Control
var button:Control
var _msg:=""
var _no:=0

func _init(printer:Print)->void:
	p=printer
	a=Ink.new(p)

func cinema(root:Control,s:Dictionary)->void:
	var w:=root.size.x
	var h:=root.size.y
	_no=s.end_no
	p.wash(root,Rect2(0,0,w,h),[Color("0e0b098c"),Color("110e0500"),Color("100d0400"),Color("0a0705c9")],[.0,.22,.72,1.],true)
	if _no==6:
		fade=p.flat(root,Rect2(0,0,w,h),Color("030303"))
		stamp=a.stamp(root,Rect2(w*.5-411,h*.5-136,822,272),"永久续租",-9.,Color("cb3221"))
		stamp.hide()
	note=p.layer(root,Rect2(w*.5-602,h-218,1204,156))
	p.flat(note,Rect2(2,4,1200,150),Color("111a17dc"))
	p.flat(note,Rect2(0,3,5,152),Ink.BRASS)
	line=a.label(note,Rect2(34,6,1000,53),"",32,Ink.BRASS,true)
	caption=a.label(note,Rect2(35,53,1130,102),"",37,Ink.CREAM)
	button=a.button(root,Rect2(w-309,31,264,95),"back","收好单据","metal",Ink.OIL,33)
	refresh(s)

func refresh(s:Dictionary)->void:
	var t:float=s.elapsed
	button.visible=t>1.4 and s.get("stamp_time",0.)<=.0
	if _no==6:
		fade.color.a=1.-smoothstep(2.65,4.39,t)
		stamp.visible=t>.81 and t<3.41
		stamp.scale=Vector2.ONE*(1.+1.12*(1.-smoothstep(.78,1.13,t)))
		stamp.modulate.a=smoothstep(.79,.98,t)*(1.-smoothstep(2.32,3.4,t))
	var speaker:String=s.speaker
	var text:String=s.caption
	match _no:
		1:
			if t>4.1:
				speaker="卡顿姐"
				text="你连下个月的都给我续了？那我可不客气了。"
		2:
			if t>3.:text=""
		3:
			if t>4.4:speaker="王大妈";text="那楼上是个水箱……水箱为什么有户口本，得问水箱。"
			if t>8.:speaker="街道办";text="三百元押金已退，违约金另计。锦旗您收好。"
		4:
			if t>4.8:speaker="王大妈";text="拖地我会。能不能先告诉我，哪块地砖漏电？"
		6:text=""
	note.visible=not text.is_empty()
	if _msg!=speaker+text:
		line.text=speaker
		Ink.caption(caption,text,37)
		_msg=speaker+text
