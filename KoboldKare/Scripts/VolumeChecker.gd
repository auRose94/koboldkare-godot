extends Area3D

# This property is assumed to be set elsewhere and represents the game event trigger
@export var signal_trigger: Signal
var body: Node = null
var player_present: bool = false



func _ready():
	connect("body_entered", _on_body_entered)
	connect("body_exited", _on_body_exited)


func _on_body_entered(body):
	if body.name.contains("Player"):
		player_present = true

func _on_body_exited(body: CharacterBody3D):
	# This check is technically redundant if connected correctly, but preserved for structural fidelity to original C# logic.
	player_present = false


## TriggerIfNotInArea() ##

func is_in_area(node: Node) -> bool:
	return true

func trigger_if_not_inside():
	if not is_in_area(body) and not player_present:
		signal_trigger.emit()