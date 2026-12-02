extends RigidBody3D

@export var target_point: Vector3 = Vector3.ZERO
@export var travel_time: float = 10.0

func _ready():
	_initialize()

func _initialize():
	var gravity = get_gravity()
	var terminal_velocity = get_terminal_velocity(gravity, self)
	if terminal_velocity.length() == 0.0:
		push_warning("Terminal velocity is zero, check drag and mass.")
		return
	var k = gravity.length() / (2.0 * terminal_velocity.length())
	var wind_velocity = Vector3.ZERO
	var v_sub_inf = terminal_velocity + wind_velocity
	var displacement = target_point - global_position
	var initial_velocity = k * (displacement - v_sub_inf * travel_time)
	initial_velocity += displacement / travel_time
	linear_velocity = initial_velocity
	await get_tree().create_timer(travel_time).timeout
	_initialize()

func get_drag_gravity() -> Vector3:
	var gravity_vector = ProjectSettings.get_setting("physics/3d/default_gravity_vector", Vector3(0, -1, 0))
	var gravity_magnitude = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	return gravity_vector * gravity_magnitude

func get_terminal_velocity(gravity: Vector3, body: RigidBody3D) -> Vector3:
	var drag = body.linear_damp
	if drag <= 0.0:
		return Vector3.ZERO
	var mass = body.mass
	var fixed_delta = get_physics_process_delta_time()
	return ((gravity / drag) - fixed_delta * gravity) / mass
