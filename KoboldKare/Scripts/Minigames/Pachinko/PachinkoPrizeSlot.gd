extends Area3D

signal prize_awarded(prize_id: int)

@export var prizes: Array[String] = ["Candy", "Chocolate", "Toy"]
@export var default_prize_id: int = 0

@onready var synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer

var _current_prize_id: int = 0

func _ready() -> void:
	_load_mod_prizes()
	body_entered.connect(_on_body_entered)
	if multiplayer.has_multiplayer_peer():
		_setup_sync()

func _setup_sync() -> void:
	if synchronizer == null:
		synchronizer = MultiplayerSynchronizer.new()
		add_child(synchronizer)
	synchronizer.replication_config = SceneReplicationConfig.new()
	synchronizer.replication_config.add_property(NodePath("_current_prize_id"))

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("pachinko_ball"):
		if not multiplayer.has_multiplayer_peer() or multiplayer.is_server():
			_award_prize()
		else:
			rpc_id(1, "_award_prize")

@rpc("any_peer", "call_remote")
func _award_prize() -> void:
	if not multiplayer.has_multiplayer_peer() or multiplayer.is_server():
		_current_prize_id = randi() % prizes.size()
		prize_awarded.emit(_current_prize_id)

func _load_mod_prizes() -> void:
	var resource_paths = [
		"res://mods/pachinko_prizes.tres",
		"res://mods/pachinko_prizes.res",
		"res://mods/pachinko_prizes.gd"
	]
	for path in resource_paths:
		if ResourceLoader.exists(path):
			if path.ends_with(".gd"):
				var script = load(path)
				if script and script.can_instantiate():
					var instance = script.new()
					if instance.has_method("get_prizes"):
						var loaded_prizes = instance.call("get_prizes")
						if loaded_prizes is Array and loaded_prizes.size() > 0:
							prizes = loaded_prizes
						break
			else:
				var resource = ResourceLoader.load(path)
				if resource:
					if resource.has_method("get_prizes"):
						var loaded_prizes = resource.call("get_prizes")
						if loaded_prizes is Array and loaded_prizes.size() > 0:
							prizes = loaded_prizes
						break
					elif resource.get("prizes") != null:
						var loaded_prizes = resource.get("prizes")
						if loaded_prizes is Array and loaded_prizes.size() > 0:
							prizes = loaded_prizes
						break