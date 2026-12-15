extends SceneTree
## Godot 4.7 Compatibility, from the repository root, after the usual import:
## godot --path room404-zaohua --script ../tools/room404/boot_plate.gd
## The cold still and the hinged numeral come from the same drawing at 2x.
const DEST:="res://room404/assets/boot/"
const SIZE:=Vector2i(1920,1080)
const PATCH:=Rect2i(1000,416,256,288)

func _initialize()->void:
	_bake.call_deferred()

func _canvas(dim:Vector2i)->SubViewport:
	var canvas:=SubViewport.new()
	canvas.disable_3d=true
	canvas.transparent_bg=true
	canvas.size=dim*2
	canvas.render_target_update_mode=SubViewport.UPDATE_ONCE
	root.add_child(canvas)
	return canvas

func _bake()->void:
	if DisplayServer.get_name()=="headless":
		push_error("Use the Compatibility renderer for the plate engraving.")
		quit(1)
		return
	var letters:=_canvas(Vector2i(336,48))
	var face:=load("res://room404/assets/archive_bold.otf") as Font
	for i:int in 6:
		var title:=Label.new()
		title.text="幸福小区四栋"[i]
		title.add_theme_font_override("font",face)
		title.add_theme_font_size_override("font_size",66)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		title.size=Vector2(96,96)
		title.position.x=96*i+(96 if i>=4 else 0)
		letters.add_child(title)
	var canvas:=_canvas(SIZE)
	var paint:=ColorRect.new()
	var brush:=ShaderMaterial.new()
	brush.shader=Shader.new()
	brush.shader.code=FileAccess.get_file_as_string(get_script().resource_path.get_basename()+".gdshader")
	brush.set_shader_parameter("letters",letters.get_texture())
	paint.material=brush
	paint.size=canvas.size
	canvas.add_child(paint)
	await RenderingServer.frame_post_draw
	var pieces:=Image.create_empty(256,576,false,Image.FORMAT_RGBA8)
	var plate:Image
	for pass_id:int in 3:
		brush.set_shader_parameter("part",pass_id)
		canvas.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var frame:=canvas.get_texture().get_image()
		if pass_id==0:
			frame.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_LANCZOS)
			frame.convert(Image.FORMAT_RGB8)
			plate=frame
		else:
			var patch:=frame.get_region(Rect2i(PATCH.position*2,PATCH.size*2))
			patch.resize(PATCH.size.x,PATCH.size.y,Image.INTERPOLATE_LANCZOS)
			pieces.blit_rect(patch,Rect2i(Vector2i.ZERO,PATCH.size),Vector2i(0,288*(pass_id-1)))
	var ok:=DirAccess.make_dir_recursive_absolute(DEST)==OK
	ok=ok and plate.save_png(DEST+"enamel.png")==OK and pieces.save_png(DEST+"hinge.png")==OK
	print("404 enamel plate ready=",ok)
	quit(0 if ok else 1)
