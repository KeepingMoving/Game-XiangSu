extends Node
## Manual visual inspection of the real UI and 3D cameras, never writes player progress.
const Hud:=preload("res://scripts/ui/hud.gd")
var hud:=Hud.new()
var output:String
var s:Dictionary
var phone:=false
func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty(): get_tree().quit(2);return
	output=args[0]
	phone=args.has("mobile")
	add_child(hud)
	s={"night":3,"panel":"peek","mobile":phone,"unread":false,"circuits":{"tv":true,"light":true,"altar":false},"monitor":false,"visit_time":8.4,"asked":false,"visitor":{}}
	for id:int in [4,2,6,3,1,5,7,8]:
		s.visitor={"name":["","小张","陈大爷","抄表员","王阿姨","小刘","夜巡","赵师傅","前任租客"][id],"fake":true,"id":id,"opening":"小伙子在家吗？就差你这一下，帮阿姨点一下嘛！","accept":"接过饺子","reject":"拉紧门链","questions":["阿姨，住几楼来着？","您是五栋的吧？","您把两只手都举起来。"],"answer":"五栋，当然是五栋啊！快给阿姨开门，马上就过期了。"}
		s.monitor=false
		s.asked=false
		await shot("eye"+str(id))
		if id==4 or id==2:
			s.asked=true
			s.monitor=true
			await shot("cam"+str(id))
		if args.has("fast"):break
	get_tree().quit()
func shot(tag:String)->void:
	for j:int in 22:
		hud.present(s,1./60.)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var err:=get_viewport().get_texture().get_image().save_png(output.path_join(tag+("_m" if phone else "")+".png"))
	assert(err==OK)
