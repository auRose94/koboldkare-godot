extends Node
class_name NetworkManager

## Small ENet/MultiplayerAPI lifecycle manager used by the port.

const STATIC_IDESTATION_EVENT: int = 0x1C
const STATIC_PLAYER_CLASSNAME: StringName = &"Kobold"

@export var selected_map: Resource = null
@export var settings: ServerSettings = null
@export var player_prefab: PackedScene = null

static var instance: NetworkManager = null

enum GameState { DISCONNECTED, CONNECTING, CONNECTED, IN_LOBBY, IN_ROOM }

var current_game_state: int = GameState.DISCONNECTED
var multiplayer_peer: MultiplayerPeer
signal state_changed(state: GameState)
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)

func _ready() -> void:
	instance = self
	multiplayer.peer_connected.connect(func(id): peer_connected.emit(id))
	multiplayer.peer_disconnected.connect(func(id): peer_disconnected.emit(id))

static func get_instance() -> NetworkManager:
	return instance

static func start_coroutine(func_name: Callable, args: Array = []) -> void:
	if func_name.is_valid():
		func_name.callv(args)

static func stop_coroutine(name: StringName) -> void:
	return

func spawn_controllable_player() -> void:
	if player_prefab:
		var instance = player_prefab.instantiate()
		get_tree().current_scene.add_child(instance)
		instance.set_multiplayer_authority(multiplayer.get_unique_id())

func start_single_player() -> void:
	disconnect_from_server()
	_set_state(GameState.CONNECTED)
	spawn_controllable_player()

func leave_lobby() -> void:
	_set_state(GameState.CONNECTED if multiplayer_peer != null else GameState.DISCONNECTED)

func connect_to_server(server_address: String) -> void:
	var parts := server_address.split(":", false, 1)
	var host := parts[0] if not parts.is_empty() else "127.0.0.1"
	var port := int(parts[1]) if parts.size() > 1 else 19000
	var peer := ENetMultiplayerPeer.new()
	_set_state(GameState.CONNECTING)
	var error := peer.create_client(host, port)
	if error != OK:
		_set_state(GameState.DISCONNECTED)
		push_error("Unable to connect to %s:%d (%s)" % [host, port, error_string(error)])
		return
	multiplayer_peer = peer
	multiplayer.multiplayer_peer = peer
	_set_state(GameState.CONNECTED)

func disconnect_from_server() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	multiplayer_peer = null
	_set_state(GameState.DISCONNECTED)

func host_server(port: int = 19000, max_clients: int = 16) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, max_clients)
	if error != OK:
		return error
	multiplayer_peer = peer
	multiplayer.multiplayer_peer = peer
	_set_state(GameState.IN_LOBBY)
	return OK

func _set_state(new_state: GameState) -> void:
	if current_game_state == new_state:
		return
	current_game_state = new_state
	state_changed.emit(new_state)
