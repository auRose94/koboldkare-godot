extends Node

@onready var selectable: Node = get_node("Selectable")


func _ready():
    await wait_a_bit()

func wait_a_bit():
    await get_tree().create_timer(0.1).timeout