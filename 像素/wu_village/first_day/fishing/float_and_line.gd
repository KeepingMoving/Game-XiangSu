extends Node3D
## The same bamboo rod is passed between owners. Parent supplies all points in pond-local space.

@onready var cork: MeshInstance3D = $Float


func pose(hand: Vector3, hook: Vector3, bend: float, slack: float, tilt: float) -> void:
	var flat := Vector3(hook.x - hand.x, 0, hook.z - hand.z)
	var forward := flat.normalized() if flat.length_squared() > 0.0025 else Vector3.FORWARD
	var reach := minf(flat.length() * 0.72, 1.62)
	var middle := hand + forward * reach * 0.42 + Vector3.UP * (0.37 + bend * 0.24)
	var joint := hand + forward * reach * 0.80 + Vector3.UP * (0.58 - bend * 0.06)
	var tip := hand + forward * reach + Vector3.UP * (0.68 - bend * 0.67 - slack * 0.28)
	_span($Grip, hand, middle, 0.049)
	_span($Bamboo, middle, joint, 0.031)
	_span($Tip, joint, tip, 0.021)
	var droop := tip.lerp(hook, 0.56) - Vector3.UP * slack * 0.34
	droop.y = maxf(droop.y, minf(hook.y, tip.y) + 0.018)
	_span($UpperLine, tip, droop, 0.014)
	_span($LowerLine, droop, hook, 0.014)
	cork.position = hook
	cork.rotation.z = tilt


func _span(node: Node3D, a: Vector3, b: Vector3, gauge: float) -> void:
	var axis := b - a
	var length := axis.length()
	if length < 0.001:
		node.hide()
		return
	node.show()
	var reference := Vector3.RIGHT if absf(axis.y) > 0.98 * length else Vector3.UP
	var basis := Basis.looking_at(axis, reference).scaled_local(Vector3(gauge, gauge, length))
	node.transform = Transform3D(basis, (a + b) * 0.5)
