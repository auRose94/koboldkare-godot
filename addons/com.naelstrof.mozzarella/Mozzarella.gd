class_name Mozzarella
extends Node3D

@export var max_particles := 50
@export var particle_lifetime := 2.25
@export var gravity := 9.8
@export var drag := 0.02
@export var velocity_multiplier := 0.1
@export var volume_multiplier := 1.0
@export var collision_mask: int = 1
@export var line_color := Color.WHITE

var hit_callback: Callable
var follow_target: Node3D
var particles: Array[Dictionary] = []
var _mesh_instance: MeshInstance3D
var _immediate_mesh: ImmediateMesh
var _die_time := 0.0
var _spawned := 0

func _ready() -> void:
	_immediate_mesh = ImmediateMesh.new()
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = _immediate_mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh_instance.material_override = material
	add_child(_mesh_instance)
	_reset_particles()
	hit_callback = Callable()
	visible = false

func _physics_process(delta: float) -> void:
	if not visible:
		return
	if _die_time <= Time.get_ticks_msec() / 1000.0:
		reset()
		return
	if _spawned < max_particles:
		_spawn_particle()
		_spawned += 1
	for particle in particles:
		if not particle.active:
			continue
		particle.age += delta
		if particle.age >= particle_lifetime:
			particle.active = false
			continue
		var previous: Vector3 = particle.position
		particle.velocity.y -= gravity * delta
		particle.velocity *= 1.0 - drag
		particle.position += particle.velocity * delta
		var hit := _check_collision(previous, particle.position)
		if not hit.is_empty():
			particle.position = hit.position
			particle.active = false
			if hit_callback.is_valid():
				hit["volume"] = volume_multiplier * (1.0 - particle.age / particle_lifetime)
				hit_callback.call(hit)
	_update_line()

func _spawn_particle() -> void:
	var spawn_position := global_position
	var direction := -global_transform.basis.z
	if follow_target != null and is_instance_valid(follow_target):
		spawn_position = follow_target.global_position
		direction = -follow_target.global_transform.basis.z
	for particle in particles:
		if not particle.active:
			particle.active = true
			particle.age = 0.0
			particle.position = spawn_position
			particle.velocity = direction.normalized() * velocity_multiplier
			return

func _check_collision(from: Vector3, to: Vector3) -> Dictionary:
	if get_world_3d() == null:
		return {}
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = collision_mask
	query.exclude = [self]
	return get_world_3d().direct_space_state.intersect_ray(query)

func _update_line() -> void:
	_immediate_mesh.clear_surfaces()
	var active_positions: Array[Vector3] = []
	for particle in particles:
		if particle.active:
			active_positions.append(particle.position)
	if active_positions.size() < 2:
		return
	_immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for position in active_positions:
		_immediate_mesh.surface_set_color(line_color)
		_immediate_mesh.surface_add_vertex(position)
	_immediate_mesh.surface_end()

func _reset_particles() -> void:
	particles.clear()
	for _i in max_particles:
		particles.append({"position": Vector3.ZERO, "velocity": Vector3.ZERO,
			"age": -1.0, "active": false})

func reset() -> void:
	visible = false
	_spawned = 0
	_die_time = 0.0
	hit_callback = Callable()
	follow_target = null
	_reset_particles()
	_immediate_mesh.clear_surfaces()

func play() -> void:
	visible = true
	_spawned = 0
	_die_time = Time.get_ticks_msec() / 1000.0 + particle_lifetime
	_reset_particles()

func set_volume_multiplier(value: float) -> void:
	volume_multiplier = value

func set_line_color(color: Color) -> void:
	line_color = color

func set_follow_penetrator(target: Node3D) -> void:
	follow_target = target

func set_follow(target: Node3D) -> void:
	set_follow_penetrator(target)
