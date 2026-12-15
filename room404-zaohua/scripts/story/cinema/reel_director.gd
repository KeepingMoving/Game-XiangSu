extends Node
## Scene-owned director. The game is the sole clock. Seeking or leaving an
## archive replay never leaves a camera override, a looping bed or a timer.
const Lane:=preload("res://scripts/story/cinema/opening_lane.gd")
const Sheet:=preload("res://scripts/story/cinema/cue_sheet.gd")
const Lens:=preload("res://scripts/story/cinema/final_focus.gd")
const Print:=preload("res://scripts/story/cinema/screening.gdshader")
const Mix:=preload("res://room404/audio/spatial_mix.gd")
const REELS:="res://scripts/story/cinema/final_reels.gd"
var outside:Lane
var ending:Node3D
var grade:=ColorRect.new()
var emulsion:=ShaderMaterial.new()
var reel_id:=-1
var _last:=-1.
var _camera:Camera3D
var _saved:Environment
var _focus:Lens
var _atmos:=AudioStreamPlayer.new()
var _air:=""

func mount(canvas:CanvasLayer,above:Control,camera:Camera3D)->void:
	_camera=camera
	emulsion.shader=Print
	grade.name="Photochemical"
	grade.material=emulsion
	grade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grade.hide()
	canvas.add_child(grade)
	canvas.move_child(grade,above.get_index())
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_atmos)
	_atmos.name="LocationSound"
	_atmos.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	_atmos.bus=Mix.WORLD

func _exterior(low:bool)->void:
	_saved=_camera.environment
	outside=Lane.new()
	outside.position.x=-84.
	outside.name="RainyEvening"
	add_child(outside)
	outside.prepare(low)

func _return_lens()->void:
	if outside:
		if is_instance_valid(_camera) and _camera.environment==outside.environment:_camera.environment=_saved
		outside.hide()
		outside.queue_free()
		outside=null
		_saved=null

func _drop_screening()->void:
	AudioManager.cancel_cues("screening")
	AudioManager.speech.end("screening",true)
	_atmos.stop()
	_atmos.stream=null
	_air=""

func _exit_tree()->void:
	if reel_id>=0:_drop_screening()

func warm(low:bool,at:float=7.4)->void:
	if not outside:_exterior(low)
	if not _camera.current:_camera.make_current()
	outside.sample(_camera,at)
	grade.show()
	emulsion.set_shader_parameter("reduced",low)

func warm_done()->void:
	_return_lens()
	if _focus:_focus.hide()
	grade.hide()

# Return true when an exterior or ending takes exclusive control of the lens.
func frame(s:Dictionary,paused:bool)->bool:
	var index:=Sheet.number(s)
	if index!=reel_id or index!=-1 and s.age<_last:
		if reel_id!=-1:_drop_screening()
		reel_id=index
		_last=-1.
	grade.visible=index>=0
	var on_street:bool=index==0 and s.age<16.
	if outside and (not on_street or outside.low!=s.low):_return_lens()
	if ending and index<=0:
		# Restore the camera environment synchronously before the interior draw.
		remove_child(ending)
		ending.queue_free()
		ending=null
	if _focus:_focus.hide()
	if index<0:return false
	emulsion.set_shader_parameter("seconds",s.age)
	emulsion.set_shader_parameter("watcher",smoothstep(53.97,54.9,s.age)*(1.-smoothstep(57.95,58.,s.age)) if index==0 else .0)
	emulsion.set_shader_parameter("reduced",s.low)
	emulsion.set_shader_parameter("vintage",1.-smoothstep(5.4,6.,s.age) if on_street else .0)
	emulsion.set_shader_parameter("dusk",1. if on_street else .0)
	if not paused:
		if s.age>_last:Sheet.sound(index,_last,s.age)
		_last=s.age
	_location(s,paused)
	if on_street:
		if not outside:_exterior(s.low)
		if not _camera.current:_camera.make_current()
		outside.sample(_camera,s.age)
	elif index>0:
		if not ending:
			ending=load(REELS).new()
			ending.name="LastCopy"
			add_child(ending)
		ending.frame(_camera,s.end_no,s.ep,s.age,s.end_duration,s.low)
	return on_street or index>0

func interior(at:Vector3,aperture:float)->void:
	if aperture<=.0:return
	if not _focus:
		_focus=Lens.new()
		add_child(_focus)
	_focus.focus(_camera,at,aperture)

func _location(s:Dictionary,paused:bool)->void:
	var slug:String=["outside","till","steps","rooftop","return","street","threshold","ward","microphone","steam"][reel_id]
	if _air!=slug:
		_air=slug
		_atmos.stop()
		_atmos.stream=null
		if slug and AudioManager.speakers:
			var uri:="res://room404/audio/location/"+slug+".ogg"
			_atmos.stream=load(uri)
			if _atmos.stream and s.age<_atmos.stream.get_length():_atmos.play(s.age)
	if _atmos.stream_paused!=paused:_atmos.stream_paused=paused
	_atmos.volume_linear=clampf(s.options.sound,.0,1.)
	if paused or not _atmos.stream or not Engine.get_write_movie_path().is_empty():return
	if s.age<_atmos.stream.get_length()-.3:
		# A device may reach EOF while a frame is late. Keep corrections
		# off held titles and the MovieWriter's deterministic audio clock.
		if not _atmos.playing:_atmos.play(s.age)
		elif absf(_atmos.get_playback_position()-s.age)>.22:_atmos.seek(s.age)
