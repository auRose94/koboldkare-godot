extends Area3D
class_name Launchpad

# Exported variables
@export var local_target: Vector3 = Vector3.ZERO
@export var flight_time: float = 5.0
@export var fire_delay: float = 1.0
@export var constructed: bool = true
@export var player_gravity_mod: Vector3 = Vector3(0.0, -4.0, 0.0)

# Signals
signal on_fire

# Internal variables
var _last_fire_time: float = 0.0
var _wait_for_fixed_update: bool = false

func _ready():
	# Connect the body_entered signal
	body_entered.connect(_on_body_entered)
	# Set collision detection mode for the area
	monitoring = constructed

func _on_body_entered(body: Node3D) -> void:
	if not constructed:
		return

	# Get all RigidBody3D components from the body (including children)
	var rigidbodies: Array[RigidBody3D] = _get_all_rigidbodies(body)
	if rigidbodies.is_empty():
		return

	# Get the KoboldCharacterController if present
	var controller = body.get_node_or_null("KoboldCharacterController")
	if controller == null:
		controller = body.find_child("KoboldCharacterController", true, false)

	# Start high quality collision for each rigidbody
	for rb in rigidbodies:
		_high_quality_collision(rb)

	# Calculate initial velocity
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var local_target_global: Vector3 = global_transform.basis * local_target
	var initial_y_velocity: float = (local_target_global.y - 0.5 * gravity * flight_time * flight_time) / flight_time
	var x_distance: float = Vector3(local_target_global.x, 0.0, local_target_global.z).length()
	var initial_x_velocity: float = x_distance / flight_time
	var x_force_dir: Vector3 = Vector3(local_target_global.x, 0.0, local_target_global.z).normalized()
	var initial_velocity: Vector3 = x_force_dir * initial_x_velocity + Vector3.UP * initial_y_velocity

	# Apply velocity to all rigidbodies
	for rb in rigidbodies:
		rb.linear_velocity = initial_velocity

	# Fire event with delay
	if _last_fire_time + fire_delay < Time.get_ticks_msec() / 1000.0:
		on_fire.emit()
		_last_fire_time = Time.get_ticks_msec() / 1000.0

	# Disable controller for a short time
	if controller:
		_disable_controller_for_time(controller)

func _get_all_rigidbodies(node: Node3D) -> Array[RigidBody3D]:
	var result: Array[RigidBody3D] = []
	if node is RigidBody3D:
		result.append(node)
	for child in node.get_children():
		result.append_array(_get_all_rigidbodies(child))
	return result

func _high_quality_collision(rb: RigidBody3D) -> void:
	# If already continuous, skip
	if rb.continuous_cd:
		return
	rb.continuous_cd = true
	# Wait until velocity is low
	while rb.linear_velocity.length() > 1.0:
		await get_tree().physics_frame
	rb.continuous_cd = false

func _disable_controller_for_time(controller: Node) -> void:
	controller.set_process(false)
	controller.set_physics_process(false)
	await get_tree().create_timer(0.5).timeout
	controller.set_process(true)
	controller.set_physics_process(true)

func set_constructed(is_constructed: bool) -> void:
	constructed = is_constructed
	monitoring = is_constructed
	# Optionally disable collision shapes
	for child in get_children():
		if child is CollisionShape3D:
			child.disabled = not is_constructed
