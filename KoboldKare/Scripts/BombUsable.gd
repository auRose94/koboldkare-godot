extends Node3D

@export var bomb_sprite: Texture2D
@export var effect: Node3D

var fired: bool = false
var animator: AnimationPlayer
var container: GenericReagentContainer

func _ready():
    container = get_node("GenericReagentContainer") as GenericReagentContainer
    animator = get_node("AnimationPlayer") as AnimationPlayer
    if effect == null:
        effect = get_node("Effect") as Node3D

func get_sprite(kobold) -> Texture2D:
    return bomb_sprite

func use():
    fire()

func fire():
    if fired:
        return
    
    if effect:
        effect.visible = true
    if animator:
        animator.play("Burn")
    
    # Simplified single-player: directly mix reagents into the container
    if container:
        container.force_mix_in("Water", 20.0)
        container.force_mix_in("Potassium", 20.0)
    
    fired = true

func get_health() -> float:
    return 1.0

func damage(amount: float):
    if not fired:
        fire()
    else:
        queue_free()

func heal(amount: float):
    pass
