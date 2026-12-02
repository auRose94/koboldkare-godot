extends Command
class_name CommandSculpt

const ARG1 = ["self", "target"]
const ARG2 = [
	"balls",
	"bellycapacity",
	"boobs",
	"brightness",
	"dick",
	"dickthickness",
	"energy",
	"fat",
	"foodcapacity",
	"height",
	"hue",
	"impregnate",
	"saturation"
]

func get_arg0() -> String:
	return "/sculpt"

func execute(output: String, k, args: Array) -> void:
	# Usage check
	var usage = "Usage: /sculpt {self,target} {dick,balls,boobs,height,fat,foodcapacity,bellycapacity,dickthickness,energy,clothinghue,hue,brightness,saturation,impregnate} [set] {modifier} (set is optional)"
	if not CheatsProcessor.get_cheats_enabled():
		throw_command_exception("Cheats are not enabled, use `/cheats 1` to enable cheats.")

	if args.size() != 4 and args.size() != 5:
		throw_command_exception(usage)

	var target_type = args[1]
	var part = args[2]
	var set = false
	var modifier = 0.0

	if args[3].to_lower() == "set":
		if args.size() != 5:
			throw_command_exception(usage)
		set = true
		if not args[4].is_valid_float():
			throw_command_exception("Invalid modifier: %s" % args[4])
		modifier = args[4].to_float()
	elif args.size() != 4:
		throw_command_exception(usage)
	else:
		if not args[3].is_valid_float():
			throw_command_exception("Invalid modifier: %s" % args[3])
		modifier = args[3].to_float()

	var target: Kobold = null

	if target_type == "self":
		target = k
	elif target_type == "target":
		# Get the player's head position and direction
		var head = k.get_node_or_null("Head")
		if head == null:
			# Fallback: use camera
			head = k.get_viewport().get_camera_3d()
		if head == null:
			throw_command_exception("Cannot find head or camera for targeting.")
		var aim_position = head.global_position
		var aim_dir = -head.global_transform.basis.z

		# Raycast from the head forward
		var space_state = k.get_world_3d().direct_space_state
		var query = PhysicsRayQueryParameters3D.create(aim_position, aim_position + aim_dir * 5.0)
		var result = space_state.intersect_ray(query)
		if result.is_empty():
			throw_command_exception("Need to be facing the kobold you want to target with.")
		var collider = result["collider"]
		var b = collider.get_parent()
		while b != null and not (b is Kobold):
			b = b.get_parent()
		if b == null or b == k:
			throw_command_exception("Need to be facing the kobold you want to target with.")
		target = b
	else:
		throw_command_exception(usage)

	if target == null:
		throw_command_exception("No valid target.")

	# Network ownership omitted (single-player)

	var genes = target.get_genes()

	# Helper to safely modify a byte value (0-255)
	var safe_modify = func(value: int, modifier: float, set: bool) -> int:
		var out_value = int(value + modifier) if not set else int(modifier)
		return clamp(out_value, 0, 255)

	# Apply modification based on part
	match part:
		"balls":
			genes.balls = safe_modify.call(genes.balls, modifier, set)
		"bellycapacity":
			genes.belly_capacity = safe_modify.call(genes.belly_capacity, modifier, set)
		"boobs":
			genes.boobs = safe_modify.call(genes.boobs, modifier, set)
		"brightness":
			genes.brightness = safe_modify.call(genes.brightness, modifier, set)
		"dick":
			genes.dick = safe_modify.call(genes.dick, modifier, set)
		"dickthickness":
			genes.dick_thickness = safe_modify.call(genes.dick_thickness, modifier, set)
		"energy":
			genes.energy = safe_modify.call(genes.energy, modifier, set)
		"fat":
			genes.fat = safe_modify.call(genes.fat, modifier, set)
		"foodcapacity":
			genes.food_capacity = safe_modify.call(genes.food_capacity, modifier, set)
		"height":
			genes.height = safe_modify.call(genes.height, modifier, set)
		"hue":
			genes.hue = safe_modify.call(genes.hue, modifier, set)
		"impregnate":
			# Impregnate is a boolean; modifier > 0 sets true, else false
			genes.impregnate = modifier > 0.0
		"saturation":
			genes.saturation = safe_modify.call(genes.saturation, modifier, set)
		_:
			throw_command_exception("Unknown part: %s" % part)

	target.set_genes(genes)

func throw_command_exception(message: String) -> void:
	# In Godot, we can use push_error and return, but to mimic exception we'll raise a custom error
	push_error(message)
	# Optionally, we could use a custom exception class, but for simplicity we'll just return
	# Since the original throws, we'll use a breakpoint or assert
	assert(false, message)
