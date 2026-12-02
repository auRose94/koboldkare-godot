extends Node
class_name MilkLactator

# MilkLactator — ported from Unity MilkLactator.cs to Godot 4.
# Milks a kobold: 12 pulses, each pulse spawns a milk stream from every nipple.
# The stream carries a "Milk" reagent whose volume scales with breast size; on
# hitting a GenericReagentContainer it injects 10% of the volume, and always
# splats a decal in the milk's colour.  The C# Mozzarella (Naelstrof) milk
# stream is replaced by a simple particle stream + upward raycast, since that
# library is not ported.

@export var nipples: Array = []            # Array of Node3D (the nipple anchors)
@export var milk_splat_material: Material = null
@export var wait_spurt: float = 1.0        # Seconds between pulses
@export var stream_length: float = 0.6     # How far the milk stream reaches up

var milking: bool = false


func start_milking(target_kobold: Node) -> void:
	_milk_routine(target_kobold)


func _milk_routine(kobold: Node) -> void:
	while milking:
		await get_tree().process_frame
	milking = true

	var pulses := 12
	var nipple_count := maxi(nipples.size(), 1)
	# C#: breastSize / (pulses * nipples.Count)
	var breast_size: float = 0.0
	if kobold != null and kobold.has_method("get_genes"):
		var genes = kobold.get_genes()
		if genes != null and "breast_size" in genes:
			breast_size = float(genes.breast_size)
	var volume_per_pulse := breast_size / float(pulses * nipple_count)

	var alloc := ReagentContents.new()
	var milk = ReagentDatabase.try_get_asset("Milk")
	var milk_id := ReagentDatabase.get_id(milk) if milk != null else -1
	if milk_id >= 0:
		alloc.add_mix_id(milk_id, volume_per_pulse)
	var color := alloc.get_color()
	if color == Color.BLACK and milk != null:
		color = _reagent_color(milk)

	for _i in range(pulses):
		for t in nipples:
			if t == null:
				continue
			_spawn_milk_stream(t, color)
			_handle_hit(t, color, milk, volume_per_pulse)
		await get_tree().create_timer(wait_spurt).timeout

	milking = false


func _reagent_color(milk) -> Color:
	if milk is Dictionary:
		var c = milk.get("color", null)
		if c is Color:
			return c
		var hex = milk.get("colorHex", milk.get("color_hex", ""))
		if hex is String and hex.length() == 6:
			return Color.html(hex)
	if "color" in milk and milk.color is Color:
		return milk.color
	return Color(0.92, 0.9, 0.82)


# Spawn a short milk stream (particle burst) from the nipple going up.
func _spawn_milk_stream(nipple: Node3D, color: Color) -> void:
	var emitter := GPUParticles3D.new()
	emitter.name = "MilkStream"
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3.UP
	mat.spread = 8.0
	mat.initial_velocity_min = 1.5
	mat.initial_velocity_max = 2.5
	mat.gravity = Vector3(0, -9.8, 0)
	mat.scale_min = 0.6
	mat.scale_max = 1.0
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.02
	mat.color = color
	var mesh := SphereMesh.new()
	mesh.radius = 0.02
	mesh.height = 0.04
	emitter.process_material = mat
	emitter.amount = 12
	emitter.lifetime = 0.5
	emitter.one_shot = true
	emitter.explosiveness = 1.0
	nipple.add_child(emitter)
	get_tree().create_timer(1.2).timeout.connect(func():
		if is_instance_valid(emitter):
			emitter.queue_free()
)


# Raycast upward from the nipple; inject milk into a container hit and splat a decal.
func _handle_hit(nipple: Node3D, color: Color, milk, volume: float) -> void:
	var world_3d := get_tree().root.get_world_3d()
	if world_3d == null or world_3d.direct_space_state == null:
		return
	var space := world_3d.direct_space_state
	var from := nipple.global_position
	var to := from + Vector3.UP * stream_length
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var result := space.intersect_ray(q)
	if result.is_empty():
		return
	var hit_body: Node = result.get("collision_object")
	var hit_point: Vector3 = result.get("position", to)
	var hit_normal: Vector3 = result.get("normal", Vector3.UP)
	# Inject into a reagent container if present (C# adds 10% of the volume).
	if hit_body != null and milk != null:
		var container = _find_container(hit_body)
		if container != null and container.has_method("add_mix_reagent"):
			container.add_mix_reagent(milk, volume * 0.1, GenericReagentContainer.InjectType.SPRAY)
	_render_decal(hit_point, hit_normal, color)


func _find_container(node: Node) -> Node:
	var current: Node = node
	while current != null:
		if current.get_script() != null and String(current.get_script().resource_path).ends_with("/GenericReagentContainer.gd"):
			return current
		current = current.get_parent()
	return null


func _render_decal(point: Vector3, normal: Vector3, color: Color) -> void:
	var decal := Decal.new()
	decal.name = "MilkSplat"
	var n := normal.normalized()
	decal.position = point + n * 0.02
	var up := Vector3.UP
	if absf(n.dot(up)) > 0.99:
		up = Vector3.RIGHT
	# Decal projects along -Z; look_at points -Z at the surface.
	decal.look_at(point, up)
	decal.size = Vector3(0.05, 0.05, 0.05)
	decal.albedo_mix = 0.0
	var mat := milk_splat_material
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	decal.material_override = mat
	var host: Node = get_parent() if get_parent() != null else get_tree().current_scene
	if host != null:
		host.add_child(decal)
	get_tree().create_timer(5.0).timeout.connect(func():
		if is_instance_valid(decal):
			decal.queue_free()
)
