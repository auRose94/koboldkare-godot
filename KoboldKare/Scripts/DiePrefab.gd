extends Node3D
class_name DiePrefab

# Singleton pattern: only one instance allowed
static var instance: DiePrefab = null

@export var die_config: Resource

func _ready() -> void:
	if instance != null and instance != self:
		queue_free()
		return
	instance = self
	OrbitCamera.add_configuration(die_config)

func remove() -> void:
	if instance != self:
		queue_free()
		return
	spawn_player()
	queue_free()

func spawn_player() -> void:
	var player_scene: PackedScene = load("res://scenes/player.tscn")
	if player_scene != null:
		var player = player_scene.instantiate()
		get_tree().current_scene.add_child(player)
		player.global_transform.origin = Vector3.ZERO
