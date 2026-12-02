extends Area3D

@export var weapon_animator: AnimationPlayer
@export var fluid_stream: FluidStream
@export var generic_reagent_container: GenericReagentContainer

# Note: The original script contained only networked RPC methods which are omitted here.
func _ready():
    # Connect input actions for firing
    if Input.is_action_pressed("fire"):
        _on_fire()
    else:
        _on_end_fire()

func _process(delta):
    if Input.is_action_just_pressed("fire"):
        _on_fire()
    elif Input.is_action_just_released("fire"):
        _on_end_fire()

func _on_fire():
    weapon_animator.set_parameter("Fire", true)
    fluid_stream.on_fire(generic_reagent_container)

func _on_end_fire():
    weapon_animator.set_parameter("Fire", false)
    fluid_stream.on_end_fire()