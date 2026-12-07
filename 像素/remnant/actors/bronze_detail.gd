extends RefCounted
## Excavated bronze casts. Masks, ribs and cloth are built from centimetre-scale cells.
const Blocks := preload("res://remnant/actors/blockwork.gd")
const PATINA := Color("#416957")
const PITTED := Color("#25483e")
const BRONZE := Color("#95683b")
const GOLD := Color("#d3a158")
const EDGE := Color("#edc57d")
const BLACK := Color("#24302c")
const RED := Color("#893d2e")
const CORD := Color("#72583e")

static func chased_mask(face: Node3D, tint: Color) -> void:
	var b := Blocks.new(0.022)
	# Raised brow bar, the central nose bridge and the elongated ears catch a sweeping lamp.
	b.piece(0,5,-5.5,20,2,3,tint.lightened(0.12))
	b.piece(0,2,-7.4,3.4,7.4,2.5,BRONZE)
	b.piece(0,-2.6,-8.5,3.8,2.4,2,GOLD)
	b.piece(0,-7.2,-6.5,8,1.2,1.1,BLACK)
	b.piece(0,-8.8,-5.5,9.8,1.4,1.6,GOLD)
	b.piece(0,-11,-4,5.8,2.1,2.4,PATINA)
	for s: int in [-1,1]:
		b.piece(s*10.8,0.6,-2.5,4.9,11,3.5,BRONZE)
		b.piece(s*13.3,2.9,-2.5,3.1,6,2.8,tint)
		b.piece(s*14.2,5.6,-2.8,2.3,3.4,2.6,GOLD)
		b.piece(s*10.2,-5.3,-3.3,2.5,5.2,2.6,PATINA)
		b.piece(s*10.3,-8.4,-2.6,2.1,2.3,2.6,GOLD)
		b.piece(s*7.6,5.4,-7,6,1.6,2.7,GOLD)
		b.piece(s*4.5,4.4,-7,2.8,1.9,2,EDGE)
		b.piece(s*7.3,-0.4,-6.4,5.2,1.2,1.8,PITTED)
		b.piece(s*5.5,-2,-7.3,3.9,1.1,1.7,tint)
		b.piece(s*6.3,-4.2,-5.8,2.0,3.2,2.4,PATINA)
		b.piece(s*4.6,-5.6,-6.3,2.0,1.2,1.4,BRONZE)
		# Embossed scroll on either temple.
		b.piece(s*9.8,3.3,-5.9,2.0,3.8,1.7,BRONZE)
		b.piece(s*9.1,7.3,-4.0,3.4,1.4,2,PITTED)
	b.attach(face,"CastEarsAndRelief")

static func joints(part: Node3D, kind: String) -> void:
	var b := Blocks.new(0.035)
	match kind:
		"puppet_leg":
			b.piece(0,-9.5,0,4.9,3.4,5.0,BRONZE)
			b.piece(0,-9.4,-2.5,3.2,2.7,1.1,PATINA)
			b.piece(1.7,-14.6,0.1,1,5.8,2.2,CORD)
			b.piece(0,-17,0.3,4.3,1.4,4.8,PITTED)
		"puppet_arm":
			b.piece(0,-8.3,0.3,4.5,2.8,4.3,BRONZE)
			b.piece(0,-12,-0.7,2.3,4.6,2.7,PATINA)
			for i in 3: b.piece(i-1.0,-18-i%2,-1.2,0.75,3.7,1.0,CORD)
		"hound":
			b.piece(0,-5.8,0.8,4.3,3.0,4.6,BRONZE)
			b.piece(0,-9.4,0.1,3.8,1.4,3.8,PATINA)
			for i in 3: b.piece((i-1)*1.2,-11.5,-4.1,0.8,1.4,2.6,GOLD)
		"guard":
			b.piece(0,-14,-4.8,7.9,8.8,2.0,PITTED)
			for i in 3: b.piece(0,-12.3-i*1.9,-5.9,6.5-i*0.8,0.8,0.9,GOLD)
			b.piece(0,-22.3,-3.3,9.3,2.2,6.1,BRONZE)
	b.attach(part,"SegmentedJoints")

static func ornament(body: Node3D, kind: String) -> void:
	var b := Blocks.new()
	match kind:
		"puppet":
			b.piece(0,32,0,6.5,2.4,6.7,BRONZE)
			b.piece(0,24.1,-2.7,2.2,6.4,2.1,PITTED)
			for s: int in [-1,1]:
				b.piece(s*3.7,29.4,-2.8,2.7,2.0,1.8,CORD)
				for j in 3: b.piece(s*3.4,27.6-j*2.4,-2.7,4-j*0.6,0.85,1.2,BRONZE)
				b.piece(s*4.8,25.6,0.3,1.2,5.6,3.1,BLACK)
				b.piece(s*2.9,24.7,3.0,2,7.1,1.8,PATINA)
		"dog":
			for j in 6:
				b.piece(0,17.4-j*0.30,12-j*3.0,6.6-j*0.43,1.8,2.4,PITTED)
				b.piece(0,18.5-j*0.30,12-j*3.0,2.0,1.3,1.4,GOLD)
				for s: int in [-1,1]: b.piece(s*4.5,13.9,11-j*2.7,1.6,4.5,1.3,BRONZE)
			for s: int in [-1,1]:
				b.piece(s*2.4,12.7,-16.3,1.2,2.8,1.5,EDGE)
				b.piece(s*4.7,16.7,-9.4,2.8,4.4,1.7,GOLD)
		"guard":
			for j in 5:
				b.piece(-11.25,23.0+j*4.7,-14.4,12.6,2.0,1.0,PATINA if j%2 else BRONZE)
			for x in [-17.7,-4.8]:
				for j in 5: b.piece(x,22+j*4.9,-14.6,1.3,1.3,1.3,GOLD)
			for s: int in [-1,1]:
				for j in 3: b.piece(s*(13.1+j*0.8),44.8-j*1.6,0,5.4,1.7,11-j*0.8,BRONZE if j%2 else PATINA)
				b.piece(s*6.4,32.4,6.9,2.2,14.7,2.4,PITTED)
				b.piece(s*4.8,36.5,7.3,2.5,2.6,2.1,GOLD)
			b.piece(-11.2,32.7,-16.0,3.3,6.9,2.3,GOLD)
		"boss":
			for s: int in [-1,1]:
				for j in 4:
					b.piece(s*(11.0+j*2.6),51+j*1.5,0.6,4.3,2.6,5.8,GOLD if j%2 else PATINA)
					b.piece(s*(12.6+j*2.6),52.7+j*1.5,0.6,1.6,4.0,2.3,BRONZE)
				for j in 5: b.piece(s*(6.3+j*0.48),36.4-j*4.2,0,2.1,6.1,14.0-j,RED if j%2 else BRONZE)
				b.piece(s*5.2,48,0,2.1,14,17,BRONZE)
			for j in 7: b.piece(0,14+j*2.2,-6.3,8.2+j*0.8,0.8,2.0,GOLD)
	b.attach(body,"CastAndWovenRelief")
