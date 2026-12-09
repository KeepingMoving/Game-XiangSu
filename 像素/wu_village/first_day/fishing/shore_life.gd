extends Node3D

const Kind = preload("res://wu_village/first_day/fishing/river_catch.gd").Kind

@onready var echo: MeshInstance3D = $Echo
@onready var lantern: OmniLight3D = $Lantern
@onready var parasol: MeshInstance3D = $ParasolCrab/Parasol
@onready var creel: MeshInstance3D = $Creel
@onready var stored: MeshInstance3D = $Creel/Fish

var active: Node3D
var _approach := 0.0
var _clock := 0.0
var _last_lean := Vector3.ZERO
var _fish_on_its_way: Mesh


func display(actor: Node3D, kind: int, landing: Vector3, age: float, leaving: bool, stored_fish: bool) -> void:
	if active != actor:
		if active:
			active.hide()
		active = actor
		if active:
			active.show()
	echo.visible = active != null and kind == Kind.ECHO_SNAIL and not leaving
	lantern.visible = active != null and kind == Kind.LANTERN_JELLY
	if not active:
		if _fish_on_its_way:
			stored.mesh = _fish_on_its_way
			stored.show()
			_fish_on_its_way = null
		return
	var t := age + 1.3 if leaving else age
	var at := landing
	var turn := Vector3.ZERO
	var stretch := Vector3.ONE
	match kind:
		Kind.SANDAL:
			turn = Vector3(-0.48, -0.60, sin(t * 2.2) * 0.24)
		Kind.RAY:
			at.y += 0.16 + sin(t * 2.2) * 0.09
			turn = Vector3(-0.12, -0.3 + sin(t) * 0.12, sin(t * 2) * 0.12)
		Kind.CRUCIAN:
			var leap := pow(absf(sin(t * 4.3)), 3)
			at.y += 0.13 + 0.31 * leap
			turn = Vector3(0.24, -0.2, -0.30 + leap * 0.80)
		Kind.CATFISH:
			at += Vector3(sin(t * 3.8) * 0.27, 0.12, sin(t * 7.6) * 0.10)
			turn = Vector3(0.0, sin(t * 3.8) * 0.77, sin(t * 7.6) * 0.13)
		Kind.LANTERN_JELLY:
			var pulse := (1.0 + sin(t * 4.2)) / 2.0
			at.y += 0.34 + smoothstep(0.0, 1.5, t) * 0.32 + pulse * 0.09
			stretch = Vector3(1.05 - 0.18 * pulse, 0.88 + pulse * 0.22, 1.05 - pulse * 0.18)
			lantern.position = at + Vector3.DOWN * 0.04
			lantern.light_energy = 1.1 + 1.4 * pulse
		Kind.ECHO_SNAIL:
			at.y += 0.23
			turn.y = -0.27 + sin(t * 1.8) * 0.16
			var wave := fmod(t, 1.3) / 1.3
			echo.position = at + Vector3(0.12 - wave * 0.62, wave * 0.18, wave * 0.1)
			echo.scale = Vector3.ONE * (0.20 + 1.45 * wave)
			echo.visible = not leaving and wave < 0.90
		Kind.PARASOL_CRAB:
			var open := smoothstep(0.05, 0.9, t)
			parasol.scale = Vector3(0.28 + open * 0.72, 1.3 - open * 0.3, 0.28 + open * 0.72)
			parasol.position.y = 0.13 + open * 0.15
			parasol.rotation.y = t * 0.56
			at += Vector3(-smoothstep(0.9, 2.5, t) * 0.66, 0.12 + absf(sin(t * 9)) * 0.06, 0.0)
			turn.y = -0.20
	if leaving:
		var f := smoothstep(0.0, 0.90, age)
		var end := creel.position + Vector3.UP * 0.29 if stored_fish else landing + Vector3(-0.35, -1.0, -2.7)
		at = at.lerp(end, f) + Vector3.UP * sin(PI * f) * 0.24
		stretch *= lerpf(1.0, 0.25 if stored_fish else 0.60, f)
	active.position = at
	active.rotation = turn
	active.scale = stretch


func stow_fish(fish: MeshInstance3D) -> void:
	_fish_on_its_way = fish.mesh


func tick_angler(fisher: MeshInstance3D, seat: Transform3D, delta: float, kind: int, landed: bool, lunch: bool) -> void:
	_clock = fmod(_clock + delta, TAU * 120.0)
	_approach = move_toward(_approach, 1.0 if landed else 0.0, delta * 1.35)
	if lunch:
		_approach = 0.0
		fisher.transform = seat
		fisher.position = Vector3(-2.54, -0.24, 0.20)
		return
	var facing := Vector3(0.10, -1.13, 0)
	if landed:
		match kind:
			Kind.SANDAL, Kind.CRUCIAN: facing.x = -0.30
			Kind.CATFISH: facing.z = -0.17 * sin(_clock * 3.8)
			Kind.LANTERN_JELLY: facing.x = 0.34
			Kind.ECHO_SNAIL: facing.z = -0.35
			Kind.PARASOL_CRAB: facing.z = 0.20
		_last_lean = facing
	var approach := smoothstep(0.0, 1.0, _approach)
	var aim := Vector3(-0.41, 0.0, -0.37)
	fisher.position = seat.origin.lerp(aim, approach)
	fisher.position.y += sin(PI * approach) * absf(sin(_clock * 12)) * 0.065
	fisher.rotation = seat.basis.get_euler().lerp(_last_lean, approach)
	if stored.visible:
		stored.rotation.z = -0.26 + 0.07 * sin(_clock * 2.7)
