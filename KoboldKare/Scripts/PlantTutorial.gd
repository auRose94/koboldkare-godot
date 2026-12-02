extends Node
class_name PlantTutorial

@export var water_canvas: CanvasLayer
@export var time_canvas: CanvasLayer

var container: GenericReagentContainer
var plant: Plant

func _ready() -> void:
	if has_node("Container"):
		container = get_node("Container") as GenericReagentContainer
		if container != null:
			container.filled.connect(_on_filled)

func _exit_tree() -> void:
	if container != null:
		container.filled.disconnect(_on_filled)

func _on_filled(_contents: ReagentContents) -> void:
	pass
