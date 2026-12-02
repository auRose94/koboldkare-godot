extends Node3D

@export var cost: float = 20.0
@export var floater: Node3D
@export var buy_sprite: Texture2D
@export var spawn_location: Node3D
@export var prefab_spawn: PackedScene

func _ready():
	var new_bounds := AABB(global_position, Vector3.ZERO)
	for child in get_children():
		if child is MeshInstance3D:
			new_bounds = new_bounds.merge(child.get_aabb())
	if floater:
		floater.set_bounds(new_bounds)
		floater.set_text(str(cost))

func can_use(kobold: Node) -> bool:
	if kobold.has_method("has_money"):
		return kobold.has_money(cost)
	return false

func get_sprite(kobold: Node) -> Texture2D:
	return buy_sprite

func local_use(kobold: Node) -> void:
	if kobold.has_method("charge_money"):
		kobold.charge_money(cost)
	if prefab_spawn and spawn_location:
		var instance = prefab_spawn.instantiate()
		get_tree().current_scene.add_child(instance)
		instance.global_transform = spawn_location.global_transform
