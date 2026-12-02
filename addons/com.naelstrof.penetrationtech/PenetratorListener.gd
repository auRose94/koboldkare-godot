## Ported Unity->Godot stub for PenetratorListener.
## Stub: compiles clean; behavior TODO.

class_name PenetratorListener
extends RefCounted

var t: float = 0.0

func on_enable(penetrator: Node) -> void:
	pass

func on_disable() -> void:
	pass

func update(delta: float) -> void:
	pass

func fixed_update(delta: float) -> void:
	pass

func late_update(delta: float) -> void:
	pass

func notify_penetration_update(penetrator: Node, penetrable: Node, depth: float) -> void:
	pass

func on_penetration_start(penetrable: Node) -> void:
	pass

func on_penetration_end(penetrable: Node) -> void:
	pass

func notify_penetration(penetrable: Node, penetrator: Node, world_space_distance: float, clip_action: Callable) -> void:
	pass

func assert_valid() -> void:
	pass
