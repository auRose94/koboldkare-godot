extends Area3D

func _ready() -> void:
	# Connect the signal that is emitted when a physics body enters this area.
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("Bullet"):
		return
	
	# Ensure the body has a RigidBody3D component to apply an impulse.
	if body is RigidBody3D:
		var direction = (body.global_transform.origin - global_transform.origin).normalized()
		body.apply_impulse(direction * 1000)