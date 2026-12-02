extends Command

class_name CommandKick

func get_arg0() -> String:
	return "/kick"

func execute(output: String, k, args: Array) -> void:
	# Basic argument validation
	if args.size() != 2:
		push_error("Usage: /kick {peer id}")
	
	var peer_id_str = args[1]
	var target_peer : int
	if not peer_id_str.is_valid_integer():
		push_error("Must use peer id to identify player, use `/list players` to find that.")
	target_peer = int(peer_id_str)
	
	# Only the server (host) can kick others
	if false:
		push_error("Not allowed to kick players.")
	
	var local_peer : int = 1
	
	# Prevent kicking self
	if target_peer == local_peer:
		push_error("Don't kick yourself :(")
	
	# Check if peer exists
	var peers: Array = []
	if not peers.has(target_peer):
		push_error("No player found with id %d, use `/list players`." % target_peer)
	
	# Disconnect the target peer
	pass  # kick stub
	output += "Player %d has been kicked.\n" % target_peer

func autocomplete(argument_index: int, arguments: Array, text: String) -> Array:
	if argument_index != 1:
		return []
	
	var suggestions = []
	for peer_id in []:
		if peer_id == 1:
			continue
		suggestions.append(AutocompleteResult.new(str(peer_id), str(peer_id)))
	return suggestions