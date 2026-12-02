extends Node
# CustomTypes.gd - Replacement for Photon CustomTypes.cs
# Implements a basic LAN multiplayer layer using Godot's high-level MultiplayerAPI.
# Also registers a custom type for PlayerData for serialization.

# Inner class representing a player
class PlayerData:
    extends Resource
    var id: int
    var name: String
    # Add other properties as needed

# Networking constants
const DEFAULT_PORT = 9999
const DISCOVERY_PORT = 9998
const DISCOVERY_MESSAGE = "KOBOLD_KARE_DISCOVER"

var udp = PacketPeerUDP.new()
var discovered_hosts = []

func _ready():
    _register_custom_types()
    # Example: start host if command line has "--host", else if "--join <ip>" then join
    var args = OS.get_cmdline_user_args()
    if args.has("--host"):
        host_game()
    elif args.has("--join") and args.size() > 1:
        var ip = args[args.find("--join") + 1]
        join_game(ip)
    else:
        # Default: start discovery and join if found
        discover_hosts()
        if discovered_hosts.size() > 0:
            join_game(discovered_hosts[0])
        else:
            print("No host found, starting as host")
            host_game()

# Register custom type for PlayerData
func _register_custom_types():
    multiplayer.custom_encoder = _encode_player_data
    multiplayer.custom_decoder = _decode_player_data

func _encode_player_data(data: Variant) -> PackedByteArray:
    if data is PlayerData:
        var player: PlayerData = data
        var bytes = PackedByteArray()
        bytes.append_array(("id:" + str(player.id) + ";name:" + player.name).to_utf8_buffer())
        return bytes
    return PackedByteArray()

func _decode_player_data(bytes: PackedByteArray) -> Variant:
    var text = bytes.get_string_from_utf8()
    var parts = text.split(";")
    var player = PlayerData.new()
    for part in parts:
        var kv = part.split(":")
        if kv.size() == 2:
            if kv[0] == "id":
                player.id = int(kv[1])
            elif kv[0] == "name":
                player.name = kv[1]
    return player

# Host a LAN game
func host_game():
    var peer = ENetMultiplayerPeer.new()
    var error = peer.create_server(DEFAULT_PORT)
    if error != OK:
        print("Failed to start server: ", error)
        return
    multiplayer.multiplayer_peer = peer
    multiplayer.peer_connected.connect(_on_peer_connected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    print("Hosting on port ", DEFAULT_PORT)

# Join a LAN game
func join_game(ip: String):
    var peer = ENetMultiplayerPeer.new()
    var error = peer.create_client(ip, DEFAULT_PORT)
    if error != OK:
        print("Failed to join: ", error)
        return
    multiplayer.multiplayer_peer = peer
    print("Joining ", ip, ":", DEFAULT_PORT)

func _on_peer_connected(id):
    print("Peer connected: ", id)
    # Spawn player etc.

func _on_peer_disconnected(id):
    print("Peer disconnected: ", id)

# Simple LAN discovery using UDP broadcast
func discover_hosts():
    udp.set_broadcast_enabled(true)
    udp.set_dest_address("255.255.255.255", DISCOVERY_PORT)
    udp.put_packet(DISCOVERY_MESSAGE.to_utf8_buffer())
    # Wait a short time for responses
    var timer = Timer.new()
    timer.wait_time = 1.0
    timer.one_shot = true
    add_child(timer)
    timer.start()
    await timer.timeout
    while udp.get_available_packet_count() > 0:
        var packet = udp.get_packet()
        var text = packet.get_string_from_utf8()
        if text == DISCOVERY_MESSAGE:
            var ip = udp.get_packet_ip()
            if not discovered_hosts.has(ip):
                discovered_hosts.append(ip)
                print("Discovered host at ", ip)
    udp.close()