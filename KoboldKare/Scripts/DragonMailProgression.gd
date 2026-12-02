extends Node
class_name DragonMailProgression

# DragonMailProgression handles the mail quest system from the Kobold King.
# It also initializes basic LAN multiplayer and mod loading.

# Networking variables
var multiplayer_peer: ENetMultiplayerPeer
var multiplayer_spawner: MultiplayerSpawner

# Modding variables
var mods_directory: String = "user://mods/"
var loaded_mods: Array[Resource] = []

# Mail progression
var mail_queue: Array[Dictionary] = []
var current_mail_index: int = 0
var quest_completed: bool = false

func _ready() -> void:
	_setup_networking()
	_setup_modding()
	_initialize_mail_progression()

func _setup_networking() -> void:
	# Set up LAN networking using Godot's high-level MultiplayerAPI.
	# Host will be authoritative.
	multiplayer_peer = ENetMultiplayerPeer.new()
	# Example: Start as host on port 7777
	# In a real implementation, you would have UI to start/join.
	# For now, we'll just prepare the peer.
	pass

func _setup_modding() -> void:
	# Ensure mods directory exists
	DirAccess.make_dir_recursive_absolute(mods_directory)
	
	# Scan for .pck files and load them
	var dir = DirAccess.open(mods_directory)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if file_name.ends_with(".pck"):
				var pck_path = mods_directory + file_name
				var success = ProjectSettings.load_resource_pack(pck_path)
				if success:
					print("Loaded mod pack: ", file_name)
					# Optionally, scan for resources inside the pack
				else:
					push_error("Failed to load mod pack: ", file_name)
			file_name = dir.get_next()
		dir.list_dir_end()
	else:
		push_warning("Could not open mods directory: ", mods_directory)

func _initialize_mail_progression() -> void:
	# Placeholder mail progression data
	mail_queue = [
		{"title": "Welcome", "body": "Plant the egg and water it.", "reward": "Egg"},
		{"title": "First Quest", "body": "Grow a kobold and send it to me.", "reward": "Gold"},
		{"title": "Second Quest", "body": "Create a large-breasted kobold.", "reward": "Crystal"}
	]
	current_mail_index = 0
	_process_next_mail()

func _process_next_mail() -> void:
	if current_mail_index >= mail_queue.size():
		quest_completed = true
		return
	var mail = mail_queue[current_mail_index]
	print("New mail: ", mail["title"], " - ", mail["body"])
	# In a real implementation, you would show this to the player.

func complete_current_mail() -> void:
	if current_mail_index < mail_queue.size():
		print("Mail completed: ", mail_queue[current_mail_index]["title"])
		current_mail_index += 1
		_process_next_mail()

func _on_multiplayer_connected() -> void:
	print("Connected to server")

func _on_multiplayer_disconnected() -> void:
	print("Disconnected from server")

# Example: Host a game
func host_game(port: int = 7777) -> void:
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(port)
	if error != OK:
		push_error("Failed to create server: ", error)
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

# Example: Join a game
func join_game(ip: String, port: int = 7777) -> void:
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(ip, port)
	if error != OK:
		push_error("Failed to create client: ", error)
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)

func _on_peer_connected(id: int) -> void:
	print("Peer connected: ", id)

func _on_peer_disconnected(id: int) -> void:
	print("Peer disconnected: ", id)

func _on_connected_to_server() -> void:
	print("Connected to server")

func _on_connection_failed() -> void:
	push_error("Connection failed")