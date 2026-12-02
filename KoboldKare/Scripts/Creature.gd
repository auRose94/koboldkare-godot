class_name Creature
extends Node3D

@export var health: float = 1.0
@export var speed: float = 4.0
@export var target_path: Path3D
@export var spawn_on_death: PackedScene
@export var splash_prefab: PackedScene
@export var gib_sound: AudioStream

var distance_travelled: float = 0.0
var distance_travelled_vel: float = 0.0
var path_follow: PathFollow3D

func _ready():
	if target_path:
		path_follow = PathFollow3D.new()
		target_path.add_child(path_follow)
		path_follow.loop = true
		path_follow.rotation_mode = PathFollow3D.ROTATION_XYZ
		path_follow.progress = distance_travelled
	# Set up collision detection
	var area = Area3D.new()
	var collision_shape = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = 0.5
	collision_shape.shape = shape
	area.add_child(collision_shape)
	add_child(area)
	area.body_entered.connect(_on_body_entered)

func _process(delta):
	if target_path == null or path_follow == null:
		return
	distance_travelled += delta * speed
	path_follow.progress = distance_travelled
	global_position = path_follow.global_position
	global_rotation = path_follow.global_rotation

func can_grab(kobold) -> bool:
	return true

func grab_transform() -> Node3D:
	return self

func on_grab(kobold_id: int) -> void:
	die()

func on_release(kobold_id: int, velocity: Vector3) -> void:
	pass

func get_health() -> float:
	return health

func damage(amount: float) -> void:
	if health < 0.0:
		return
	health -= amount
	if health < 0.0:
		die()

func heal(amount: float) -> void:
	health += amount

func die() -> void:
	# Spawn splash effect
	if splash_prefab:
		var effect = splash_prefab.instantiate()
		get_parent().add_child(effect)
		effect.global_position = global_position
	# Play sound
	if gib_sound:
		var player = AudioStreamPlayer3D.new()
		player.stream = gib_sound
		get_parent().add_child(player)
		player.global_position = global_position
		player.play()
		await player.finished
		player.queue_free()
	# Spawn death object
	if spawn_on_death:
		var obj = spawn_on_death.instantiate()
		get_parent().add_child(obj)
		obj.global_position = global_position
		obj.global_rotation = global_rotation
	queue_free()

func _on_body_entered(body: Node) -> void:
	if body is RigidBody3D:
		var velocity = body.linear_velocity
		if velocity.length() > 1.0:
			damage(velocity.length())
