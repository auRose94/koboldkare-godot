extends Node
class_name FarmSpawnEventHandler

# FarmSpawnEventHandler - Singleton event handler for produce spawning.
# Replaces the Unity MonoBehaviour with a Godot autoload-style singleton.

signal produce_spawned(produce)

static var _instance: FarmSpawnEventHandler

func _ready():
	if _instance == null:
		_instance = self
	else:
		queue_free()

static func trigger_produce_spawn(produce: Node) -> void:
	if _instance:
		_instance.produce_spawned.emit(produce)

static func add_listener(action: Callable) -> void:
	if _instance:
		_instance.produce_spawned.connect(action)

static func remove_listener(action: Callable) -> void:
	if _instance:
		_instance.produce_spawned.disconnect(action)
