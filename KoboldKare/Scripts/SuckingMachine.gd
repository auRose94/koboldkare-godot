extends Area3D
class_name SuckingMachine

@export var suck_zone: SphereShape3D = SphereShape3D.new()
@export var suck_force: float = 10.0

var tracked_rigidbodies: Array = []
var sucking: bool = false

func _ready() -> void:
	pass

func cleanup(_view_id: int) -> void:
	pass

func on_swallowed_rpc(view_id: int) -> void:
	pass

func on_swallowed(_body: CharacterBody3D) -> void:
	pass

func _swallowed(_body: CharacterBody3D) -> void:
	pass

func can_stop_tracking(body: CharacterBody3D) -> bool:
	return tracked_rigidbodies.is_empty()

func start_sucking() -> void:
	sucking = true

func stop_sucking() -> void:
	sucking = false

func _on_body_entered(body: Node3D) -> void:
	pass

func _on_body_exited(body: Node3D) -> void:
	pass