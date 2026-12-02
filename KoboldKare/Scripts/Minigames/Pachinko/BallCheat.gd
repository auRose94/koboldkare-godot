extends RigidBody3D

@export var sensitivity: float = 0.1

var pachinko: Node = null
var stuck_count: int = 0
var is_checking: bool = true

func _ready() -> void:
	# Optionally find the Pachinko node in the scene if not set externally
	# pachinko = get_parent().get_node("Pachinko")
	pass

func set_pachinko(machine: Node) -> void:
	pachinko = machine

func _physics_process(delta: float) -> void:
	if not is_checking:
		return
	if linear_velocity.length() > sensitivity:
		stuck_count = 0
	else:
		stuck_count += 1
		if stuck_count >= 60:
			is_checking = false
			if pachinko:
				pachinko.ball_stuck()

func _on_body_entered(body: Node) -> void:
	if pachinko:
		pachinko.hit_pin()
