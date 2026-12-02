extends RefCounted
# Simplified version of Photon Realtime LoadBalancingPeer for single-player Godot.
# All network operations are omitted or stubbed out, as the project is single-player.

# Enum for room option bits (from original)
enum RoomOptionBit {
	CHECK_USER_ON_JOIN = 0x01,
	DELETE_CACHE_ON_LEAVE = 0x02,
	SUPPRESS_ROOM_EVENTS = 0x04,
	PUBLISH_USER_ID = 0x08,
	DELETE_NULL_PROPS = 0x10,
	BROADCAST_PROPS_CHANGE_TO_ALL = 0x20,
	SUPPRESS_PLAYER_INFO = 0x40,
}

# Class for find friends options (simplified)
class FindFriendsOptions:
	var created_on_gs: bool = false
	var visible: bool = false
	var open: bool = false
	
	func to_int_flags() -> int:
		var flags = 0
		if created_on_gs:
			flags |= 0x1
		if visible:
			flags |= 0x2
		if open:
			flags |= 0x4
		return flags

func _init(protocol_type: int = 0, listener = null):
	# Original constructor would set up sockets and listener; omitted for single-player.
	pass

# All network operation methods are omitted for single-player.
# The following methods are stubs that would normally send operations.
# They return false to indicate they are not implemented.

func op_get_regions(app_id: String) -> bool:
	return false

func op_join_lobby(lobby = null) -> bool:
	return false

func op_leave_lobby() -> bool:
	return false

func op_create_room(op_params) -> bool:
	return false

func op_join_room(op_params) -> bool:
	return false

func op_join_random_room(op_params) -> bool:
	return false

func op_join_random_or_create_room(op_params, create_params) -> bool:
	return false

func op_leave_room(become_inactive: bool, send_auth_cookie: bool = false) -> bool:
	return false

func op_get_game_list(lobby, query_data: String) -> bool:
	return false

func op_find_friends(friends_to_find: Array, options = null) -> bool:
	return false

func op_set_custom_properties_of_actor(actor_nr: int, actor_properties) -> bool:
	return false

func op_set_custom_properties_of_room(game_properties) -> bool:
	return false

func op_authenticate(app_id: String, app_version: String, auth_values, region_code: String, get_lobby_stats: bool) -> bool:
	return false

func op_authenticate_once(app_id: String, app_version: String, auth_values, region_code: String, encryption_mode, expected_protocol) -> bool:
	return false

func op_change_groups(groups_to_remove: Array, groups_to_add: Array) -> bool:
	return false

func op_raise_event(event_code: int, custom_event_content, raise_event_options, send_options) -> bool:
	return false

func op_settings(receive_lobby_stats: bool) -> bool:
	return false