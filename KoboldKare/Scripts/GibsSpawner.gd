extends Node3D

@export var gib_armature: Node3D
@export var random_velocity: Vector3
@export var gib_sound: AudioStream

var target_armature: Node3D = null
var velocity: Vector3 = Vector3.ZERO

func _ready():
	# Nothing to do here; fit_to is called externally
	pass

func fit_to(to: Node3D) -> void:
	target_armature = to
	var rb := _find_parent_rigidbody(target_armature)
	if rb:
		velocity = rb.linear_velocity
	fit_to_armature(gib_armature, target_armature)
	if gib_sound:
		_play_sound(gib_sound, global_position)
	queue_free()

func _find_parent_rigidbody(node: Node3D) -> RigidBody3D:
	var current: Node = node
	while current:
		if current is RigidBody3D:
			return current
		current = current.get_parent()
	return null

func fit_to_armature(from: Node3D, to: Node3D) -> void:
	from.position = to.position
	from.rotation = to.rotation
	for child in from.get_children():
		var other_child = to.get_node_or_null(NodePath(child.name))
		if other_child == null:
			prepare_gib(child)
			continue
		fit_to_armature(child, other_child)

func prepare_gib(body: Node3D) -> void:
	if not (body is RigidBody3D or body is GPUParticles3D or body is CPUParticles3D):
		return
	body.reparent(get_tree().root)
	if body is RigidBody3D:
		var rv = Vector3(
			randf_range(-random_velocity.x, random_velocity.x),
			randf_range(-random_velocity.y, random_velocity.y),
			randf_range(-random_velocity.z, random_velocity.z)
		)
		body.linear_velocity = velocity + rv

func _play_sound(sound: AudioStream, pos: Vector3) -> void:
	var player = AudioStreamPlayer3D.new()
	player.stream = sound
	player.position = pos
	get_tree().root.add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
