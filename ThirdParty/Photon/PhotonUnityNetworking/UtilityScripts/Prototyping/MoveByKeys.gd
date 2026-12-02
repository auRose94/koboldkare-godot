extends CharacterBody3D
class_name MoveByKeys

@export var speed: float = 10.0
@export var jump_force: float = 5.0
@export var jump_timeout: float = 0.5

var jumping_time: float = 0.0
var gravity: float = 9.8 * 2.0  # Adjust as needed

func _ready() -> void:
	jumping_time = 0.0

func _physics_process(delta: float) -> void:
	# Horizontal (X) and vertical (Z) movement input
	var horizontal: float = Input.get_axis("ui_left", "ui_right")
	var vertical: float = Input.get_axis("ui_up", "ui_down")
	
	velocity.x = horizontal * speed
	velocity.z = vertical * speed
	
	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.01  # Keep grounded
	
	# Jumping with cooldown
	if jumping_time <= 0.0:
		if Input.is_key_pressed(KEY_SPACE):
			velocity.y = jump_force
			jumping_time = jump_timeout
	else:
		jumping_time -= delta
	
	move_and_slide()