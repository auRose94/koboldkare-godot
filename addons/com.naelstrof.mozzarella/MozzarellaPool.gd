class_name MozzarellaPool
extends Node

@export var prefab: PackedScene
@export var pool_size: int = 8

var _pool: Array[Node] = []

func _ready() -> void:
	if prefab == null:
		prefab = load("res://Mozzarella.tscn")
	for i in range(pool_size):
		if prefab != null:
			var obj := prefab.instantiate()
			obj.reset()
			add_child(obj)
			_pool.append(obj)

func get_object() -> Node:
	for obj in _pool:
		if not obj.visible:
			obj.play()
			return obj
	return null

func return_object(obj: Node) -> void:
	if obj in _pool and obj.has_method("reset"):
		obj.reset()
