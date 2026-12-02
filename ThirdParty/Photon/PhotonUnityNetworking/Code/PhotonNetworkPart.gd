## Ported Unity->Godot stub for PhotonNetworkPart.
## Stub: compiles clean; behavior TODO.

class_name PhotonNetworkPart
extends RefCounted

# Unity PhotonNetwork singleton (static API). Ported as a stub singleton.
static var _instance: RefCounted = null
static var nick_name: String = ""

static func instantiate(prefab: PackedScene, position: Vector3, rotation: Quaternion, group: String = "") -> Node:
	return null

static func destroy(target: Node) -> void:
	target.queue_free()

static func get_nick_name() -> String:
	return nick_name

static func set_nick_name(value: String) -> void:
	nick_name = value

static func connect_to_master(app_id: String) -> bool:
	return false

static func join_lobby() -> void:
	pass

static func create_room(room_name: String) -> bool:
	return false

static func join_room(room_name: String) -> bool:
	return false

static func leave_room() -> void:
	pass

static func get_current_room_name() -> String:
	return ""

static func get_is_connected() -> bool:
	return false
