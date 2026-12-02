extends Node3D

var _player: Node3D = null

func _process(_delta: float) -> void:
    if _player == null:
        _player = get_tree().get_first_node_in_group("player")
        return
    position = _player.position