extends Area3D
class_name PlayerRespawnZone

@export var spawn_locations: Array[Transform3D] = []
@export var reset_velocity: bool = true

var spawn_position: Vector3 = Vector3.ZERO
var spawn_rotation: Vector3 = Vector3.ZERO

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	var k = body.get_node_or_null("Kobold")
	if k == null:
		return
	if k.has_method("_respawn"):
		k._respawn()
	spawn_position = get_random_spawn_location()
	global_position = spawn_position

func get_random_spawn_location() -> Vector3:
	if spawn_locations.is_empty():
		return global_position
	return spawn_locations[randi() % spawn_locations.size()].origin