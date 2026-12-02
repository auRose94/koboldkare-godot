extends Node

@export var delay: float = 0.0
@export var destroy_node: NodePath

func _ready():
	var anim_player = $AnimationPlayer
	if anim_player == null:
		return
	var anim_name = anim_player.current_animation
	if anim_name == "":
		return
	var anim = anim_player.get_animation(anim_name)
	if anim == null:
		return
	var duration = anim.length + delay
	var target = get_node_or_null(destroy_node)
	if target == null:
		return
	await get_tree().create_timer(duration).timeout
	target.queue_free()