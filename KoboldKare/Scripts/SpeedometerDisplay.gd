extends Node

@export var text_target: Label
@export var other_text_target: Label
@export var body: Node3D   # Unity: RigidBody3D; the port player is CharacterBody3D
@export var color_gradient: Gradient

var cached_text: Array[String] = []
var max_size: int = 32

func _ready() -> void:
	# Precompute the bar strings
	cached_text.resize(max_size)
	for i in range(max_size):
		var cached_string: String = ""
		for o in range(i):
			cached_string += "|"
		cached_string += "]"
		cached_text[i] = cached_string

func _process(_delta: float) -> void:
	if body == null or text_target == null or other_text_target == null:
		return
	# Unity drives this off the player's rigidbody; the port player is a
	# CharacterBody3D, which carries `velocity` instead of `linear_velocity`.
	var velocity: Vector3
	if body is RigidBody3D:
		velocity = body.linear_velocity
	elif body is CharacterBody3D:
		velocity = body.velocity
	else:
		return
	velocity.y = 0
	var speed: float = velocity.length()
	var clamped_speed: float = clamp(speed, 0, max_size - 1)
	var index: int = int(round(clamped_speed))
	# Ensure index stays within bounds
	index = clampi(index, 0, max_size - 1)
	var color: Color = color_gradient.sample(speed / max_size) if color_gradient != null else Color.WHITE
	text_target.text = cached_text[index]
	text_target.modulate = color
	other_text_target.text = "%.2f" % speed
	other_text_target.modulate = color
