extends RefCounted
## Separate electrical and theatrical states. For instance, an eerie cue
## cannot bring a disconnected CRT back to life.
const MOODS := {
	"cozy": ["ffdb9d",1.68,"75bafc",.62,"ff5530",.74,"374251",.52],
	"eerie": ["CFE0D8",.65,"5CA8FF",1.25,"FF2222",.9,"182230",.25],
	"blackout": ["FFD27D",.0,"72B5E8",.85,"FF4522",.55,"0F1420",.08],
	"overload": ["FFD27D",1.8,"FF3B30",1.5,"FF3B30",1.5,"330D0D",.35],
	"gold": ["FFE8A0",2.8,"FFD27D",.4,"FFD27D",5.,"4A3C1F",.65],
	"morning": ["FFEBC2",2.2,"72B5E8",.2,"FFD27D",1.,"66758F",.75],
}
const CIRCUITS: Array[String] = ["light","tv","altar"]
const LAMPS: Array[String] = ["bulb","tv","altar"]
const FADE := .25
var mood: String = ""
var _env: Environment
var _lamps: Dictionary
var _surfaces: Array[ShaderMaterial]
var _clock: float = .0
var _fade: float = .0
var _electrical: int = -1
var _cut: bool = false
var _low: bool = false
var _from: PackedFloat32Array
var _colors: PackedColorArray
var _color_targets: PackedColorArray
var _levels: PackedFloat32Array
var _glow: float = .45


func _init(env: Environment, lamps: Dictionary, surfaces: Array[ShaderMaterial]) -> void:
	_env = env
	_lamps = lamps
	_surfaces = surfaces
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = 3.5
	_env.fog_depth_end = 18.
	_env.fog_light_color = Color("141722")
	_env.glow_hdr_threshold = 1.05
	_env.glow_intensity = .45
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE


func set_mood(value: String, circuits: Dictionary, cut: bool, low: bool) -> void:
	var mask: int = 0
	for i: int in 3:
		if cut or circuits.get(CIRCUITS[i],true):
			mask |= 1 << i
	var selected: String = value if MOODS.has(value) else "cozy"
	if not (mask & 1) and selected=="cozy":
		selected = "blackout"
	if mood==selected and mask==_electrical and _cut==cut and _low==low:
		return
	_fade = FADE if mood.is_empty() or _cut!=cut else .0
	_cut = cut
	_low = low
	_electrical = mask
	mood = selected
	_env.fog_enabled = not cut
	_env.glow_enabled = not low and not cut
	_lamps.bulb.shadow_enabled = not low
	_lamps.green.light_energy = .0 if cut else .37
	_from.clear()
	_colors.clear()
	_levels.clear()
	_color_targets.clear()
	var row: Array = MOODS[mood]
	for i: int in 3:
		var lamp: OmniLight3D = _lamps[LAMPS[i]]
		var live: bool = bool(mask & (1<<i))
		_levels.append(float(row[2*i+1]) if live else 0.)
		_color_targets.append(Color(row[2*i]))
		_from.append(lamp.light_energy)
		_colors.append(lamp.light_color)
		var mat: ShaderMaterial = _surfaces[i]
		mat.set_shader_parameter("reduced",low)
		mat.set_shader_parameter("tv_live",1. if mask&2 else .0)
		mat.set_shader_parameter("altar_live",1. if mask&4 else .0)
		mat.set_shader_parameter("powered",1. if live else .0)
		mat.set_shader_parameter("morning",1. if mood=="morning" else .0)
		mat.set_shader_parameter("cozy",1. if mood in ["cozy","gold","morning"] else .0)
		mat.set_shader_parameter("dusk",.0 if mask & 1 else 1.)
	_from.append(_env.ambient_light_energy)
	_colors.append(_env.ambient_light_color)
	_levels.append(row[7])
	_color_targets.append(Color(row[6]))


func advance(dt: float) -> void:
	_clock += dt
	_fade = minf(FADE,_fade+dt)
	var t: float = smoothstep(.0,FADE,_fade)
	for i: int in 3:
		var lamp: OmniLight3D = _lamps[LAMPS[i]]
		var value: float = _levels[i]
		if i==0 and mood=="overload" and value>.0:
			# The 14 Hz fault is confined to the tiny meter indicator, not
			# the whole screen. The room follows a slow warning pulse.
			value = 1.4+.88*sin(_clock*7.1)
		lamp.light_energy = lerpf(_from[i],value,t)
		lamp.light_color = _colors[i].lerp(_color_targets[i],t)
	_env.ambient_light_energy = lerpf(_from[3],_levels[3],t)
	_env.ambient_light_color = _colors[3].lerp(_color_targets[3],t)
	_env.fog_density = move_toward(_env.fog_density,.05 if mood=="morning" else .22,dt*.6)
	_glow = move_toward(_glow,1.4 if mood=="gold" else .45,dt*2.5)
	_env.glow_intensity = _glow
