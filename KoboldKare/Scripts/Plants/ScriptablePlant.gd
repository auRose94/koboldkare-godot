@tool
class_name ScriptablePlant
extends Resource

class Produce extends Resource:
    @export var prefab: PackedScene
    @export var min_produce: int
    @export var max_produce: int

@export var fluid_needed: float = 1.0
@export var display: PackedScene
@export var possible_next_generations: Array[ScriptablePlant] = []
@export var produces: Array[Produce] = []

func _init():
    # Initialize any default values if needed
    pass