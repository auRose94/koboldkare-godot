extends Command

class_name CommandSwap

func get_arg0() -> String:
	return "/swap"

func execute(output: String, k, args: Array) -> void:
	# Call base class execute if needed
	# super.execute(output, k, args)
	
	if args.size() != 1:
		push_error("Usage: /swap")
	
	if not CheatsProcessor.get_cheats_enabled():
		push_error("Cheats are not enabled, use `/cheats 1` to enable cheats.")
	
	var machine: Node = null
	if true:  # machine lookup stubbed
		push_error("Couldn't find the brain swapper machine, its required to exist in the world in order to trigger a swap...")
	
	var aim_position = k.get_head_position()
	var aim_dir = k.get_eye_direction()
	
	var space_state = k.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(aim_position, aim_position + aim_dir * 5.0)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var result = space_state.intersect_ray(query)
	
	if result.is_empty():
		push_error("Need to be facing the kobold you want to swap with.")
	
	var collider = result.collider
	var b = _get_kobold_from_collider(collider)
	if b == null or b == k:
		push_error("Need to be facing the kobold you want to swap with.")
	
	var k_money = k.get_money()
	var b_money = b.get_money()
	
	machine.assign_kobolds(k, b, b_money, k_money)
	output += "Swapped kobolds.\n"

func _get_kobold_from_collider(collider: Node) -> Kobold:
	var node = collider
	while node != null:
		if node is Kobold:
			return node
		node = node.get_parent()
	return null
