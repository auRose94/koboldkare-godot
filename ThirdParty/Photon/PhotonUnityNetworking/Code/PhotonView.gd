## Compatibility adapter for the Unity PhotonView API.

class_name PhotonView
extends Node3D

@export var view_id: int = -1
@export var scene_view_id: int = -1
@export var owned: bool = true

func get_view_id() -> int:
	return view_id

func is_mine() -> bool:
	return is_multiplayer_authority()

func is_owned_by_local_player() -> bool:
	return is_multiplayer_authority()

func call_rpc(method: StringName, arg1 = null, arg2 = null, arg3 = null) -> void:
	_forward_rpc.rpc(method, arg1, arg2, arg3)

func call_rpc_secure(method: StringName, arg1 = null, arg2 = null, arg3 = null) -> void:
	if is_multiplayer_authority():
		_forward_rpc.rpc(method, arg1, arg2, arg3)

func call_rpc_single(receiver: Node, method: StringName, arg1 = null) -> void:
	if receiver != null and receiver.has_method(method):
		receiver.call(method, arg1)

func owner_actor_nr() -> int:
	return get_multiplayer_authority()

@rpc("any_peer", "call_local", "reliable")
func _forward_rpc(method: StringName, arg1 = null, arg2 = null, arg3 = null) -> void:
	var target := get_parent()
	if target == null or not target.has_method(method):
		return
	var args: Array = []
	for value in [arg1, arg2, arg3]:
		if value != null:
			args.append(value)
	target.callv(method, args)
