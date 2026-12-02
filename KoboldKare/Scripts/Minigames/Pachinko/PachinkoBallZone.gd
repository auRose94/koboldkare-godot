extends Area3D

@export var pachinko_machine: Node
@export var zone_id: int

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.is_in_group("Bullet"):
		if pachinko_machine:
			pachinko_machine.reached_bottom(self)
