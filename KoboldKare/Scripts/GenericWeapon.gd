extends Node3D
class_name GenericWeapon

# Converted from Unity C# GenericWeapon (MonoBehaviourPun) to Godot 4 GDScript.
# Network layer removed for single-player; RPC methods are now local calls.

@export var weapon_barrel_transform: Node3D
@export var weapon_hold_offset: Vector3

func get_weapon_barrel_transform() -> Node3D:
	return weapon_barrel_transform

func get_weapon_hold_position() -> Vector3:
	return weapon_hold_offset

func on_end_fire(player: Node) -> void:
	# In single-player, call the local handler directly
	on_end_fire_rpc(player)

func on_fire(player: Node) -> void:
	on_fire_rpc(player)

# Original [PunRPC] methods - now local
func on_fire_rpc(player: Node) -> void:
	var player_id = player.get_instance_id()
	print("OnFireRPC received player ID:", player_id)
	pass

func on_end_fire_rpc(player: Node) -> void:
	# Placeholder for end fire logic
	pass
