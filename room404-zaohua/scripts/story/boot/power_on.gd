extends CanvasLayer
## The stage has already built the menu. A rendered frame, not a timer, arms
## dismissal. This layer owns no menu commands, save data or playback state.
signal finished
signal lamp_lit
const DURATION:=1.62
const DISSOLVE:=.43
const DESIGN:=Vector2(1920,1080)
const TYPE:=preload("res://room404/assets/song.ttf")
@onready var game_title:String=ProjectSettings.get_setting("application/config/name")
@onready var enamel:TextureRect=$Enamel
@onready var lamp:ShaderMaterial=enamel.material
@onready var motes:Node2D=$Enamel/Motes
var armed:=false
var elapsed:=0.
var skipping:=false

func _ready()->void:
	motes.draw.connect(_dust)
	enamel.resized.connect(_fit)
	_fit()
	await RenderingServer.frame_post_draw
	armed=true

func _fit()->void:
	var ratio:=enamel.size/DESIGN
	var k:=minf(ratio.x,ratio.y)
	if k<=0.:return
	motes.position=enamel.size*.5
	motes.scale=Vector2.ONE*k
	lamp.set_shader_parameter("span",enamel.size/k)

func _input(event:InputEvent)->void:
	get_viewport().set_input_as_handled()
	if not armed or event.is_echo():return
	if event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE,KEY_E]:
		skipping=true
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		skipping=true
	elif event is InputEventScreenTouch and event.pressed:
		skipping=true

func _process(dt:float)->void:
	if not armed:return
	var before:=elapsed
	elapsed+=dt
	if not skipping and before<.16 and elapsed>=.16:lamp_lit.emit()
	lamp.set_shader_parameter("seconds",elapsed)
	motes.queue_redraw()
	var opacity:=1.-smoothstep(DURATION-DISSOLVE,DURATION,elapsed)
	if skipping:opacity=minf(opacity,enamel.modulate.a-dt*12.)
	enamel.modulate.a=maxf(opacity,0.)
	if opacity<=0.:
		hide()
		set_process_input(false)
		finished.emit()
		queue_free()

func _dust()->void:
	# The name catches the light just after the lamp, between the plate and peephole.
	var ink:=smoothstep(.24,.68,elapsed)
	var y:=273.+7.*(1.-ink)
	for side:int in [-1,1]:
		motes.draw_line(Vector2(145.*side,y-16.),Vector2(221.*side,y-16.),Color("ba995e92",ink*.58),1.4,true)
	for index:int in game_title.length():
		var x:=(index-(game_title.length()-1)*.5)*62.
		motes.draw_string(TYPE,Vector2(x-29.,y),game_title[index],HORIZONTAL_ALIGNMENT_CENTER,58.,44,Color("ead6ab",ink))
	for i:int in 56:
		var phase:=i*71.17
		var depth:=fposmod(i*.371,1.)
		var center:=Vector2(sin(phase)*355.,cos(2.81*phase)*293.-60.)
		center+=Vector2(13.*sin(2.*elapsed+phase),elapsed*(17.+22.*depth))
		var strength:float=smoothstep(.18,.51,elapsed)*(.26+.22*sin(phase+elapsed*2.))
		strength*=1.-smoothstep(130.,467.,center.distance_to(Vector2(0,-222)))
		motes.draw_circle(center,.76+depth*1.71,Color(.98,.86,.62,strength),true,-1.,true)
