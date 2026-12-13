extends Node3D
## Props stay level while the forearms rotate. No item or reward state lives here.

const MODEL := preload("models/equipment.glb")
const TOOLS := {
	"fish": "Rod", "cook": "Ladle", "sweep": "Broom", "trade": "ScaleBeam",
	"repair": "Wrench", "wash": "Linen", "carry": "Parcel", "tea": "Cup",
	"serve": "Tray", "write": "Chalk", "play": "Kite", "water": "Can",
}

# A work verb can refer to different things in each neighbour's hands.
const PERSONAL := {
	1: {"play": "SmallCoil"}, 2: {"carry": "Creel"}, 3: {"carry": "Quilt"},
	8: {"write": "Letter"}, 11: {"play": "Fan", "carry": "LowBench"},
	13: {"play": "Ball"}, 14: {"carry": "Bamboo"}, 16: {"play": "Lantern"},
	17: {"trade": "Ticket", "write": "Ticket"}, 18: {"play": "Quilt"},
	19: {"play": "Chalk"}, 20: {"carry": "LowBench"},
	21: {"trade": "Ticket", "write": "Letter"},
}

var _model: Node3D
var _active: Node3D
var _tip: Node3D


func select(index: int, action: String) -> void:
	if _active:
		_active.visible = false
		_active = null
	if TOOLS.has(action):
		_prepare()
		var kit: Dictionary = PERSONAL.get(index, {})
		_active = _model.get_node(kit.get(action, TOOLS[action]))
		_active.visible = true


func _prepare() -> void:
	if _model:
		return
	_model = MODEL.instantiate()
	add_child(_model)
	for item: Node3D in _model.get_children():
		item.visible = false
		item.position = Vector3.ZERO
	_tip = _model.get_node("Rod/RodTip")


func tip() -> Node3D:
	_prepare()
	return _tip


func place(action: String, left: Vector3, right: Vector3, beat: float) -> void:
	if not _active:
		return
	_active.position = right
	_active.rotation = Vector3.ZERO
	match action:
		"fish":
			_active.rotation.x = beat * 0.09
		"cook":
			_active.rotation.x = -0.38 + 0.17 * beat
			_active.rotation.y = 0.36 * beat
		"repair":
			_active.rotation.x = 0.40 * beat
		"wash", "carry":
			_active.position = (right + left) * 0.5
		"serve":
			_active.position = (right + left) * 0.5 + Vector3.UP * 0.07
		"water":
			_active.rotation.x = -0.23 - 0.37 * beat
		"tea":
			_active.rotation.x = 0.26 * beat
		"play":
			_active.rotation.z = 0.19 * beat
			if _active.name == &"SmallCoil":
				_active.position += Vector3.UP * 0.22
			elif _active.name == &"Quilt":
				_active.position = (right + left) * 0.5
