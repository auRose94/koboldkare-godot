extends Node
class_name MultiplayerManager

static var instance: MultiplayerManager = null
var _spawner: MultiplayerSpawner

func _ready() -> void:
	instance = self
	_spawner = MultiplayerSpawner.new()
	_spawner.spawn_path = NodePath("..")
	_spawner.spawn_function = _spawn_function
	add_child(_spawner)

func spawn_scene(scene: PackedScene, data: Dictionary = {}, parent: Node = null) -> Node:
	if scene == null:
		return null
	var target := parent if parent != null else get_tree().current_scene
	if not multiplayer.has_multiplayer_peer():
		var local = scene.instantiate()
		target.add_child(local)
		if local.has_method("_on_spawned"):
			local._on_spawned(data)
		return local
	_spawner.add_spawnable_scene(scene.resource_path)
	data = data.duplicate()
	data["scene_path"] = scene.resource_path
	return _spawner.spawn(data)

func _spawn_function(data: Dictionary) -> Node:
	var path: String = data.get("scene_path", "")
	if not ResourceLoader.exists(path):
		push_error("Network spawn scene does not exist: " + path)
		return null
	var spawned: Node = load(path).instantiate()
	if spawned.has_method("_on_spawned"):
		spawned._on_spawned(data)
	return spawned
