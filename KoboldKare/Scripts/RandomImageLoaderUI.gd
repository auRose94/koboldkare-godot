extends Node

@export var sprites: Array[Texture] = []
var _random_index: int = 0

func _ready():
    randomize()

    # Get Image node and set sprite randomly from array
    $ImageContainer.sprite = self.sprites[_random_index] if sprites.size() > 0 else null