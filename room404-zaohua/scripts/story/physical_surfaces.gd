extends RefCounted
## Reuse the physical 1920 x 1080 interface in the current lease. None of these
## nodes owns a lease or another input loop. The stage resolves one intent per release.
const Print:=preload("res://room404/ui/print_shop.gd")
const InkLabel:=preload("res://scripts/ui/action_label.gd")
const Tenancy:=preload("res://scripts/ui/tenancy.gd")
const Camera:=preload("res://scripts/story/story_camera.gd")
const Field:=preload("res://scripts/story/room_display.gd")
const Papers:=preload("res://scripts/story/paper_trail.gd")
const Findings:=preload("res://scripts/story/room_findings.gd")
const Faces:=preload("res://scripts/story/appliance_faces.gd")
const DEVICES:=["tv","radio","grid","phone","message","call","operator"]
const FILES:=["book","history","journal","awards","read","draft","papers","dossier","new_run","record","failures"]
var p:=Print.new(Callable())
var lease:=Tenancy.new(p)
var appliance:=Faces.new(p)
var papers:=Papers.new(p)
var drawer:=Findings.new(p)
var root:Control
var field:Field
var page:=""
var _key:Array=[]
var _inputs:Dictionary={}
var _sliders:Dictionary={}
var _held:=""

func _which(ui)->String:
	if ui.size.x<ui.size.y or ui.size.y<=0.:return ""
	if ui.controls_open:return "controls"
	if ui.options_open:return "settings"
	var s:Dictionary=ui.s
	if s.paused:return "pause"
	if s.mode=="menu":return s.page if s.page else "lobby"
	if s.mode=="room":return s.page if s.page else "field"
	if s.mode=="breach" and s.page=="mat":return "mat"
	return ""

func _rebuild(ui,next:String)->void:
	var animate:bool=page!=next
	var turning:bool=(page=="table" and next=="diary") or (page=="diary" and next=="table")
	if root:
		root.hide()
		root.queue_free()
		root=null
	field=null
	page=next
	_inputs.clear()
	_sliders.clear()
	_held=""
	if not page:return
	var g=ui.game
	var s:Dictionary=ui.s
	var v:=Rect2(Vector2.ZERO,ui.size)
	var safe:=v
	if s.mobile:
		var m:Vector4=DeviceAdapter.safe_margins()
		var inner:=v.grow_individual(-m.x,-m.y,-m.z,-m.w)
		if inner.size.x>v.size.x*.65 and inner.size.y>v.size.y*.65:safe=inner
	var k:=minf(safe.size.x/1920.,safe.size.y/1080.)
	root=p.layer(ui,Rect2(safe.position,safe.size/k))
	root.name="Surface_"+page
	root.pivot_offset=Vector2.ZERO
	root.scale=Vector2.ONE*k
	root.show_behind_parent=true
	if not page in ["field","lobby"]:
		var backdrop:=Rect2(-safe.position/k,ui.size/k)
		if page=="mirror" or page in Camera.DETAILS:
			p.wash(root,backdrop,[Color("06070705"),Color("06070735"),Color("0e0b09e1")],[.0,.44,.87])
		else:p.flat(root,backdrop,Color("0c0705b6"))
	match page:
		"lobby":lease.cover(root,{"story":true,"checkpoint":g.checkpoint,"mobile":s.mobile},animate)
		"pause":lease.pause(root,true,s.replay)
		"controls":lease.controls(root,s.mobile,true)
		"settings":
			var settings:Dictionary=s.options.duplicate()
			settings.mobile=s.mobile
			lease.settings(root,settings,Callable(),true)
		"field":
			field=Field.new()
			p.place(field,root,Rect2(Vector2.ZERO,root.size))
			field.setup(p,s.mobile)
			for action:String in field.buttons:
				_inputs["fire" if action=="fire_down" else action]=[field.buttons[action]]
		_:
			if page in FILES:papers.show_file(root,g,animate)
			elif page in DEVICES:appliance.mount(root,g,animate)
			else:drawer.present(root,g,animate,turning)
	if not field:_scan(root)

func _scan(parent:Node)->void:
	for child:Node in parent.get_children():
		if child is InkLabel or child is HSlider:
			child.mouse_filter=Control.MOUSE_FILTER_IGNORE
			child.focus_mode=Control.FOCUS_NONE
			if child is HSlider:
				_sliders[str(child.name)]=child
				_inputs["bar_"+str(child.name)]=[child]
			else:
				var id:String=child.get_meta("story_id",str(child.name))
				if id:
					if id not in _inputs:_inputs[id]=[]
					_inputs[id].append(child)
		elif child is SubViewport:continue
		_scan(child)

func update(ui,dt:float)->void:
	var next:=_which(ui)
	var signature:Array=[next,ui.size,ui.s.mobile]
	if next and next!="field":
		if next=="phone" and ui.s.label=="拨号盘":signature.append(["rotary",ui.s.dial.is_empty()])
		else:signature.append(ui.game.revision)
		if next=="settings":signature.append(ui.s.low)
	if signature!=_key:
		_key=signature
		_rebuild(ui,next)
	if not root:return
	if field:
		field.update_frame(ui.s,dt)
		if _held!=ui.pressed:
			field.highlight("fire_down" if _held=="fire" else _held,false)
			_held=ui.pressed
			if _held:field.highlight("fire_down" if _held=="fire" else _held,true)
	elif page in DEVICES:appliance.tick(ui.game,dt)
	elif page=="settings":
		for key:String in _sliders:
			_sliders[key].value=ui.s.options[key]*100.

func register(ui)->void:
	if not root:return
	var to_ui:Transform2D=ui.get_global_transform_with_canvas().affine_inverse()
	for id:String in _inputs:
		var union:=Rect2()
		for node:Control in _inputs[id]:
			if not node.is_visible_in_tree():continue
			if node is InkLabel:
				node.indicated=ui.focused(id)
				if node.pressed_in!=(ui.pressed==id):node.pressed_in=ui.pressed==id
				if node.disabled:continue
			var rect:=to_ui*node.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,node.size)
			union=union.merge(rect) if union.has_area() else rect
		if union.has_area():
			ui.region(id,Rect2(union.position/ui.u,union.size/ui.u),not field and not id.begins_with("bar_"))

func contains(id:String,point:Vector2)->bool:
	if not root or id not in _inputs:return true
	for node:Control in _inputs[id]:
		if not node.is_visible_in_tree() or node is InkLabel and node.disabled:continue
		if Rect2(Vector2.ZERO,node.size).has_point(node.get_global_transform_with_canvas().affine_inverse()*point):return true
	return false
