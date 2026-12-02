extends Area3D

class_name KoboldSeeker

# Public properties (editable in the editor)
@export var sensor_check : float = 0.2
@export_range(5, 400) var sensor_range : float = 50.0
@export_range(0.05, 0.5) var sensor_radius : float = 1.0
@export_range(0, 30) var max_sensor_failed_checks : int = 10
@export var phys_mask : int = 1 << 0

# Nodes
@onready var navigation_agent : NavigationAgent3D = $"../NavigationAgent3D"
@onready var collision_shape : CollisionShape3D = $CollisionShape3D
@onready var check_timer : Timer = $"CheckTimer"

# Runtime variables
var nearby_kobolds : Array[Node] = []
var cur_target : Node = null
var home_position : Vector3
var sensor_failed_checks : int = 0

func _ready() -> void:
	home_position = global_transform.origin
	collision_shape.shape.radius = sensor_range
	check_timer.wait_time = sensor_check
	check_timer.start()
	connect("body_entered", Callable(self, "_on_body_entered"))
	connect("body_exited", Callable(self, "_on_body_exited"))

func _process(delta: float) -> void:
	if cur_target and is_instance_valid(cur_target):
		var direction : Vector3 = (cur_target.global_transform.origin - global_transform.origin).normalized()
		var space_state = get_world_3d().direct_space_state
		var query := PhysicsRayQueryParameters3D.create(global_transform.origin, cur_target.global_transform.origin, phys_mask)
		query.exclude = [self]
		var result = space_state.intersect_ray(query)
		if result:
			var collider = result.get("collider", null)
			if collider != null and collider.is_in_group("Player"):
				navigation_agent.set_target_location(cur_target.global_transform.origin)
			else:
				if sensor_failed_checks >= max_sensor_failed_checks:
					cur_target = null
					sensor_failed_checks = 0
					navigation_agent.set_target_location(home_position)
				elif sensor_failed_checks < max_sensor_failed_checks:
					sensor_failed_checks += 1
		else:
			# No hit, just keep moving towards target if still valid
			if is_instance_valid(cur_target):
				navigation_agent.set_target_location(cur_target.global_transform.origin)
	else:
		navigation_agent.set_target_location(home_position)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("Kobold") and not nearby_kobolds.has(body):
		nearby_kobolds.append(body)
		if cur_target == null:
			seek_new_target()

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("Kobold") and nearby_kobolds.has(body):
		nearby_kobolds.erase(body)
		if cur_target == body:
			cur_target = null
			seek_new_target()

func seek_new_target(pos : int = 0) -> void:
	print_debug("Seeking new target")
	if nearby_kobolds.size() > 0:
		sensor_failed_checks = 0
		pos = clamp(pos, 0, nearby_kobolds.size() - 1)
		cur_target = nearby_kobolds[pos]
		navigation_agent.set_target_location(cur_target.global_transform.origin)
	else:
		cur_target = null

func _on_timer_timeout() -> void:
	if cur_target == null:
		var space_state = get_world_3d().direct_space_state
		for i in range(nearby_kobolds.size()):
			var kobold = nearby_kobolds[i]
			if not is_instance_valid(kobold):
				nearby_kobolds.remove_at(i)
				break
			var q2 := PhysicsRayQueryParameters3D.create(global_transform.origin, kobold.global_transform.origin, phys_mask)
			var result = space_state.intersect_ray(q2)
			if result and result.collider.is_in_group("Player"):
				seek_new_target(i)
				break