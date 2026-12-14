extends "res://room404/world/model.gd"
## Project the existing hand-authored meshes onto the 16 paint samples.
## INSTANCE_CUSTOM holds RGB shaded pigment plus a packed index and finish.
## This is done once per construction, never in the game loop.
const SWATCHES := [
	Color("E6DEC8"),Color("6E8C7A"),Color("9E9589"),Color("4A433E"),
	Color("7C482B"),Color("B87D4B"),Color("C92A2A"),Color("2E5873"),
	Color("D4A750"),Color("232126"),Color("D9D2C5"),Color("4F6D41"),
	Color("FFD27D"),Color("26E070"),Color("FF3B30"),Color("FF55CC")
]
static var _paints: Dictionary[Color,Color] = {}


static func _palette(color: Color) -> Color:
	if _paints.has(color):
		return _paints[color]
	var s: int = int(color.a)
	var tint: Color = Color(color,1.)
	var index: int = SWATCHES.find(tint)
	if index<0:
		# The original art used subtly darker local shades for contact
		# shadows. Preserve their luminance independently from hue.
		var best: float = INF
		for i: int in SWATCHES.size():
			var candidate: Color = SWATCHES[i]
			var distance: float = absf(tint.h-candidate.h)
			var hue: float = minf(distance,1.-distance)
			var score: float = absf(candidate.s-tint.s)*.35+absf(candidate.v-tint.v)*.48
			score += hue*lerpf(.25,2.,tint.s)
			if s==WOOD and i not in [3,4,5,6,8,9]:
				score += .16
			if s==FLOOR_TILE and i!=2:
				score += .5
			if s==STEEL and tint.h>.48 and tint.h<.72 and i!=7:
				score += .15
			if i>=12 and s<CRT:
				score += .18
			if score<best:
				best = score
				index = i
	if s==CRT:
		index = 7
	var shade: float = clampf(tint.v/SWATCHES[index].v,.31,1.28)
	var info: Color = SWATCHES[index]*shade
	if s==SKIN:
		# Warm tints are mixed from the paper, ochre and vermilion paints.
		# Nearest-swatch conversion turned the entire bridge of the nose brass.
		index=10
		info=SWATCHES[0].lerp(SWATCHES[5],clampf(tint.s*1.39-.13,.0,.84))
		info=info.lerp(SWATCHES[6],clampf((.092-tint.h)*3.8,.0,.39))
		info*=tint.v/maxf(.01,info.v)
	elif s==0 and tint.h>.758 and tint.h<.975 and tint.s>.213 and tint.v<.68:
		# Keep hair a distinct cool aubergine in the incandescent light.
		index=9
		info=SWATCHES[9].lerp(SWATCHES[7],.18).lerp(SWATCHES[6],.21)
		info*=tint.v/info.v
	info.a = float(index*16+s)
	_paints[color] = info
	return info


func flush(shadow: bool = true) -> void:
	for i: int in finishes.size():
		finishes[i] = _palette(finishes[i])
	super.flush(shadow)
