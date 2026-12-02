extends Node
class_name PhotonNetwork

# Simplified network layer for single-player.
# All network-related functionality is omitted or replaced with local equivalents.

static var offline_mode: bool = true

# Replaces PhotonNetwork.Instantiate for single-player.
static func instantiate(prefab_path: String, position: Vector3, rotation: Quaternion) -> Node:
	var scene = load(prefab_path)
	if scene == null:
		push_error("Failed to load scene: " + prefab_path)
		return null
	var instance = scene.instantiate()
	instance.position = position
	instance.rotation = rotation.get_euler()
	return instance

# Placeholder for ConnectUsingSettings – no networking in single-player.
static func connect_using_settings() -> bool:
	print("ConnectUsingSettings called – ignored in single-player mode")
	return true

# Placeholder for network time – returns local time.
static func get_network_time() -> float:
	return Time.get_ticks_msec() / 1000.0

# Placeholder for IsMasterClient – always true in single-player.
static func is_master_client() -> bool:
	return true

func _ready():
	print("PhotonNetwork initialized (single-player mode)")