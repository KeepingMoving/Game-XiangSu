extends Node3D

const Kit := preload("props.gd")
var leaf := Node3D.new()
var suitcase := Node3D.new()
var open := false
var held := false

func _ready() -> void:
	# A freestanding screen hung across the entrance of the weighing shed.
	var frame := Kit.new()
	for side in [-1,1]:
		var x: float = side * 1.09
		frame.block(Vector3(x,1.29,0),Vector3(0.2,2.58,0.22),"874330")
		frame.block(Vector3(x,0.22,0),Vector3(0.31,0.44,0.33),"837762")
		frame.block(Vector3(x,1.61,-0.12),Vector3(0.158,1.54,0.018),"bc3928")
		Kit.obstacle(self,Vector3(x,1.2,0),Vector3(0.22,2.4,0.22),["door"])
	frame.block(Vector3(0,2.52,0),Vector3(2.48,0.22,0.27),"763925")
	frame.block(Vector3(0,2.71,0),Vector3(2.85,0.17,0.8),"434849")
	frame.block(Vector3(0,2.85,0),Vector3(2.54,0.13,0.44),"64686a")
	for k in 17:
		frame.block(Vector3((k-8)*0.17,2.74,0),Vector3(0.11,0.14,0.94),"525b60")
	frame.block(Vector3(0,2.48,-0.157),Vector3(1.07,0.32,0.06),"164339")
	frame.build(self,"Timber")
	Kit.signboard(self,Vector3(0,2.49,-0.191),"老 槐 庄","ffe5a1",0.92,PI)
	add_child(leaf)
	leaf.position = Vector3(-0.99,0,0)
	var panel := Kit.new()
	for x in [0.055,1.825]:
		panel.block(Vector3(x,1.21,0),Vector3(0.11,2.3,0.095),"387665")
	for h in [0.14,0.74,1.02,2.3]:
		panel.block(Vector3(0.94,h,0),Vector3(1.85,0.112,0.1),"367163")
	for i in 12:
		panel.block(Vector3(0.18 + 0.138*i,0.46,0),Vector3(0.132,0.55,0.056),"67917b" if i%3 else "52826e")
	for k in 25:
		panel.block(Vector3(0.135+0.066*k,1.655,0), Vector3(0.009,1.19,0.012),"657369")
	for k in 17:
		panel.block(Vector3(0.95,1.105+0.068*k,0),Vector3(1.7,0.008,0.012),"66796d")
	panel.block(Vector3(1.68,1.01,-0.088),Vector3(0.19,0.064,0.082),"ffce76")
	panel.block(Vector3(0.91,1.53,-0.03),Vector3(0.45,0.45,0.02),"be3b25",Vector3(0,0,PI/4))
	panel.build(leaf,"Screen")
	Kit.signboard(leaf,Vector3(0.91,1.53,-0.05),"福","ffd476",0.32,PI)
	Kit.obstacle(leaf,Vector3(0.95,1.23,0),Vector3(1.86,2.3,0.07),["door"])
	add_child(suitcase)
	suitcase.position = Vector3(-0.39,0,1.29)
	var luggage := Kit.new()
	luggage.block(Vector3(0,0.41,0),Vector3(0.57,0.82,0.32),"b36734")
	for x in [-0.17,0.17]:
		luggage.block(Vector3(x,0.41,0),Vector3(0.052,0.84,0.34),"5d3826")
	luggage.block(Vector3(0,0.87,0),Vector3(0.22,0.09,0.06),"533623")
	luggage.build(suitcase)
	suitcase.visible = false
	leaf.rotation.y = -0.36

func restore(flags: Dictionary, fallen: bool, animate: bool) -> void:
	open = fallen or flags.has("door_wedged")
	held = flags.has("wait_door") or flags.has("count_cats")
	suitcase.visible = flags.has("door_wedged")
	if not animate:
		leaf.rotation.y = -1.36 if open else -0.36

func _physics_process(delta: float) -> void:
	var aim := -1.36 if open else (-0.68 if held else -0.36 + 0.055 * sin(Time.get_ticks_msec()*0.003))
	leaf.rotation.y = move_toward(leaf.rotation.y,aim,delta*1.7)
