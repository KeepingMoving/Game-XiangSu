@abstract
extends Node3D

signal feedback(message: String)

var hand_socket: Node3D

@abstract func tick_activity(delta: float, minute: int, at: Vector3) -> void
@abstract func primary(at: Vector3) -> void
@abstract func secondary(at: Vector3) -> void
@abstract func primary_hint(at: Vector3) -> String
@abstract func secondary_hint(at: Vector3) -> String
@abstract func objective() -> String
@abstract func waypoint() -> Vector3
@abstract func is_finished() -> bool
@abstract func result_text() -> String
