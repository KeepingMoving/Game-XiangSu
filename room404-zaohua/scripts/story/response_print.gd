extends Control
## A read-only insert in the viewer. A paper comes from the folio. A
## passing observation never gets a stamp or a place in the tenant's book.
const Ink:=preload("res://scripts/ui/ink.gd")
const Type:=preload("res://scripts/ui/camera_type.gd")
const WIDTH:=516.
const COLUMN:=426.
const BODY_PX:=31
var _insert:Control
var _content:Array=[]

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func refresh(ui)->void:
	var s:Dictionary=ui.s
	if s.mode!="peek" or s.page!="response" or ui.surfaces.root or ui.size.x<ui.size.y or s.list.size()>1:
		hide()
		return
	var paper:Array=s.exchange
	var note:String=s.impression
	if note==s.body or (paper.size()==2 and note==paper[1]):note=""
	if paper.size()!=2 and not note:
		hide()
		return
	show()
	if _content and _content[0]==paper and _content[1]==note:return
	_content=[paper.duplicate(),note]
	if _insert:
		_insert.hide()
		_insert.queue_free()
	var ink:=Ink.new(ui.surfaces.p)
	_insert=ink.p.layer(self,Rect2(0,0,WIDTH,0))
	var height:=.0
	if paper.size()==2:
		var lines:PackedStringArray=ui.wrap_copy(paper[1],COLUMN-4.,BODY_PX,Ink.SONG)
		height=_paper(ink,paper[0],"\n".join(lines))
	if note:
		if height>0.:height+=34.
		height+=_observation(ink,note,height)
	size=Vector2(WIDTH,height)
	Ink.slide(_insert,Vector2(12.,19.),.21)

func arrange(area:Rect2,unit:float)->void:
	var factor:=minf(1.2,minf(area.size.x/size.x,area.size.y/size.y))
	scale=Vector2.ONE*(unit*factor)
	position=(area.get_center()-size*factor*.5)*unit

func _paper(ink:Ink,title:String,words:String)->float:
	var text_height:=Ink.SONG.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1.,BODY_PX).y
	var height:=maxf(258.,153.+text_height)
	var sheet:=ink.sheet(_insert,Rect2(0,0,WIDTH,height),-1.45,Color("efdfb9"),false)
	ink.punch(sheet,Vector2(3,21),height-37.,42)
	ink.p.flat(sheet,Rect2(35,8,2,height-16.),Color("9445306c"))
	ink.fit(sheet,Rect2(55,18,318,65),title,38,Ink.BLUE,true)
	ink.stamp(sheet,Rect2(383,24,106,53),"自 留",6.8,Color("9f392ad9"))
	for y:int in [88,94]:ink.divider(sheet,54,y,433,Color("315369b0"))
	ink.paragraph(sheet,Rect2(57,115,COLUMN,text_height+4.),words,BODY_PX,Ink.PEN,true)
	ink.divider(sheet,55,height-25.,432,Color("31536957"),true)
	return height

func _observation(ink:Ink,note:String,at:float)->float:
	var paper:Control=ink.p.layer(_insert,Rect2(17,at,WIDTH-34.,123.))
	ink.p.wash(paper,Rect2(1,0,149,2),[Color("bc975f"),Color("bc975f00")],[.0,1.])
	var copy:=ink.label(paper,Rect2(0,22,WIDTH-32.,101.),note,31,Color("deccaa"),true)
	copy.add_theme_font_override("font",Type.SERIF)
	Ink.caption(copy,note,31,Type.SERIF)
	copy.add_theme_constant_override("line_spacing",0)
	copy.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	return paper.size.y
