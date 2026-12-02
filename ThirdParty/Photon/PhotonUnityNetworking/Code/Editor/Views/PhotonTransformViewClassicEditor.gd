extends Node3D

class_name NetworkedTransform

# This node synchronizes its Transform across the network using Godot's
# high‑level multiplayer API (ENetMultiplayerPeer). It works for both
# host and client, with the host being authoritative.

@export var sync_position: bool = true
@export var sync_rotation: bool = true
@export var sync_scale: bool = false

var _multiplayer_peer : ENetMultiplayerPeer
var _is_host: bool = false

func _ready() -> void:
	# Detect if we are the host or a client.
	if Engine.is_editor_hint():
		return
	
	var peer = get_tree().get_multiplayer()
	if peer.get_remote_sender_id() == 0:
		_is_host = true
	else:
		_is_host = false

	# Add a MultiplayerSynchronizer to handle automatic sync.
	var synchronizer = MultiplayerSynchronizer.new()
	synchronizer.set_node(self)
	synchronizer.set_sync_position(sync_position)
	synchronizer.set_sync_rotation(sync_rotation)
	synchronizer.set_sync_scale(sync_scale)
	add_child(synchronizer)

func _process(delta: float) -> void:
	# Only the host should send updates.
	if not _is_host:
		return

	# Example movement logic (placeholder).
	var input_vector = Vector3.ZERO
	if Input.is_action_pressed("move_forward"):
		input_vector.z -= 1
	if Input.is_action_pressed("move_backward"):
		input_vector.z += 1
	if Input.is_action_pressed("move_left"):
		input_vector.x -= 1
	if Input.is_action_pressed("move_right"):
		input_vector.x += 1

	var speed = 5.0
	position += input_vector.normalized() * speed * delta

func _on_body_entered(body: Node) -> void:
	print("%s entered %s" % [body.name, name])