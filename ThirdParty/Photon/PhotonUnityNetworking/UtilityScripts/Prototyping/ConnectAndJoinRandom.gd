extends Node
# ConnectAndJoinRandom - Simplified for single-player Godot.
# Original Unity Photon script adapted to a stub, as networking is omitted.

## Auto connect on ready?
@export var auto_connect: bool = true
## Game version (unused)
@export var version: int = 1
## Max players (unused)
@export var max_players: int = 4
## Player TTL (unused)
@export var player_ttl: int = -1


func _ready() -> void:
	if auto_connect:
		connect_now()


func connect_now() -> void:
	print("ConnectAndJoinRandom.connect_now() - Networking disabled in single-player mode.")


# The following callbacks are retained for compatibility, but do nothing.
func on_connected_to_master() -> void:
	print("OnConnectedToMaster() - Not applicable (single-player).")


func on_joined_lobby() -> void:
	print("OnJoinedLobby() - Not applicable (single-player).")


func on_join_random_failed(return_code: int, message: String) -> void:
	print("OnJoinRandomFailed() - Not applicable (single-player).")


func on_disconnected(cause: int) -> void:
	print("OnDisconnected() - Not applicable (single-player).")


func on_joined_room() -> void:
	print("OnJoinedRoom() - Not applicable (single-player).")