extends Label

func _ready() -> void:
	_update_server_name()
	multiplayer.connected_to_server.connect(_update_server_name)
	multiplayer.server_disconnected.connect(_update_server_name)
	multiplayer.peer_connected.connect(_update_server_name)

func _update_server_name() -> void:
	if multiplayer.multiplayer_peer == null:
		text = ""
		return
	
	if multiplayer.is_server():
		# Server: use its own meta
		text = str(get_tree().root.get_meta("server_name", ""))
	else:
		# Client: get server's peer info (peer id 1)
		var server_peer = multiplayer.get_peer(1)
		if server_peer:
			text = str(server_peer.get_meta("server_name", ""))
		else:
			text = ""